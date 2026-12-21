/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import '../base/simplex_auth_error_interceptor.dart';
import '../errors/api_exception.dart';
import '../localization/simplex_messages.dart';
import 'simplex_auth_event_bus.dart';

/// A singleton interceptor that handles authentication-related errors by emitting
/// corresponding events through the [SimplexAuthEventBus].
///
/// This interceptor processes different types of authentication errors:
/// - [onForbidden]: Handles 403 Forbidden errors
/// - [onUnAuthenticated]: Handles 401 Unauthorized errors
/// - [onSessionExpired]: Handles session expiration scenarios
///
/// The REST, GraphQL and Supabase remote sources call [intercept] for every
/// [ApiException] they throw, so an app listens to [SimplexAuthEventBus] once
/// and gets the same events whatever the transport.
///
/// The interceptor uses the singleton pattern to ensure a single point of control
/// for authentication error handling throughout the application.
class AuthErrorInterceptor implements SimplexAuthErrorInterceptor {
  AuthErrorInterceptor._internal();

  static final AuthErrorInterceptor _instance =
      AuthErrorInterceptor._internal();

  static AuthErrorInterceptor get instance => _instance;

  final SimplexAuthEventBus _authEventBus = SimplexAuthEventBus.instance;

  /// Publishes [exception] on the [SimplexAuthEventBus] when it is an
  /// authentication error, and does nothing for any other error.
  ///
  /// - [ApiException.unAuthorizedException] → [AuthErrorType.unAuthenticated]
  /// - [ApiException.sessionExpiredException] → [AuthErrorType.sessionExpired]
  /// - [ApiException.forbiddenException] → [AuthErrorType.forbidden]
  void intercept(ApiException exception) {
    exception.maybeWhen(
      orElse: () {},
      unAuthorizedException: (String? message, String? code) =>
          onUnAuthenticated(
            SimplexMessages.resolveOrDefault(
              message,
              SimplexMessageKey.unauthenticated,
            ),
            code: code,
          ),
      sessionExpiredException: (String? message) => onSessionExpired(
        SimplexMessages.resolveOrDefault(
          message,
          SimplexMessageKey.sessionExpired,
        ),
      ),
      forbiddenException: (String? message, String? code) => onForbidden(
        SimplexMessages.resolveOrDefault(message, SimplexMessageKey.forbidden),
        code: code,
      ),
    );
  }

  @override
  void onForbidden(String message, {String? code}) {
    _authEventBus.emit(AuthEvent(AuthErrorType.forbidden, message, code: code));
  }

  @override
  void onUnAuthenticated(String message, {String? code}) {
    _authEventBus.emit(
      AuthEvent(AuthErrorType.unAuthenticated, message, code: code),
    );
  }

  @override
  void onSessionExpired(String message, {String? code}) {
    _authEventBus.emit(
      AuthEvent(AuthErrorType.sessionExpired, message, code: code),
    );
  }
}
