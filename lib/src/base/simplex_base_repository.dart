/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'dart:async';

import 'package:fpdart/fpdart.dart';

import '../errors/api_exception.dart';
import '../errors/app_error.dart';
import '../logging/logger.dart';
import '../localization/simplex_messages.dart';
import '../typedefs/typedefs.dart';

/// A base repository class that provides standardized error handling and response processing
/// for API calls in the application.
///
/// This class serves as a foundation for all repository implementations, offering a consistent
/// way to handle API responses and convert them into a unified error handling pattern using
/// [Either] from the `fpdart` package.
///
/// ## Key Features
/// - Standardized API response handling with [EitherResponse]
/// - Automatic conversion of [ApiException] to [AppError]
/// - Type-safe response processing with generics
///
/// ## Basic Usage
///
/// ### Extending the Base Repository
/// ```dart
/// class UserRepository extends SimplexBaseRepository {
///   Future<EitherResponse<User>> getUser(String id) async {
///     return processApiCall<ApiUser, User>(
///       call: _apiClient.getUser(id),
///       onSuccess: (apiUser) => User.fromApi(apiUser),
///     );
///   }
/// }
/// ```
///
/// ### Handling Responses
/// ```dart
/// final result = await userRepository.getUser('123');
/// return result.match(
///   (error) => // Handle error case,
///   (user) => // Handle success case,
/// );
/// ```
///
/// ## Error Handling
/// The following [ApiException] types are automatically converted to [AppError]:
/// - `serverException` → `AppError.serverError`
/// - `network` → `AppError.noInternet`
/// - `unAuthorizedException` (401) → `AppError.unAuthenticated`
/// - `sessionExpiredException` → `AppError.unAuthenticated`
/// - `forbiddenException` (403) → `AppError.unAuthorized`
/// - `timeOut` → `AppError.timeOut`
///
/// The server's message and error code are kept, so `error.code` on the
/// [AppError] is the code the backend sent.
///
/// Anything else thrown by `call` or `onSuccess` (an `Exception`, or an
/// `Error` such as a `TypeError` from a bad cast while mapping) is logged and
/// converted to `AppError.serverError`, so an [EitherResponse] never throws.
/// An [AppError] thrown on purpose is not converted: it is rethrown, so
/// `handleAPICall` can route it to `onInvalid`.
///
/// ## Type Parameters
/// - `R`: The response type from the server/API
/// - `T`: The domain model type to return in the [EitherResponse]
///
/// ## Best Practices
/// - Extend this class for all repository implementations that make API calls
/// - Use the [processApiCall] method to wrap all API calls
/// - Keep business logic in the repository layer
/// - Convert API models to domain models in the `onSuccess` callback
///
/// See also:
/// - [ApiException] for API error types
/// - [AppError] for application error types
/// - [EitherResponse] for the response type definition
class SimplexBaseRepository {
  /// BaseRepository is not meant to be used with other than server
  /// (BaseRemoteSource).
  ///
  /// If you need to make http request or use third party plugin that can throw
  /// exception other that NetworkError don't use [SimplexBaseRepository].
  SimplexBaseRepository();

  /// `T` is Return type for [EitherResponse]
  ///
  /// `R` is response type from server that is params for `onSuccess` callback
  ///
  /// `onSuccess` callback returns the `T` and accept `R`
  ///
  /// This should not be used other that making request to server. Otherwise
  /// you would not be able to handle exceptions properly.
  EitherResponse<T> processApiCall<R, T>({
    required Future<R> call,
    required FutureOr<T> Function(R data) onSuccess,
  }) async {
    try {
      final R data = await call;
      return right(await onSuccess(data));
    } on ApiException catch (e) {
      final appError = _handleAPIException(e);

      return left(appError);
    } on AppError {
      // Thrown on purpose (e.g. AppError.validationError): handleAPICall routes it to onInvalid.
      rethrow;
    } catch (e, stackTrace) {
      SimplexAppLogger.logAppError(e, stackTrace);
      return left(
        AppError.serverError(
          message: SimplexMessages.resolve(SimplexMessageKey.serverError),
        ),
      );
    }
  }

  AppError _handleAPIException(ApiException e) {
    return e.when(
      serverException: (String message, String? code) =>
          AppError.serverError(message: message, code: code),
      network: () => const AppError.noInternet(),
      unAuthorizedException: (String? message, String? code) =>
          AppError.unAuthenticated(message: message, code: code),
      forbiddenException: (String? message, String? code) =>
          AppError.unAuthorized(message: message, code: code),
      sessionExpiredException: (String? message) =>
          AppError.unAuthenticated(message: message),
      timeOut: (String message) => AppError.timeOut(message: message),
    );
  }
}
