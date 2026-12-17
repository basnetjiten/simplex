/*
 * @Author: Jiten Basnet
 * @Date: 06/06/2026
 */

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/auth_error_interceptor.dart';
import '../errors/api_exception.dart';
import '../extensions/supabase_exception_extension.dart';
import '../logging/logger.dart';

/// A base remote source for Supabase-based API/Function calls, query execution,
/// database queries, and storage operations.
class SimplexSupabaseRemoteSource {
  /// The [SupabaseClient] instance.
  final SupabaseClient supabaseClient;

  final AuthErrorInterceptor _authErrorInterceptor =
      AuthErrorInterceptor.instance;

  SimplexSupabaseRemoteSource(this.supabaseClient);

  /// Executes a Supabase operation, automatically converting any exception to
  /// [ApiException].
  ///
  /// Auth errors are published on the `SimplexAuthEventBus` through
  /// [AuthErrorInterceptor] unless [notifyAuthErrors] is `false`, for a call
  /// where a 401/403 is an expected answer (such as sign-in with a wrong
  /// password). The exception is thrown either way.
  Future<T> executeSupabaseCall<T>(
    Future<T> Function() call, {
    bool notifyAuthErrors = true,
  }) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (notifyAuthErrors) {
        _authErrorInterceptor.intercept(e);
      }
      rethrow;
    } catch (e, stackTrace) {
      SimplexAppLogger.logAppError(e, stackTrace);
      final ApiException mappedException = e.toSupabaseApiException();
      if (notifyAuthErrors) {
        _authErrorInterceptor.intercept(mappedException);
      }
      throw mappedException;
    }
  }
}
