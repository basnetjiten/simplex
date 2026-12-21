/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'package:rxdart/rxdart.dart';

enum AuthErrorType { unAuthenticated, sessionExpired, forbidden }

class AuthEvent {
  final AuthErrorType type;
  final String message;

  /// The backend's machine-readable error code (for example
  /// `ACCOUNT_LOCKED`), or `null` when the server sent none.
  ///
  /// Use it to tell a lost session or a blocked account (sign out) from a 403
  /// that a feature handles itself (for example `EMAIL_NOT_VERIFIED`).
  final String? code;

  AuthEvent(this.type, this.message, {this.code});
}

/// A singleton event bus for handling authentication-related events throughout the application.
///
/// This class provides a centralized event stream for authentication state changes
/// and errors, using RxDart's [PublishSubject] for reactive event handling.
///
/// ## Usage
///
/// To listen for authentication events:
/// ```dart
/// final subscription = SimplexAuthEventBus.instance.events.listen((event) {
///   // Handle authentication event
/// });
///
/// // Remember to cancel subscription when done
/// subscription.cancel();
/// ```
///
/// To emit an authentication event:
/// ```dart
/// SimplexAuthEventBus.instance.emit(AuthEvent(AuthErrorType.unAuthenticated, 'Session expired'));
/// ```
///
/// ## Events
/// - [AuthErrorType.unAuthenticated]: When user is not authenticated
/// - [AuthErrorType.sessionExpired]: When user's session has expired
/// - [AuthErrorType.forbidden]: When user doesn't have required permissions
///
/// The REST, GraphQL and Supabase remote sources publish these for every call
/// that fails with a 401, a 403 or an expired session. When several calls fail
/// together (an expired token usually fails every request in flight), the bus
/// gets one event per call, so handle repeats safely: a Cubit that emits an
/// equal state ignores it, or guard sign-out with a flag.
///
/// The event bus should be disposed when no longer needed using [dispose()].
class SimplexAuthEventBus {
  SimplexAuthEventBus._();

  static final SimplexAuthEventBus instance = SimplexAuthEventBus._();

  final _subject = PublishSubject<AuthEvent>();

  Stream<AuthEvent> get events => _subject.stream;

  void emit(AuthEvent event) => _subject.add(event);

  void dispose() => _subject.close();
}
