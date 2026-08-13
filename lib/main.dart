import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/app.dart';
import 'core/constants/supabase_config.dart';
import 'features/sessions/session_context.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Flutter Error: ${details.exceptionAsString()}');
  };

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  // Load the active academic session before the app starts, so every
  // module has session context available from the first frame.
  try {
    await SessionContext.instance.load();
  } catch (_) {
    // If this fails (e.g. no internet at launch), modules will retry
    // individually — don't block app startup on it.
  }

  runApp(const EduSyncApp());
}
