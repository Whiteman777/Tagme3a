import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'core/di/app_dependencies.dart';
import 'core/storage/app_preferences.dart';
import 'features/auth/data/repositories/firebase_auth_repository.dart';
import 'features/saved_builds/data/saved_build_repository.dart';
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
  final savedBuildRepository = SavedBuildRepository();
  var dependencies = AppDependencies.live(
    preferences: preferences,
    savedBuildRepository: savedBuildRepository,
  );

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    dependencies = AppDependencies.live(
      authRepository: FirebaseAuthRepository(
        onAccountDeleted: (accountId) async {
          await preferences.clearFavoriteProductIds(accountId);
          await savedBuildRepository.clearLocalCache();
        },
      ),
      preferences: preferences,
      savedBuildRepository: savedBuildRepository,
    );
  } on UnsupportedError {
    // Linux desktop has no official Firebase support.
    // Do not block app startup; auth will remain unavailable until configured.
    debugPrint('Firebase is not configured for this platform.');
  } catch (error) {
    // Never block the catalog on auth; authentication remains unavailable.
    debugPrint('Firebase initialisation failed: $error');
  }

  runApp(Tagme3aApp(dependencies: dependencies));
}
