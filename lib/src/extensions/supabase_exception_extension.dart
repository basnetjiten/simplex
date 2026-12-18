/*
 * @Author: Jiten Basnet
 * @Date: 06/06/2026
 */

import 'package:supabase_flutter/supabase_flutter.dart';

import '../errors/api_exception.dart';
import '../localization/simplex_messages.dart';
import 'rest_api_exception_extension.dart';

extension SupabaseExceptionX on Object {
  /// Converts a Supabase or generic object exception to an [ApiException].
  ///
  /// The error code is the one Supabase reports:
  /// - PostgREST/Postgres: `PostgrestException.code` (`PGRST116`, `23505`, ...)
  /// - Auth: `AuthException.code` (`invalid_credentials`, ...)
  /// - Storage: `StorageException.error`
  /// - Edge Functions: the code in the function's JSON error body, read with
  ///   [restErrorCode] (the message with [restErrorMessage])
  ApiException toSupabaseApiException({bool forceLogout = false}) {
    final self = this;
    if (self is PostgrestException) {
      final statusCode = self.code != null ? int.tryParse(self.code!) : null;
      final message = self.message;

      if (forceLogout) {
        return ApiException.sessionExpiredException(message: message);
      } else if (statusCode == 401 ||
          self.code == 'PGRST301' ||
          self.code == 'PGRST302') {
        // PGRST301/302 typically relate to JWT/auth claims issues in Postgrest
        return ApiException.unAuthorizedException(
          message: message,
          code: self.code,
        );
      } else if (statusCode == 403) {
        return ApiException.forbiddenException(
          message: message,
          code: self.code,
        );
      }

      return ApiException.serverException(
        message: SimplexMessages.resolveOrDefault(
          message,
          SimplexMessageKey.serverError,
        ),
        code: self.code,
      );
    }

    if (self is AuthException) {
      final message = self.message;
      final statusCode = self.statusCode != null
          ? int.tryParse(self.statusCode!)
          : null;

      if (forceLogout) {
        return ApiException.sessionExpiredException(message: message);
      } else if (statusCode == 401 ||
          message.contains('invalid_grant') ||
          message.contains('expired')) {
        return ApiException.unAuthorizedException(
          message: message,
          code: self.code,
        );
      } else if (statusCode == 403) {
        return ApiException.forbiddenException(
          message: message,
          code: self.code,
        );
      }

      return ApiException.serverException(
        message: SimplexMessages.resolveOrDefault(
          message,
          SimplexMessageKey.serverError,
        ),
        code: self.code,
      );
    }

    if (self is StorageException) {
      final message = self.message;
      final statusCode = self.statusCode != null
          ? int.tryParse(self.statusCode!)
          : null;

      if (statusCode == 401) {
        return ApiException.unAuthorizedException(
          message: message,
          code: self.error,
        );
      } else if (statusCode == 403) {
        return ApiException.forbiddenException(
          message: message,
          code: self.error,
        );
      }

      return ApiException.serverException(
        message: SimplexMessages.resolveOrDefault(
          message,
          SimplexMessageKey.serverError,
        ),
        code: self.error,
      );
    }

    if (self is FunctionException) {
      final Object? details = self.details;
      final String? errorMessage =
          restErrorMessage(details) ?? self.reasonPhrase;
      final String message = SimplexMessages.resolveOrDefault(
        errorMessage,
        SimplexMessageKey.serverError,
      );
      final String? code = restErrorCode(details);

      if (forceLogout) {
        return ApiException.sessionExpiredException(message: message);
      } else if (self.status == 401) {
        return ApiException.unAuthorizedException(message: message, code: code);
      } else if (self.status == 403) {
        return ApiException.forbiddenException(message: message, code: code);
      }

      return ApiException.serverException(message: message, code: code);
    }

    return ApiException.serverException(message: toString());
  }
}
