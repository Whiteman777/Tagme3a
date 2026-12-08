import '../../../../core/domain/entities/pc_build.dart';
import 'build_calculator.dart';

class BuildRecommender {
  const BuildRecommender({this._calculator = const BuildCalculator()});

  final BuildCalculator _calculator;

  Map<ComponentSlot, List<BuildPart>> optionsForBuild({
    required Map<ComponentSlot, List<BuildPart>> options,
    required Map<ComponentSlot, BuildPart> selectedParts,
  }) {
    return Map.unmodifiable({
      for (final slot in ComponentSlot.values)
        slot: _rankedOptions(
          slot,
          options[slot] ?? const <BuildPart>[],
          selectedParts,
        ),
    });
  }

  BuildPart? replacementForWarning({
    required BuildWarning warning,
    required Map<ComponentSlot, BuildPart> selectedParts,
    required Map<ComponentSlot, List<BuildPart>> options,
  }) {
    if (warning.severity != BuildIssueSeverity.error) return null;
    final slot = _replacementSlot(warning.id);
    if (slot == null) return null;

    final candidates = options[slot] ?? const <BuildPart>[];
    final compatible = candidates.where((candidate) {
      if (!candidate.compatible || selectedParts[slot]?.id == candidate.id) {
        return false;
      }
      final trial = Map<ComponentSlot, BuildPart>.from(selectedParts)
        ..[slot] = candidate;
      return !_calculator
          .recalculate(trial)
          .warnings
          .any((issue) => issue.id == warning.id);
    }).toList();
    if (compatible.isEmpty) return null;

    compatible.sort((a, b) {
      final aScore = _score(a, slot, selectedParts);
      final bScore = _score(b, slot, selectedParts);
      final score = _compareScores(aScore, bScore);
      return score != 0 ? score : _compareByBuildQuality(a, b);
    });
    return compatible.first.copyWith(recommended: true);
  }

  List<BuildPart> _rankedOptions(
    ComponentSlot slot,
    List<BuildPart> candidates,
    Map<ComponentSlot, BuildPart> selectedParts,
  ) {
    if (candidates.isEmpty) return const [];
    final hasContext = selectedParts.keys.any((selected) => selected != slot);
    if (!hasContext) return List.unmodifiable(candidates);

    final ranked = [...candidates]
      ..sort((a, b) {
        final aScore = _score(a, slot, selectedParts);
        final bScore = _score(b, slot, selectedParts);
        final score = _compareScores(aScore, bScore);
        if (score != 0) return score;
        return _compareByBuildQuality(a, b);
      });
    final recommendationId = ranked.first.id;
    return List.unmodifiable([
      ranked.first.copyWith(recommended: true),
      for (final part in candidates)
        if (part.id != recommendationId) part.copyWith(recommended: false),
    ]);
  }

  _BuildScore _score(
    BuildPart candidate,
    ComponentSlot slot,
    Map<ComponentSlot, BuildPart> selectedParts,
  ) {
    final trial = Map<ComponentSlot, BuildPart>.from(selectedParts)
      ..[slot] = candidate;
    final warnings = _calculator.recalculate(trial).warnings;
    return _BuildScore(
      errors: warnings
          .where((issue) => issue.severity == BuildIssueSeverity.error)
          .length,
      warnings: warnings
          .where((issue) => issue.severity == BuildIssueSeverity.warning)
          .length,
    );
  }

  int _compareByBuildQuality(BuildPart a, BuildPart b) {
    final availability = (b.compatible ? 1 : 0).compareTo(a.compatible ? 1 : 0);
    if (availability != 0) return availability;
    final stores = b.stores.compareTo(a.stores);
    if (stores != 0) return stores;
    final price = a.price.compareTo(b.price);
    if (price != 0) return price;
    return (b.recommended ? 1 : 0).compareTo(a.recommended ? 1 : 0);
  }

  int _compareScores(_BuildScore a, _BuildScore b) {
    final errors = a.errors.compareTo(b.errors);
    return errors != 0 ? errors : a.warnings.compareTo(b.warnings);
  }

  ComponentSlot? _replacementSlot(String warningId) => switch (warningId) {
    'CPU_SOCKET_MISMATCH' || 'CPU_MEMORY_MISMATCH' => ComponentSlot.motherboard,
    'RAM_TYPE_MISMATCH' => ComponentSlot.ram,
    'CASE_FORM_FACTOR_MISMATCH' || 'GPU_TOO_LONG' => ComponentSlot.pcCase,
    'COOLER_SOCKET_MISMATCH' ||
    'COOLER_TOO_TALL' ||
    'COOLER_UNDERSIZED' => ComponentSlot.cooler,
    'STORAGE_NO_M2' || 'STORAGE_NO_SATA' => ComponentSlot.storage,
    'PSU_UNDERSIZED' || 'PSU_CONNECTOR_MISMATCH' => ComponentSlot.psu,
    _ => null,
  };
}

class _BuildScore {
  const _BuildScore({required this.errors, required this.warnings});

  final int errors;
  final int warnings;
}
