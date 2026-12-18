/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'package:dio/dio.dart';

import '../errors/api_exception.dart';
import '../localization/simplex_messages.dart';

extension RestApiExceptionDioX on DioException {
  /// Converts a [DioException] to an [ApiException].
  ///
  /// The message is read with [restErrorMessage] and the backend error code
  /// with [restErrorCode], so common error shapes work and a non-JSON error
  /// body (for example an HTML page from a proxy) can never throw here.
  ///
  /// When a Dio interceptor rejected the request with an [ApiException] as
  /// [error] (for example `ApiException.sessionExpiredException` after a failed
  /// token refresh), that exception is returned unchanged.
  ApiException toRestApiException({bool forceLogout = false}) {
    final Object? cause = error;
    if (cause is ApiException) {
      return cause;
    }
    switch (type) {
      case DioExceptionType.sendTimeout:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiException.timeOut(
          message: SimplexMessages.resolve(SimplexMessageKey.timeoutError),
        );

      case DioExceptionType.connectionError:
        return const ApiException.network();

      case DioExceptionType.badResponse:
        final int? statusCode = response?.statusCode;
        final String? message = restErrorMessage(response?.data);
        final String? code = restErrorCode(response?.data);

        if (forceLogout) {
          return ApiException.sessionExpiredException(message: message);
        } else if (statusCode == 401) {
          return ApiException.unAuthorizedException(
            message: message,
            code: code,
          );
        } else if (statusCode == 403) {
          return ApiException.forbiddenException(message: message, code: code);
        }

        return ApiException.serverException(
          message: SimplexMessages.resolveOrDefault(
            message,
            SimplexMessageKey.serverException,
          ),
          code: code,
        );
      case DioExceptionType.badCertificate:
        return ApiException.serverException(
          message: SimplexMessages.resolveOrDefault(
            message,
            SimplexMessageKey.badCertificate,
          ),
        );
      case DioExceptionType.cancel:
        return ApiException.serverException(
          message: SimplexMessages.resolveOrDefault(
            message,
            SimplexMessageKey.requestCancelled,
          ),
        );
      case DioExceptionType.unknown:
        return ApiException.serverException(
          message: SimplexMessages.resolveOrDefault(
            message,
            SimplexMessageKey.unknownError,
          ),
        );
    }
  }
}

/// Reads a human-readable message from a REST error body.
///
/// Checked in order:
/// 1. `{"Message": "..."}` (the Simplex convention, so existing adapters keep working)
/// 2. `{"message": "..."}`, or a list such as NestJS validation errors
///    `{"message": ["amount must be positive"]}` (the first entry is used)
/// 3. `{"error": {"message": "..."}}`
/// 4. RFC 7807 problem details: `detail`, then `title`
///
/// Returns `null` when the body isn't a JSON object or has no usable message.
String? restErrorMessage(Object? body) {
  if (body is! Map) {
    return null;
  }
  final Object? nested = body['error'];
  final List<Object?> candidates = <Object?>[
    body['Message'],
    body['message'],
    if (nested is Map) nested['message'],
    body['detail'],
    body['title'],
  ];
  for (final Object? candidate in candidates) {
    final String? message = _asMessage(candidate);
    if (message != null) {
      return message;
    }
  }
  return null;
}

/// Reads the backend's machine-readable error code from a REST error body.
///
/// Checked in order:
/// 1. `{"code": "OUT_OF_STOCK"}`
/// 2. `{"error": {"code": "OUT_OF_STOCK"}}` (envelope style)
/// 3. `{"errorCode": "..."}` or `{"error_code": "..."}`
///
/// A numeric code is returned as a string. Returns `null` when the body isn't
/// a JSON object or has no code.
String? restErrorCode(Object? body) {
  if (body is! Map) {
    return null;
  }
  final Object? nested = body['error'];
  final List<Object?> candidates = <Object?>[
    body['code'],
    if (nested is Map) nested['code'],
    body['errorCode'],
    body['error_code'],
  ];
  for (final Object? candidate in candidates) {
    final String? code = _asCode(candidate);
    if (code != null) {
      return code;
    }
  }
  return null;
}

String? _asCode(Object? value) {
  if (value is String && value.trim().isNotEmpty) {
    return value;
  }
  if (value is num) {
    return value.toString();
  }
  return null;
}

String? _asMessage(Object? value) {
  if (value is String && value.trim().isNotEmpty) {
    return value;
  }
  if (value is List && value.isNotEmpty) {
    return _asMessage(value.first);
  }
  return null;
}
