import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/theme/app_theme.dart';
import 'package:tagme3a/features/navigation/presentation/widgets/app_bottom_nav.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

void main() {
  testWidgets('Finder squircle floats above the cradle with a separate label', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(360, 800));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: AppBottomNav(
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final buttonFinder = find.byKey(const Key('app-bottom-nav-finder-button'));
    final button = tester.getRect(buttonFinder);
    final bar = tester.getRect(find.byKey(const Key('app-bottom-nav-bar')));
    final labelFinder = find.text('Tagme3a');
    final label = tester.getRect(labelFinder);
    final labelText = tester.widget<Text>(labelFinder);
    final container = tester.widget<Container>(buttonFinder);
    final decoration = container.decoration! as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;
    final selectedPill = tester.widget<DecoratedBox>(
      find.byKey(const Key('app-bottom-nav-island')),
    );

    expect(find.text('Tagme3a'), findsOneWidget);
    expect(labelText.style?.fontFamily, AppTheme.fontFamily);
    expect(labelText.style?.fontSize, 14);
    expect(labelText.style?.fontWeight, FontWeight.w700);
    expect(button.width, closeTo(64, 0.5));
    expect(button.height, closeTo(64, 0.5));
    expect(button.center.dy, closeTo(bar.top, 0.5));
    expect(label.top, greaterThan(button.bottom));
    expect(label.center.dx, closeTo(button.center.dx, 0.5));
    expect(decoration.borderRadius, BorderRadius.circular(22));
    expect(gradient.colors, const [Color(0xFFD8FF33), Color(0xFFB4E615)]);
    expect(
      (selectedPill.decoration as BoxDecoration).color,
      const Color(0xFF2563EB),
    );
    expect(
      tester
          .widget<Icon>(find.byKey(const Key('app-bottom-nav-icon-home')))
          .color,
      Colors.white,
    );

    final gesture = await tester.startGesture(button.center);
    await tester.pump(const Duration(milliseconds: 240));
    expect(
      tester
          .widget<AnimatedScale>(
            find.byKey(const Key('app-bottom-nav-finder-scale')),
          )
          .scale,
      lessThan(1),
    );
    await gesture.cancel();
    await tester.pumpAndSettle();
  });

  testWidgets('selection island stays centered over every tab at any width', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const tabKeys = ['home', 'store', 'builds', 'account'];
    for (final configuration in [
      (size: const Size(360, 800), locale: const Locale('en')),
      (size: const Size(430, 932), locale: const Locale('ar', 'EG')),
    ]) {
      await tester.binding.setSurfaceSize(configuration.size);
      var selectedIndex = 0;

      await tester.pumpWidget(
        MaterialApp(
          locale: configuration.locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: AppBottomNav(
                selectedIndex: selectedIndex,
                onSelected: (index) => setState(() => selectedIndex = index),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final tabCenters = tabKeys
          .map(
            (tab) => tester
                .getRect(find.byKey(Key('app-bottom-nav-tab-$tab')))
                .center
                .dx,
          )
          .toList();
      expect(tabCenters[0], lessThan(tabCenters[1]));
      expect(tabCenters[1], lessThan(tabCenters[2]));
      expect(tabCenters[2], lessThan(tabCenters[3]));

      for (var index = 0; index < 4; index++) {
        final tabKey = tabKeys[index];
        await tester.tap(find.byKey(Key('app-bottom-nav-tab-$tabKey')));
        await tester.pumpAndSettle();

        final island = tester.getRect(
          find.byKey(const Key('app-bottom-nav-island')),
        );
        final icon = tester.getRect(
          find.byKey(Key('app-bottom-nav-icon-$tabKey')),
        );

        expect(island.center.dx, closeTo(icon.center.dx, 0.5));
        expect(island.center.dy, closeTo(icon.center.dy, 0.5));
      }
    }
  });

  testWidgets(
    'selection island passes behind Finder label without crossing its button',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(430, 932));
      var selectedIndex = 1;
      late ValueChanged<int> selectTab;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StatefulBuilder(
            builder: (context, setState) {
              selectTab = (index) => setState(() => selectedIndex = index);
              return Scaffold(
                body: const SizedBox.expand(),
                bottomNavigationBar: AppBottomNav(
                  selectedIndex: selectedIndex,
                  onSelected: selectTab,
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final finderButton = tester.getRect(
        find.byKey(const Key('app-bottom-nav-finder-button')),
      );
      final finderLabel = tester.getRect(find.text('Tagme3a'));
      final bar = tester.getRect(find.byKey(const Key('app-bottom-nav-bar')));
      selectTab(2);
      await tester.pump();
      var previousIsland = tester.getRect(
        find.byKey(const Key('app-bottom-nav-island')),
      );
      Rect? peakIsland;
      for (var frame = 0; frame < 23; frame++) {
        await tester.pump(const Duration(milliseconds: 20));
        final island = tester.getRect(
          find.byKey(const Key('app-bottom-nav-island')),
        );
        expect(island.overlaps(finderButton), isFalse);
        final crossesButtonColumn =
            island.left < finderButton.right &&
            island.right > finderButton.left;
        if (crossesButtonColumn) {
          expect(island.top, greaterThanOrEqualTo(finderButton.bottom + 8));
        }
        expect(island.top, greaterThanOrEqualTo(bar.top));
        expect(island.bottom, lessThanOrEqualTo(bar.bottom));
        expect((island.center - previousIsland.center).distance, lessThan(30));
        if (frame == 11) peakIsland = island;
        previousIsland = island;
      }

      expect(peakIsland, isNotNull);
      expect(peakIsland!.width, greaterThan(56));
      expect(peakIsland.height, lessThan(36));
      expect(peakIsland.overlaps(finderLabel), isTrue);
      expect(
        find.byKey(const Key('app-bottom-nav-selection-clip')),
        findsOneWidget,
      );
    },
  );
}
