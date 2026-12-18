/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import '../errors/app_error.dart';
import '../localization/simplex_messages.dart';

/// Extension on [AppError] that provides a convenient way to map different
/// error types to a consistent message format.
///
/// The [mapErrorMessage] method takes a callback that will be invoked with
/// an appropriate error message based on the specific [AppError] type.
///
/// Example:
/// ```dart
/// final errorMessage = error.mapErrorMessage((message) => 'Error: $message');
/// ```
extension AppErrorExtension on AppError {
  T mapErrorMessage<T>(T Function(String error) onFailure) {
    return when(
      serverError: (String message, String? code) => onFailure(message),
      validationError: (message) => onFailure(message),
      unAuthorized: (String? message, String? code) => onFailure(
        SimplexMessages.resolveOrDefault(
          message,
          SimplexMessageKey.unauthorizedAccess,
        ),
      ),
      unAuthenticated: (String? message, String? code) => onFailure(
        SimplexMessages.resolveOrDefault(
          message,
          SimplexMessageKey.unauthenticatedAccess,
        ),
      ),
      noInternet: () => onFailure(
        SimplexMessages.resolve(SimplexMessageKey.noInternetConnection),
      ),
      timeOut: (message) => onFailure(message),
      unSupportedPlatform: (message) => onFailure(message),
    );
  }
}
