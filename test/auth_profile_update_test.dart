import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/features/auth/data/repositories/fake_auth_repository.dart';
import 'package:tagme3a/features/auth/domain/entities/app_user.dart';
import 'package:tagme3a/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:tagme3a/features/auth/presentation/bloc/auth_event.dart';
import 'package:tagme3a/features/auth/presentation/bloc/auth_state.dart';

void main() {
  test('updates the signed-in user display name', () async {
    final repository = FakeAuthRepository(
      initialUser: const AppUser(
        uid: 'user-1',
        email: 'user@example.com',
        displayName: 'Old name',
      ),
    );
    final bloc = AuthBloc(repository);
    addTearDown(bloc.close);
    addTearDown(repository.dispose);

    final authenticated = bloc.stream.firstWhere(
      (state) => state.status == AuthStatus.authenticated,
    );
    bloc.add(const AuthStarted());
    await authenticated;

    final updated = bloc.stream.firstWhere(
      (state) => state.noticeMessage == 'profileNameUpdated',
    );
    bloc.add(const AuthDisplayNameUpdateRequested('  New name  '));
    await updated;

    expect(bloc.state.user?.displayName, 'New name');
    expect(repository.currentUser?.displayName, 'New name');
  });

  test('rejects an empty display name', () async {
    final repository = FakeAuthRepository(
      initialUser: const AppUser(uid: 'user-1', displayName: 'Old name'),
    );
    final bloc = AuthBloc(repository);
    addTearDown(bloc.close);
    addTearDown(repository.dispose);

    final authenticated = bloc.stream.firstWhere(
      (state) => state.status == AuthStatus.authenticated,
    );
    bloc.add(const AuthStarted());
    await authenticated;

    final rejected = bloc.stream.firstWhere(
      (state) => state.errorMessage == 'profileNameRequired',
    );
    bloc.add(const AuthDisplayNameUpdateRequested('  '));
    await rejected;

    expect(bloc.state.user?.displayName, 'Old name');
  });
}
