/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'package:dio/dio.dart';
import 'package:ferry/ferry.dart';

import '../core/auth_error_interceptor.dart';
import '../errors/api_exception.dart';
import '../extensions/graphql_exception_extension.dart';
import '../extensions/rest_api_exception_extension.dart';
import '../logging/logger.dart';
import '../localization/simplex_messages.dart';

/// A base class for handling API calls with standardized error handling and authentication.
///
/// For specialized versions, use [SimplexGraphqlRemoteSource] or [SimplexRestRemoteSource].
///
/// This class provides a foundation for making GraphQL requests and handling their responses
/// consistently across the application. It integrates with the Ferry client and includes
/// built-in error handling, logging, and authentication error interception.
///
/// ## Key Features
/// - Standardized API request execution with [executeGraphqlApiCall]
/// - Automatic error handling and conversion to [ApiException]
/// - Authentication error interception and handling
/// - Request and error logging

/// ## Basic Usage
///
/// ### 1. GraphQL Remote Source (Recommended)
/// ```dart
/// class UserRemoteSource extends SimplexGraphqlRemoteSource {
///   UserRemoteSource(super.client);
///
///   Future<User> getUser(String userId) async {
///     ...
///   }
/// }
/// ```
///
/// ### 2. REST Remote Source (Recommended)
/// ```dart
/// class UserRemoteSource extends SimplexRestRemoteSource {
///   UserRemoteSource(super.dio);
///
///   Future<User> getUser(String userId) async {
///     ...
///   }
/// }
/// ```

///
/// ## Error Handling
/// - Converts GraphQL and REST errors to [ApiException] with appropriate types
/// - Publishes authentication errors (401, 403, session expired) through
///   [AuthErrorInterceptor]
/// - Provides detailed error logging
///
/// ## Logging
/// - Captures and logs all errors with stack traces
///
/// See also:
/// - [ApiException] for error types and handling
/// - [AuthErrorInterceptor] for authentication error handling
///

class SimplexBaseRemoteSource {
  /// Default positional constructor (Deprecated).
  ///
  /// Use [SimplexGraphqlRemoteSource] or [SimplexRestRemoteSource] for a cleaner syntax.
  @Deprecated(
    'Use SimplexGraphqlRemoteSource or SimplexRestRemoteSource instead.',
  )
  SimplexBaseRemoteSource(this.graphqlClient, this.dioClient);

  /// Named constructor for flexible/mixed usage.
  SimplexBaseRemoteSource.make({this.graphqlClient, this.dioClient});

  /// The GraphQL client.
  final Client? graphqlClient;

  /// The Dio client.
  final Dio? dioClient;

  final AuthErrorInterceptor _authErrorInterceptor =
      AuthErrorInterceptor.instance;

  /// Executes a GraphQL API call using the provided [operationRequest].
  ///
  /// - Throws an [ApiException] if the response contains errors or data is null.
  /// - Auth errors are published on the `SimplexAuthEventBus` unless
  ///   [notifyAuthErrors] is `false` (see [executeRestApiCall]).
  Future<TData> executeGraphqlApiCall<TData, TVars>(
    OperationRequest<TData, TVars> operationRequest, {
    bool notifyAuthErrors = true,
  }) async {
    SimplexAppLogger.logInfo(
      info: '🚀 API Request: ${operationRequest.operation.operationName}',
    );
    assert(
      graphqlClient != null,
      'GraphQL Client is null. Ensure you initialized SimplexBaseRemoteSource with a GraphQL client.',
    );
    try {
      final OperationResponse<TData, TVars> response = await graphqlClient!
          .request(operationRequest)
          .first;

      if (response.hasErrors) {
        SimplexAppLogger.logError(
          error: '❌ API Error: ${response.linkException.toString()}',
        );
        throw response.toGraphqlApiException();
      }

      if (response.data != null) {
        return response.data!;
      }

      throw ApiException.serverException(
        message: SimplexMessages.resolve(SimplexMessageKey.serverError),
      );
    } on ApiException catch (e) {
      if (notifyAuthErrors) {
        _authErrorInterceptor.intercept(e);
      }
      rethrow;
    } catch (e, stackTrace) {
      SimplexAppLogger.logAppError(e, stackTrace);
      rethrow;
    }
  }

  /// Executes a REST call and parses its body with [onResponse].
  ///
  /// - Any 2xx status is a success (200, 201 Created, 204 No Content, ...).
  ///   An empty body is passed to [onResponse] as an empty map.
  /// - A [DioException], or a non-2xx status let through by a custom
  ///   `validateStatus`, is converted with [RestApiExceptionDioX.toRestApiException],
  ///   which keeps the server's error message. When a Dio interceptor rejects
  ///   with an [ApiException] as the `DioException.error`, that exception is
  ///   thrown as is.
  /// - Anything else thrown while building the request or inside [onResponse]
  ///   (for example a parsing bug) is logged and rethrown as a generic
  ///   [ApiException.serverException].
  ///
  /// ## Auth events
  /// A 401, a 403 or a session-expired error is published on the
  /// `SimplexAuthEventBus` through [AuthErrorInterceptor], the same as for
  /// GraphQL and Supabase calls. The exception is thrown either way.
  ///
  /// - The app's Dio auth interceptor should refresh the token and retry. When
  ///   the refresh fails it passes the error on, or rejects with
  ///   `ApiException.sessionExpiredException`, and doesn't publish an event
  ///   itself, so each failed call produces one event.
  /// - Pass `notifyAuthErrors: false` when a 401/403 is an expected answer
  ///   rather than a lost session, such as sign-in with a wrong password.
  Future<T> executeRestApiCall<T>({
    required Future<Response> Function(Dio dio) request,
    required T Function(dynamic data) onResponse,
    bool notifyAuthErrors = true,
  }) async {
    assert(
      dioClient != null,
      'Dio Client is null. Ensure you initialized SimplexBaseRemoteSource with a Dio client.',
    );
    try {
      return await _runRestApiCall(request, onResponse);
    } on ApiException catch (e) {
      if (notifyAuthErrors) {
        _authErrorInterceptor.intercept(e);
      }
      rethrow;
    }
  }

  Future<T> _runRestApiCall<T>(
    Future<Response> Function(Dio dio) request,
    T Function(dynamic data) onResponse,
  ) async {
    final Response<dynamic> response;
    try {
      response = await request(dioClient!);
    } on DioException catch (e) {
      throw e.toRestApiException();
    } on ApiException {
      rethrow;
    } catch (e, stackTrace) {
      SimplexAppLogger.logAppError(e, stackTrace);
      throw ApiException.serverException(
        message: SimplexMessages.resolve(SimplexMessageKey.unexpectedError),
      );
    }

    final int status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      throw DioException.badResponse(
        statusCode: status,
        requestOptions: response.requestOptions,
        response: response,
      ).toRestApiException();
    }

    try {
      return onResponse(response.data ?? <String, dynamic>{});
    } on ApiException {
      rethrow;
    } catch (e, stackTrace) {
      SimplexAppLogger.logAppError(e, stackTrace);
      throw ApiException.serverException(
        message: SimplexMessages.resolve(SimplexMessageKey.unexpectedError),
      );
    }
  }
}

/// A specialized version of SimplexBaseRemoteSource for GraphQL only.
abstract class SimplexGraphqlRemoteSource extends SimplexBaseRemoteSource {
  SimplexGraphqlRemoteSource(Client graphqlClient)
    : super.make(graphqlClient: graphqlClient);
}

/// A specialized version of [SimplexBaseRemoteSource] for REST only.
abstract class SimplexRestRemoteSource extends SimplexBaseRemoteSource {
  SimplexRestRemoteSource(Dio dioClient) : super.make(dioClient: dioClient);
}
