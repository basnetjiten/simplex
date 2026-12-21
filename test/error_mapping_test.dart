import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_errors.dart';
import 'package:simplex_flutter/simplex_extensions.dart';

class _Repo extends SimplexBaseRepository {
  Future<Either<AppError, String>> run(ApiException error) =>
      processApiCall<String, String>(
        call: Future<String>.error(error),
        onSuccess: (String data) => data,
      );
}

DioException _dio(
  DioExceptionType type, {
  String? message,
  int? status,
  Object? body,
}) => DioException(
  requestOptions: RequestOptions(),
  type: type,
  message: message,
  response: status == null
      ? null
      : Response<Object?>(
          requestOptions: RequestOptions(),
          statusCode: status,
          data: body,
        ),
);

void main() {
  group('toRestApiException', () {
    test('timeouts', () {
      for (final DioExceptionType type in <DioExceptionType>[
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(
          _dio(type).toRestApiException(),
          const ApiException.timeOut(message: 'Time out Error'),
          reason: '$type',
        );
      }
    });

    test('connection, certificate, cancel and unknown errors', () {
      expect(
        _dio(DioExceptionType.connectionError).toRestApiException(),
        const ApiException.network(),
      );
      expect(
        _dio(DioExceptionType.badCertificate).toRestApiException(),
        const ApiException.serverException(message: 'Bad Certificate'),
      );
      expect(
        _dio(DioExceptionType.cancel).toRestApiException(),
        const ApiException.serverException(message: 'Request Cancelled'),
      );
      expect(
        _dio(DioExceptionType.unknown).toRestApiException(),
        const ApiException.serverException(message: 'Unknown Error'),
      );
      expect(
        _dio(
          DioExceptionType.unknown,
          message: 'Handshake failed',
        ).toRestApiException(),
        const ApiException.serverException(message: 'Handshake failed'),
      );
    });

    test('forceLogout turns a bad response into sessionExpired', () {
      expect(
        _dio(
          DioExceptionType.badResponse,
          status: 401,
          body: <String, String>{'message': 'Gone'},
        ).toRestApiException(forceLogout: true),
        const ApiException.sessionExpiredException(message: 'Gone'),
      );
    });
  });

  group('code', () {
    test('ApiException.code for every case', () {
      expect(
        const ApiException.serverException(message: 'm', code: 'A').code,
        'A',
      );
      expect(const ApiException.unAuthorizedException(code: 'B').code, 'B');
      expect(const ApiException.forbiddenException(code: 'C').code, 'C');
      expect(const ApiException.network().code, isNull);
      expect(const ApiException.sessionExpiredException().code, isNull);
      expect(const ApiException.timeOut(message: 'm').code, isNull);
    });

    test('AppError.code for every case', () {
      expect(const AppError.serverError(message: 'm', code: 'A').code, 'A');
      expect(const AppError.unAuthorized(code: 'B').code, 'B');
      expect(const AppError.unAuthenticated(code: 'C').code, 'C');
      expect(const AppError.noInternet().code, isNull);
      expect(const AppError.validationError(message: 'm').code, isNull);
      expect(const AppError.timeOut(message: 'm').code, isNull);
      expect(const AppError.unSupportedPlatform(message: 'm').code, isNull);
    });
  });

  test('processApiCall maps every ApiException', () async {
    final _Repo repo = _Repo();
    Future<AppError> errorOf(ApiException e) async =>
        (await repo.run(e)).getLeft().toNullable()!;

    expect(
      await errorOf(const ApiException.network()),
      const AppError.noInternet(),
    );
    expect(
      await errorOf(const ApiException.timeOut(message: 'Slow')),
      const AppError.timeOut(message: 'Slow'),
    );
    expect(
      await errorOf(const ApiException.sessionExpiredException(message: 'Bye')),
      const AppError.unAuthenticated(message: 'Bye'),
    );
    expect(
      await errorOf(
        const ApiException.unAuthorizedException(message: 'Out', code: 'X'),
      ),
      const AppError.unAuthenticated(message: 'Out', code: 'X'),
    );
    expect(
      await errorOf(
        const ApiException.forbiddenException(message: 'No', code: 'Y'),
      ),
      const AppError.unAuthorized(message: 'No', code: 'Y'),
    );
  });
}
