import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../failures/auth_failure.dart';

typedef TokenProvider = Future<String> Function({bool forceRefresh});

class AppUser extends Equatable {
  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
    this.provider,
    TokenProvider? tokenProvider,
  }) : _tokenProvider = tokenProvider;

  factory AppUser.fromFirebase(User user) {
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
      provider: user.providerData.isEmpty
          ? null
          : user.providerData.first.providerId,
      tokenProvider: ({bool forceRefresh = false}) async {
        final token = await user.getIdToken(forceRefresh);
        if (token == null || token.isEmpty) {
          throw const AuthFailure(
            'missing-token',
            'Unable to retrieve an authentication token.',
          );
        }
        return token;
      },
    );
  }

  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final String? provider;
  final TokenProvider? _tokenProvider;

  String get name {
    final value = displayName?.trim();
    if (value != null && value.isNotEmpty) return value;
    final address = email;
    if (address != null && address.contains('@')) {
      return address.split('@').first;
    }
    return 'مستخدم تجميعة';
  }

  bool get isGoogle => provider == 'google.com';

  AppUser copyWith({String? displayName}) => AppUser(
    uid: uid,
    email: email,
    displayName: displayName ?? this.displayName,
    photoUrl: photoUrl,
    provider: provider,
    tokenProvider: _tokenProvider,
  );

  Future<String> getIdToken({bool forceRefresh = false}) async {
    final provider = _tokenProvider;
    if (provider == null) {
      throw const AuthFailure(
        'missing-token',
        'Authentication tokens are unavailable in this mode.',
      );
    }
    return provider(forceRefresh: forceRefresh);
  }

  @override
  List<Object?> get props => [uid, email, displayName, photoUrl, provider];
}
