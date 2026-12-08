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

/// Tries the FastAPI recommender first. It falls back locally only when the
/// backend is unreachable; a valid empty live answer remains empty.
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
    if (request.priority == FinderPriority.portability ||
        request.priority == FinderPriority.batteryLife) {
      return FinderResult(
        request: request,
        fromBackend: false,
        laptops: const [],
        notice: 'تعذر الوصول للخادم، ولا تتوفر بيانات الوزن أو البطارية محليًا لتطبيق هذا التفضيل.',
      );
    }

    final all = await _laptopsRepository.getLaptops();
    final filtered = _applyLaptopPreferences(all, request);
    final ranked = _scorer.rank(
      laptops: filtered,
      useCase: request.primaryUseCase.toLaptopUseCase(),
      budget: request.budget,
      localOnly: false,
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
                localOnly: false,
              )
              .map(
                (row) => LaptopRecommendation(
                  laptop: row.laptop,
                  matchPercent: row.matchPercent,
                  reasons: row.reasons,
                ),
              )
              .toList(growable: true);

    final laptops = effective
        .take(3)
        .map((row) {
          final laptop = row.laptop;
          final warnings = <String>[
            if (laptop.price > request.budget)
              'overBudget|${_formatNumber(laptop.price - request.budget)}',
            if (!laptop.inStock) 'unavailable',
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
    final useCase = request.primaryUseCase.toLaptopUseCase();
    if (request.priority == FinderPriority.maximumPerformance) {
      laptops.sort((a, b) {
        final scoreA =
            filtered
                .firstWhere((item) => item.id == a.id)
                .useCaseScores[useCase] ??
            70;
        final scoreB =
            filtered
                .firstWhere((item) => item.id == b.id)
                .useCaseScores[useCase] ??
            70;
        final score = scoreB.compareTo(scoreA);
        return score != 0 ? score : a.priceEgp.compareTo(b.priceEgp);
      });
    } else if (request.priority == FinderPriority.bestValue) {
      laptops.sort((a, b) {
        final valueA = a.score / math.max(a.priceEgp, 1);
        final valueB = b.score / math.max(b.priceEgp, 1);
        final value = valueB.compareTo(valueA);
        return value != 0 ? value : a.priceEgp.compareTo(b.priceEgp);
      });
    }

    return FinderResult(
      request: request,
      laptops: laptops,
      fromBackend: false,
      notice: 'تعذر الوصول للخادم — دي ترشيحات محلية تقريبية.',
    );
  }

  Future<FinderResult> _findBuilds(FinderRequest request) async {
    final allOptions = await _builderRepository.getOptions();
    final options = _applyDesktopPreferences(allOptions, request);
    final integratedOnly = request.gpuPreferenceWireValue == 'integrated';

    final valueBuild = _composeBuild(
      options: options,
      budget: request.budget,
      performance: false,
      priority: request.priority,
      integratedOnly: integratedOnly,
    );
    final performanceBuild = _composeBuild(
      options: options,
      budget: request.budget,
      performance: true,
      priority: request.priority,
      integratedOnly: integratedOnly,
    );

    final preferPerformance =
        request.priority == FinderPriority.maximumPerformance;
    final preferredBuild = preferPerformance ? performanceBuild : valueBuild;
    final otherBuild = preferPerformance ? valueBuild : performanceBuild;
    final builds = <FinderBuild>[];
    if (preferredBuild != null) builds.add(preferredBuild);
    if (otherBuild != null &&
        !_sameParts(preferredBuild, otherBuild) &&
        otherBuild.totalEgp <= request.budget * 1.2) {
      builds.add(otherBuild);
    }

    return FinderResult(
      request: request,
      builds: builds,
      fromBackend: false,
      notice: 'تعذر الوصول للخادم — دي تجميعة محلية تقريبية.',
    );
  }

  Map<ComponentSlot, List<BuildPart>> _applyDesktopPreferences(
    Map<ComponentSlot, List<BuildPart>> options,
    FinderRequest request,
  ) {
    final filtered = <ComponentSlot, List<BuildPart>>{};
    for (final entry in options.entries) {
      filtered[entry.key] = entry.value
          .where((part) {
            if (request.ramGb case final exactCapacity?
                when entry.key == ComponentSlot.ram) {
              final capacity = _partCapacity(part);
              if (capacity == null || capacity != exactCapacity) return false;
            }
            if (request.storageGb case final exactCapacity?
                when entry.key == ComponentSlot.storage) {
              final capacity = _partCapacity(part);
              if (capacity == null || capacity != exactCapacity) return false;
            }
            final gpuPreference = request.gpuPreferenceWireValue;
            if (entry.key == ComponentSlot.gpu &&
                gpuPreference == 'integrated') {
              return false;
            }
            if (entry.key == ComponentSlot.gpu && gpuPreference == 'nvidia') {
              final identity = '${part.brand} ${part.name}'.toLowerCase();
              if (!['nvidia', 'geforce', 'rtx', 'gtx'].any(identity.contains)) {
                return false;
              }
            }
            if (entry.key == ComponentSlot.gpu && gpuPreference == 'amd') {
              final identity = '${part.brand} ${part.name}'.toLowerCase();
              if (!['amd', 'radeon', ' rx '].any(identity.contains)) {
                return false;
              }
            }
            if (gpuPreference == 'integrated' &&
                entry.key == ComponentSlot.cpu) {
              if (!_hasIntegratedGraphics(part)) return false;
            }
            return true;
          })
          .toList(growable: false);
    }
    return filtered;
  }

  List<Laptop> _applyLaptopPreferences(
    List<Laptop> laptops,
    FinderRequest request,
  ) {
    var result = laptops.toList();

    if (request.brand != null) {
      final brand = request.brand!.toLowerCase();
      result = result
          .where((laptop) => laptop.brand.toLowerCase() == brand)
          .toList();
    }

    final ramGb = request.ramGb;
    if (ramGb != null) {
      final matching = result.where((laptop) {
        final laptopRam = _numericSize(laptop.ram);
        return laptopRam == ramGb;
      }).toList();
      result = matching;
    }

    final storageGb = request.storageGb;
    if (storageGb != null) {
      final matching = result.where((laptop) {
        final laptopStorage = _numericSize(laptop.storage);
        return laptopStorage == storageGb;
      }).toList();
      result = matching;
    }

    final gpuPreference = request.gpuPreferenceWireValue;
    if (gpuPreference != null) {
      result = result.where((laptop) {
        final gpu = laptop.gpu.toLowerCase();
        return switch (gpuPreference) {
          'integrated' => _isIntegratedGraphicsName(gpu),
          'nvidia' => ['nvidia', 'geforce', 'rtx', 'gtx'].any(gpu.contains),
          'amd' => ['amd', 'radeon', ' rx '].any(gpu.contains),
          _ => true,
        };
      }).toList();
    }

    final screenSize = request.screenSizeWireValue;
    if (screenSize != null) {
      result = result.where((laptop) {
        final match = RegExp(
          r'(?<!\d)(1[0-9](?:\.\d)?)(?!\d)\s*(?:inch(?:es)?|["″])?',
          caseSensitive: false,
        ).firstMatch(laptop.display);
        if (match == null) return false;
        final size = double.tryParse(match.group(1)!);
        if (size == null) return false;
        return switch (screenSize) {
          '13-14' => size >= 13 && size < 15,
          '15-16' => size >= 15 && size < 17,
          '17+' => size >= 17,
          _ => true,
        };
      }).toList();
    }

    return result;
  }

  /// Picks parts in priority order and keeps the result inside the budget when
  /// possible. `performance` prefers the recommended/highest tier part.
  FinderBuild? _composeBuild({
    required Map<ComponentSlot, List<BuildPart>> options,
    required int budget,
    required bool performance,
    required FinderPriority priority,
    bool integratedOnly = false,
  }) {
    List<BuildPart> available(ComponentSlot slot) {
      final list = options[slot];
      if (list == null || list.isEmpty) return const [];
      final sorted = list.toList()..sort((a, b) => a.price.compareTo(b.price));
      if (priority == FinderPriority.upgradeability &&
          slot == ComponentSlot.motherboard) {
        sorted.removeWhere((part) => _upgradeabilityScore(part) == null);
        sorted.sort(
          (a, b) =>
              _upgradeabilityScore(b)!.compareTo(_upgradeabilityScore(a)!),
        );
        return sorted;
      }
      if (priority == FinderPriority.quietOperation &&
          (slot == ComponentSlot.cpu || slot == ComponentSlot.gpu)) {
        sorted.removeWhere((part) => _powerDrawW(part) == null);
        sorted.sort((a, b) => _powerDrawW(a)!.compareTo(_powerDrawW(b)!));
        return sorted;
      }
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
      final priorityRanked =
          (priority == FinderPriority.upgradeability &&
              slot == ComponentSlot.motherboard) ||
          (priority == FinderPriority.quietOperation &&
              (slot == ComponentSlot.cpu || slot == ComponentSlot.gpu));
      picks[slot] = priorityRanked
          ? list.first
          : performance
          ? list.last
          : list.first;
    }

    final gpus = available(ComponentSlot.gpu);
    if (!integratedOnly && gpus.isEmpty) return null;
    if (priority == FinderPriority.upgradeability &&
        !picks.containsKey(ComponentSlot.motherboard)) {
      return null;
    }
    if (priority == FinderPriority.quietOperation &&
        (!picks.containsKey(ComponentSlot.cpu) ||
            (!integratedOnly && !picks.containsKey(ComponentSlot.gpu)))) {
      return null;
    }

    final withoutGpu = picks.values.fold<int>(
      0,
      (sum, part) => sum + part.price,
    );
    if (!integratedOnly) {
      final gpuBudget = math.max(0, budget - withoutGpu);
      final fitting = gpus.where((gpu) => gpu.price <= gpuBudget).toList();
      picks[ComponentSlot.gpu] = fitting.isNotEmpty
          ? priority == FinderPriority.quietOperation
                ? fitting.first
                : fitting.last
          : gpus.first;
    }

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

    final requiredSlots = [
      ComponentSlot.cpu,
      ComponentSlot.motherboard,
      ComponentSlot.ram,
      ComponentSlot.psu,
      ComponentSlot.storage,
      ComponentSlot.pcCase,
    ];
    if (!integratedOnly) requiredSlots.add(ComponentSlot.gpu);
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
          .map((warning) => warning.id)
          .toList(growable: false),
      overBudgetBy: overBudget,
    );
  }

  bool _sameParts(FinderBuild? a, FinderBuild? b) {
    if (a == null || b == null) return false;
    if (a.components.length != b.components.length) return false;
    for (var i = 0; i < a.components.length; i++) {
      if (a.components[i] != b.components[i]) return false;
    }
    return true;
  }

  String _slotKey(ComponentSlot slot) => switch (slot) {
    ComponentSlot.pcCase => 'case',
    _ => slot.name,
  };
}

int? _partCapacity(BuildPart part) {
  for (final key in const [
    'capacity_gb',
    'ram_gb',
    'memory_gb',
    'storage_gb',
    'ssd_gb',
    'capacity',
  ]) {
    final value = part.specs[key];
    if (value != null) {
      final parsed = _numericSize(value);
      if (parsed != null) return parsed;
    }
  }
  return _numericSize(part.name);
}

double? _upgradeabilityScore(BuildPart part) {
  final specs = {
    for (final entry in part.specs.entries)
      entry.key.toLowerCase(): entry.value,
  };
  final signals = <double>[];
  for (final keys in const [
    ['m2_slots', 'm.2_slots'],
    ['memory_slots', 'dimm_slots', 'ram_slots'],
    ['max_memory_gb', 'max_ram_gb', 'memory_max_gb'],
    ['pcie_x16_slots', 'pcie_slots'],
  ]) {
    final value = _numberFromSpecs(specs, keys);
    if (value != null && value >= 0) {
      final maximum = keys.first == 'max_memory_gb' ? 256.0 : 4.0;
      signals.add((value / maximum).clamp(0, 1));
    }
  }
  if (signals.isEmpty) return null;
  return signals.reduce((a, b) => a + b) / signals.length;
}

double? _powerDrawW(BuildPart part) {
  if (part.powerDraw > 0) return part.powerDraw.toDouble();
  return _numberFromSpecs(part.specs, const [
    'tdp',
    'tdp_reference_w',
    'power_draw_w',
  ]);
}

double? _numberFromSpecs(Map<String, String> specs, List<String> keys) {
  final normalized = {
    for (final entry in specs.entries) entry.key.toLowerCase(): entry.value,
  };
  for (final key in keys) {
    final raw = normalized[key];
    if (raw == null) continue;
    final match = RegExp(r'\d+(?:\.\d+)?').firstMatch(raw);
    if (match != null) return double.tryParse(match.group(0)!);
  }
  return null;
}

bool _hasIntegratedGraphics(BuildPart cpu) {
  final explicit = cpu.specs['integrated_graphics']?.toLowerCase();
  if (explicit == 'true' || explicit == 'yes') return true;
  if (explicit == 'false' || explicit == 'no') return false;
  final text = '${cpu.brand} ${cpu.name} ${cpu.specLine}'.toUpperCase();
  final intel = RegExp(r'\b(?:CORE\s*)?I[3579]\s*[- ]?(\d{4,5})([A-Z]*)\b')
      .firstMatch(text);
  if (intel != null) return !intel.group(2)!.contains('F');
  final ryzen = RegExp(r'\bRYZEN\s+[3579]\s+(\d{4,5})([A-Z]*)\b')
      .firstMatch(text);
  if (ryzen == null) return false;
  final suffix = ryzen.group(2)!;
  return suffix.contains('G') ||
      (!suffix.contains('F') && int.parse(ryzen.group(1)![0]) >= 7);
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

bool _isIntegratedGraphicsName(String value) => [
  'integrated',
  'radeon graphics',
  'intel uhd',
  'intel iris',
  'iris xe',
  'uhd graphics',
].any(value.contains);

String _formatNumber(int value) {
  final text = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
    buffer.write(text[i]);
  }
  return buffer.toString();
}
