import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ferry/ferry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gql_exec/gql_exec.dart' show GraphQLError;
import 'package:simplex/simplex_base.dart';
import 'package:simplex/simplex_core.dart';
import 'package:simplex/simplex_errors.dart';
import 'package:simplex/simplex_extensions.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, FunctionException, PostgrestException, StorageException;

/// Answers every request with a fixed status and JSON body.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.status, this.body);

  final int status;
  final Object body;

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

  Future<void> get() => executeRestApiCall(
    request: (Dio dio) => dio.get<dynamic>('/x'),
    onResponse: (dynamic _) {},
  );
}

Future<ApiException> _restError(int status, Object body) async {
  final _RestSource source = _RestSource(
    Dio(BaseOptions(baseUrl: 'https://example.invalid'))
      ..httpClientAdapter = _StubAdapter(status, body),
  );
  try {
    await source.get();
  } on ApiException catch (e) {
    return e;
  }
  fail('expected an ApiException');
}

class _Repo extends SimplexBaseRepository {
  Future<Either<AppError, String>> run(Future<String> call) =>
      processApiCall(call: call, onSuccess: (String s) => s);
}

class _Cubit extends SimplexCubit<String> {
  _Cubit() : super('idle');

  Future<void> load(
    Future<Either<AppError, String>> call, {
    bool withOnError = true,
  }) => handleAPICall<String>(
    call: call,
    onSuccess: (String data) => 'ok:$data',
    onFailure: (String message) => 'failure:$message',
    onError: withOnError ? (AppError error) => 'error:${error.code}' : null,
  );
}

/// A request is never read while mapping errors, so a stub is enough.
class _FakeRequest implements OperationRequest<Object?, Object?> {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ApiException _graphqlError(Map<String, dynamic> extensions) =>
    OperationResponse<Object?, Object?>(
      operationRequest: _FakeRequest(),
      graphqlErrors: <GraphQLError>[
        GraphQLError(message: 'GraphQL failed', extensions: extensions),
      ],
    ).toGraphqlApiException();

void main() {
  group('restErrorCode', () {
    test('reads code, error.code, errorCode and error_code', () {
      expect(restErrorCode(<String, Object>{'code': 'A'}), 'A');
      expect(
        restErrorCode(<String, Object>{
          'error': <String, String>{'code': 'B'},
        }),
        'B',
      );
      expect(restErrorCode(<String, Object>{'errorCode': 'C'}), 'C');
      expect(restErrorCode(<String, Object>{'error_code': 'D'}), 'D');
    });

    test('a top-level code wins over a nested one', () {
      expect(
        restErrorCode(<String, Object>{
          'code': 'TOP',
          'error': <String, String>{'code': 'NESTED'},
        }),
        'TOP',
      );
    });

    test('a numeric code becomes a string', () {
      expect(restErrorCode(<String, Object>{'code': 1001}), '1001');
    });

    test(
      'no code, an empty code or a body that is not a JSON object gives null',
      () {
        expect(
          restErrorCode(<String, Object>{
            'message': 'x',
            'error': 'Bad Request',
          }),
          isNull,
        );
        expect(restErrorCode(<String, Object>{'code': ''}), isNull);
        expect(restErrorCode('<html>Bad Gateway</html>'), isNull);
        expect(restErrorCode(null), isNull);
      },
    );
  });

  group('REST', () {
    test('an envelope error keeps its code and message', () async {
      final ApiException e = await _restError(422, <String, Object?>{
        'success': false,
        'data': null,
        'error': <String, String>{
          'code': 'OUT_OF_STOCK',
          'message': 'Item is out of stock',
        },
      });
      expect(
        e,
        const ApiException.serverException(
          message: 'Item is out of stock',
          code: 'OUT_OF_STOCK',
        ),
      );
      expect(e.code, 'OUT_OF_STOCK');
    });

    test('an error without a code has a null code', () async {
      final ApiException e = await _restError(400, <String, String>{
        'message': 'Bad input',
      });
      expect(e, const ApiException.serverException(message: 'Bad input'));
      expect(e.code, isNull);
    });

    test('a 403 keeps its code, and the auth event carries it', () async {
      final List<AuthEvent> events = <AuthEvent>[];
      final StreamSubscription<AuthEvent> sub = SimplexAuthEventBus
          .instance
          .events
          .listen(events.add);
      final ApiException e = await _restError(403, <String, Object>{
        'error': <String, String>{
          'code': 'EMAIL_NOT_VERIFIED',
          'message': 'Verify your email first',
        },
      });
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(
        e,
        const ApiException.forbiddenException(
          message: 'Verify your email first',
          code: 'EMAIL_NOT_VERIFIED',
        ),
      );
      expect(events.single.type, AuthErrorType.forbidden);
      expect(events.single.code, 'EMAIL_NOT_VERIFIED');
    });

    test('a 401 keeps its code', () async {
      final ApiException e = await _restError(401, <String, Object>{
        'error': <String, String>{
          'code': 'AUTH_INVALID_CREDENTIALS',
          'message': 'Wrong password',
        },
      });
      expect(
        e,
        const ApiException.unAuthorizedException(
          message: 'Wrong password',
          code: 'AUTH_INVALID_CREDENTIALS',
        ),
      );
    });
  });

  group('GraphQL', () {
    test('reads the code from extensions.response', () {
      final ApiException e = _graphqlError(<String, dynamic>{
        'response': <String, dynamic>{
          'statusCode': 409,
          'message': 'Already exists',
          'code': 'ALREADY_EXISTS',
        },
      });
      expect(
        e,
        const ApiException.serverException(
          message: 'GraphQL failed',
          code: 'ALREADY_EXISTS',
        ),
      );
    });

    test('reads the Apollo-style extensions.code', () {
      final ApiException e = _graphqlError(<String, dynamic>{
        'code': 'BAD_USER_INPUT',
      });
      expect(e.code, 'BAD_USER_INPUT');
    });

    test('a 403 response keeps its code', () {
      final ApiException e = _graphqlError(<String, dynamic>{
        'response': <String, dynamic>{
          'statusCode': 403,
          'message': 'Not allowed',
          'code': 'FORBIDDEN',
        },
      });
      expect(
        e,
        const ApiException.forbiddenException(
          message: 'Not allowed',
          code: 'FORBIDDEN',
        ),
      );
    });
  });

  group('Supabase', () {
    test('an Edge Function error body keeps its code and message', () {
      const FunctionException error = FunctionException(
        status: 409,
        details: <String, Object>{
          'success': false,
          'error': <String, String>{
            'code': 'ALREADY_EXISTS',
            'message': 'Already exists',
          },
        },
      );
      expect(
        error.toSupabaseApiException(),
        const ApiException.serverException(
          message: 'Already exists',
          code: 'ALREADY_EXISTS',
        ),
      );
    });

    test('an Edge Function 403 is forbidden with its code', () {
      const FunctionException error = FunctionException(
        status: 403,
        details: <String, Object>{
          'error': <String, String>{
            'code': 'ACCOUNT_LOCKED',
            'message': 'Account locked',
          },
        },
      );
      expect(
        error.toSupabaseApiException(),
        const ApiException.forbiddenException(
          message: 'Account locked',
          code: 'ACCOUNT_LOCKED',
        ),
      );
    });

    test(
      'an Edge Function error without a JSON body falls back to the reason phrase',
      () {
        const FunctionException error = FunctionException(
          status: 502,
          details: '<html></html>',
          reasonPhrase: 'Bad Gateway',
        );
        expect(
          error.toSupabaseApiException(),
          const ApiException.serverException(message: 'Bad Gateway'),
        );
      },
    );

    test('Postgrest, Auth and Storage errors keep their codes', () {
      expect(
        const PostgrestException(
          message: 'duplicate key',
          code: '23505',
        ).toSupabaseApiException().code,
        '23505',
      );
      expect(
        const AuthException(
          'Invalid login credentials',
          statusCode: '400',
          code: 'invalid_credentials',
        ).toSupabaseApiException().code,
        'invalid_credentials',
      );
      expect(
        StorageException(
          'Object not found',
          error: 'not_found',
          statusCode: '404',
        ).toSupabaseApiException().code,
        'not_found',
      );
    });
  });

  group('processApiCall', () {
    final _Repo repo = _Repo();

    Future<AppError> errorOf(ApiException e) async =>
        (await repo.run(Future<String>.error(e))).getLeft().toNullable()!;

    test('serverException keeps message and code', () async {
      final AppError error = await errorOf(
        const ApiException.serverException(
          message: 'Item is out of stock',
          code: 'OUT_OF_STOCK',
        ),
      );
      expect(
        error,
        const AppError.serverError(
          message: 'Item is out of stock',
          code: 'OUT_OF_STOCK',
        ),
      );
      expect(error.code, 'OUT_OF_STOCK');
    });

    test('401 is unAuthenticated with its message and code', () async {
      expect(
        await errorOf(
          const ApiException.unAuthorizedException(
            message: 'Wrong password',
            code: 'AUTH_INVALID_CREDENTIALS',
          ),
        ),
        const AppError.unAuthenticated(
          message: 'Wrong password',
          code: 'AUTH_INVALID_CREDENTIALS',
        ),
      );
    });

    test('403 is unAuthorized with its message and code', () async {
      expect(
        await errorOf(
          const ApiException.forbiddenException(
            message: 'Verify your email first',
            code: 'EMAIL_NOT_VERIFIED',
          ),
        ),
        const AppError.unAuthorized(
          message: 'Verify your email first',
          code: 'EMAIL_NOT_VERIFIED',
        ),
      );
    });

    test('an expired session is unAuthenticated', () async {
      expect(
        await errorOf(
          const ApiException.sessionExpiredException(
            message: 'Session expired',
          ),
        ),
        const AppError.unAuthenticated(message: 'Session expired'),
      );
    });

    test('errors that never reached the server have no code', () async {
      expect((await errorOf(const ApiException.network())).code, isNull);
    });
  });

  group('handleAPICall', () {
    Future<List<String>> statesOf(
      Future<void> Function(_Cubit cubit) body,
    ) async {
      final _Cubit cubit = _Cubit();
      final List<String> states = <String>[];
      final StreamSubscription<String> sub = cubit.stream.listen(states.add);
      await body(cubit);
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      await cubit.close();
      return states;
    }

    test(
      'onError gets the AppError, so the state can depend on the code',
      () async {
        final List<String> states = await statesOf(
          (_Cubit c) => c.load(
            Future<Either<AppError, String>>.value(
              left(
                const AppError.serverError(
                  message: 'x',
                  code: 'EMAIL_NOT_VERIFIED',
                ),
              ),
            ),
          ),
        );
        expect(states, <String>['error:EMAIL_NOT_VERIFIED']);
      },
    );

    test('onError also gets unexpected throws, as a serverError', () async {
      final List<String> states = await statesOf(
        (_Cubit c) =>
            c.load(Future<Either<AppError, String>>.error(StateError('bug'))),
      );
      expect(states, <String>['error:null']);
    });

    test(
      'without onError, onFailure gets the server message of a 401/403',
      () async {
        final List<String> states = await statesOf(
          (_Cubit c) => c.load(
            Future<Either<AppError, String>>.value(
              left(
                const AppError.unAuthorized(message: 'Verify your email first'),
              ),
            ),
            withOnError: false,
          ),
        );
        expect(states, <String>['failure:Verify your email first']);
      },
    );

    test(
      'without a message, onFailure falls back to the generic text',
      () async {
        final List<String> states = await statesOf(
          (_Cubit c) => c.load(
            Future<Either<AppError, String>>.value(
              left(const AppError.unAuthenticated()),
            ),
            withOnError: false,
          ),
        );
        expect(states, <String>['failure:Unauthenticated access.']);
      },
    );
  });
}
