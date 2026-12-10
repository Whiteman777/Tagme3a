import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/pc_build.dart';
import 'package:tagme3a/features/builder/domain/services/build_calculator.dart';

BuildPart _part({
  required ComponentSlot slot,
  required String id,
  required int price,
  String? name,
  int powerDraw = 0,
  int? wattage,
  int? minimumPsuW,
  Map<String, String> specs = const {},
}) {
  return BuildPart(
    id: id,
    slot: slot,
    name: name ?? id,
    brand: 'Test',
    specLine: 'spec',
    price: price,
    stores: 3,
    powerDraw: powerDraw,
    wattage: wattage,
    minimumPsuW: minimumPsuW,
    specs: specs,
  );
}

void main() {
  group('BuildCalculator', () {
    const calculator = BuildCalculator();

    test(
      'uses the same wattage aliases and defaults for every part source',
      () {
        expect(
          estimatedPartPowerDraw(ComponentSlot.cpu, const {
            'power_draw_w': '95 W',
          }),
          95,
        );
        expect(
          estimatedPartPowerDraw(ComponentSlot.gpu, const {
            'tdp_reference_w': '220 W',
            'power_draw': '250 W',
          }),
          250,
        );
        expect(
          estimatedPartPowerDraw(ComponentSlot.motherboard, const {
            'tdp_reference_w': '80 W',
            'power_draw_w': '45 W',
          }),
          45,
        );
        expect(
          estimatedPartPowerDraw(ComponentSlot.gpu, const {
            'tdp_reference_w': '220 W',
          }),
          220,
        );
        expect(estimatedPartPowerDraw(ComponentSlot.storage, const {}), 8);
        expect(
          estimatedPartPowerDraw(ComponentSlot.psu, const {'wattage': '850 W'}),
          0,
        );
      },
    );

    test('accepts power draw aliases as complete CPU and GPU data', () {
      final build = calculator.recalculate({
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'cpu',
          price: 10000,
          powerDraw: 65,
          specs: const {'power_draw': '65 W'},
        ),
        ComponentSlot.gpu: _part(
          slot: ComponentSlot.gpu,
          id: 'gpu',
          price: 20000,
          powerDraw: 220,
          specs: const {'power': '220 W'},
        ),
        ComponentSlot.psu: _part(
          slot: ComponentSlot.psu,
          id: 'psu650',
          price: 5000,
          wattage: 650,
        ),
      });

      expect(
        build.warnings.map((warning) => warning.id),
        isNot(contains('POWER_ESTIMATE_INCOMPLETE')),
      );
    });

    test('flags an underpowered PSU and reports estimated wattage', () {
      final build = calculator.recalculate({
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'cpu',
          price: 19450,
          powerDraw: 125,
          specs: const {'tdp': '125 W'},
        ),
        ComponentSlot.gpu: _part(
          slot: ComponentSlot.gpu,
          id: 'gpu',
          price: 41200,
          powerDraw: 285,
          specs: const {'tdp': '285 W'},
        ),
        ComponentSlot.psu: _part(
          slot: ComponentSlot.psu,
          id: 'psu600',
          price: 4250,
          wattage: 600,
        ),
      });

      expect(build.psuWatts, 600);
      expect(build.estimatedWatts, 75 + 125 + 285);
      expect(build.warnings, hasLength(1));
      expect(build.warnings.single.id, 'PSU_UNDERSIZED');
      expect(build.warnings.single.fixPartId, 'psu-rm850x');
      expect(build.compatibility, 80);
      expect(build.isBalanced, isFalse);
    });

    test('clears the warning when an 850W PSU is used', () {
      final build = calculator.recalculate({
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'cpu',
          price: 19450,
          powerDraw: 125,
          specs: const {'tdp': '125 W'},
        ),
        ComponentSlot.gpu: _part(
          slot: ComponentSlot.gpu,
          id: 'gpu',
          price: 41200,
          powerDraw: 250,
          specs: const {'tdp': '250 W'},
        ),
        ComponentSlot.psu: _part(
          slot: ComponentSlot.psu,
          id: 'psu850',
          price: 6950,
          wattage: 850,
        ),
      });

      expect(build.warnings, isEmpty);
      expect(build.compatibility, 100);
      expect(build.isBalanced, isFalse);
      expect(build.total, 19450 + 41200 + 6950);
    });

    test('uses reference GPU power without a compatibility warning', () {
      final parts = {
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'cpu',
          price: 10000,
          powerDraw: 65,
          specs: const {'tdp': '65 W'},
        ),
        ComponentSlot.gpu: _part(
          slot: ComponentSlot.gpu,
          id: 'gpu-reference',
          price: 20000,
          powerDraw: 220,
          specs: const {'tdp_reference_w': '220 W'},
        ),
        ComponentSlot.psu: _part(
          slot: ComponentSlot.psu,
          id: 'psu550',
          price: 5000,
          wattage: 550,
        ),
      };
      final build = calculator.recalculate(parts);

      expect(build.estimatedWatts, 75 + 65 + 220);
      expect(calculator.minimumRecommendedPsuW(parts), 500);
      expect(
        build.warnings.map((warning) => warning.id),
        isNot(contains('GPU_POWER_REFERENCE')),
      );
      expect(
        build.warnings.map((warning) => warning.id),
        isNot(contains('POWER_ESTIMATE_INCOMPLETE')),
      );
    });

    test('includes motherboard, RAM, cooler, and storage in PSU headroom', () {
      final parts = {
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'cpu',
          price: 10000,
          powerDraw: 65,
          specs: const {'tdp': '65 W'},
        ),
        ComponentSlot.motherboard: _part(
          slot: ComponentSlot.motherboard,
          id: 'board',
          price: 8000,
          powerDraw: 45,
        ),
        ComponentSlot.ram: _part(
          slot: ComponentSlot.ram,
          id: 'ram',
          price: 3000,
          powerDraw: 10,
        ),
        ComponentSlot.gpu: _part(
          slot: ComponentSlot.gpu,
          id: 'gpu-reference',
          price: 20000,
          powerDraw: 220,
          specs: const {'tdp_reference_w': '220 W'},
        ),
        ComponentSlot.pcCase: _part(
          slot: ComponentSlot.pcCase,
          id: 'case',
          price: 3000,
        ),
        ComponentSlot.cooler: _part(
          slot: ComponentSlot.cooler,
          id: 'cooler',
          price: 1000,
          powerDraw: 10,
        ),
        ComponentSlot.storage: _part(
          slot: ComponentSlot.storage,
          id: 'storage',
          price: 2500,
          powerDraw: 8,
        ),
        ComponentSlot.psu: _part(
          slot: ComponentSlot.psu,
          id: 'psu550',
          price: 2500,
          wattage: 550,
        ),
      };

      final underpowered = calculator.recalculate(parts);
      final adequatelyPowered = calculator.recalculate({
        ...parts,
        ComponentSlot.psu: _part(
          slot: ComponentSlot.psu,
          id: 'psu600',
          price: 3000,
          wattage: 600,
        ),
      });

      expect(underpowered.estimatedWatts, 433);
      expect(calculator.minimumRecommendedPsuW(parts), 600);
      expect(
        underpowered.warnings.map((warning) => warning.id),
        contains('PSU_UNDERSIZED'),
      );
      expect(
        adequatelyPowered.warnings.map((warning) => warning.id),
        isNot(contains('PSU_UNDERSIZED')),
      );
    });

    test('asks for a PSU when none is selected', () {
      final build = calculator.recalculate({
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'cpu',
          price: 19450,
          powerDraw: 125,
        ),
      });

      expect(build.psuWatts, 0);
      expect(build.warnings, hasLength(1));
      expect(build.warnings.single.id, 'psu-missing');
      expect(build.compatibility, 98);
    });

    test(
      'uses the GPU manufacturer PSU minimum instead of the generic fallback',
      () {
        final build = calculator.recalculate({
          ComponentSlot.gpu: _part(
            slot: ComponentSlot.gpu,
            id: 'rtx-3050',
            price: 16000,
            powerDraw: 70,
            minimumPsuW: 300,
          ),
          ComponentSlot.psu: _part(
            slot: ComponentSlot.psu,
            id: 'psu650',
            price: 4250,
            wattage: 650,
          ),
        });

        expect(build.estimatedWatts, 75 + 70);
        expect(build.warnings, isEmpty);
      },
    );

    test('rejects AM4 or Intel CPUs on an AM5 motherboard', () {
      for (final (cpuSocket, expected) in [
        ('AM4', 'CPU_SOCKET_MISMATCH'),
        ('LGA1700', 'CPU_SOCKET_MISMATCH'),
      ]) {
        final build = calculator.recalculate({
          ComponentSlot.cpu: _part(
            slot: ComponentSlot.cpu,
            id: 'cpu-$cpuSocket',
            price: 10000,
            specs: {'socket': cpuSocket},
          ),
          ComponentSlot.motherboard: _part(
            slot: ComponentSlot.motherboard,
            id: 'am5-board',
            price: 8000,
            specs: const {'socket': 'Socket AM5'},
          ),
        });

        expect(build.warnings.map((warning) => warning.id), contains(expected));
        expect(build.compatibility, lessThan(100));
      }
    });

    test('rejects incompatible DDR memory and CPU memory support', () {
      final build = calculator.recalculate({
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'cpu-ddr4',
          price: 10000,
          specs: const {'memory_type': 'DDR4'},
        ),
        ComponentSlot.motherboard: _part(
          slot: ComponentSlot.motherboard,
          id: 'board-ddr5',
          price: 8000,
          specs: const {'memory': 'DDR5'},
        ),
        ComponentSlot.ram: _part(
          slot: ComponentSlot.ram,
          id: 'ram-ddr4',
          price: 2000,
          specs: const {'type': 'DDR4'},
        ),
      });

      expect(
        build.warnings.map((warning) => warning.id),
        containsAll(['CPU_MEMORY_MISMATCH', 'RAM_TYPE_MISMATCH']),
      );
    });

    test('checks motherboard fit and GPU length against the case', () {
      final build = calculator.recalculate({
        ComponentSlot.motherboard: _part(
          slot: ComponentSlot.motherboard,
          id: 'atx-board',
          price: 8000,
          specs: const {'form_factor': 'ATX'},
        ),
        ComponentSlot.gpu: _part(
          slot: ComponentSlot.gpu,
          id: 'long-gpu',
          price: 20000,
          specs: const {'length_mm': '320 mm'},
        ),
        ComponentSlot.pcCase: _part(
          slot: ComponentSlot.pcCase,
          id: 'small-case',
          price: 3000,
          specs: const {
            'supported_form_factors': 'ITX, MATX',
            'max_gpu_mm': '300',
          },
        ),
      });

      expect(
        build.warnings.map((warning) => warning.id),
        containsAll(['CASE_FORM_FACTOR_MISMATCH', 'GPU_TOO_LONG']),
      );
    });

    test('infers motherboard and case fit from explicit model names', () {
      final microAtxBuild = calculator.recalculate({
        ComponentSlot.motherboard: _part(
          slot: ComponentSlot.motherboard,
          id: 'b760m-board',
          name: 'MSI PRO B760M-E DDR4 Motherboard',
          price: 8000,
          specs: const {'socket': 'LGA1700', 'memory': 'DDR4'},
        ),
        ComponentSlot.pcCase: _part(
          slot: ComponentSlot.pcCase,
          id: 'd275m-case',
          name: 'DarkFlash D275M M-ATX Case',
          price: 3000,
          specs: const {'form_factor': 'ATX'},
        ),
      });

      expect(
        microAtxBuild.warnings.map((warning) => warning.id),
        isNot(contains('MOTHERBOARD_FORM_FACTOR_UNKNOWN')),
      );
      expect(
        microAtxBuild.warnings.map((warning) => warning.id),
        isNot(contains('CASE_FORM_FACTOR_MISMATCH')),
      );

      final atxBuild = calculator.recalculate({
        ComponentSlot.motherboard: _part(
          slot: ComponentSlot.motherboard,
          id: 'atx-board',
          name: 'ASUS Z790 ATX Motherboard',
          price: 12000,
          specs: const {'form_factor': 'ATX'},
        ),
        ComponentSlot.pcCase: _part(
          slot: ComponentSlot.pcCase,
          id: 'd275m-case',
          name: 'DarkFlash D275M M-ATX Case',
          price: 3000,
          specs: const {'form_factor': 'ATX'},
        ),
      });

      expect(
        atxBuild.warnings.map((warning) => warning.id),
        contains('CASE_FORM_FACTOR_MISMATCH'),
      );
    });

    test('checks cooler socket, case clearance, and CPU cooling capacity', () {
      final build = calculator.recalculate({
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'am5-cpu',
          price: 10000,
          specs: const {'socket': 'AM5', 'tdp': '170 W'},
        ),
        ComponentSlot.pcCase: _part(
          slot: ComponentSlot.pcCase,
          id: 'short-case',
          price: 3000,
          specs: const {'max_cooler_mm': '155'},
        ),
        ComponentSlot.cooler: _part(
          slot: ComponentSlot.cooler,
          id: 'small-cooler',
          price: 1500,
          specs: const {
            'sockets': 'LGA1700,LGA1200',
            'height_mm': '160',
            'tdp_rating': '150 W',
          },
        ),
      });

      expect(
        build.warnings.map((warning) => warning.id),
        containsAll([
          'COOLER_SOCKET_MISMATCH',
          'COOLER_TOO_TALL',
          'COOLER_UNDERSIZED',
        ]),
      );
    });

    test('checks NVMe and SATA storage against motherboard ports', () {
      final nvmeBuild = calculator.recalculate({
        ComponentSlot.motherboard: _part(
          slot: ComponentSlot.motherboard,
          id: 'no-m2-board',
          price: 5000,
          specs: const {'m2_slots': '0'},
        ),
        ComponentSlot.storage: _part(
          slot: ComponentSlot.storage,
          id: 'nvme',
          price: 3000,
          specs: const {'interface': 'M.2 NVMe'},
        ),
      });
      final sataBuild = calculator.recalculate({
        ComponentSlot.motherboard: _part(
          slot: ComponentSlot.motherboard,
          id: 'no-sata-board',
          price: 5000,
          specs: const {'sata_ports': '0'},
        ),
        ComponentSlot.storage: _part(
          slot: ComponentSlot.storage,
          id: 'sata',
          price: 3000,
          specs: const {'interface': 'SATA III'},
        ),
      });

      expect(
        nvmeBuild.warnings.map((warning) => warning.id),
        contains('STORAGE_NO_M2'),
      );
      expect(
        sataBuild.warnings.map((warning) => warning.id),
        contains('STORAGE_NO_SATA'),
      );
    });

    test('checks explicit GPU power-connector requirements', () {
      final build = calculator.recalculate({
        ComponentSlot.gpu: _part(
          slot: ComponentSlot.gpu,
          id: 'gpu-2x8',
          price: 20000,
          powerDraw: 250,
          specs: const {'required_power_connectors': '2 x 8-pin'},
        ),
        ComponentSlot.psu: _part(
          slot: ComponentSlot.psu,
          id: 'psu-1x8',
          price: 5000,
          wattage: 850,
          specs: const {'pcie_connectors': '1 x 6+2-pin'},
        ),
      });

      expect(
        build.warnings.map((warning) => warning.id),
        contains('PSU_CONNECTOR_MISMATCH'),
      );
    });

    test('reports unknown fit data instead of treating it as compatible', () {
      final build = calculator.recalculate({
        ComponentSlot.cpu: _part(
          slot: ComponentSlot.cpu,
          id: 'cpu-without-socket',
          price: 10000,
        ),
        ComponentSlot.motherboard: _part(
          slot: ComponentSlot.motherboard,
          id: 'board-without-socket',
          price: 8000,
        ),
      });

      expect(
        build.warnings.map((warning) => warning.id),
        contains('CPU_SOCKET_UNKNOWN'),
      );
      expect(build.compatibility, lessThan(100));
    });
  });
}
