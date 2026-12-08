import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/pc_build.dart';
import 'package:tagme3a/features/saved_builds/domain/saved_build.dart';
import 'package:tagme3a/features/saved_builds/domain/saved_build_mapper.dart';

void main() {
  test('restores saved desktop parts from the saved component snapshot', () {
    final recommendation = SavedRecommendation(
      id: 'build-1',
      name: 'Gaming build',
      kind: 'desktop',
      createdAt: DateTime(2026),
      payload: {
        'compatible': true,
        'components': [
          {
            'slot': 'cpu',
            'product_id': 12,
            'name': 'Ryzen 5 7600',
            'brand': 'AMD',
            'model': 'AM5',
            'price_egp': 9000,
          },
          {
            'slot': 'psu',
            'product_id': 13,
            'name': 'Prime 750W PSU',
            'brand': 'ASUS',
            'price_egp': 4500,
          },
        ],
      },
    );

    final parts = restoreSavedDesktopBuild(recommendation, const {});

    expect(parts.keys, containsAll([ComponentSlot.cpu, ComponentSlot.psu]));
    expect(parts[ComponentSlot.cpu]?.name, 'Ryzen 5 7600');
    expect(parts[ComponentSlot.psu]?.wattage, 750);
    expect(parts[ComponentSlot.cpu]?.compatible, isTrue);
  });

  test('restores legacy saved product ids from current builder options', () {
    const option = BuildPart(
      id: '12',
      slot: ComponentSlot.cpu,
      name: 'Ryzen 5 7600',
      brand: 'AMD',
      specLine: 'AM5',
      price: 9000,
      stores: 1,
      powerDraw: 125,
    );
    final recommendation = SavedRecommendation(
      id: 'desktop-old',
      name: 'Older build',
      kind: 'desktop',
      createdAt: DateTime(2026),
      payload: {
        'product_ids': [12],
      },
    );

    final parts = restoreSavedDesktopBuild(recommendation, {
      ComponentSlot.cpu: [option],
    });

    expect(parts, {ComponentSlot.cpu: option});
  });

  test('prefers updated product IDs over an old component snapshot', () {
    const oldGpu = BuildPart(
      id: '12',
      slot: ComponentSlot.gpu,
      name: 'Old GPU',
      brand: 'Brand',
      specLine: '',
      price: 1000,
      stores: 1,
      powerDraw: 100,
    );
    const newGpu = BuildPart(
      id: '14',
      slot: ComponentSlot.gpu,
      name: 'New GPU',
      brand: 'Brand',
      specLine: '',
      price: 2000,
      stores: 1,
      powerDraw: 150,
    );
    final recommendation = SavedRecommendation(
      id: '42',
      name: 'Updated build',
      kind: 'desktop',
      createdAt: DateTime(2026),
      payload: {
        'product_ids': [14],
        'components': [
          {
            'slot': 'gpu',
            'product_id': 12,
            'name': 'Old GPU',
            'brand': 'Brand',
            'price_egp': 1000,
          },
        ],
      },
    );

    final parts = restoreSavedDesktopBuild(recommendation, {
      ComponentSlot.gpu: [oldGpu, newGpu],
    });

    expect(parts[ComponentSlot.gpu]?.id, '14');
  });
}
