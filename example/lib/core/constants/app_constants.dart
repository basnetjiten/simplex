// App constants
class AppConstants {
  static const String appName = 'Simplex Demo';
  static const String restApiBaseUrl = 'https://jsonplaceholder.typicode.com';
  static const String graphqlApiBaseUrl = 'https://countries.trevorblades.com/';

  // Supabase demo: pass both with --dart-define to enable it.
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  // Pagination
  static const int defaultPageSize = 10;
  static const int defaultPageNumber = 1;

  // Timeouts
  static const int connectTimeout = 10000; // 10 seconds
  static const int receiveTimeout = 30000; // 30 seconds
}
