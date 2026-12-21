import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:ferry/ferry.dart';
import 'package:flutter_test/flutter_test.dart';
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
