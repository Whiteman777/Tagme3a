import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/app/app.dart';
import 'package:tagme3a/core/di/app_dependencies.dart';

void main() {
  testWidgets('boots into the Arabic home feed and navigates to the builder', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(Tagme3aApp(dependencies: AppDependencies.mock()));

    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pumpAndSettle();

    expect(find.text('صباح الخير، مصطفى'), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('ابدأ التجميعة الآن'), findsOneWidget);

    await tester.tap(find.text('جمّع جهازك').last);
    await tester.pumpAndSettle();

    expect(find.text('مساعد الاختيار'), findsOneWidget);
    expect(find.text('اختار جهازك المناسب'), findsOneWidget);
  });
}
