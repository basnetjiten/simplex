/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:ferry/ferry.dart';

import '../errors/api_exception.dart';
import '../logging/logger.dart';
import 'rest_api_exception_extension.dart';

extension GraphqlApiExceptionXGraphQl<TData, TVars>
    on OperationResponse<TData, TVars> {
  /// Convert GraphQl errors in OperationResponse to ApiException
  ///
  /// The backend error code is read from the first error's
  /// `extensions.response` (a NestJS-style HTTP error body), then from
  /// `extensions.code` (the Apollo convention).
  ApiException toGraphqlApiException({bool forceLogout = false}) {
    try {
      if (linkException?.originalException is DioException &&
          (linkException?.originalException as DioException).error
              is SocketException) {
        return const ApiException.network();
      }

      final Map<String, dynamic>? extensions = graphqlErrors?.first.extensions;
      final Map<String, dynamic>? graphqlResponse = extensions?['response'];
      final String? code =
          restErrorCode(graphqlResponse) ?? restErrorCode(extensions);

      if (graphqlResponse != null) {
        final String message = _extractMessage(graphqlResponse);

        final int? statusCode = graphqlResponse['statusCode'] as int?;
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

        // we are interested for first error only
        final String errorMessage = graphqlErrors!.first.message;
        return ApiException.serverException(message: errorMessage, code: code);
      } else {
        return ApiException.serverException(
          message: 'Server Error',
          code: code,
        );
      }
    } catch (_) {
      SimplexAppLogger.logDebug(
        info: linkException?.originalException.toString(),
      );

      return ApiException.serverException(message: 'Server Error');
    }
  }

  String _extractMessage(Map<String, dynamic> response) {
    final message = response['message'];

    if (message is String) return message;
    if (message is List && message.isNotEmpty) return message.first.toString();

    return graphqlErrors?.first.message ?? 'An error occurred';
  }
}
