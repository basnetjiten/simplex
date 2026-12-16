import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:simplex/simplex_base.dart';
import 'package:simplex/simplex_errors.dart';

/// Answers every request with a fixed status and body, or throws [error].
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter({
    this.status = 200,
    this.body = '',
    this.contentType = Headers.jsonContentType,
    this.error,
  });

  final int status;
  final String body;
  final String contentType;
  final DioException Function(RequestOptions options)? error;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (error != null) {
      throw error!(options);
    }
    return ResponseBody.fromString(
      body,
      status,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Source extends SimplexRestRemoteSource {
  _Source(super.dioClient);

  Future<String> getName() => executeRestApiCall(
    request: (Dio dio) => dio.get<dynamic>('/x'),
    onResponse: (dynamic data) =>
        (data as Map<String, dynamic>)['name'] as String,
  );

  Future<void> deleteIt() => executeRestApiCall(
    request: (Dio dio) => dio.delete<dynamic>('/x'),
    onResponse: (dynamic _) {},
  );

  Future<String> failingRequest() => executeRestApiCall(
    request: (Dio dio) => throw StateError('bad request builder'),
    onResponse: (dynamic data) => '',
  );
}

_Source _source(_StubAdapter adapter, {BaseOptions? options}) => _Source(
  Dio(options ?? BaseOptions(baseUrl: 'https://example.invalid'))
    ..httpClientAdapter = adapter,
);

String _json(Object value) => jsonEncode(value);

Matcher _server(String message) =>
    throwsA(ApiException.serverException(message: message));

void main() {
  group('success status', () {
    test('200 returns the parsed value', () async {
      expect(
        await _source(
          _StubAdapter(body: _json(<String, String>{'name': 'a'})),
        ).getName(),
        'a',
      );
    });

    test('201 Created is a success', () async {
      expect(
        await _source(
          _StubAdapter(status: 201, body: _json(<String, String>{'name': 'b'})),
        ).getName(),
        'b',
      );
    });

    test('204 No Content completes for a void call', () async {
      await expectLater(
        _source(_StubAdapter(status: 204)).deleteIt(),
        completes,
      );
    });
  });

  group('error message extraction', () {
    test('capital-M Message wins (backward compatible)', () async {
      final _StubAdapter adapter = _StubAdapter(
        status: 400,
        body: _json(<String, String>{'Message': 'Upper', 'message': 'lower'}),
      );
      await expectLater(_source(adapter).getName(), _server('Upper'));
    });

    test('lowercase message is read', () async {
      await expectLater(
        _source(
          _StubAdapter(
            status: 400,
            body: _json(<String, String>{'message': 'Amount too low'}),
          ),
        ).getName(),
        _server('Amount too low'),
      );
    });

    test('NestJS validation array: first message', () async {
      final String body = _json(<String, Object>{
        'statusCode': 400,
        'message': <String>['amount must be positive', 'currency is required'],
        'error': 'Bad Request',
      });
      await expectLater(
        _source(_StubAdapter(status: 400, body: body)).getName(),
        _server('amount must be positive'),
      );
    });

    test('nested error object', () async {
      final String body = _json(<String, Object>{
        'error': <String, String>{
          'code': 'ALREADY_EXISTS',
          'message': 'Already exists',
        },
      });
      await expectLater(
        _source(_StubAdapter(status: 409, body: body)).getName(),
        throwsA(
          const ApiException.serverException(
            message: 'Already exists',
            code: 'ALREADY_EXISTS',
          ),
        ),
      );
    });

    test('RFC 7807 problem details', () async {
      final String body = _json(<String, String>{
        'title': 'Invalid request',
        'detail': 'Amount too low',
      });
      await expectLater(
        _source(_StubAdapter(status: 422, body: body)).getName(),
        _server('Amount too low'),
      );
    });

    test(
      'an HTML error page becomes an ApiException, not a TypeError',
      () async {
        final _StubAdapter adapter = _StubAdapter(
          status: 502,
          body: '<html>Bad Gateway</html>',
          contentType: 'text/html',
        );
        await expectLater(
          _source(adapter).getName(),
          _server('Server Exception'),
        );
      },
    );

    test(
      'a non-2xx accepted by a custom validateStatus keeps its message',
      () async {
        final _StubAdapter adapter = _StubAdapter(
          status: 500,
          body: _json(<String, String>{'message': 'Service offline'}),
        );
        final BaseOptions options = BaseOptions(
          baseUrl: 'https://example.invalid',
          validateStatus: (int? _) => true,
        );
        await expectLater(
          _source(adapter, options: options).getName(),
          _server('Service offline'),
        );
      },
    );
  });

  group('error types', () {
    test('401 maps to unAuthorizedException with the server message', () async {
      await expectLater(
        _source(
          _StubAdapter(
            status: 401,
            body: _json(<String, String>{'message': 'Token expired'}),
          ),
        ).getName(),
        throwsA(
          const ApiException.unAuthorizedException(message: 'Token expired'),
        ),
      );
    });

    test(
      'a connection error maps to network (no internet), not timeout',
      () async {
        final _StubAdapter adapter = _StubAdapter(
          error: (RequestOptions o) => DioException.connectionError(
            requestOptions: o,
            reason: 'Failed host lookup',
            error: const SocketException('Failed host lookup'),
          ),
        );
        await expectLater(
          _source(adapter).getName(),
          throwsA(const ApiException.network()),
        );
      },
    );

    test('a cancelled request is not reported as a bad certificate', () async {
      final _StubAdapter adapter = _StubAdapter(
        error: (RequestOptions o) =>
            DioException.requestCancelled(requestOptions: o, reason: null),
      );
      await expectLater(
        _source(adapter).getName(),
        throwsA(
          predicate(
            (Object e) =>
                e is ApiException && !e.toString().contains('Bad Certificate'),
          ),
        ),
      );
    });

    test(
      'a throw inside onResponse becomes a generic serverException',
      () async {
        await expectLater(
          _source(
            _StubAdapter(body: _json(<String, int>{'name': 1})),
          ).getName(),
          _server('UnExpected Error Occurred!'),
        );
      },
    );

    test(
      'a throw while building the request becomes a generic serverException',
      () async {
        await expectLater(
          _source(_StubAdapter()).failingRequest(),
          _server('UnExpected Error Occurred!'),
        );
      },
    );
  });
}
