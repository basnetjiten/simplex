/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_error.freezed.dart';

/// A domain-level failure, as returned on the left of an `EitherResponse`.
///
/// [AppErrorCodeX.code] holds the backend's machine-readable error code (for
/// example `KYC_REQUIRED`) when the server sent one. Branch on the code, never
/// on the message text, which may be translated.
@freezed
class AppError with _$AppError {
  /// Any server-side failure. [code] is the backend's error code, if any.
  const factory AppError.serverError({required String message, String? code}) =
      _ServerError;

  const factory AppError.validationError({required String message}) =
      _ValidationError;

  /// 403: signed in, but not allowed.
  const factory AppError.unAuthorized({String? message, String? code}) =
      _UnAuthorized;

  /// 401 or an expired session: the user must sign in again.
  const factory AppError.unAuthenticated({String? message, String? code}) =
      _UnAuthenticated;

  const factory AppError.noInternet() = _NoInternet;

  const factory AppError.timeOut({required String message}) = _TimeOut;

  const factory AppError.unSupportedPlatform({required String message}) =
      _UnSupportedPlatform;
}

/// Reads the backend error code from any [AppError].
extension AppErrorCodeX on AppError {
  /// The backend's machine-readable error code, or `null` when the server sent
  /// none or the error didn't come from the server.
  String? get code => maybeWhen(
        serverError: (String message, String? code) => code,
        unAuthorized: (String? message, String? code) => code,
        unAuthenticated: (String? message, String? code) => code,
        orElse: () => null,
      );
}
