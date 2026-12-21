/// Keys for user-facing fallback messages produced by Simplex.
///
/// The consuming app can map these keys to its own generated localization
/// class. Backend-provided messages are not passed through this resolver.
enum SimplexMessageKey {
  serverError,
  unexpectedError,
  genericError,
  timeoutError,
  serverException,
  badCertificate,
  requestCancelled,
  unknownError,
  unauthorizedAccess,
  unauthenticatedAccess,
  noInternetConnection,
  loginCancelled,
  unauthenticated,
  sessionExpired,
  forbidden,
}

/// Resolves a Simplex message key to an app-localized string.
///
/// Return `null` to use the built-in English fallback for a key that the app
/// does not translate.
typedef SimplexMessageResolver = String? Function(SimplexMessageKey key);

/// Receives errors thrown while resolving app-provided messages.
typedef SimplexMessageResolverErrorHandler = void Function(
  Object error,
  StackTrace stackTrace,
);

/// Runtime localization for fallback strings emitted by this package.
///
/// Simplex is a reusable package and cannot access an app's `BuildContext`
/// from networking, repository, or error-mapping code. Configure this resolver
/// with a callback into the app's current localization source, then update the
/// callback whenever the app's active locale changes.
///
/// See `docs/localization.md` for the complete Flutter `gen-l10n` setup,
/// English ARB catalog, and exhaustive resolver mapping.
class SimplexMessages {
  SimplexMessages._();

  static SimplexMessageResolver? _resolver;
  static SimplexMessageResolverErrorHandler? _onResolverError;

  /// Installs an app-provided resolver for Simplex fallback strings.
  ///
  /// The resolver is consulted each time a fallback message is needed, so it
  /// can read the app's current locale dynamically. Keys returning `null` or
  /// an empty string use their English default.
  static void configure(
    SimplexMessageResolver resolver, {
    SimplexMessageResolverErrorHandler? onResolverError,
  }) {
    _resolver = resolver;
    _onResolverError = onResolverError;
  }

  /// Restores all fallback strings to their built-in English values.
  static void reset() {
    _resolver = null;
    _onResolverError = null;
  }

  /// Returns the configured translation, or the built-in English fallback.
  static String resolve(SimplexMessageKey key) {
    String? translated;
    try {
      translated = _resolver?.call(key);
    } catch (error, stackTrace) {
      // A localization lookup must never replace the original API failure.
      try {
        _onResolverError?.call(error, stackTrace);
      } catch (_) {
        // A diagnostic callback must not replace the original API failure.
      }
    }
    if (translated != null && translated.trim().isNotEmpty) {
      return translated;
    }
    return _englishMessage(key);
  }

  /// Returns a non-empty supplied message, or the localized fallback.
  static String resolveOrDefault(String? message, SimplexMessageKey key) {
    if (message != null && message.trim().isNotEmpty) {
      return message;
    }
    return resolve(key);
  }

  static String _englishMessage(SimplexMessageKey key) => switch (key) {
    SimplexMessageKey.serverError => 'Server Error',
    SimplexMessageKey.unexpectedError => 'UnExpected Error Occurred!',
    SimplexMessageKey.genericError => 'An error occurred',
    SimplexMessageKey.timeoutError => 'Time out Error',
    SimplexMessageKey.serverException => 'Server Exception',
    SimplexMessageKey.badCertificate => 'Bad Certificate',
    SimplexMessageKey.requestCancelled => 'Request Cancelled',
    SimplexMessageKey.unknownError => 'Unknown Error',
    SimplexMessageKey.unauthorizedAccess => 'Unauthorized access.',
    SimplexMessageKey.unauthenticatedAccess => 'Unauthenticated access.',
    SimplexMessageKey.noInternetConnection => 'No internet connection.',
    SimplexMessageKey.loginCancelled => 'Login cancelled',
    SimplexMessageKey.unauthenticated => 'Un-Authenticated',
    SimplexMessageKey.sessionExpired => 'Session Expired',
    SimplexMessageKey.forbidden => 'Forbidden',
  };
}
