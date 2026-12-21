import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_core.dart';
import 'package:simplex_flutter/simplex_errors.dart';
import 'package:simplex_flutter/simplex_extensions.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show
        AuthException,
        FunctionException,
        PostgrestException,
        StorageException,
        SupabaseClient;

class _Source extends SimplexSupabaseRemoteSource {
  _Source() : super(SupabaseClient('https://example.invalid', 'test-key'));

  Future<T> run<T>(Future<T> Function() call) => executeSupabaseCall<T>(call);
}

void main() {
  group('toSupabaseApiException', () {
    test('PostgrestException', () {
      expect(
        const PostgrestException(
          message: 'JWT expired',
          code: 'PGRST301',
        ).toSupabaseApiException(),
        const ApiException.unAuthorizedException(
          message: 'JWT expired',
          code: 'PGRST301',
        ),
      );
      expect(
        const PostgrestException(
          message: 'No JWT',
          code: 'PGRST302',
        ).toSupabaseApiException(),
        const ApiException.unAuthorizedException(
          message: 'No JWT',
          code: 'PGRST302',
        ),
      );
      expect(
        const PostgrestException(
          message: 'Unauthorized',
          code: '401',
        ).toSupabaseApiException(),
        const ApiException.unAuthorizedException(
          message: 'Unauthorized',
          code: '401',
        ),
      );
      expect(
        const PostgrestException(
          message: 'RLS',
          code: '403',
        ).toSupabaseApiException(),
        const ApiException.forbiddenException(message: 'RLS', code: '403'),
      );
      expect(
        const PostgrestException(
          message: 'Gone',
          code: '401',
        ).toSupabaseApiException(forceLogout: true),
        const ApiException.sessionExpiredException(message: 'Gone'),
      );
      expect(
        const PostgrestException(message: 'No rows').toSupabaseApiException(),
        const ApiException.serverException(message: 'No rows'),
      );
    });

    test('AuthException', () {
      expect(
        const AuthException(
          'Unauthorized',
          statusCode: '401',
        ).toSupabaseApiException(),
        const ApiException.unAuthorizedException(message: 'Unauthorized'),
      );
      expect(
        const AuthException('invalid_grant: refresh token not found')
            .toSupabaseApiException(),
        const ApiException.unAuthorizedException(
          message: 'invalid_grant: refresh token not found',
        ),
      );
      expect(
        const AuthException(
          'Session expired',
          code: 'session_expired',
        ).toSupabaseApiException(),
        const ApiException.unAuthorizedException(
          message: 'Session expired',
          code: 'session_expired',
        ),
      );
      expect(
        const AuthException(
          'Banned',
          statusCode: '403',
          code: 'user_banned',
        ).toSupabaseApiException(),
        const ApiException.forbiddenException(
          message: 'Banned',
          code: 'user_banned',
        ),
      );
      expect(
        const AuthException('Anything')
            .toSupabaseApiException(forceLogout: true),
        const ApiException.sessionExpiredException(message: 'Anything'),
      );
    });

    test('StorageException', () {
      expect(
        StorageException(
          'No token',
          statusCode: '401',
          error: 'unauthorized',
        ).toSupabaseApiException(),
        const ApiException.unAuthorizedException(
          message: 'No token',
          code: 'unauthorized',
        ),
      );
      expect(
        StorageException(
          'Policy',
          statusCode: '403',
          error: 'forbidden',
        ).toSupabaseApiException(),
        const ApiException.forbiddenException(
          message: 'Policy',
          code: 'forbidden',
        ),
      );
    });

    test('FunctionException', () {
      expect(
        const FunctionException(
          status: 401,
          details: <String, String>{'message': 'Sign in'},
        ).toSupabaseApiException(),
        const ApiException.unAuthorizedException(message: 'Sign in'),
      );
      expect(
        const FunctionException(status: 500)
            .toSupabaseApiException(forceLogout: true),
        const ApiException.sessionExpiredException(message: 'Server Error'),
      );
    });

    test('anything else is a server error with its text', () {
      expect(
        StateError('boom').toSupabaseApiException(),
        const ApiException.serverException(message: 'Bad state: boom'),
      );
    });
  });

  group('executeSupabaseCall', () {
    test('returns the result', () async {
      expect(await _Source().run(() async => 42), 42);
    });

    test(
      'an ApiException from the call is thrown as is and published',
      () async {
        final List<AuthEvent> events = <AuthEvent>[];
        final StreamSubscription<AuthEvent> sub = SimplexAuthEventBus
            .instance
            .events
            .listen(events.add);
        addTearDown(sub.cancel);

        await expectLater(
          _Source().run<void>(
            () async => throw const ApiException.sessionExpiredException(
              message: 'Bye',
            ),
          ),
          throwsA(const ApiException.sessionExpiredException(message: 'Bye')),
        );
        await Future<void>.delayed(Duration.zero);
        expect(events.single.type, AuthErrorType.sessionExpired);
      },
    );

    test('other errors are mapped', () async {
      await expectLater(
        _Source().run<void>(
          () async => throw const PostgrestException(
            message: 'duplicate key',
            code: '23505',
          ),
        ),
        throwsA(
          const ApiException.serverException(
            message: 'duplicate key',
            code: '23505',
          ),
        ),
      );
    });
  });
}
