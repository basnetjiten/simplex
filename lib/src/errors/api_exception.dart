/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'package:freezed_annotation/freezed_annotation.dart';

part 'api_exception.freezed.dart';

/// A failed remote call, as thrown by the REST, GraphQL and Supabase remote
/// sources.
///
/// [ApiExceptionCodeX.code] holds the backend's machine-readable error code
/// (for example `INSUFFICIENT_BALANCE`) when the server sent one. Branch on the
/// code, never on the message text, which may be translated.
@freezed
class ApiException with _$ApiException implements Exception {
  /// Any server-side failure. [code] is the backend's error code, if any.
  const factory ApiException.serverException({
    required String message,
    String? code,
  }) = _ServerException;

  /// No connection (socket error, host lookup failure).
  const factory ApiException.network() = _Network;

  /// 401: missing, invalid or expired credentials.
  const factory ApiException.unAuthorizedException({
    String? message,
    String? code,
  }) = _UnAuthorizedException;

  /// The session can't be recovered (for example the token refresh failed).
  const factory ApiException.sessionExpiredException({String? message}) =
      _SessionExpiredException;

  /// 403: signed in, but not allowed.
  const factory ApiException.forbiddenException({
    String? message,
    String? code,
  }) = _ForbiddenException;

  const factory ApiException.timeOut({required String message}) = _TimeOutException;
}

/// Reads the backend error code from any [ApiException].
extension ApiExceptionCodeX on ApiException {
  /// The backend's machine-readable error code, or `null` when the server sent
  /// none or the failure never reached the server.
  String? get code => maybeWhen(
        serverException: (String message, String? code) => code,
        unAuthorizedException: (String? message, String? code) => code,
        forbiddenException: (String? message, String? code) => code,
        orElse: () => null,
      );
}
