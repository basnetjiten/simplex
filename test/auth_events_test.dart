import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simplex/simplex_base.dart';
import 'package:simplex/simplex_core.dart';
import 'package:simplex/simplex_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show PostgrestException, SupabaseClient;

/// Answers every request with a fixed status and JSON body.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.status, [this.body = const <String, Object>{}]);

  final int status;
  final Map<String, Object> body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _RestSource extends SimplexRestRemoteSource {
  _RestSource(super.dioClient);

  Future<void> get({bool notifyAuthErrors = true}) => executeRestApiCall(
    request: (Dio dio) => dio.get<dynamic>('/x'),
    onResponse: (dynamic _) {},
    notifyAuthErrors: notifyAuthErrors,
  );

  Future<void> getWithParser(void Function(dynamic data) parse) =>
      executeRestApiCall(
        request: (Dio dio) => dio.get<dynamic>('/x'),
        onResponse: parse,
      );
}

_RestSource _rest(
  int status, [
  Map<String, Object> body = const <String, Object>{},
]) => _RestSource(
  Dio(BaseOptions(baseUrl: 'https://example.invalid'))
    ..httpClientAdapter = _StubAdapter(status, body),
);

class _SupabaseSource extends SimplexSupabaseRemoteSource {
  _SupabaseSource()
    : super(SupabaseClient('https://example.invalid', 'test-key'));

  Future<void> run(
    Future<void> Function() call, {
    bool notifyAuthErrors = true,
  }) => executeSupabaseCall(call, notifyAuthErrors: notifyAuthErrors);
}

typedef _Event = (AuthErrorType, String);

/// Runs [body], ignoring the exception it is expected to throw, and returns the
/// events published on the auth bus meanwhile.
Future<List<_Event>> _eventsDuring(Future<void> Function() body) async {
  final List<_Event> events = <_Event>[];
  final StreamSubscription<AuthEvent> subscription = SimplexAuthEventBus
      .instance
      .events
      .listen((AuthEvent e) => events.add((e.type, e.message)));
  try {
    await body();
  } on ApiException {
    // Expected: every case below fails on purpose.
  } finally {
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();
  }
  return events;
}

void main() {
  group('AuthErrorInterceptor.intercept', () {
    final AuthErrorInterceptor interceptor = AuthErrorInterceptor.instance;

    test('maps each auth error to its event type', () async {
      final List<_Event> events = await _eventsDuring(() async {
        interceptor.intercept(
          const ApiException.unAuthorizedException(message: 'a'),
        );
        interceptor.intercept(
          const ApiException.sessionExpiredException(message: 'b'),
        );
        interceptor.intercept(
          const ApiException.forbiddenException(message: 'c'),
        );
      });
      expect(events, <_Event>[
        (AuthErrorType.unAuthenticated, 'a'),
        (AuthErrorType.sessionExpired, 'b'),
        (AuthErrorType.forbidden, 'c'),
      ]);
    });

    test('uses a default message when the server sent none', () async {
      final List<_Event> events = await _eventsDuring(() async {
        interceptor.intercept(const ApiException.unAuthorizedException());
      });
      expect(events, <_Event>[
        (AuthErrorType.unAuthenticated, 'Un-Authenticated'),
      ]);
    });

    test('ignores errors that are not about auth', () async {
      final List<_Event> events = await _eventsDuring(() async {
        interceptor.intercept(
          const ApiException.serverException(message: 'boom'),
        );
        interceptor.intercept(const ApiException.network());
      });
      expect(events, isEmpty);
    });
  });

  group('REST', () {
    test('401 publishes unAuthenticated and still throws', () async {
      final _RestSource source = _rest(401, <String, Object>{
        'message': 'Token expired',
      });
      final List<_Event> events = await _eventsDuring(() async {
        await expectLater(
          source.get(),
          throwsA(
            const ApiException.unAuthorizedException(message: 'Token expired'),
          ),
        );
      });
      expect(events, <_Event>[
        (AuthErrorType.unAuthenticated, 'Token expired'),
      ]);
    });

    test('403 publishes forbidden', () async {
      final List<_Event> events = await _eventsDuring(
        () => _rest(403, <String, Object>{'message': 'Not allowed'}).get(),
      );
      expect(events, <_Event>[(AuthErrorType.forbidden, 'Not allowed')]);
    });

    test('a server error publishes nothing', () async {
      final List<_Event> events = await _eventsDuring(
        () => _rest(500, <String, Object>{'message': 'boom'}).get(),
      );
      expect(events, isEmpty);
    });

    test(
      'notifyAuthErrors: false throws the 401 without publishing it',
      () async {
        final _RestSource source = _rest(401, <String, Object>{
          'message': 'Wrong password',
        });
        final List<_Event> events = await _eventsDuring(() async {
          await expectLater(
            source.get(notifyAuthErrors: false),
            throwsA(
              const ApiException.unAuthorizedException(
                message: 'Wrong password',
              ),
            ),
          );
        });
        expect(events, isEmpty);
      },
    );

    test(
      'an interceptor rejecting with sessionExpiredException is thrown as is and published',
      () async {
        final Dio dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'))
          ..httpClientAdapter = _StubAdapter(200)
          ..interceptors.add(
            InterceptorsWrapper(
              onRequest:
                  (RequestOptions options, RequestInterceptorHandler handler) =>
                      handler.reject(
                        DioException(
                          requestOptions: options,
                          error: const ApiException.sessionExpiredException(
                            message: 'Refresh failed',
                          ),
                        ),
                      ),
            ),
          );
        final List<_Event> events = await _eventsDuring(() async {
          await expectLater(
            _RestSource(dio).get(),
            throwsA(
              const ApiException.sessionExpiredException(
                message: 'Refresh failed',
              ),
            ),
          );
        });
        expect(events, <_Event>[
          (AuthErrorType.sessionExpired, 'Refresh failed'),
        ]);
      },
    );

    test('an auth error thrown by the parser is published', () async {
      final List<_Event> events = await _eventsDuring(
        () => _rest(200).getWithParser(
          (dynamic _) =>
              throw const ApiException.forbiddenException(message: 'No access'),
        ),
      );
      expect(events, <_Event>[(AuthErrorType.forbidden, 'No access')]);
    });
  });

  group('Supabase', () {
    test('a 403 PostgrestException publishes forbidden', () async {
      final List<_Event> events = await _eventsDuring(
        () => _SupabaseSource().run(
          () async => throw const PostgrestException(
            message: 'RLS denied',
            code: '403',
          ),
        ),
      );
      expect(events, <_Event>[(AuthErrorType.forbidden, 'RLS denied')]);
    });

    test('notifyAuthErrors: false throws without publishing', () async {
      final List<_Event> events = await _eventsDuring(() async {
        await expectLater(
          _SupabaseSource().run(
            () async => throw const PostgrestException(
              message: 'RLS denied',
              code: '403',
            ),
            notifyAuthErrors: false,
          ),
          throwsA(
            const ApiException.forbiddenException(
              message: 'RLS denied',
              code: '403',
            ),
          ),
        );
      });
      expect(events, isEmpty);
    });
  });
}
