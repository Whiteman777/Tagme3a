import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/di/app_dependencies.dart';
import 'package:tagme3a/core/storage/app_preferences.dart';
import 'package:tagme3a/features/auth/data/repositories/unavailable_auth_repository.dart';
import 'package:tagme3a/features/auth/domain/failures/auth_failure.dart';

void main() {
  test(
    'live composition fails explicitly when Firebase auth is unavailable',
    () async {
      final repository = AppDependencies.live(
        preferences: InMemoryAppPreferences(),
      ).authRepository;

      expect(repository, isA<UnavailableAuthRepository>());
      await expectLater(
        repository.signInWithEmail(
          email: 'user@example.com',
          password: 'password',
        ),
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.code,
            'code',
            'auth-unavailable',
          ),
        ),
      );
    },
  );
}
