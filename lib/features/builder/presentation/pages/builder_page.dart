import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/domain/entities/pc_build.dart';
import '../../../../core/presentation/load_status.dart';
import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/empty_state.dart';
import '../../../../core/presentation/widgets/page_top_bar.dart';
import '../../../../core/presentation/widgets/product_artwork.dart';
import '../../../../core/presentation/widgets/tag_pill.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_extensions.dart';
import '../../domain/services/build_recommender.dart';
import '../bloc/builder_bloc.dart';
import '../bloc/builder_event.dart';
import '../bloc/builder_state.dart';

enum _BuildAction { newBuild, clearAll }

class BuilderPage extends StatelessWidget {
  const BuilderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          PageTopBar(
            title: l10n.builderTitle,
            subtitle: l10n.builderSubtitle,
            actions: [
              CircleIconButton(
                icon: Icons.travel_explore_rounded,
                tooltip: l10n.choiceAssistant,
                onTap: () => Navigator.of(context).push(AppRoutes.finder()),
              ),
              CircleIconButton(
                icon: Icons.auto_awesome_rounded,
                tooltip: l10n.autoOptimize,
                background: AppColors.accent,
                foreground: AppColors.ink,
                border: false,
                onTap: () {
                  context.read<BuilderBloc>().add(
                    const BuilderAutoOptimizeRequested(),
                  );
                  AppSnack.show(
                    context,
                    l10n.buildOptimized,
                    icon: Icons.auto_awesome_rounded,
                  );
                },
              ),
              CircleIconButton(
                icon: Icons.share_outlined,
                tooltip: l10n.shareBuild,
                onTap: () => AppSnack.show(
                  context,
                  l10n.buildShareReady,
                  icon: Icons.link_rounded,
                ),
              ),
            ],
          ),
          Expanded(
            child: BlocBuilder<BuilderBloc, BuilderState>(
              builder: (context, state) {
                if (state.status == LoadStatus.loading ||
                    state.status == LoadStatus.initial) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.build == null || state.status == LoadStatus.failure) {
                  return EmptyState(
                    icon: Icons.memory_rounded,
                    title: l10n.buildLoadError,
                    message: l10n.buildLoadFailed,
                    actionLabel: l10n.retry,
                    onAction: () =>
                        context.read<BuilderBloc>().add(const BuilderStarted()),
                  );
                }
                return _BuilderContent(
                  build: state.build!,
                  options: state.options,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BuilderContent extends StatelessWidget {
  const _BuilderContent({required PcBuild build, required this.options})
    : pcBuild = build;

  final PcBuild pcBuild;
  final Map<ComponentSlot, List<BuildPart>> options;

  Future<void> _confirmNewBuild(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.newBuildPrompt),
        content: Text(l10n.newBuildDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.startOver),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    context.read<BuilderBloc>().add(const BuilderCleared());
    Navigator.of(context).push(AppRoutes.finder());
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.clearPartsPrompt),
        content: Text(l10n.clearPartsDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.clearAll),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    context.read<BuilderBloc>().add(const BuilderCleared());
    Navigator.of(context).push(AppRoutes.finder());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final recommendedOptions = const BuildRecommender().optionsForBuild(
      options: options,
      selectedParts: pcBuild.parts,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
      children: [
        if (pcBuild.completedSlots == 0) ...[
          const _EmptyBuildCard(),
          const SizedBox(height: 14),
        ] else ...[
          _SummaryCard(build: pcBuild),
          const SizedBox(height: 14),
          if (pcBuild.warnings.isEmpty)
            const _BalancedBanner()
          else
            for (final warning in pcBuild.warnings) ...[
              _WarningCard(
                warning: warning,
                pcBuild: pcBuild,
                options: options,
              ),
              const SizedBox(height: 10),
            ],
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.buildParts,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            PopupMenuButton<_BuildAction>(
              key: const Key('builder-actions-menu'),
              icon: const Icon(Icons.more_vert_rounded, size: 20),
              color: AppColors.surface,
              tooltip: l10n.builderOptions,
              onSelected: (action) {
                if (action == _BuildAction.newBuild) {
                  _confirmNewBuild(context);
                } else if (action == _BuildAction.clearAll) {
                  _confirmClearAll(context);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _BuildAction.newBuild,
                  child: Row(
                    children: [
                      Icon(Icons.restart_alt_rounded, size: 18),
                      SizedBox(width: 10),
                      Text(l10n.newBuildPrompt),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: _BuildAction.clearAll,
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_sweep_rounded,
                        size: 18,
                        color: AppColors.danger,
                      ),
                      SizedBox(width: 10),
                      Text(
                        l10n.clearAll,
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            TagPill(
              label: l10n.completedSlots(
                '${pcBuild.completedSlots}/${pcBuild.totalSlots}',
              ),
              background: AppColors.softBlue,
              foreground: AppColors.primary,
              fontSize: 9.5,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l10n.buildPartsHint,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 12),
        for (final slot in ComponentSlot.values) ...[
          _SlotTile(
            slot: slot,
            part: pcBuild.parts[slot],
            isRecommended: recommendedOptions[slot]?.any(
              (part) => part.recommended && part.id == pcBuild.parts[slot]?.id,
            ),
            onTap: () => _openPicker(
              context,
              slot,
              pcBuild.parts[slot],
              recommendedOptions,
            ),
            onRemove: pcBuild.parts[slot] == null
                ? null
                : () =>
                      context.read<BuilderBloc>().add(BuilderPartRemoved(slot)),
          ),
          const SizedBox(height: 9),
        ],
        if (pcBuild.completedSlots > 0) ...[
          const SizedBox(height: 10),
          _PowerCard(build: pcBuild),
          const SizedBox(height: 12),
          _CompatibilityCard(build: pcBuild, options: options),
          const SizedBox(height: 12),
        ] else
          const SizedBox(height: 4),
        SurfaceHint(
          icon: Icons.info_outline_rounded,
          text: l10n.buildPriceDisclaimer,
        ),
      ],
    );
  }

  Future<void> _openPicker(
    BuildContext context,
    ComponentSlot slot,
    BuildPart? selected,
    Map<ComponentSlot, List<BuildPart>> recommendedOptions,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final slotName = _localizedSlotName(l10n, slot);
    final parts = recommendedOptions[slot] ?? const <BuildPart>[];
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          height: MediaQuery.of(sheetContext).size.height * 0.74,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.lineStrong,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 43,
                        height: 43,
                        decoration: BoxDecoration(
                          color: AppColors.softBlue,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          _slotIcon(slot),
                          size: 21,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.chooseBuildSlot(slotName),
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              l10n.compatiblePartsUpdated,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: parts.isEmpty
                      ? EmptyState(
                          icon: Icons.inventory_2_outlined,
                          title: l10n.noCompatibleOptions,
                          message: l10n.noAvailableParts,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                          itemCount: parts.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 9),
                          itemBuilder: (context, index) {
                            final part = parts[index];
                            final isSelected = selected?.id == part.id;
                            return _PartOption(
                              part: part,
                              selected: isSelected,
                              onTap: () {
                                context.read<BuilderBloc>().add(
                                  BuilderPartSelected(slot: slot, part: part),
                                );
                                Navigator.of(sheetContext).pop();
                              },
                            );
                          },
                        ),
                ),
                if (selected != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                    child: TextButton.icon(
                      onPressed: () {
                        context.read<BuilderBloc>().add(
                          BuilderPartRemoved(slot),
                        );
                        Navigator.of(sheetContext).pop();
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: Text(l10n.removeBuildSlot(slotName)),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmptyBuildCard extends StatelessWidget {
  const _EmptyBuildCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      key: const Key('builder-empty-state'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.desktop_windows_rounded,
                color: Colors.white,
                size: 28,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.noBuildYet,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.emptyBuildGuidance,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 11,
              height: 1.6,
              color: Colors.white.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 16),
          LimeButton(
            key: const Key('builder-start-empty'),
            label: l10n.startNewBuild,
            icon: Icons.auto_awesome_rounded,
            expand: true,
            height: 44,
            onPressed: () => Navigator.of(context).push(AppRoutes.finder()),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required PcBuild build}) : pcBuild = build;

  final PcBuild pcBuild;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final progress = pcBuild.completedSlots / pcBuild.totalSlots;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10n.currentBuild,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              TagPill(
                label: l10n.buildCompletion(
                  '${pcBuild.completedSlots}',
                  '${pcBuild.totalSlots}',
                ),
                icon: Icons.check_circle_outline_rounded,
                background: Colors.white.withValues(alpha: 0.14),
                foreground: Colors.white,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    formatEgp(pcBuild.total),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 30,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  l10n.totalParts,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation(AppColors.accent),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _SummaryStat(
                  icon: Icons.verified_outlined,
                  label: l10n.compatibility,
                  value: '${pcBuild.compatibility}%',
                ),
              ),
              Container(
                width: 1,
                height: 30,
                color: Colors.white.withValues(alpha: 0.14),
              ),
              Expanded(
                child: _SummaryStat(
                  icon: Icons.bolt_rounded,
                  label: l10n.estimatedPower,
                  value: '${pcBuild.estimatedWatts}W',
                ),
              ),
              Container(
                width: 1,
                height: 30,
                color: Colors.white.withValues(alpha: 0.14),
              ),
              Expanded(
                child: _SummaryStat(
                  icon: Icons.power_rounded,
                  label: l10n.powerSupply,
                  value: pcBuild.psuWatts == 0 ? '—' : '${pcBuild.psuWatts}W',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LimeButton(
            label: pcBuild.isComplete
                ? l10n.reviewBuild
                : l10n.completeMissingParts,
            icon: Icons.auto_awesome_rounded,
            expand: true,
            height: 44,
            onPressed: () {
              if (pcBuild.isComplete) {
                AppSnack.show(
                  context,
                  l10n.buildReady,
                  icon: Icons.celebration_rounded,
                );
                return;
              }
              context.read<BuilderBloc>().add(
                const BuilderAutoOptimizeRequested(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 15, color: AppColors.accent),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 8,
            fontWeight: FontWeight.w500,
            color: Colors.white.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}

class _WarningCard extends StatelessWidget {
  const _WarningCard({
    required this.warning,
    required this.pcBuild,
    required this.options,
  });

  final BuildWarning warning;
  final PcBuild pcBuild;
  final Map<ComponentSlot, List<BuildPart>> options;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = switch (warning.id) {
      'psu-headroom' => l10n.buildPsuWarningTitle,
      'psu-missing' => l10n.buildMissingPsuTitle,
      _ => l10n.partsCompatibility,
    };
    final message = switch (warning.id) {
      'psu-headroom' => l10n.buildPsuWarningMessage(
        pcBuild.parts[ComponentSlot.gpu]?.name ?? '',
        '${pcBuild.parts[ComponentSlot.gpu]?.powerDraw ?? 0}',
      ),
      'psu-missing' => l10n.buildMissingPsuMessage,
      _ => l10n.localizedBuildIssue(warning.message),
    };
    final actionLabel =
        warning.id == 'psu-headroom' || warning.id == 'PSU_UNDERSIZED'
        ? l10n.buildPsuUpgrade
        : warning.actionLabel;
    final isError = warning.severity == BuildIssueSeverity.error;
    final isWarning = warning.severity == BuildIssueSeverity.warning;
    final replacement = const BuildRecommender().replacementForWarning(
      warning: warning,
      selectedParts: pcBuild.parts,
      options: options,
    );
    final foreground = isError
        ? AppColors.danger
        : isWarning
        ? AppColors.warning
        : AppColors.primary;
    final background = isWarning || isError
        ? AppColors.warningSoft
        : AppColors.softBlue;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: foreground.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isError
                      ? Icons.error_outline_rounded
                      : isWarning
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline_rounded,
                  size: 18,
                  color: foreground,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 10,
                        height: 1.7,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () {
                  context.read<BuilderBloc>().add(
                    BuilderWarningFixRequested(warning),
                  );
                  AppSnack.show(
                    context,
                    l10n.psuUpgraded,
                    icon: Icons.check_circle_rounded,
                  );
                },
                icon: const Icon(Icons.build_rounded, size: 15),
                label: Text(actionLabel),
                style: TextButton.styleFrom(
                  foregroundColor: foreground,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ],
          if (replacement != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.recommendedReplacement,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      PartArtwork(
                        imageAsset: replacement.imageAsset,
                        imageUrl: replacement.imageUrl,
                        fallbackIcon: _slotIcon(replacement.slot),
                        size: 44,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              replacement.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              l10n.formatEgp(replacement.price),
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: Key('builder-replace-${warning.id}'),
                    onPressed: () {
                      context.read<BuilderBloc>().add(
                        BuilderPartSelected(
                          slot: replacement.slot,
                          part: replacement,
                        ),
                      );
                      AppSnack.show(
                        context,
                        l10n.replacementApplied,
                        icon: Icons.check_circle_rounded,
                      );
                    },
                    icon: const Icon(Icons.swap_horiz_rounded, size: 16),
                    label: Text(l10n.replacePart),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(38),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

void _showCompatibilityDetails(
  BuildContext context,
  PcBuild build,
  Map<ComponentSlot, List<BuildPart>> options,
) {
  final l10n = AppLocalizations.of(context)!;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Container(
      height: MediaQuery.of(sheetContext).size.height * 0.72,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Align(
              alignment: AlignmentDirectional.center,
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.lineStrong,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.partsCompatibility,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: l10n.cancel,
                ),
              ],
            ),
            if (build.warnings.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Text(
                  l10n.allPartsCompatible,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12,
                    color: AppColors.inkSoft,
                  ),
                ),
              )
            else
              for (final warning in build.warnings) ...[
                const SizedBox(height: 8),
                _WarningCard(
                  warning: warning,
                  pcBuild: build,
                  options: options,
                ),
              ],
          ],
        ),
      ),
    ),
  );
}

class _BalancedBanner extends StatelessWidget {
  const _BalancedBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.successSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, size: 19, color: AppColors.success),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.balancedBuild,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.slot,
    required this.part,
    required this.isRecommended,
    required this.onTap,
    required this.onRemove,
  });

  final ComponentSlot slot;
  final BuildPart? part;
  final bool? isRecommended;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final selectedPart = part;
    final slotName = _localizedSlotName(l10n, slot);
    final filled = part != null;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: filled ? AppColors.line : AppColors.lineStrong,
            ),
          ),
          child: Row(
            children: [
              if (filled)
                PartArtwork(
                  imageAsset: part!.imageAsset,
                  imageUrl: part!.imageUrl,
                  fallbackIcon: _slotIcon(slot),
                  size: 56,
                )
              else
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Icon(
                    _slotIcon(slot),
                    size: 23,
                    color: AppColors.muted,
                  ),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: filled
                                ? AppColors.softBlue
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            slot.shortLabel,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 7.5,
                              fontWeight: FontWeight.w800,
                              color: filled
                                  ? AppColors.primary
                                  : AppColors.muted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            slotName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        if (isRecommended ??
                            selectedPart?.recommended ??
                            false) ...[
                          const SizedBox(width: 5),
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 11,
                            color: AppColors.accentDeep,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      selectedPart?.name ?? l10n.addSlotPart(slotName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: filled ? AppColors.ink : AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      selectedPart == null
                          ? l10n.chooseCompatibleParts
                          : l10n.localizedProductTagline(selectedPart.specLine),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (filled) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatEgp(part!.price),
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (onRemove != null)
                      GestureDetector(
                        onTap: onRemove,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: AppColors.dangerSoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 13,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                  ],
                ),
              ] else
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 17,
                    color: AppColors.ink,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartOption extends StatelessWidget {
  const _PartOption({
    required this.part,
    required this.selected,
    required this.onTap,
  });

  final BuildPart part;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: selected ? AppColors.softBlue : AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              PartArtwork(
                imageAsset: part.imageAsset,
                imageUrl: part.imageUrl,
                fallbackIcon: _slotIcon(part.slot),
                size: 54,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            part.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        if (part.recommended) ...[
                          const SizedBox(width: 5),
                          TagPill(
                            label: l10n.recommended,
                            icon: Icons.auto_awesome_rounded,
                            background: AppColors.accentSoft,
                            foreground: AppColors.ink,
                            fontSize: 7.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      part.specLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          formatEgp(part.price),
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.storesCount('${part.stores}'),
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 8,
                            fontWeight: FontWeight.w500,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (selected)
                const Icon(
                  Icons.radio_button_checked_rounded,
                  size: 20,
                  color: AppColors.primary,
                )
              else
                Icon(
                  Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: AppColors.lineStrong,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PowerCard extends StatelessWidget {
  const _PowerCard({required PcBuild build}) : pcBuild = build;

  final PcBuild pcBuild;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final psu = pcBuild.psuWatts;
    final ratio = psu == 0
        ? 0.0
        : (pcBuild.estimatedWatts / psu).clamp(0.0, 1.0);
    final overloaded = psu > 0 && pcBuild.estimatedWatts > psu * 0.85;
    final tone = overloaded ? AppColors.warning : AppColors.success;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.electrical_services_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                l10n.powerAndUsage,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              TagPill(
                label: overloaded ? l10n.nearLimit : l10n.safe,
                background: overloaded
                    ? AppColors.warningSoft
                    : AppColors.successSoft,
                foreground: tone,
                fontSize: 8.5,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${pcBuild.estimatedWatts}W',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l10n.estimatedConsumption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  psu == 0 ? l10n.withoutPsu : l10n.powerSupplyWatts('$psu'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: AppColors.softBlue,
              valueColor: AlwaysStoppedAnimation(tone),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            psu == 0
                ? l10n.addPsuForMargin
                : l10n.remainingPowerMargin(
                    '${(psu - pcBuild.estimatedWatts).clamp(0, psu)}',
                    '$psu',
                  ),
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 9,
              height: 1.6,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompatibilityCard extends StatelessWidget {
  const _CompatibilityCard({required PcBuild build, required this.options})
    : pcBuild = build;

  final PcBuild pcBuild;
  final Map<ComponentSlot, List<BuildPart>> options;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: pcBuild.compatibility / 100,
                  strokeWidth: 5,
                  backgroundColor: AppColors.softBlue,
                  valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                ),
                Text(
                  '${pcBuild.compatibility}%',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.partsCompatibility,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  pcBuild.warnings.isEmpty
                      ? l10n.allPartsCompatible
                      : l10n.warningsNeedReview('${pcBuild.warnings.length}'),
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 9.5,
                    height: 1.6,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('builder-compatibility-details'),
            onPressed: () =>
                _showCompatibilityDetails(context, pcBuild, options),
            icon: const Icon(Icons.info_outline_rounded),
            color: AppColors.primary,
            tooltip: l10n.viewCompatibilityDetails,
          ),
        ],
      ),
    );
  }
}

class SurfaceHint extends StatelessWidget {
  const SurfaceHint({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 9,
                height: 1.7,
                fontWeight: FontWeight.w500,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData _slotIcon(ComponentSlot slot) => switch (slot) {
  ComponentSlot.cpu => Icons.memory_rounded,
  ComponentSlot.motherboard => Icons.developer_board_rounded,
  ComponentSlot.gpu => Icons.videogame_asset_rounded,
  ComponentSlot.ram => Icons.view_module_rounded,
  ComponentSlot.psu => Icons.bolt_rounded,
  ComponentSlot.pcCase => Icons.computer_rounded,
  ComponentSlot.cooler => Icons.ac_unit_rounded,
  ComponentSlot.storage => Icons.storage_rounded,
};

String _localizedSlotName(AppLocalizations l10n, ComponentSlot slot) =>
    switch (slot) {
      ComponentSlot.cpu => l10n.componentCpu,
      ComponentSlot.motherboard => l10n.componentMotherboard,
      ComponentSlot.gpu => l10n.componentGpu,
      ComponentSlot.ram => l10n.componentRam,
      ComponentSlot.psu => l10n.componentPsu,
      ComponentSlot.pcCase => l10n.componentCase,
      ComponentSlot.cooler => l10n.componentCooler,
      ComponentSlot.storage => l10n.componentStorage,
    };
