/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:ferry/ferry.dart';

import '../errors/api_exception.dart';
import '../localization/simplex_messages.dart';
import 'rest_api_exception_extension.dart';

extension GraphqlApiExceptionXGraphQl<TData, TVars>
    on OperationResponse<TData, TVars> {
  /// Converts the error in this response to an [ApiException].
  ///
  /// Only the first GraphQL error counts, whether it came in a 200 answer or
  /// with an HTTP error status. A 401 or 403 is read from, in order:
  /// 1. the `statusCode` of the HTTP error that NestJS adds to the GraphQL
  ///    error: `extensions.response`, or `extensions.originalError` since
  ///    `@nestjs/apollo` 11.0.2
  /// 2. `extensions.code`, when it is one of the Apollo codes `UNAUTHENTICATED`
  ///    and `FORBIDDEN`
  /// 3. the HTTP status of the answer
  ///
  /// The message and the backend error code come from that HTTP error, or from
  /// a JSON body that isn't a GraphQL answer. Without them, they are the
  /// GraphQL error's own `message` and `extensions.code`.
  ///
  /// A call that got no answer, for example because of a timeout, maps like a
  /// REST call. When a Dio interceptor or a link failed with an [ApiException]
  /// (for example `ApiException.sessionExpiredException` after a failed token
  /// refresh), that exception is returned unchanged.
  ///
  /// Pass [forceLogout] for a token refresh call: a 401, a 403 and any other
  /// error with NestJS's HTTP error then become a
  /// [ApiException.sessionExpiredException].
  ApiException toGraphqlApiException({bool forceLogout = false}) {
    final LinkException? link = linkException;
    final Object? failure = link?.originalException;
    final Object? cause = failure is DioException ? failure.error : failure;
    if (cause is ApiException) {
      return cause;
    }
    if (cause is SocketException) {
      return const ApiException.network();
    }
    if (failure is DioException &&
        failure.type != DioExceptionType.badResponse) {
      return failure.toRestApiException();
    }

    // With an HTTP error status, Ferry leaves the answer in the link exception.
    final ServerException? server = link is ServerException ? link : null;
    final error =
        (graphqlErrors ?? server?.parsedResponse?.errors)?.firstOrNull;
    final Map<String, dynamic>? extensions = error?.extensions;

    final int? status = switch (extensions) {
      {'response': {'statusCode': final int statusCode}} => statusCode,
      {'originalError': {'statusCode': final int statusCode}} => statusCode,
      {'code': 'UNAUTHENTICATED'} => 401,
      {'code': 'FORBIDDEN'} => 403,
      _ =>
        failure is DioException
            ? failure.response?.statusCode
            : server?.statusCode,
    };

    final Object? httpError =
        extensions?['response'] ?? extensions?['originalError'];
    final Object? body = httpError ?? server?.parsedResponse?.response;
    final String? code = restErrorCode(body) ?? restErrorCode(extensions);
    final String? message =
        restErrorMessage(body) ??
        (error == null
            ? null
            : SimplexMessages.resolveOrDefault(
                error.message,
                SimplexMessageKey.genericError,
              ));

    if (forceLogout && (httpError != null || status == 401 || status == 403)) {
      return ApiException.sessionExpiredException(message: message);
    }
    return switch (status) {
      401 => ApiException.unAuthorizedException(message: message, code: code),
      403 => ApiException.forbiddenException(message: message, code: code),
      // The message of a GraphQL error without an HTTP error can hold internal
      // details, so it isn't shown.
      _ when error != null && httpError == null => ApiException.serverException(
        message: SimplexMessages.resolve(SimplexMessageKey.serverError),
        code: code,
      ),
      _ => ApiException.serverException(
        message: SimplexMessages.resolveOrDefault(
          error?.message ?? message,
          SimplexMessageKey.serverError,
        ),
        code: code,
      ),
    };
  }
}
