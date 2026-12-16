/*
 * @Author: Jiten Basnet
 * @Date: 31/03/2026
 */

/// The configuration values an app hands to [Env.initEnv].
abstract class EnvVars {
  String get baseUrl;

  String get graphqlEndPoint;

  String get androidClientId;

  String get iosClientId;

  String get serverClientId;

  String? get supabaseUrl => null;

  String? get supabaseAnonKey => null;
}

/// App-wide access to the [EnvVars] passed to [initEnv].
///
/// Reading a value before [initEnv] throws a [StateError] that says so.
class Env implements EnvVars {
  Env._();

  static Env? _instance;

  EnvVars? _env;

  /// Returns an instance using the default [Env].
  static Env get instance {
    _instance ??= Env._();
    return _instance!;
  }

  /// Whether [initEnv] has been called.
  bool get isInitialized => _env != null;

  void initEnv(EnvVars incomingEnv) => _env = incomingEnv;

  EnvVars get _vars =>
      _env ??
      (throw StateError(
        'Env is not initialized: call Env.instance.initEnv(...) first.',
      ));

  @override
  String get baseUrl => _vars.baseUrl;

  @override
  String get graphqlEndPoint => _vars.graphqlEndPoint;

  @override
  String get androidClientId => _vars.androidClientId;

  @override
  String get iosClientId => _vars.iosClientId;

  @override
  String get serverClientId => _vars.serverClientId;

  @override
  String? get supabaseUrl => _vars.supabaseUrl;

  @override
  String? get supabaseAnonKey => _vars.supabaseAnonKey;
}
