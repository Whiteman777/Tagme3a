import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/domain/entities/pc_build.dart';
import '../../../../core/domain/entities/product.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_extensions.dart';
import '../../../saved_builds/data/saved_build_repository.dart';
import '../../../saved_builds/domain/saved_build.dart';
import '../../../saved_builds/domain/saved_build_mapper.dart';
import '../bloc/builder_bloc.dart';
import '../bloc/builder_event.dart';

Future<void> showAddToBuildFlow(
  BuildContext context,
  Product product, {
  SavedBuildRepository? repository,
}) async {
  final slot = componentSlotForCategory(product.category);
  final l10n = AppLocalizations.of(context)!;
  if (slot == null) {
    AppSnack.show(
      context,
      l10n.addToBuildUnsupported,
      icon: Icons.info_outline_rounded,
    );
    return;
  }

  final builderBloc = context.read<BuilderBloc>();
  final result = await showModalBottomSheet<_AddToBuildSelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddToBuildSheet(
      product: product,
      slot: slot,
      repository: repository ?? SavedBuildRepository(),
      availableOptions: builderBloc.state.options,
    ),
  );
  if (!context.mounted || result == null) return;

  final parts = result.recommendation == null
      ? const <ComponentSlot, BuildPart>{}
      : restoreSavedDesktopBuild(
          result.recommendation!,
          builderBloc.state.options,
        );
  builderBloc.add(BuilderBuildPrepared(parts: parts, product: product));
  unawaited(Navigator.of(context).push(AppRoutes.builder()));
  final message = result.isNewBuild
      ? l10n.addToBuildNewDone(product.name)
      : result.alreadyPresent
      ? l10n.addToBuildAlreadyPresent
      : l10n.addToBuildUpdateDone(product.name);
  AppSnack.show(
    context,
    message,
    icon: result.isNewBuild
        ? Icons.add_circle_outline_rounded
        : Icons.check_circle_outline_rounded,
  );
}

class _AddToBuildSelection {
  const _AddToBuildSelection({
    this.recommendation,
    this.isNewBuild = false,
    this.alreadyPresent = false,
  });

  final SavedRecommendation? recommendation;
  final bool isNewBuild;
  final bool alreadyPresent;
}

class _AddToBuildSheet extends StatefulWidget {
  const _AddToBuildSheet({
    required this.product,
    required this.slot,
    required this.repository,
    required this.availableOptions,
  });

  final Product product;
  final ComponentSlot slot;
  final SavedBuildRepository repository;
  final Map<ComponentSlot, List<BuildPart>> availableOptions;

  @override
  State<_AddToBuildSheet> createState() => _AddToBuildSheetState();
}

class _AddToBuildSheetState extends State<_AddToBuildSheet> {
  late Future<List<SavedRecommendation>> _items = widget.repository.getAll();
  bool _working = false;

  void _startNewBuild() {
    Navigator.of(context).pop(const _AddToBuildSelection(isNewBuild: true));
  }

  Future<void> _selectBuild(
    SavedRecommendation recommendation,
    BuildPart? currentPart,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final alreadyPresent = _isSameSpecsFromSameStore(
      recommendation,
      currentPart,
    );
    final sameProduct = currentPart?.id == widget.product.id;
    if (alreadyPresent) {
      Navigator.of(context).pop(
        _AddToBuildSelection(
          recommendation: recommendation,
          alreadyPresent: true,
        ),
      );
      return;
    }
    if (currentPart != null && !sameProduct) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.addToBuildActionReplace(_slotName(l10n))),
          content: Text(
            l10n.addToBuildConfirmReplace(
              currentPart.name,
              widget.product.name,
              recommendation.name,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.addToBuildActionReplace(_slotName(l10n))),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final productId =
        widget.product.backendId ?? int.tryParse(widget.product.id);
    if (productId == null) {
      AppSnack.show(
        context,
        l10n.addToBuildUpdateFailed,
        icon: Icons.error_outline_rounded,
      );
      return;
    }

    setState(() => _working = true);
    final currentIds = recommendation.payload['product_ids'];
    final replacementId = int.tryParse(currentPart?.id ?? '');
    final updatedIds = <int>[
      if (currentIds is List)
        for (final rawId in currentIds)
          if (_asInt(rawId) case final parsedId? when parsedId != replacementId)
            parsedId,
    ];
    if (!updatedIds.contains(productId)) updatedIds.add(productId);

    final oldTotal = _asInt(recommendation.payload['total_egp']);
    final existingIdStrings = currentIds is List
        ? currentIds.map((id) => id.toString()).toSet()
        : <String>{};
    final otherParts = widget.availableOptions.values
        .expand((options) => options)
        .where(
          (part) =>
              part.slot != widget.slot && existingIdStrings.contains(part.id),
        );
    final updatedTotal = oldTotal == null
        ? otherParts.fold<int>(0, (total, part) => total + part.price) +
              widget.product.price
        : oldTotal - (currentPart?.price ?? 0) + widget.product.price;
    final updatedRecommendation = SavedRecommendation(
      id: recommendation.id,
      name: recommendation.name,
      kind: recommendation.kind,
      createdAt: recommendation.createdAt,
      payload: {
        ...recommendation.payload,
        'product_ids': updatedIds,
        'total_egp': updatedTotal,
      },
    );

    try {
      final updated = await widget.repository.update(updatedRecommendation);
      if (!mounted) return;
      Navigator.of(context).pop(_AddToBuildSelection(recommendation: updated));
    } catch (_) {
      if (!mounted) return;
      setState(() => _working = false);
      AppSnack.show(
        context,
        l10n.addToBuildUpdateFailed,
        icon: Icons.error_outline_rounded,
      );
    }
  }

  String _slotName(AppLocalizations l10n) => l10n.finderComponentName(
    widget.slot == ComponentSlot.pcCase ? 'pc_case' : widget.slot.name,
  );

  bool _isSameSpecsFromSameStore(
    SavedRecommendation recommendation,
    BuildPart? currentPart,
  ) {
    if (currentPart == null ||
        widget.product.specs.isEmpty ||
        currentPart.specs.isEmpty ||
        !_sameSpecs(widget.product.specs, currentPart.specs)) {
      return false;
    }
    final merchantKey = _componentMerchantKey(recommendation, currentPart.id);
    if (merchantKey == null) return false;
    return widget.product.offers.any(
      (offer) =>
          offer.merchantKey != null &&
          _normalize(offer.merchantKey!) == _normalize(merchantKey),
    );
  }

  bool _sameSpecs(Map<String, String> left, Map<String, String> right) {
    if (left.length != right.length) return false;
    for (final entry in left.entries) {
      final value = right[entry.key];
      if (value == null || _normalize(value) != _normalize(entry.value)) {
        return false;
      }
    }
    return true;
  }

  String? _componentMerchantKey(
    SavedRecommendation recommendation,
    String productId,
  ) {
    final components = recommendation.payload['components'];
    if (components is! List) return null;
    for (final rawComponent in components) {
      if (rawComponent is! Map) continue;
      final component = Map<String, dynamic>.from(rawComponent);
      if (component['product_id']?.toString() != productId) continue;
      final merchantKey = component['merchant_key']?.toString().trim();
      if (merchantKey != null && merchantKey.isNotEmpty) return merchantKey;
    }
    return null;
  }

  String _normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '');

  Widget _matchingBuildNotice(
    AppLocalizations l10n,
    List<SavedRecommendation> matchingBuilds,
  ) {
    final buildNames = matchingBuilds.map((build) => build.name).join(', ');
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              l10n.addToBuildAlreadyInOtherBuild(buildNames),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(AppLocalizations l10n, SavedRecommendation recommendation) {
    final parts = restoreSavedDesktopBuild(
      recommendation,
      widget.availableOptions,
    );
    final currentPart = parts[widget.slot];
    final isSameSpecsFromSameStore = _isSameSpecsFromSameStore(
      recommendation,
      currentPart,
    );
    final isCurrentProduct = currentPart?.id == widget.product.id;
    final actionLabel = isSameSpecsFromSameStore
        ? l10n.addToBuildActionOpen
        : currentPart == null
        ? l10n.addToBuildActionAdd(_slotName(l10n))
        : isCurrentProduct
        ? l10n.addToBuildActionUpdate(_slotName(l10n))
        : l10n.addToBuildActionReplace(_slotName(l10n));

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            recommendation.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (currentPart != null) ...[
            const SizedBox(height: 5),
            Text(
              l10n.addToBuildCurrentPart(_slotName(l10n), currentPart.name),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.muted,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              key: ValueKey('add-to-build-${recommendation.id}'),
              onPressed: _working
                  ? null
                  : () => _selectBuild(recommendation, currentPart),
              icon: Icon(
                isSameSpecsFromSameStore
                    ? Icons.open_in_new_rounded
                    : currentPart == null
                    ? Icons.add_rounded
                    : Icons.swap_horiz_rounded,
              ),
              label: Text(_working ? l10n.addToBuildUpdating : actionLabel),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final slotName = _slotName(l10n);
    return FractionallySizedBox(
      heightFactor: 0.84,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.line,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                children: [
                  Text(
                    l10n.addToBuildFlowTitle,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    l10n.addToBuildFlowSubtitle(widget.product.name),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Material(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _working ? null : _startNewBuild,
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.add_circle_outline_rounded,
                              color: AppColors.ink,
                              size: 25,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.addToBuildNewAction,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    l10n.addToBuildNewHint(
                                      widget.product.name,
                                      slotName,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    l10n.addToBuildExistingHeader,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  FutureBuilder<List<SavedRecommendation>>(
                    future: _items,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.all(22),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (snapshot.hasError) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(
                            children: [
                              Text(
                                l10n.savedBuildLoadError,
                                textAlign: TextAlign.center,
                              ),
                              TextButton(
                                onPressed: () => setState(
                                  () => _items = widget.repository.getAll(),
                                ),
                                child: Text(l10n.retry),
                              ),
                            ],
                          ),
                        );
                      }
                      final builds = (snapshot.data ?? const [])
                          .where((item) => item.kind == 'desktop')
                          .toList(growable: false);
                      final matchingBuilds = builds
                          .where(
                            (build) => _isSameSpecsFromSameStore(
                              build,
                              restoreSavedDesktopBuild(
                                build,
                                widget.availableOptions,
                              )[widget.slot],
                            ),
                          )
                          .toList(growable: false);
                      final availableBuilds = builds
                          .where((build) => !matchingBuilds.contains(build))
                          .toList(growable: false);
                      if (builds.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            l10n.addToBuildNoExisting,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (matchingBuilds.isNotEmpty)
                            _matchingBuildNotice(l10n, matchingBuilds),
                          if (availableBuilds.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                l10n.addToBuildNoEligibleBuilds,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.muted,
                                ),
                              ),
                            )
                          else
                            for (final build in availableBuilds)
                              _buildCard(l10n, build),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '');
  }
}
