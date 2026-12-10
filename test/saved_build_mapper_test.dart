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
          {
            'slot': 'case',
            'product_id': 14,
            'name': 'A31 Plus',
            'brand': 'ASUS',
            'price_egp': 5000,
            'image_url': 'https://images.example.test/a31.jpg',
          },
        ],
      },
    );

    final parts = restoreSavedDesktopBuild(recommendation, const {});

    expect(
      parts.keys,
      containsAll([ComponentSlot.cpu, ComponentSlot.psu, ComponentSlot.pcCase]),
    );
    expect(parts[ComponentSlot.cpu]?.name, 'Ryzen 5 7600');
    expect(parts[ComponentSlot.cpu]?.backendId, 12);
    expect(parts[ComponentSlot.psu]?.wattage, 750);
    expect(
      parts[ComponentSlot.pcCase]?.imageUrl,
      'https://images.example.test/a31.jpg',
    );
    expect(parts[ComponentSlot.cpu]?.compatible, isTrue);
  });

  test('restores saved power specs and reference GPU draw', () {
    final recommendation = SavedRecommendation(
      id: 'build-power',
      name: 'Power-aware build',
      kind: 'desktop',
      createdAt: DateTime(2026),
      payload: {
        'compatible': true,
        'components': [
          {
            'slot': 'gpu',
            'product_id': 21,
            'name': 'Radeon RX 9070',
            'brand': 'AMD',
            'price_egp': 25000,
            'specs': {'tdp_reference_w': 220, 'minimum_psu_w': 650},
          },
          {
            'slot': 'psu',
            'product_id': 22,
            'name': 'Power supply',
            'brand': 'Test',
            'price_egp': 5000,
            'specs': {'power_w': 600},
          },
        ],
      },
    );

    final parts = restoreSavedDesktopBuild(recommendation, const {});

    expect(parts[ComponentSlot.gpu]?.powerDraw, 220);
    expect(parts[ComponentSlot.gpu]?.minimumPsuW, 650);
    expect(parts[ComponentSlot.psu]?.wattage, 600);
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

  test('matches API product IDs to catalog parts keyed by slug', () {
    const option = BuildPart(
      id: 'amd-ryzen-5-7600',
      backendId: 12,
      slot: ComponentSlot.cpu,
      name: 'Ryzen 5 7600',
      brand: 'AMD',
      specLine: 'AM5',
      price: 9000,
      stores: 1,
      powerDraw: 65,
      specs: {'socket': 'AM5', 'tdp': '65 W'},
    );
    final recommendation = SavedRecommendation(
      id: '42',
      name: 'Gaming build',
      kind: 'desktop',
      createdAt: DateTime(2026),
      payload: {
        'product_ids': [12],
      },
    );

    final parts = restoreSavedDesktopBuild(recommendation, {
      ComponentSlot.cpu: [option],
    });

    expect(parts[ComponentSlot.cpu], option);
    expect(parts[ComponentSlot.cpu]?.specs['socket'], 'AM5');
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
