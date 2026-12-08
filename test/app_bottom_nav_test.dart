import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/features/navigation/presentation/widgets/app_bottom_nav.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

void main() {
  testWidgets('selection island stays centered over every tab at any width', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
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

      for (var index = 0; index < 4; index++) {
        await tester.tap(find.byKey(Key('app-bottom-nav-tab-$index')));
        await tester.pumpAndSettle();

        final island = tester.getRect(
          find.byKey(const Key('app-bottom-nav-island')),
        );
        final icon = tester.getRect(
          find.byKey(Key('app-bottom-nav-icon-$index')),
        );

        expect(island.center.dx, closeTo(icon.center.dx, 0.5));
        expect(island.center.dy, closeTo(icon.center.dy, 0.5));
      }
    }
  });

  testWidgets(
    'selection island expands behind Finder from Store to My builds',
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
      selectTab(2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final island = tester.getRect(
        find.byKey(const Key('app-bottom-nav-island')),
      );
      expect(island.left, lessThan(finderButton.left));
      expect(island.right, greaterThan(finderButton.right));
      expect(island.top, lessThan(finderButton.top));
      expect(island.bottom, greaterThan(finderButton.bottom));
      expect(island.center.dy, closeTo(finderButton.center.dy, 0.5));
    },
  );
}
