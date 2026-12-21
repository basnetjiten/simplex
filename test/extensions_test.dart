import 'package:flutter_test/flutter_test.dart';
import 'package:simplex_flutter/simplex_errors.dart';
import 'package:simplex_flutter/simplex_extensions.dart';

void main() {
  group('StringX', () {
    test('null and empty checks', () {
      const String? none = null;
      expect(none.isNullOrEmpty, isTrue);
      expect(''.isNullOrEmpty, isTrue);
      expect('a'.isNullOrEmpty, isFalse);

      expect(none.isNotNullOrEmpty, isFalse);
      expect(''.isNotNullOrEmpty, isFalse);
      expect('a'.isNotNullOrEmpty, isTrue);

      expect(none.isNull, isTrue);
      expect(none.isNotNull, isFalse);
      expect(''.isNull, isFalse);
      expect(''.isNotNull, isTrue);
    });
  });

  test('DateTimeX.timeOnly formats hours, minutes and seconds', () {
    expect(DateTime(2026, 1, 2, 9, 5, 7).timeOnly, '09:05:07');
  });

  group('AppErrorExtension.mapErrorMessage', () {
    String message(AppError error) => error.mapErrorMessage((String m) => m);

    test('uses the error message, or a default when there is none', () {
      expect(message(const AppError.serverError(message: 'Down')), 'Down');
      expect(message(const AppError.validationError(message: 'Bad')), 'Bad');
      expect(message(const AppError.unAuthorized(message: 'No')), 'No');
      expect(message(const AppError.unAuthorized()), 'Unauthorized access.');
      expect(message(const AppError.unAuthenticated(message: 'Out')), 'Out');
      expect(
        message(const AppError.unAuthenticated()),
        'Unauthenticated access.',
      );
      expect(message(const AppError.noInternet()), 'No internet connection.');
      expect(message(const AppError.timeOut(message: 'Slow')), 'Slow');
      expect(
        message(const AppError.unSupportedPlatform(message: 'Web')),
        'Web',
      );
    });

    test('passes the result of the callback through', () {
      expect(
        const AppError.noInternet().mapErrorMessage((String m) => m.length),
        23,
      );
    });
  });

  group('SocialAuthException.toAppError', () {
    test('maps each case', () {
      expect(
        const SocialAuthException.aborted().toAppError(),
        const AppError.validationError(message: 'Login cancelled'),
      );
      expect(
        const SocialAuthException.unexpected().toAppError(),
        const AppError.validationError(message: 'Server Error'),
      );
      expect(
        const SocialAuthException.error(AppError.noInternet()).toAppError(),
        const AppError.noInternet(),
      );
    });
  });
}
