import 'dart:math' as math;

import '../../../../core/domain/entities/laptop.dart';
import '../../../../core/domain/entities/pc_build.dart';
import '../../../builder/domain/repositories/builder_repository.dart';
import '../../../builder/domain/services/build_calculator.dart';
import '../../../laptops/domain/repositories/laptops_repository.dart';
import '../../../laptops/domain/services/laptop_scorer.dart';
import '../../domain/entities/finder_request.dart';
import '../../domain/entities/finder_result.dart';
import '../../domain/repositories/finder_repository.dart';
import '../services/finder_api_client.dart';

/// Tries the FastAPI recommender first, then gracefully falls back to the
/// bundled demo catalogue so the app still works without a running backend.
class FinderRepositoryImpl implements FinderRepository {
  FinderRepositoryImpl({
    FinderApiClient? apiClient,
    required LaptopsRepository laptopsRepository,
    required BuilderRepository builderRepository,
  }) : _apiClient = apiClient ?? FinderApiClient(),
       _fallback = FinderLocalFallback(
         laptopsRepository: laptopsRepository,
         builderRepository: builderRepository,
       );

  final FinderApiClient _apiClient;
  final FinderLocalFallback _fallback;

  @override
  Future<FinderResult> find(FinderRequest request) async {
    try {
      // An empty list is still a valid backend answer, so it is returned as-is
      // instead of silently substituting demo data.
      return await _apiClient.recommend(request);
    } catch (_) {
      // Offline demo, backend not started, timeout or malformed payload.
      return _fallback.find(request);
    }
  }
}

/// Deterministic local recommender used when the backend is unreachable.
class FinderLocalFallback {
  FinderLocalFallback({
    required LaptopsRepository laptopsRepository,
    required BuilderRepository builderRepository,
    LaptopScorer scorer = const LaptopScorer(),
    BuildCalculator calculator = const BuildCalculator(),
  }) : _laptopsRepository = laptopsRepository,
       _builderRepository = builderRepository,
       _scorer = scorer,
       _calculator = calculator;

  final LaptopsRepository _laptopsRepository;
  final BuilderRepository _builderRepository;
  final LaptopScorer _scorer;
  final BuildCalculator _calculator;

  Future<FinderResult> find(FinderRequest request) async {
    final device = request.device ?? FinderDevice.desktop;
    return switch (device) {
      FinderDevice.laptop => _findLaptops(request),
      FinderDevice.desktop => _findBuilds(request),
    };
  }

  Future<FinderResult> _findLaptops(FinderRequest request) async {
    final all = await _laptopsRepository.getLaptops();
    final filtered = _applyLaptopPreferences(all, request);
    final ranked = _scorer.rank(
      laptops: filtered,
      useCase: request.primaryUseCase.toLaptopUseCase(),
      budget: request.budget,
      localOnly: request.wantsLocalStock,
    );

    // If the strict budget left nothing, show the closest options with a
    // transparent over-budget warning instead of a dead end.
    final effective = ranked.isNotEmpty
        ? ranked
        : _scorer
              .rank(
                laptops: filtered,
                useCase: request.primaryUseCase.toLaptopUseCase(),
                budget: 1 << 30,
                localOnly: request.wantsLocalStock,
              )
              .map(
                (row) => LaptopRecommendation(
                  laptop: row.laptop,
                  matchPercent: row.matchPercent,
                  reasons: row.reasons,
                ),
              )
              .toList(growable: false);

    final laptops = effective
        .take(3)
        .map((row) {
          final laptop = row.laptop;
          final warnings = <String>[
            if (laptop.price > request.budget)
              'أعلى من ميزانيتك بـ ${_formatNumber(laptop.price - request.budget)} ج.م',
            if (!laptop.inStock) 'غير متوفر محلياً حالياً',
          ];
          return FinderLaptop(
            id: laptop.id,
            name: laptop.name,
            brand: laptop.brand,
            priceEgp: laptop.price,
            score: row.matchPercent.toDouble(),
            specs: [laptop.processor, laptop.gpu, laptop.ram, laptop.storage],
            reasons: row.reasons,
            warnings: warnings,
          );
        })
        .toList(growable: false);

    return FinderResult(
      request: request,
      laptops: laptops,
      fromBackend: false,
      notice: 'تعذر الوصول للخادم — دي ترشيحات محلية تقريبية.',
    );
  }

  Future<FinderResult> _findBuilds(FinderRequest request) async {
    final options = await _builderRepository.getOptions();

    final valueBuild = _composeBuild(
      options: options,
      budget: request.budget,
      performance: false,
    );
    final performanceBuild = _composeBuild(
      options: options,
      budget: request.budget,
      performance: true,
    );

    final builds = <FinderBuild>[];
    if (valueBuild != null) builds.add(valueBuild);
    if (performanceBuild != null &&
        !_sameParts(valueBuild, performanceBuild) &&
        (valueBuild == null ||
            performanceBuild.totalEgp <= request.budget * 1.2)) {
      builds.add(performanceBuild);
    }

    return FinderResult(
      request: request,
      builds: builds,
      fromBackend: false,
      notice: 'تعذر الوصول للخادم — دي تجميعة محلية تقريبية.',
    );
  }

  List<Laptop> _applyLaptopPreferences(
    List<Laptop> laptops,
    FinderRequest request,
  ) {
    var result = laptops.toList();

    if (request.brand != null) {
      final brand = request.brand!.toLowerCase();
      final branded = result
          .where((laptop) => laptop.brand.toLowerCase() == brand)
          .toList();
      if (branded.isNotEmpty) result = branded;
    }

    final ramGb = request.ramGb;
    if (ramGb != null) {
      final matching = result.where((laptop) {
        final laptopRam = _numericSize(laptop.ram);
        return laptopRam == null || laptopRam >= ramGb;
      }).toList();
      if (matching.isNotEmpty) result = matching;
    }

    final storageGb = request.storageGb;
    if (storageGb != null) {
      final matching = result.where((laptop) {
        final laptopStorage = _numericSize(laptop.storage);
        return laptopStorage == null || laptopStorage >= storageGb;
      }).toList();
      if (matching.isNotEmpty) result = matching;
    }

    return result;
  }

  /// Picks parts in priority order and keeps the result inside the budget when
  /// possible. `performance` prefers the recommended/highest tier part.
  FinderBuild? _composeBuild({
    required Map<ComponentSlot, List<BuildPart>> options,
    required int budget,
    required bool performance,
  }) {
    List<BuildPart> available(ComponentSlot slot) {
      final list = options[slot];
      if (list == null || list.isEmpty) return const [];
      final sorted = list.toList()..sort((a, b) => a.price.compareTo(b.price));
      return sorted;
    }

    final picks = <ComponentSlot, BuildPart>{};

    for (final slot in const [
      ComponentSlot.cpu,
      ComponentSlot.motherboard,
      ComponentSlot.ram,
      ComponentSlot.storage,
      ComponentSlot.pcCase,
      ComponentSlot.cooler,
    ]) {
      final list = available(slot);
      if (list.isEmpty) continue;
      picks[slot] = performance ? list.last : list.first;
    }

    final gpus = available(ComponentSlot.gpu);
    if (gpus.isEmpty) return null;

    final withoutGpu = picks.values.fold<int>(
      0,
      (sum, part) => sum + part.price,
    );
    final gpuBudget = math.max(0, budget - withoutGpu);
    final fitting = gpus.where((gpu) => gpu.price <= gpuBudget).toList();
    picks[ComponentSlot.gpu] = fitting.isNotEmpty ? fitting.last : gpus.first;

    final psus = available(ComponentSlot.psu);
    if (psus.isEmpty) return null;

    // Size the PSU against the actual load with ~35% headroom.
    final withoutPsu = Map<ComponentSlot, BuildPart>.from(picks);
    final loadW = _calculator.recalculate(withoutPsu).estimatedWatts;
    final requiredW = ((loadW * 1.35) / 50).ceil() * 50;

    final sized = psus.where((psu) => (psu.wattage ?? 0) >= requiredW).toList();
    picks[ComponentSlot.psu] = sized.isNotEmpty
        ? sized.first
        : psus.reduce((a, b) => (a.wattage ?? 0) >= (b.wattage ?? 0) ? a : b);

    final build = _calculator.recalculate(picks);
    final overBudget = math.max(0, build.total - budget);

    final requiredSlots = const [
      ComponentSlot.cpu,
      ComponentSlot.motherboard,
      ComponentSlot.gpu,
      ComponentSlot.ram,
      ComponentSlot.psu,
      ComponentSlot.storage,
      ComponentSlot.pcCase,
    ];
    final complete = requiredSlots.every(build.parts.containsKey);

    final components = build.parts.entries.toList()
      ..sort((a, b) => a.key.index.compareTo(b.key.index));

    return FinderBuild(
      components: components
          .map(
            (entry) => FinderComponent(
              slot: _slotKey(entry.key),
              name: entry.value.name,
              brand: entry.value.brand,
              priceEgp: entry.value.price,
            ),
          )
          .toList(growable: false),
      totalEgp: build.total,
      compatible: !build.warnings.any(
        (warning) => warning.severity == BuildIssueSeverity.error,
      ),
      complete: complete,
      estimatedLoadW: build.estimatedWatts,
      recommendedPsuW: requiredW,
      score: build.compatibility.toDouble(),
      issues: build.warnings
          .map((warning) => warning.message)
          .toList(growable: false),
      overBudgetBy: overBudget,
    );
  }

  bool _sameParts(FinderBuild? a, FinderBuild? b) {
    if (a == null || b == null) return false;
    if (a.components.length != b.components.length) return false;
    for (var i = 0; i < a.components.length; i++) {
      if (a.components[i].name != b.components[i].name) return false;
    }
    return true;
  }

  String _slotKey(ComponentSlot slot) => switch (slot) {
    ComponentSlot.pcCase => 'case',
    _ => slot.name,
  };
}

extension _FinderUseCaseX on FinderUseCase {
  LaptopUseCase toLaptopUseCase() => switch (this) {
    FinderUseCase.gaming => LaptopUseCase.gaming,
    FinderUseCase.engineering => LaptopUseCase.engineering,
    FinderUseCase.editing => LaptopUseCase.editing,
    FinderUseCase.threeD => LaptopUseCase.threeD,
    FinderUseCase.student => LaptopUseCase.student,
  };
}

/// Reads "16GB", "1TB" and "512 GB" into gigabytes.
int? _numericSize(String value) {
  final tb = RegExp(r'(\d+)\s*TB', caseSensitive: false).firstMatch(value);
  if (tb != null) return int.tryParse(tb.group(1)!)! * 1024;
  final gb = RegExp(r'(\d+)\s*GB', caseSensitive: false).firstMatch(value);
  if (gb != null) return int.tryParse(gb.group(1)!);
  return null;
}

String _formatNumber(int value) {
  final text = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
    buffer.write(text[i]);
  }
  return buffer.toString();
}
