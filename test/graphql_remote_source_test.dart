import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ferry/ferry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gql/language.dart' show parseString;
import 'package:gql_dio_link/gql_dio_link.dart';
import 'package:gql_exec/gql_exec.dart' show GraphQLError, Operation;
import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_core.dart';
import 'package:simplex_flutter/simplex_errors.dart';
import 'package:simplex_flutter/simplex_extensions.dart';

class _Operation implements Operation {
  @override
  String? get operationName => 'GetThing';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Request implements OperationRequest<String, Object?> {
  @override
  Operation get operation => _Operation();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A ferry [Client] that answers every request with [respond].
class _Client implements Client {
  _Client(this.respond);

  final Stream<OperationResponse<String, Object?>> Function() respond;

  @override
  Stream<OperationResponse<TData, TVars>> request<TData, TVars>(
    OperationRequest<TData, TVars> request, [
    Object? forward,
  ]) => respond().cast<OperationResponse<TData, TVars>>();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Source extends SimplexGraphqlRemoteSource {
  _Source(super.graphqlClient);

  Future<String> run({bool notifyAuthErrors = true}) =>
      executeGraphqlApiCall<String, Object?>(
        _Request(),
        notifyAuthErrors: notifyAuthErrors,
      );
}

OperationResponse<String, Object?> _response({
  String? data,
  List<GraphQLError>? errors,
  LinkException? linkException,
}) => OperationResponse<String, Object?>(
  operationRequest: _Request(),
  data: data,
  graphqlErrors: errors,
  linkException: linkException,
);

_Source _source(OperationResponse<String, Object?> response) => _Source(
  _Client(() => Stream<OperationResponse<String, Object?>>.value(response)),
);

GraphQLError _error(String message, [Map<String, dynamic>? extensions]) =>
    GraphQLError(message: message, extensions: extensions);

/// Answers every HTTP request with [respond], which may also throw.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}

Dio _dio(ResponseBody Function(RequestOptions options) respond) =>
    Dio()..httpClientAdapter = _Adapter(respond);

/// A server that answers with [status] and [body] as JSON.
Dio _server(int status, Object? body) => _dio(
  (_) => ResponseBody.fromString(
    body == null ? '' : jsonEncode(body),
    status,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  ),
);

/// The body of a GraphQL answer with one error.
Map<String, Object> _errorBody(
  String message,
  Map<String, Object> extensions,
) => <String, Object>{
  'errors': <Object>[
    <String, Object>{'message': message, 'extensions': extensions},
  ],
};

/// Runs a query the way an app does: through a real ferry [Client] on a [Dio].
///
/// Ferry reports an HTTP error status in another place than an error in a 200
/// answer. A response built by hand, as in [_response], doesn't show that.
class _HttpSource extends SimplexGraphqlRemoteSource {
  _HttpSource(Dio dio)
    : super(
        Client(link: DioLink('https://example.invalid/graphql', client: dio)),
      );

  final JsonOperationRequest _query = JsonOperationRequest(
    operation: Operation(document: parseString('query GetThing { thing }')),
    fetchPolicy: FetchPolicy.NoCache,
    vars: const <String, dynamic>{},
  );

  Future<Map<String, dynamic>> run({bool notifyAuthErrors = true}) =>
      executeGraphqlApiCall(_query, notifyAuthErrors: notifyAuthErrors);

  /// What an app gets for a refresh call that it sends without [run].
  Future<ApiException> refreshError() async =>
      (await graphqlClient!.request(_query).first).toGraphqlApiException(
        forceLogout: true,
      );
}

Future<List<AuthEvent>> _eventsDuring(Future<void> Function() body) async {
  final List<AuthEvent> events = <AuthEvent>[];
  final StreamSubscription<AuthEvent> sub = SimplexAuthEventBus.instance.events
      .listen(events.add);
  try {
    await body();
    await Future<void>.delayed(Duration.zero);
  } finally {
    await sub.cancel();
  }
  return events;
}

void main() {
  group('executeGraphqlApiCall', () {
    test('returns the data', () async {
      expect(await _source(_response(data: 'thing')).run(), 'thing');
    });

    test(
      'throws a serverException when there is neither data nor an error',
      () async {
        await expectLater(
          _source(_response()).run(),
          throwsA(const ApiException.serverException(message: 'Server Error')),
        );
      },
    );

    test('a 401 is thrown and published', () async {
      final _Source source = _source(
        _response(
          errors: <GraphQLError>[
            _error('Unauthorized', <String, dynamic>{
              'response': <String, dynamic>{
                'statusCode': 401,
                'message': 'Token expired',
              },
            }),
          ],
        ),
      );

      final List<AuthEvent> events = await _eventsDuring(() async {
        await expectLater(
          source.run(),
          throwsA(
            const ApiException.unAuthorizedException(message: 'Token expired'),
          ),
        );
      });
      expect(events.single.type, AuthErrorType.unAuthenticated);
    });

    test('notifyAuthErrors: false throws without publishing', () async {
      final _Source source = _source(
        _response(
          errors: <GraphQLError>[
            _error('Forbidden', <String, dynamic>{
              'response': <String, dynamic>{
                'statusCode': 403,
                'message': 'No access',
              },
            }),
          ],
        ),
      );

      final List<AuthEvent> events = await _eventsDuring(() async {
        await expectLater(
          source.run(notifyAuthErrors: false),
          throwsA(const ApiException.forbiddenException(message: 'No access')),
        );
      });
      expect(events, isEmpty);
    });

    test('a socket error in the link is a network error', () async {
      final _Source source = _source(
        _response(
          linkException: ServerException(
            originalException: DioException(
              requestOptions: RequestOptions(),
              error: const SocketException('offline'),
            ),
          ),
        ),
      );
      await expectLater(source.run(), throwsA(const ApiException.network()));
    });

    test('anything else the client throws is rethrown as is', () async {
      final _Source source = _Source(
        _Client(
          () => Stream<OperationResponse<String, Object?>>.error(
            StateError('closed'),
          ),
        ),
      );
      await expectLater(source.run(), throwsA(isA<StateError>()));
    });
  });

  group('over a real client', () {
    const Map<String, Object> httpError = <String, Object>{
      'statusCode': 401,
      'message': 'Token expired',
    };
    const ApiException tokenExpired = ApiException.unAuthorizedException(
      message: 'Token expired',
      code: 'UNAUTHENTICATED',
    );

    test('returns the data', () async {
      final Dio dio = _server(200, <String, Object>{
        'data': <String, Object>{'thing': 'a'},
      });
      expect(await _HttpSource(dio).run(), containsPair('thing', 'a'));
    });

    // Every way a server or an interceptor can say that the session is lost.
    final Map<String, (Dio, ApiException, AuthErrorType)> lostSessions =
        <String, (Dio, ApiException, AuthErrorType)>{
          '401 in extensions.response': (
            _server(
              200,
              _errorBody('Unauthorized', <String, Object>{
                'code': 'UNAUTHENTICATED',
                'response': httpError,
              }),
            ),
            tokenExpired,
            AuthErrorType.unAuthenticated,
          ),
          '401 in extensions.originalError': (
            _server(
              200,
              _errorBody('Unauthorized', <String, Object>{
                'code': 'UNAUTHENTICATED',
                'originalError': httpError,
              }),
            ),
            tokenExpired,
            AuthErrorType.unAuthenticated,
          ),
          'code UNAUTHENTICATED': (
            _server(
              200,
              _errorBody('Token expired', <String, Object>{
                'code': 'UNAUTHENTICATED',
              }),
            ),
            tokenExpired,
            AuthErrorType.unAuthenticated,
          ),
          'code FORBIDDEN': (
            _server(
              200,
              _errorBody('Not yours', <String, Object>{'code': 'FORBIDDEN'}),
            ),
            const ApiException.forbiddenException(
              message: 'Not yours',
              code: 'FORBIDDEN',
            ),
            AuthErrorType.forbidden,
          ),
          'HTTP 401 with a GraphQL error': (
            _server(
              401,
              _errorBody('Token expired', <String, Object>{
                'code': 'UNAUTHENTICATED',
              }),
            ),
            tokenExpired,
            AuthErrorType.unAuthenticated,
          ),
          'HTTP 401 with a GraphQL error that has its own code': (
            _server(
              401,
              _errorBody('Token expired', <String, Object>{'code': 'JWT_OLD'}),
            ),
            const ApiException.unAuthorizedException(
              message: 'Token expired',
              code: 'JWT_OLD',
            ),
            AuthErrorType.unAuthenticated,
          ),
          'HTTP 401 with a JSON body': (
            _server(401, httpError),
            const ApiException.unAuthorizedException(message: 'Token expired'),
            AuthErrorType.unAuthenticated,
          ),
          'HTTP 401 without a body': (
            _server(401, null),
            const ApiException.unAuthorizedException(),
            AuthErrorType.unAuthenticated,
          ),
          'HTTP 401 that validateStatus lets through': (
            _server(401, httpError)..options.validateStatus = (_) => true,
            const ApiException.unAuthorizedException(message: 'Token expired'),
            AuthErrorType.unAuthenticated,
          ),
          'HTTP 403 with a JSON body': (
            _server(403, <String, Object>{
              'message': 'Blocked',
              'code': 'ACCOUNT_LOCKED',
            }),
            const ApiException.forbiddenException(
              message: 'Blocked',
              code: 'ACCOUNT_LOCKED',
            ),
            AuthErrorType.forbidden,
          ),
          'an interceptor that rejects with an ApiException': (
            _server(200, null)
              ..interceptors.add(
                InterceptorsWrapper(
                  onRequest: (RequestOptions options, handler) =>
                      handler.reject(
                        DioException(
                          requestOptions: options,
                          error: const ApiException.sessionExpiredException(
                            message: 'Refresh failed',
                          ),
                        ),
                      ),
                ),
              ),
            const ApiException.sessionExpiredException(
              message: 'Refresh failed',
            ),
            AuthErrorType.sessionExpired,
          ),
        };

    lostSessions.forEach((
      String name,
      (Dio, ApiException, AuthErrorType) lostSession,
    ) {
      final (Dio dio, ApiException exception, AuthErrorType type) = lostSession;

      test('$name is thrown and published', () async {
        final List<AuthEvent> events = await _eventsDuring(
          () => expectLater(_HttpSource(dio).run(), throwsA(exception)),
        );
        expect(events.single.type, type);
        expect(events.single.code, exception.code);
      });
    });

    test('notifyAuthErrors: false keeps an HTTP 401 to the caller', () async {
      final List<AuthEvent> events = await _eventsDuring(
        () => expectLater(
          _HttpSource(_server(401, httpError)).run(notifyAuthErrors: false),
          throwsA(
            const ApiException.unAuthorizedException(message: 'Token expired'),
          ),
        ),
      );
      expect(events, isEmpty);
    });

    // Errors that say nothing about the session.
    final Map<String, (Dio, ApiException)> otherErrors =
        <String, (Dio, ApiException)>{
          'an HTTP error keeps the message and the code of the server': (
            _server(503, <String, Object>{
              'message': 'Down for maintenance',
              'code': 'MAINTENANCE',
            }),
            const ApiException.serverException(
              message: 'Down for maintenance',
              code: 'MAINTENANCE',
            ),
          ),
          'an HTTP error with a GraphQL error keeps the code': (
            _server(
              400,
              _errorBody('Cannot query field "thing"', <String, Object>{
                'code': 'GRAPHQL_VALIDATION_FAILED',
              }),
            ),
            const ApiException.serverException(
              message: 'Server Error',
              code: 'GRAPHQL_VALIDATION_FAILED',
            ),
          ),
          'a timeout is a timeout': (
            _dio(
              (RequestOptions options) => throw DioException.receiveTimeout(
                timeout: Duration.zero,
                requestOptions: options,
              ),
            ),
            const ApiException.timeOut(message: 'Time out Error'),
          ),
          'no connection is a network error': (
            _dio(
              (RequestOptions options) => throw DioException.connectionError(
                requestOptions: options,
                reason: 'offline',
              ),
            ),
            const ApiException.network(),
          ),
        };

    otherErrors.forEach((String name, (Dio, ApiException) error) {
      final (Dio dio, ApiException exception) = error;

      test('$name, and is not published', () async {
        final List<AuthEvent> events = await _eventsDuring(
          () => expectLater(_HttpSource(dio).run(), throwsA(exception)),
        );
        expect(events, isEmpty);
      });
    });

    test('forceLogout ends the session when the refresh is refused', () async {
      const ApiException sessionExpired = ApiException.sessionExpiredException(
        message: 'Token expired',
      );
      expect(
        await _HttpSource(_server(401, httpError)).refreshError(),
        sessionExpired,
      );
      expect(
        await _HttpSource(
          _server(
            200,
            _errorBody('Bad Request', <String, Object>{
              'originalError': <String, Object>{
                'statusCode': 400,
                'message': 'Token expired',
              },
            }),
          ),
        ).refreshError(),
        sessionExpired,
      );
    });

    test('forceLogout keeps the session when the server is down', () async {
      expect(
        await _HttpSource(_server(503, <String, Object>{'message': 'Down'}))
            .refreshError(),
        const ApiException.serverException(message: 'Down'),
      );
    });
  });

  group('toGraphqlApiException', () {
    test('forceLogout turns an HTTP error into sessionExpired', () {
      final ApiException e = _response(
        errors: <GraphQLError>[
          _error('x', <String, dynamic>{
            'response': <String, dynamic>{'statusCode': 401, 'message': 'Gone'},
          }),
        ],
      ).toGraphqlApiException(forceLogout: true);
      expect(e, const ApiException.sessionExpiredException(message: 'Gone'));
    });

    test('uses the first message of a list, or the GraphQL message', () {
      ApiException forbidden(Object? message) => _response(
        errors: <GraphQLError>[
          _error('GraphQL message', <String, dynamic>{
            'response': <String, dynamic>{
              'statusCode': 403,
              'message': message,
            },
          }),
        ],
      ).toGraphqlApiException();

      expect(
        forbidden(<String>['first', 'second']),
        const ApiException.forbiddenException(message: 'first'),
      );
      expect(
        forbidden(null),
        const ApiException.forbiddenException(message: 'GraphQL message'),
      );
      expect(
        forbidden(<String>[]),
        const ApiException.forbiddenException(message: 'GraphQL message'),
      );
    });

    test('a 401 without any message gets the generic one', () {
      final ApiException e = _response(
        errors: <GraphQLError>[
          _error('', <String, dynamic>{'code': 'UNAUTHENTICATED'}),
        ],
      ).toGraphqlApiException();
      expect(
        e,
        const ApiException.unAuthorizedException(
          message: 'An error occurred',
          code: 'UNAUTHENTICATED',
        ),
      );
    });

    test('reads the code when the HTTP error has no status', () {
      // NestJS sends the string of `HttpException('Not yours', 403)` as is.
      for (final Object? httpError in <Object?>[
        'Not yours',
        <String, dynamic>{'message': 'Not yours'},
        <String, dynamic>{'statusCode': '403', 'message': 'Not yours'},
      ]) {
        final ApiException e = _response(
          errors: <GraphQLError>[
            _error('Not yours', <String, dynamic>{
              'code': 'FORBIDDEN',
              'originalError': httpError,
            }),
          ],
        ).toGraphqlApiException();
        expect(
          e,
          const ApiException.forbiddenException(
            message: 'Not yours',
            code: 'FORBIDDEN',
          ),
        );
      }
    });

    test('another status keeps the GraphQL message', () {
      final ApiException e = _response(
        errors: <GraphQLError>[
          _error('Out of stock', <String, dynamic>{
            'response': <String, dynamic>{
              'statusCode': 409,
              'message': 'Conflict',
            },
          }),
        ],
      ).toGraphqlApiException();
      expect(e, const ApiException.serverException(message: 'Out of stock'));
    });

    test(
      'without an HTTP response it is a generic server error with the code',
      () {
        final ApiException e = _response(
          errors: <GraphQLError>[
            _error('Nope', <String, dynamic>{'code': 'NOT_FOUND'}),
          ],
        ).toGraphqlApiException();
        expect(
          e,
          const ApiException.serverException(
            message: 'Server Error',
            code: 'NOT_FOUND',
          ),
        );
      },
    );

    test('an unreadable error is a generic server error', () {
      final ApiException e = _response(
        errors: <GraphQLError>[],
        linkException: const ServerException(statusCode: 500),
      ).toGraphqlApiException();
      expect(e, const ApiException.serverException(message: 'Server Error'));
    });
  });
}
