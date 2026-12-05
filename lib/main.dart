import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'core/di/app_dependencies.dart';
import 'core/storage/app_preferences.dart';
import 'features/auth/data/repositories/firebase_auth_repository.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  final preferences = SharedPreferencesAppPreferences();
  var dependencies = AppDependencies.live(preferences: preferences);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    dependencies = AppDependencies.live(
      authRepository: FirebaseAuthRepository(),
      preferences: preferences,
    );
  } on UnsupportedError {
    // Linux desktop has no official Firebase support; the in-memory auth
    // repository keeps the demo flow usable.
    debugPrint('Firebase is not configured for this platform. Using demo auth.');
  } catch (error) {
    // Never block the catalog on auth: a missing config falls back to demo auth.
    debugPrint('Firebase initialisation failed: $error');
  }

  runApp(Tagme3aApp(dependencies: dependencies));
}
