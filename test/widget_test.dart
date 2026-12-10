import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/app/app.dart';
import 'package:tagme3a/core/di/app_dependencies.dart';
import 'package:tagme3a/core/storage/app_preferences.dart';
import 'package:tagme3a/features/auth/data/repositories/fake_auth_repository.dart';
import 'package:tagme3a/features/auth/domain/entities/app_user.dart';
import 'package:tagme3a/features/saved_builds/domain/saved_build.dart';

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

    expect(find.text('Tagme3a'), findsNWidgets(2));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is NetworkImage &&
            (widget.image as NetworkImage).url == photoUrl,
      ),
      findsOneWidget,
    );
    final avatar = find.byKey(const ValueKey('home-profile-avatar'));
    expect(
      find.descendant(of: avatar, matching: find.byType(ClipOval)),
      findsOneWidget,
    );
    final avatarImage = tester.widget<Image>(
      find.descendant(of: avatar, matching: find.byType(Image)),
    );
    expect(avatarImage.fit, BoxFit.cover);
    expect(avatarImage.width, 42);
    expect(avatarImage.height, 42);

    await tester.tap(find.text('Account').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('backend-debug-panel')), findsNothing);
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

    await tester.tap(find.text('Store').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('store-profile-avatar')), findsOneWidget);

    await tester.tap(find.text('My builds').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('builds-profile-avatar')), findsOneWidget);

    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('app-bottom-nav-finder-button')));
    await tester.pumpAndSettle();

    expect(find.text('PC finder'), findsOneWidget);
    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('Choose your device'), findsOneWidget);
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('Desktop PC'), findsOneWidget);
  });

  testWidgets('Home search remains accessible without tuning shortcut', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(Tagme3aApp(dependencies: AppDependencies.mock()));
    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.tune_rounded), findsNothing);
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('account quick access spacing stays compact', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final preferences = InMemoryAppPreferences(
      onboardingComplete: true,
      guest: true,
    );

    await tester.pumpWidget(
      Tagme3aApp(dependencies: AppDependencies.mock(preferences: preferences)),
    );
    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Account').last);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Settings'), findsNothing);
    expect(find.text('Notifications'), findsNothing);
    expect(find.text('Price alerts'), findsNothing);
    expect(find.text('Comparisons'), findsNothing);
    expect(find.text('Review listings'), findsNothing);
    expect(find.text('Help & support'), findsNothing);
    expect(find.text('Backend connection test'), findsNothing);
    expect(find.text('Enabled'), findsNothing);
    final quickAccess = find.byKey(const Key('account-quick-access-grid'));
    expect(tester.widget<SizedBox>(quickAccess).height, 64);
    expect(find.text('Price history'), findsNothing);
    expect(tester.getRect(quickAccess).height, 64);
  });

  testWidgets('account shows the saved-build count without a recent preview', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final dependencies = AppDependencies.mock();
    await tester.pumpWidget(Tagme3aApp(dependencies: dependencies));
    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Account').last);
    await tester.pumpAndSettle();
    expect(find.text('Saved gaming build'), findsNothing);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('account-my-builds-count')))
          .data,
      '0',
    );

    await dependencies.savedBuildRepository.save(
      SavedRecommendation(
        id: 'desktop-test',
        name: 'My actual build',
        kind: 'desktop',
        createdAt: DateTime(2026),
        payload: const {},
      ),
    );
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account').last);
    await tester.pumpAndSettle();

    expect(find.text('My actual build'), findsNothing);
    expect(find.text('Saved gaming build'), findsNothing);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('account-my-builds-count')))
          .data,
      '1',
    );
  });

  testWidgets('About Tagme3a explains the app and its main features', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      Tagme3aApp(
        dependencies: AppDependencies.mock(
          preferences: InMemoryAppPreferences(
            onboardingComplete: true,
            guest: true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('MVP'), findsNothing);
    expect(find.textContaining('Live data and stores'), findsNothing);
    await tester.tap(find.text('About Tagme3a'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('about-tagme3a-dialog')), findsOneWidget);
    expect(find.textContaining('MVP'), findsNothing);
    expect(find.textContaining('Live data and stores'), findsNothing);
    expect(
      find.textContaining(
        'Tagme3a helps you compare local PC and laptop prices',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Compare current offers from local stores'),
      findsOneWidget,
    );
    expect(
      find.text('Find laptops matched to your budget and needs'),
      findsOneWidget,
    );
  });

  testWidgets(
    'language changes preserve navbar order and flip account chevrons',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        Tagme3aApp(
          dependencies: AppDependencies.mock(
            preferences: InMemoryAppPreferences(
              onboardingComplete: true,
              guest: true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1800));
      await tester.pumpAndSettle();

      double tabCenter(String tab) =>
          tester.getRect(find.byKey(Key('app-bottom-nav-tab-$tab'))).center.dx;

      List<double> expectNavbarOrder() {
        final centers = [
          tabCenter('home'),
          tabCenter('store'),
          tabCenter('builds'),
          tabCenter('account'),
        ];
        for (var index = 0; index < centers.length - 1; index++) {
          expect(centers[index], lessThan(centers[index + 1]));
        }
        return centers;
      }

      void expectAccountChevrons(IconData direction) {
        for (final tile in [
          'account-details',
          'account-language',
          'account-about',
        ]) {
          final chevron = find.descendant(
            of: find.byKey(Key(tile)),
            matching: find.byIcon(direction),
          );
          expect(chevron, findsOneWidget);
          expect(tester.widget<Icon>(chevron).textDirection, TextDirection.ltr);
        }
      }

      final englishCenters = expectNavbarOrder();
      await tester.tap(find.byKey(const Key('app-bottom-nav-tab-account')));
      await tester.pumpAndSettle();
      expectAccountChevrons(Icons.chevron_right_rounded);
      await tester.tap(find.byKey(const Key('account-language')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('العربية (مصر)'));
      await tester.pumpAndSettle();

      final arabicCenters = expectNavbarOrder();
      for (var index = 0; index < englishCenters.length; index++) {
        expect(arabicCenters[index], closeTo(englishCenters[index], 0.5));
      }
      expectAccountChevrons(Icons.chevron_left_rounded);

      await tester.tap(find.byKey(const Key('account-language')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      final restoredEnglishCenters = expectNavbarOrder();
      for (var index = 0; index < englishCenters.length; index++) {
        expect(
          restoredEnglishCenters[index],
          closeTo(englishCenters[index], 0.5),
        );
      }
      expectAccountChevrons(Icons.chevron_right_rounded);
    },
  );
}
