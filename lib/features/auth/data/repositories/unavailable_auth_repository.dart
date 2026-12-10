import 'dart:async';

import '../../domain/entities/app_user.dart';
import '../../domain/failures/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';

class UnavailableAuthRepository implements AuthRepository {
  const UnavailableAuthRepository();

  static const _failure = AuthFailure(
    'auth-unavailable',
    'Authentication is unavailable on this device.',
  );

  @override
  Stream<AppUser?> get authStateChanges => const Stream<AppUser?>.empty();

  @override
  AppUser? get currentUser => null;

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async => throw _failure;

  @override
  Future<AppUser> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async => throw _failure;

  @override
  Future<AppUser> signInWithGoogle() async => throw _failure;

  @override
  Future<void> sendPasswordReset(String email) async => throw _failure;

  @override
  Future<AppUser> updateDisplayName(String displayName) async => throw _failure;

  @override
  Future<void> deleteAccount() async => throw _failure;

  @override
  Future<void> signOut() async {}
}
