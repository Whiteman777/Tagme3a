import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/app/app.dart';
import 'package:tagme3a/core/di/app_dependencies.dart';
import 'package:tagme3a/core/storage/app_preferences.dart';
import 'package:tagme3a/features/auth/data/repositories/fake_auth_repository.dart';
import 'package:tagme3a/features/auth/domain/entities/app_user.dart';

void main() {
  testWidgets('English header shows the English brand and signed-in photo', (
    tester,
  ) async {
    const photoUrl = 'https://example.com/avatar.png';
    final dependencies = AppDependencies.mock(
      authRepository: FakeAuthRepository(
        initialUser: const AppUser(
          uid: 'user-1',
          displayName: 'Test User',
          photoUrl: photoUrl,
        ),
      ),
      preferences: InMemoryAppPreferences(
        onboardingComplete: true,
        guest: true,
      ),
    );

    await tester.pumpWidget(Tagme3aApp(dependencies: dependencies));
    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pumpAndSettle();

    expect(find.text('Tagme3a'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is NetworkImage &&
            (widget.image as NetworkImage).url == photoUrl,
      ),
      findsOneWidget,
    );
  });

  testWidgets('boots into the English home feed and navigates to the builder', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(Tagme3aApp(dependencies: AppDependencies.mock()));

    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pumpAndSettle();

    expect(find.text('Good morning'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Start your build now'), findsOneWidget);

    await tester.tap(find.text('Build your PC').last);
    await tester.pumpAndSettle();

    expect(find.text('PC finder'), findsOneWidget);
    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('Choose your device'), findsOneWidget);
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('Desktop PC'), findsOneWidget);
  });
}
