/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'package:dio/dio.dart';
import '../errors/api_exception.dart';

extension RestApiExceptionDioX on DioException {
  /// Converts a [DioException] to an [ApiException].
  ///
  /// The message is read with [restErrorMessage], so common error shapes work
  /// and a non-JSON error body (for example an HTML page from a proxy) can
  /// never throw here.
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
        return ApiException.timeOut(message: 'Time out Error');

      case DioExceptionType.connectionError:
        return const ApiException.network();

      case DioExceptionType.badResponse:
        final int? statusCode = response?.statusCode;
        final String? message = restErrorMessage(response?.data);

        if (forceLogout) {
          return ApiException.sessionExpiredException(message: message);
        } else if (statusCode == 401) {
          return ApiException.unAuthorizedException(message: message);
        } else if (statusCode == 403) {
          return ApiException.forbiddenException(message: message);
        }

        return ApiException.serverException(
          message: message ?? 'Server Exception',
        );
      case DioExceptionType.badCertificate:
        return ApiException.serverException(
          message: message ?? 'Bad Certificate',
        );
      case DioExceptionType.cancel:
        return ApiException.serverException(
          message: message ?? 'Request Cancelled',
        );
      case DioExceptionType.unknown:
        return ApiException.serverException(
          message: message ?? 'Unknown Error',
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

String? _asMessage(Object? value) {
  if (value is String && value.trim().isNotEmpty) {
    return value;
  }
  if (value is List && value.isNotEmpty) {
    return _asMessage(value.first);
  }
  return null;
}
