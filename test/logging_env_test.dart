import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logger/logger.dart';
import 'package:simplex_flutter/simplex_base.dart';
import 'package:simplex_flutter/simplex_logging.dart';

class _LogEverything extends LogFilter {
  @override
  bool shouldLog(LogEvent event) => true;
}

class _TestEnv extends EnvVars {
  @override
  String get baseUrl => 'https://api.example.com';

  @override
  String get graphqlEndPoint => 'https://api.example.com/graphql';

  @override
  String get androidClientId => 'android';

  @override
  String get iosClientId => 'ios';

  @override
  String get serverClientId => 'server';
}

class _SupabaseEnv extends _TestEnv {
  @override
  String? get supabaseUrl => 'https://project.supabase.co';

  @override
  String? get supabaseAnonKey => 'anon';
}

void main() {
  late MemoryOutput output;

  List<String> lines() =>
      output.buffer.expand((OutputEvent event) => event.lines).toList();

  setUp(() {
    output = MemoryOutput(bufferSize: 100);
    SimplexAppLogger.logger = Logger(
      filter: _LogEverything(),
      printer: SimplePrinter(colors: false),
      output: output,
    );
  });

  tearDown(() => SimplexAppLogger.logger = SimplexAppLogger.defaultLogger());

  group('SimplexAppLogger', () {
    test('writes each helper at its level to the configured logger', () {
      SimplexAppLogger.logInfo(info: 'info');
      SimplexAppLogger.logDebug(info: 'debug');
      SimplexAppLogger.logError(error: 'error');
      SimplexAppLogger.logFatal(info: 'fatal');
      SimplexAppLogger.logAppError('boom', StackTrace.empty);

      expect(output.buffer.map((OutputEvent event) => event.level), <Level>[
        Level.info,
        Level.debug,
        Level.error,
        Level.fatal,
        Level.fatal,
      ]);
      expect(lines().last, contains(':::APP_ERROR:: boom'));
    });

    test('defaultLogger writes through AppLogOutput', () {
      final Logger logger = SimplexAppLogger.defaultLogger();
      addTearDown(logger.close);
      expect(() => logger.i('hello'), returnsNormally);
      AppLogOutput().output(
        OutputEvent(LogEvent(Level.info, 'hello'), <String>['hello']),
      );
    });
  });

  group('SupabaseLoggerClient', () {
    test('logs requests and responses without credential headers', () async {
      final SupabaseLoggerClient client = SupabaseLoggerClient(
        MockClient(
          (http.Request request) async => http.Response(
            '{}',
            200,
            headers: <String, String>{
              'set-cookie': 'session=abc',
              'content-type': 'application/json',
            },
          ),
        ),
      );
      addTearDown(client.close);

      final http.Response response = await client.get(
        Uri.parse('https://project.supabase.co/rest/v1/items'),
        headers: <String, String>{
          'Authorization': 'Bearer secret-token',
          'apikey': 'secret-key',
          'Accept': 'json',
        },
      );
      await client.get(Uri.parse('https://project.supabase.co/rest/v1/items'));

      expect(response.statusCode, 200);
      final String log = lines().join('\n');
      expect(log, isNot(contains('secret-token')));
      expect(log, isNot(contains('secret-key')));
      expect(log, isNot(contains('session=abc')));
      expect(log, contains('Accept: json'));
      expect(log, contains('content-type: application/json'));
      expect(log, contains('[Supabase Req #1] GET'));
      expect(log, contains('[Supabase Res #1] Status: 200'));
      expect(
        log,
        contains('[Supabase Req #2] GET'),
        reason: 'each request gets the next id',
      );
    });

    test('logs and rethrows a failed request', () async {
      final SupabaseLoggerClient client = SupabaseLoggerClient(
        MockClient(
          (http.Request request) async => throw http.ClientException('offline'),
        ),
      );
      addTearDown(client.close);

      await expectLater(
        client.get(Uri.parse('https://project.supabase.co/x')),
        throwsA(isA<http.ClientException>()),
      );
      expect(lines().join('\n'), contains('[Supabase Err #1]'));
    });

    test('redactHeaders matches header names in any case', () {
      expect(
        SupabaseLoggerClient.redactHeaders(<String, String>{
          'X-Api-Key': 'k',
          'Cookie': 'c',
          'Range': '0-9',
        }),
        <String, String>{
          'X-Api-Key': '<redacted>',
          'Cookie': '<redacted>',
          'Range': '0-9',
        },
      );
    });
  });

  group('Env', () {
    test('throws a clear StateError before initEnv', () {
      expect(Env.instance.isInitialized, isFalse);
      expect(
        () => Env.instance.baseUrl,
        throwsA(
          isA<StateError>().having(
            (StateError e) => e.message,
            'message',
            contains('initEnv'),
          ),
        ),
      );
    });

    test('reads every value from the configured EnvVars', () {
      Env.instance.initEnv(_TestEnv());
      expect(Env.instance.isInitialized, isTrue);
      expect(identical(Env.instance, Env.instance), isTrue);
      expect(Env.instance.baseUrl, 'https://api.example.com');
      expect(Env.instance.graphqlEndPoint, 'https://api.example.com/graphql');
      expect(Env.instance.androidClientId, 'android');
      expect(Env.instance.iosClientId, 'ios');
      expect(Env.instance.serverClientId, 'server');
      expect(Env.instance.supabaseUrl, isNull);
      expect(Env.instance.supabaseAnonKey, isNull);

      Env.instance.initEnv(_SupabaseEnv());
      expect(Env.instance.supabaseUrl, 'https://project.supabase.co');
      expect(Env.instance.supabaseAnonKey, 'anon');
    });
  });
}
