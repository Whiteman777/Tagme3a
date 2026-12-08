import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/entities/pc_build.dart';
import '../../../../core/domain/entities/product.dart';
import '../../../../core/domain/entities/product_category.dart';
import '../../../../core/presentation/load_status.dart';
import '../../domain/services/build_calculator.dart';
import '../../domain/usecases/get_builder_data.dart';
import 'builder_event.dart';
import 'builder_state.dart';

class BuilderBloc extends Bloc<BuilderEvent, BuilderState> {
  BuilderBloc({
    required GetInitialBuild getInitialBuild,
    required GetBuildOptions getBuildOptions,
    BuildCalculator calculator = const BuildCalculator(),
  }) : _getInitialBuild = getInitialBuild,
       _getBuildOptions = getBuildOptions,
       _calculator = calculator,
       super(const BuilderState()) {
    on<BuilderStarted>(_onStarted);
    on<BuilderCleared>(_onCleared);
    on<BuilderBuildLoaded>(_onBuildLoaded);
    on<BuilderBuildPrepared>(_onBuildPrepared);
    on<BuilderPartSelected>(_onPartSelected);
    on<BuilderPartRemoved>(_onPartRemoved);
    on<BuilderWarningFixRequested>(_onWarningFix);
    on<BuilderAutoOptimizeRequested>(_onAutoOptimize);
    on<BuilderProductAdded>(_onProductAdded);
  }

  final GetInitialBuild _getInitialBuild;
  final GetBuildOptions _getBuildOptions;
  final BuildCalculator _calculator;

  Future<void> _onStarted(
    BuilderStarted event,
    Emitter<BuilderState> emit,
  ) async {
    emit(state.copyWith(status: LoadStatus.loading));
    try {
      final initial = await _getInitialBuild();
      final options = await _getBuildOptions();
      final currentParts = state.build?.parts ?? initial.parts;
      emit(
        BuilderState(
          status: LoadStatus.success,
          build: _calculator.recalculate(currentParts),
          options: options,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: LoadStatus.failure,
          errorMessage: 'buildLoadFailed',
        ),
      );
    }
  }

  void _onCleared(BuilderCleared event, Emitter<BuilderState> emit) {
    if (state.build == null) return;
    emit(
      state.copyWith(
        status: LoadStatus.success,
        build: _calculator.recalculate(const {}),
      ),
    );
  }

  Future<void> _onBuildLoaded(
    BuilderBuildLoaded event,
    Emitter<BuilderState> emit,
  ) async {
    var options = state.options;
    final needsCatalogData = event.parts.entries.any((entry) {
      final selected = entry.value;
      final needsData = selected.imageUrl == null || selected.specs.isEmpty;
      final hasCachedMatch = (options[entry.key] ?? const <BuildPart>[]).any(
        (part) => part.id == selected.id,
      );
      return needsData && !hasCachedMatch;
    });
    if (needsCatalogData) {
      try {
        options = await _getBuildOptions();
      } on Exception catch (error, stackTrace) {
        addError(error, stackTrace);
        emit(
          state.copyWith(
            status: LoadStatus.failure,
            errorMessage: 'buildLoadFailed',
          ),
        );
        return;
      }
    }

    final parts = <ComponentSlot, BuildPart>{
      for (final entry in event.parts.entries)
        entry.key: _withCatalogData(entry.value, options[entry.key]),
    };
    emit(
      state.copyWith(
        status: LoadStatus.success,
        build: _calculator.recalculate(parts),
        options: options,
      ),
    );
  }

  void _onBuildPrepared(
    BuilderBuildPrepared event,
    Emitter<BuilderState> emit,
  ) {
    final slot = componentSlotForCategory(event.product.category);
    final parts = Map<ComponentSlot, BuildPart>.from(event.parts);
    if (slot != null) parts[slot] = _partForProduct(event.product, slot);
    emit(
      state.copyWith(
        status: LoadStatus.success,
        build: _calculator.recalculate(parts),
      ),
    );
  }

  void _onPartSelected(BuilderPartSelected event, Emitter<BuilderState> emit) {
    final build = state.build;
    if (build == null) return;
    final parts = Map<ComponentSlot, BuildPart>.from(build.parts)
      ..[event.slot] = event.part;
    emit(
      state.copyWith(
        status: LoadStatus.success,
        build: _calculator.recalculate(parts),
      ),
    );
  }

  void _onPartRemoved(BuilderPartRemoved event, Emitter<BuilderState> emit) {
    final build = state.build;
    if (build == null) return;
    final parts = Map<ComponentSlot, BuildPart>.from(build.parts)
      ..remove(event.slot);
    emit(
      state.copyWith(
        status: LoadStatus.success,
        build: _calculator.recalculate(parts),
      ),
    );
  }

  void _onWarningFix(
    BuilderWarningFixRequested event,
    Emitter<BuilderState> emit,
  ) {
    final build = state.build;
    final fixId = event.warning.fixPartId;
    if (build == null || fixId == null) return;
    BuildPart? fix;
    for (final options in state.options.values) {
      for (final part in options) {
        if (part.id == fixId) fix = part;
      }
    }
    if (fix == null) return;
    final parts = Map<ComponentSlot, BuildPart>.from(build.parts)
      ..[fix.slot] = fix;
    emit(
      state.copyWith(
        build: _calculator.recalculate(parts),
        status: LoadStatus.success,
      ),
    );
  }

  void _onAutoOptimize(
    BuilderAutoOptimizeRequested event,
    Emitter<BuilderState> emit,
  ) {
    final build = state.build;
    if (build == null) return;
    final parts = Map<ComponentSlot, BuildPart>.from(build.parts);
    var existingErrors = _compatibilityErrorCounts(parts);
    const optimizeOrder = [
      ComponentSlot.cpu,
      ComponentSlot.motherboard,
      ComponentSlot.ram,
      ComponentSlot.gpu,
      ComponentSlot.pcCase,
      ComponentSlot.cooler,
      ComponentSlot.storage,
      ComponentSlot.psu,
    ];
    for (final slot in optimizeOrder) {
      if (parts.containsKey(slot)) continue;
      final options = state.options[slot] ?? const <BuildPart>[];
      if (options.isEmpty) continue;

      BuildPart? best;
      var bestWarningCount = 1 << 30;
      for (final candidate in options) {
        final trial = Map<ComponentSlot, BuildPart>.from(parts)
          ..[slot] = candidate;
        final report = _calculator.recalculate(trial);
        final errors = _compatibilityErrorCounts(trial);
        final ignored = slot == ComponentSlot.gpu
            ? const {'PSU_UNDERSIZED'}
            : const <String>{};
        if (_introducesError(existingErrors, errors, ignored: ignored)) {
          continue;
        }
        final warningCount = report.warnings
            .where((warning) => warning.severity == BuildIssueSeverity.warning)
            .length;
        if (warningCount < bestWarningCount) {
          best = candidate;
          bestWarningCount = warningCount;
        }
      }
      if (best != null) {
        parts[slot] = best;
        existingErrors = _compatibilityErrorCounts(parts);
      }
    }

    final psu = parts[ComponentSlot.psu];
    final gpu = parts[ComponentSlot.gpu];
    final minimumPsuW = gpu == null
        ? 750
        : _calculator.minimumRecommendedPsuW(parts);
    if (gpu != null && psu != null && (psu.wattage ?? 0) < minimumPsuW) {
      final psuOptions =
          state.options[ComponentSlot.psu] ?? const <BuildPart>[];
      final upgradeW = minimumPsuW < 850 ? 850 : minimumPsuW;
      final upgrade = psuOptions.where(
        (part) => (part.wattage ?? 0) >= upgradeW,
      );
      for (final candidate in upgrade) {
        final trial = Map<ComponentSlot, BuildPart>.from(parts)
          ..[ComponentSlot.psu] = candidate;
        if (!_introducesError(
          existingErrors,
          _compatibilityErrorCounts(trial),
        )) {
          parts[ComponentSlot.psu] = candidate;
          break;
        }
      }
    }
    emit(
      state.copyWith(
        build: _calculator.recalculate(parts),
        status: LoadStatus.success,
      ),
    );
  }

  Map<String, int> _compatibilityErrorCounts(
    Map<ComponentSlot, BuildPart> parts,
  ) {
    final counts = <String, int>{};
    for (final warning in _calculator.recalculate(parts).warnings) {
      if (warning.severity != BuildIssueSeverity.error) continue;
      counts.update(warning.id, (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  bool _introducesError(
    Map<String, int> existing,
    Map<String, int> proposed, {
    Set<String> ignored = const {},
  }) {
    final remaining = Map<String, int>.from(existing);
    for (final entry in proposed.entries) {
      if (ignored.contains(entry.key)) continue;
      if (entry.value > (remaining[entry.key] ?? 0)) return true;
      remaining[entry.key] = (remaining[entry.key] ?? 0) - entry.value;
    }
    return false;
  }

  void _onProductAdded(BuilderProductAdded event, Emitter<BuilderState> emit) {
    final slot = componentSlotForCategory(event.product.category);
    if (slot == null) return;
    final parts = Map<ComponentSlot, BuildPart>.from(
      state.build?.parts ?? const {},
    )..[slot] = _partForProduct(event.product, slot);
    emit(
      state.copyWith(
        build: _calculator.recalculate(parts),
        status: LoadStatus.success,
      ),
    );
  }

  BuildPart _partForProduct(Product product, ComponentSlot slot) {
    return BuildPart(
      id: product.id,
      slot: slot,
      name: product.name,
      brand: product.brand,
      specLine: product.tagline,
      imageAsset: product.imageAsset,
      imageUrl: product.imageUrl,
      specs: product.specs,
      price: product.price,
      stores: product.stores,
      powerDraw:
          _specInt(product.specs, const [
            'tdp',
            'tdp_reference_w',
            'power_draw',
            'power',
          ]) ??
          _powerDrawFor(product.category),
      wattage: slot == ComponentSlot.psu
          ? _specInt(product.specs, const ['wattage', 'watt'])
          : null,
      minimumPsuW: slot == ComponentSlot.gpu
          ? _specInt(product.specs, const ['minimum_psu_w'])
          : null,
      recommended: false,
    );
  }

  BuildPart _withCatalogData(BuildPart selected, List<BuildPart>? options) {
    BuildPart? catalogPart;
    for (final option in options ?? const <BuildPart>[]) {
      if (option.id == selected.id) {
        catalogPart = option;
        break;
      }
    }
    if (catalogPart == null) return selected;

    return BuildPart(
      id: selected.id,
      slot: selected.slot,
      name: selected.name,
      brand: selected.brand,
      specLine: selected.specLine,
      imageAsset: selected.imageAsset ?? catalogPart.imageAsset,
      imageUrl: selected.imageUrl ?? catalogPart.imageUrl,
      specs: selected.specs.isNotEmpty ? selected.specs : catalogPart.specs,
      price: selected.price,
      stores: selected.stores > 0 ? selected.stores : catalogPart.stores,
      powerDraw: catalogPart.powerDraw,
      wattage: selected.wattage ?? catalogPart.wattage,
      minimumPsuW: selected.minimumPsuW ?? catalogPart.minimumPsuW,
      compatible: selected.compatible,
      recommended: selected.recommended,
      note: selected.note ?? catalogPart.note,
    );
  }

  int _powerDrawFor(ProductCategory category) => switch (category) {
    ProductCategory.cpu => 125,
    ProductCategory.gpu => 250,
    ProductCategory.motherboard => 45,
    ProductCategory.ram => 10,
    ProductCategory.psu => 0,
    ProductCategory.pcCase => 0,
    ProductCategory.cooler => 10,
    ProductCategory.storage => 8,
    ProductCategory.laptop => 0,
    ProductCategory.prebuilt => 0,
  };

  int? _specInt(Map<String, String> specs, List<String> keys) {
    for (final key in keys) {
      final value = specs[key];
      final match = value == null ? null : RegExp(r'\d+').firstMatch(value);
      final parsed = match == null ? null : int.tryParse(match.group(0)!);
      if (parsed != null) return parsed;
    }
    return null;
  }
}
