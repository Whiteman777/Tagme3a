import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/features/splash/presentation/pages/splash_page.dart';
import 'package:tagme3a/l10n/app_localizations.dart';

void main() {
  testWidgets('splash brand is centered in a full-width launch surface', (
    tester,
  ) async {
    const viewport = Size(390, 844);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(viewport);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SplashPage(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    final background = tester.getRect(
      find.byKey(const Key('splash-background')),
    );
    final content = tester.getRect(
      find.byKey(const Key('splash-content-area')),
    );
    final brand = tester.getRect(find.byKey(const Key('splash-brand-content')));

    expect(
      find.byWidgetPredicate((widget) {
        if (widget is! Image) return false;
        final image = widget.image;
        return image is AssetImage &&
            image.assetName == 'docs/tagme3a_logo.png';
      }),
      findsOneWidget,
    );
    expect(background.left, closeTo(0, 0.5));
    expect(background.width, closeTo(viewport.width, 0.5));
    expect(brand.center.dx, closeTo(content.center.dx, 0.5));
    expect(brand.center.dy, closeTo(content.center.dy, 0.5));
  });
}
