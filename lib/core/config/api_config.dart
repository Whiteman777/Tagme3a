import 'package:flutter/foundation.dart';

/// Runtime backend location for the Flutter client.
///
/// Override at build/run time with:
/// `--dart-define=TAGME3A_API_BASE_URL=https://api.example.com`
abstract final class ApiConfig {
  static const String _override = String.fromEnvironment(
    'TAGME3A_API_BASE_URL',
  );

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return 'http://127.0.0.1:8000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Android emulators reach the host machine through 10.0.2.2.
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }
}
