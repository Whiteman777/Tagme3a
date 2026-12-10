import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/pc_build.dart';
import 'package:tagme3a/features/builder/data/datasources/builder_data_source.dart';
import 'package:tagme3a/features/builder/domain/services/build_calculator.dart';

void main() {
  test('bundled starter build has enough PSU wattage for its parts', () async {
    const calculator = BuildCalculator();
    final seed = await BuilderMockDataSource().fetchInitialBuild();
    final build = calculator.recalculate(seed.parts);
    final psu = build.parts[ComponentSlot.psu];

    expect(psu, isNotNull);
    expect(
      psu!.wattage,
      greaterThanOrEqualTo(calculator.minimumRecommendedPsuW(build.parts)),
    );
    expect(
      build.warnings.map((warning) => warning.id),
      isNot(contains('PSU_UNDERSIZED')),
    );
  });
}
