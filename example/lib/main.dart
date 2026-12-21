import 'package:material_ui/material_ui.dart';
import 'package:simplex_flutter/simplex_base.dart';

import 'app/app.dart';
import 'core/constants/app_constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConstants.isSupabaseConfigured) {
    await SimplexSupabase.initialize(
      url: AppConstants.supabaseUrl,
      publishableKey: AppConstants.supabaseAnonKey,
    );
  }
  runApp(const SimplexDemoApp());
}
