import 'package:flutter_test/flutter_test.dart';
import 'package:simplex_flutter/simplex_localizations.dart';

void main() {
  setUp(SimplexMessages.reset);

  group('SimplexMessages', () {
    test('provides an English default for every key', () {
      const Map<SimplexMessageKey, String> expected =
          <SimplexMessageKey, String>{
            SimplexMessageKey.serverError: 'Server Error',
            SimplexMessageKey.unexpectedError: 'UnExpected Error Occurred!',
            SimplexMessageKey.genericError: 'An error occurred',
            SimplexMessageKey.timeoutError: 'Time out Error',
            SimplexMessageKey.serverException: 'Server Exception',
            SimplexMessageKey.badCertificate: 'Bad Certificate',
            SimplexMessageKey.requestCancelled: 'Request Cancelled',
            SimplexMessageKey.unknownError: 'Unknown Error',
            SimplexMessageKey.unauthorizedAccess: 'Unauthorized access.',
            SimplexMessageKey.unauthenticatedAccess: 'Unauthenticated access.',
            SimplexMessageKey.noInternetConnection: 'No internet connection.',
            SimplexMessageKey.loginCancelled: 'Login cancelled',
            SimplexMessageKey.unauthenticated: 'Un-Authenticated',
            SimplexMessageKey.sessionExpired: 'Session Expired',
            SimplexMessageKey.forbidden: 'Forbidden',
          };

      expect(expected.keys, containsAll(SimplexMessageKey.values));
      expect(SimplexMessageKey.values, hasLength(expected.length));
      for (final MapEntry<SimplexMessageKey, String> entry
          in expected.entries) {
        expect(SimplexMessages.resolve(entry.key), entry.value);
      }
    });

    test('resolves using the app locale at lookup time', () {
      String locale = 'en';
      SimplexMessages.configure((SimplexMessageKey key) {
        if (locale == 'es' && key == SimplexMessageKey.serverError) {
          return 'Error del servidor';
        }
        return null;
      });

      expect(
        SimplexMessages.resolve(SimplexMessageKey.serverError),
        'Server Error',
      );

      locale = 'es';
      expect(
        SimplexMessages.resolve(SimplexMessageKey.serverError),
        'Error del servidor',
      );
      expect(SimplexMessages.resolve(SimplexMessageKey.forbidden), 'Forbidden');
    });

    test('uses English for missing or blank app translations', () {
      SimplexMessages.configure((SimplexMessageKey key) => '  ');

      expect(
        SimplexMessages.resolve(SimplexMessageKey.noInternetConnection),
        'No internet connection.',
      );
      expect(
        SimplexMessages.resolveOrDefault('', SimplexMessageKey.serverError),
        'Server Error',
      );
    });

    test('keeps supplied non-empty messages', () {
      SimplexMessages.configure((SimplexMessageKey key) => 'Erreur');

      expect(
        SimplexMessages.resolveOrDefault(
          '  Backend message  ',
          SimplexMessageKey.serverError,
        ),
        '  Backend message  ',
      );
      expect(
        SimplexMessages.resolveOrDefault(null, SimplexMessageKey.serverError),
        'Erreur',
      );
    });

    test('reports a resolver error and falls back to English', () {
      final List<Object> errors = <Object>[];
      SimplexMessages.configure(
        (SimplexMessageKey key) => throw StateError('translation failed'),
        onResolverError: (Object error, StackTrace stackTrace) {
          errors.add(error);
        },
      );

      expect(
        SimplexMessages.resolve(SimplexMessageKey.serverError),
        'Server Error',
      );
      expect(errors, hasLength(1));
      expect(errors.single, isA<StateError>());
    });

    test('reset removes the app resolver and error handler', () {
      final List<Object> errors = <Object>[];
      SimplexMessages.configure(
        (SimplexMessageKey key) => throw StateError('translation failed'),
        onResolverError: (Object error, StackTrace stackTrace) {
          errors.add(error);
        },
      );

      SimplexMessages.reset();

      expect(
        SimplexMessages.resolve(SimplexMessageKey.serverError),
        'Server Error',
      );
      expect(errors, isEmpty);
    });
  });
}
