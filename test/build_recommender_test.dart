import 'package:flutter_test/flutter_test.dart';
import 'package:tagme3a/core/domain/entities/pc_build.dart';
import 'package:tagme3a/features/builder/domain/services/build_calculator.dart';
import 'package:tagme3a/features/builder/domain/services/build_recommender.dart';

BuildPart _part({
  required ComponentSlot slot,
  required String id,
  required String name,
  Map<String, String> specs = const {},
  bool recommended = false,
}) => BuildPart(
  id: id,
  slot: slot,
  name: name,
  brand: 'Test',
  specLine: name,
  price: 10000,
  stores: 1,
  powerDraw: 100,
  specs: specs,
  recommended: recommended,
);

void main() {
  const recommender = BuildRecommender();

  test('recommends a motherboard matching the selected CPU socket', () {
    final selectedCpu = _part(
      slot: ComponentSlot.cpu,
      id: 'cpu-am4',
      name: 'AM4 CPU',
      specs: const {'socket': 'AM4'},
    );
    final options = {
      ComponentSlot.motherboard: [
        _part(
          slot: ComponentSlot.motherboard,
          id: 'board-am5',
          name: 'AM5 board',
          specs: const {'socket': 'AM5'},
          recommended: true,
        ),
        _part(
          slot: ComponentSlot.motherboard,
          id: 'board-am4',
          name: 'AM4 board',
          specs: const {'socket': 'AM4'},
        ),
      ],
    };

    final ranked = recommender.optionsForBuild(
      options: options,
      selectedParts: {ComponentSlot.cpu: selectedCpu},
    );

    expect(
      ranked[ComponentSlot.motherboard]!
          .singleWhere((part) => part.recommended)
          .id,
      'board-am4',
    );
  });

  test('recommends a case with clearance for the selected GPU', () {
    final selectedGpu = _part(
      slot: ComponentSlot.gpu,
      id: 'gpu-long',
      name: 'Long GPU',
      specs: const {'length_mm': '320'},
    );
    final options = {
      ComponentSlot.pcCase: [
        _part(
          slot: ComponentSlot.pcCase,
          id: 'case-short',
          name: 'Short case',
          specs: const {'max_gpu_mm': '280'},
          recommended: true,
        ),
        _part(
          slot: ComponentSlot.pcCase,
          id: 'case-long',
          name: 'Long case',
          specs: const {'max_gpu_mm': '350'},
        ),
      ],
    };

    final ranked = recommender.optionsForBuild(
      options: options,
      selectedParts: {ComponentSlot.gpu: selectedGpu},
    );

    expect(
      ranked[ComponentSlot.pcCase]!.singleWhere((part) => part.recommended).id,
      'case-long',
    );
  });

  test('provides a replacement that resolves the compatibility error', () {
    final cpu = _part(
      slot: ComponentSlot.cpu,
      id: 'cpu-am4',
      name: 'AM4 CPU',
      specs: const {'socket': 'AM4'},
    );
    final currentBoard = _part(
      slot: ComponentSlot.motherboard,
      id: 'board-am5',
      name: 'AM5 board',
      specs: const {'socket': 'AM5'},
    );
    final replacementBoard = _part(
      slot: ComponentSlot.motherboard,
      id: 'board-am4',
      name: 'AM4 board',
      specs: const {'socket': 'AM4'},
    );
    const calculator = BuildCalculator();
    final build = calculator.recalculate({
      ComponentSlot.cpu: cpu,
      ComponentSlot.motherboard: currentBoard,
    });

    final replacement = recommender.replacementForWarning(
      warning: build.warnings.singleWhere(
        (warning) => warning.id == 'CPU_SOCKET_MISMATCH',
      ),
      selectedParts: build.parts,
      options: {
        ComponentSlot.motherboard: [currentBoard, replacementBoard],
      },
    );

    expect(replacement?.id, replacementBoard.id);
    final fixedBuild = calculator.recalculate({
      ...build.parts,
      ComponentSlot.motherboard: replacement!,
    });
    expect(
      fixedBuild.warnings.map((warning) => warning.id),
      isNot(contains('CPU_SOCKET_MISMATCH')),
    );
  });
}
