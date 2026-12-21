/*
 * @Author: Jiten Basnet
 * @Date: 13/12/2024
 */

import 'package:freezed_annotation/freezed_annotation.dart';

import 'app_error.dart';
import '../localization/simplex_messages.dart';
part 'social_auth_exception.freezed.dart';

@freezed
class SocialAuthException with _$SocialAuthException implements Exception {
  const SocialAuthException._();

  /// User may cancel social login process for that case [SocialAuthException.aborted] can be used
  const factory SocialAuthException.aborted() = _SocialAuthExceptionAborted;

  /// If while login SDK throws some unknown error which is not being handled
  /// [SocialAuthException.unexpected] can be used.
  const factory SocialAuthException.unexpected() =
      _SocialAuthExceptionUnexpected;

  /// When server returns a valid error message
  const factory SocialAuthException.error(AppError error) =
      _SocialAuthExceptionNetwork;

  AppError toAppError() {
    return when(
      aborted: () => AppError.validationError(
        message: SimplexMessages.resolve(SimplexMessageKey.loginCancelled),
      ),
      unexpected: () => AppError.validationError(
        message: SimplexMessages.resolve(SimplexMessageKey.serverError),
      ),
      error: (AppError error) => error,
    );
  }
}
