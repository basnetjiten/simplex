import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../features/landing/landing_page.dart';
import '../features/auth/login/login_page.dart';
import '../features/auth/register/register_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/posts/ui/posts_page.dart';
import '../features/countries/ui/countries_page.dart';
import '../features/contact/contact_page.dart';
import '../features/settings/settings_page.dart';
import '../features/supabase_demo/supabase_demo_page.dart';

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(builder: (_) => const LandingPage());
      case '/login':
        return MaterialPageRoute(builder: (_) => const LoginPage());
      case '/register':
        return MaterialPageRoute(builder: (_) => const RegisterPage());
      case '/dashboard':
        return MaterialPageRoute(builder: (_) => const DashboardPage());
      case '/posts':
        return MaterialPageRoute(builder: (_) => const PostsPage());
      case '/countries':
        return MaterialPageRoute(builder: (_) => const CountriesPage());
      case '/contact':
        return MaterialPageRoute(builder: (_) => const ContactPage());
      case '/settings':
        return MaterialPageRoute(builder: (_) => const SettingsPage());
      case '/supabase':
        return MaterialPageRoute(
          builder: (_) => AppConstants.isSupabaseConfigured
              ? const SupabaseDemoPage()
              : const _SupabaseSetupPage(),
        );
      default:
        return MaterialPageRoute(builder: (_) => const LandingPage());
    }
  }
}

/// Shown instead of the Supabase demo when no project is configured.
class _SupabaseSetupPage extends StatelessWidget {
  const _SupabaseSetupPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Supabase Demo')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Run the example with --dart-define=SUPABASE_URL=<url> '
          '--dart-define=SUPABASE_ANON_KEY=<key> to try the Supabase demo. '
          'It reads and writes a "todos" table.',
        ),
      ),
    );
  }
}
