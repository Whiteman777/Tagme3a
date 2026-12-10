import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/domain/entities/pc_build.dart';
import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/empty_state.dart';
import '../../../../core/presentation/widgets/page_top_bar.dart';
import '../../../../core/presentation/widgets/tag_pill.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_extensions.dart';
import '../../../builder/presentation/bloc/builder_bloc.dart';
import '../../../builder/presentation/bloc/builder_event.dart';
import '../../../navigation/presentation/cubit/navigation_cubit.dart';
import '../../../saved_builds/data/saved_build_repository.dart';
import '../../../saved_builds/domain/saved_build.dart';
import '../../domain/entities/finder_request.dart';
import '../../domain/entities/finder_result.dart';
import '../bloc/finder_bloc.dart';
import '../bloc/finder_event.dart';
import '../bloc/finder_state.dart';

class FinderResultsPage extends StatelessWidget {
  const FinderResultsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<FinderBloc, FinderState>(
      builder: (context, state) {
        final result = state.result;
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                PageTopBar(
                  title: l10n.recommendationsTitle,
                  subtitle: result == null
                      ? l10n.finderPreparingRecommendations
                      : '${result.request.device == null ? '' : '${l10n.finderDeviceName(result.request.device!)} · '}${l10n.formatEgp(result.request.budget)}',
                  actions: [
                    CircleIconButton(
                      icon: Icons.tune_rounded,
                      tooltip: l10n.editRequirements,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
                Expanded(
                  child: switch (state.status) {
                    FinderStatus.loading => const _LoadingView(),
                    _ when result == null || result.isEmpty => _EmptyView(
                      onRetry: () => context.read<FinderBloc>().add(
                        const FinderSubmitted(),
                      ),
                      result: result,
                    ),
                    _ => _ResultsList(result: result),
                  },
                ),
              ],
            ),
          ),
          bottomNavigationBar: result == null || result.isEmpty
              ? null
              : _BottomBar(
                  onEdit: () => Navigator.of(context).maybePop(),
                  onRestart: () {
                    context.read<FinderBloc>().add(const FinderReset());
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                ),
        );
      },
    );
  }
}

void _openInBuilder(BuildContext context, FinderBuild finderBuild) {
  final l10n = AppLocalizations.of(context)!;
  final parts = <ComponentSlot, BuildPart>{};
  for (final component in finderBuild.components) {
    final slot = switch (component.slot) {
      'cpu' => ComponentSlot.cpu,
      'motherboard' => ComponentSlot.motherboard,
      'gpu' => ComponentSlot.gpu,
      'ram' => ComponentSlot.ram,
      'psu' => ComponentSlot.psu,
      'case' || 'pc_case' => ComponentSlot.pcCase,
      'cooler' => ComponentSlot.cooler,
      'storage' => ComponentSlot.storage,
      _ => null,
    };
    final productId = component.productId;
    final price = component.priceEgp;
    if (slot == null || productId == null || price == null) {
      AppSnack.show(
        context,
        l10n.buildLoadError,
        icon: Icons.error_outline_rounded,
      );
      return;
    }

    final wattageText = '${component.name} ${component.model ?? ''}';
    final wattageMatch = slot == ComponentSlot.psu
        ? RegExp(
            r'\b(\d{3,4})\s?W\b',
            caseSensitive: false,
          ).firstMatch(wattageText)
        : null;
    final catalogPart = _catalogPartFor(
      context.read<BuilderBloc>().state.options[slot],
      productId,
    );
    final specs = <String, String>{
      if (catalogPart != null) ...catalogPart.specs,
      ...component.specs,
    };

    parts[slot] = BuildPart(
      id: '$productId',
      slot: slot,
      name: component.name,
      brand: component.brand,
      specLine:
          component.model ??
          'category|${component.slot == 'pc_case' ? 'case' : component.slot}',
      imageAsset: catalogPart?.imageAsset,
      imageUrl: component.imageUrl ?? catalogPart?.imageUrl,
      specs: specs,
      price: price,
      stores: catalogPart?.stores ?? (component.merchantKey == null ? 0 : 1),
      powerDraw: estimatedPartPowerDraw(slot, specs),
      wattage:
          _specInt(specs, const ['wattage', 'power_w', 'watts', 'watt']) ??
          catalogPart?.wattage ??
          int.tryParse(wattageMatch?.group(1) ?? ''),
      minimumPsuW:
          catalogPart?.minimumPsuW ??
          (slot == ComponentSlot.gpu
              ? _specInt(specs, const ['minimum_psu_w'])
              : null),
      compatible: finderBuild.compatible,
      recommended: true,
      note: catalogPart?.note,
    );
  }
  if (parts.isEmpty) {
    AppSnack.show(
      context,
      l10n.noAvailableParts,
      icon: Icons.error_outline_rounded,
    );
    return;
  }

  context.read<BuilderBloc>().add(BuilderBuildLoaded(parts));
  Navigator.of(context).push(AppRoutes.builder());
}

BuildPart? _catalogPartFor(List<BuildPart>? options, int productId) {
  for (final part in options ?? const <BuildPart>[]) {
    if (part.id == '$productId' || part.backendId == productId) return part;
  }
  return null;
}

int? _specInt(Map<String, String> specs, List<String> keys) {
  for (final key in keys) {
    for (final entry in specs.entries) {
      if (entry.key.toLowerCase() != key) continue;
      final match = RegExp(r'\d+').firstMatch(entry.value);
      if (match != null) return int.tryParse(match.group(0)!);
    }
  }
  return null;
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 14),
          Text(
            l10n.finderPreparingRecommendations,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onRetry, this.result});

  final VoidCallback onRetry;
  final FinderResult? result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final minimum = result?.minimumBudgetEgp;
    final priorityNeedsLaptopData =
        result?.isEmpty == true &&
        result?.request.device == FinderDevice.laptop &&
        (result?.request.priority == FinderPriority.portability ||
            result?.request.priority == FinderPriority.batteryLife);
    return EmptyState(
      icon: Icons.search_off_rounded,
      title: l10n.noRecommendations,
      message: priorityNeedsLaptopData
          ? l10n.finderPriorityDataUnavailable
          : minimum != null && minimum > result!.request.budget
          ? l10n.finderBudgetMinimum(l10n.formatEgp(minimum))
          : l10n.noRecommendationsMessage,
      actionLabel: l10n.retry,
      onAction: onRetry,
    );
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({required this.result});

  final FinderResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isLaptop = result.request.device == FinderDevice.laptop;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        _RequestSummary(result: result),
        const SizedBox(height: 14),
        _SourceBanner(result: result),
        if (result.lowerBudgetEgp != null ||
            result.upperBudgetEgp != null ||
            result.minimumBudgetEgp != null) ...[
          const SizedBox(height: 12),
          _BudgetGuidance(result: result),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            Flexible(
              child: Text(
                isLaptop ? l10n.finderLaptopPicks : l10n.finderDesktopPicks,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 7),
            TagPill(
              label:
                  '${isLaptop ? result.laptops.length : result.builds.length}',
              background: AppColors.softBlue,
              foreground: AppColors.primary,
              fontSize: 9,
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (isLaptop)
          for (var i = 0; i < result.laptops.length; i++) ...[
            _LaptopResultCard(
              laptop: result.laptops[i],
              rank: i + 1,
              budget: result.request.budget,
            ),
            const SizedBox(height: 12),
          ]
        else
          for (var i = 0; i < result.builds.length; i++) ...[
            _BuildResultCard(
              finderBuild: result.builds[i],
              rank: i + 1,
              budget: result.request.budget,
              isHigherPerformance:
                  i > 0 &&
                  _isMeaningfullyHigher(result.builds[i], result.builds.first),
            ),
            const SizedBox(height: 12),
          ],
        const SizedBox(height: 4),
        const _FinePrint(),
      ],
    );
  }
}

class _RequestSummary extends StatelessWidget {
  const _RequestSummary({required this.result});

  final FinderResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final request = result.request;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10n.requestSummary,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              TagPill(
                label: request.device == null
                    ? l10n.deviceType
                    : l10n.finderDeviceName(request.device!),
                icon: switch (request.device) {
                  FinderDevice.laptop => Icons.laptop_mac_rounded,
                  FinderDevice.desktop => Icons.desktop_windows_rounded,
                  null => Icons.devices_rounded,
                },
                background: Colors.white.withValues(alpha: 0.14),
                foreground: Colors.white,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.formatEgp(request.budget),
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 28,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final usage in request.usages)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    l10n.finderUsageName(usage),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.flag_outlined, size: 14, color: AppColors.accent),
              const SizedBox(width: 5),
              Text(
                l10n.finderPriorityName(request.priority),
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.82),
                ),
              ),
              const Spacer(),
            ],
          ),
        ],
      ),
    );
  }
}

class _SourceBanner extends StatelessWidget {
  const _SourceBanner({required this.result});

  final FinderResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isLive = result.fromBackend;
    final foreground = isLive ? AppColors.success : AppColors.warning;
    final background = isLive ? AppColors.successSoft : AppColors.warningSoft;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: foreground.withValues(alpha: 0.16)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isLive ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
            size: 17,
            color: foreground,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isLive ? l10n.finderLiveSource : l10n.finderFallbackSource,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 9.5,
                height: 1.6,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetGuidance extends StatelessWidget {
  const _BudgetGuidance({required this.result});

  final FinderResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final budget = result.request.budget;
    final minimum = result.minimumBudgetEgp;
    final lines = <String>[
      if (result.lowerBudgetEgp case final amount? when amount < budget)
        l10n.finderBudgetLowerOption(l10n.formatEgp(amount)),
      if (result.upperBudgetEgp case final amount? when amount > budget)
        l10n.finderBudgetUpperOption(l10n.formatEgp(amount)),
      if (minimum != null && minimum > budget && result.isEmpty)
        l10n.finderBudgetMinimum(l10n.formatEgp(minimum)),
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                line,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 10,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecommendationExplanation extends StatelessWidget {
  const _RecommendationExplanation({required this.text, required this.sources});

  final String text;
  final List<FinderSource> sources;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                l10n.recommendationExplanation,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            text,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 9,
              height: 1.55,
              fontWeight: FontWeight.w500,
              color: AppColors.inkSoft,
            ),
          ),
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 5),
            Wrap(
              spacing: 4,
              runSpacing: 0,
              children: [
                for (final source in sources)
                  TextButton.icon(
                    onPressed: () async {
                      final uri = Uri.tryParse(source.url);
                      if (uri != null &&
                          {'http', 'https'}.contains(uri.scheme) &&
                          uri.host.isNotEmpty) {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 12),
                    label: Text(l10n.merchantOffer),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LaptopResultCard extends StatelessWidget {
  const _LaptopResultCard({
    required this.laptop,
    required this.rank,
    required this.budget,
  });

  final FinderLaptop laptop;
  final int rank;
  final int budget;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final overBudget = laptop.priceEgp > budget;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: rank == 1
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.line,
          width: rank == 1 ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.04),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showDetails(context),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: 6,
                  children: [
                    TagPill(
                      label: rank == 1 ? l10n.firstChoice : '#$rank',
                      icon: rank == 1 ? Icons.emoji_events_rounded : null,
                      background: rank == 1
                          ? AppColors.accent
                          : AppColors.background,
                      foreground: AppColors.ink,
                      fontSize: 8.5,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                    ),
                    TagPill(
                      label: l10n.matchPercent('${laptop.fitScore}'),
                      icon: Icons.auto_awesome_rounded,
                      background: AppColors.successSoft,
                      foreground: AppColors.success,
                      fontSize: 9,
                    ),
                  ],
                ),
                if (laptop.specCoverage case final coverage?) ...[
                  const SizedBox(height: 7),
                  Text(
                    l10n.finderSpecCoverage(
                      '${(coverage * 100).round().clamp(0, 100)}',
                    ),
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        color: AppColors.softBlue,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.laptop_mac_rounded,
                        size: 38,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            laptop.brand,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            laptop.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13.5,
                              height: 1.35,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            l10n.formatEgp(laptop.priceEgp),
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          if (overBudget) ...[
                            const SizedBox(height: 3),
                            Text(
                              l10n.aboveBudgetBy(
                                l10n.formatEgp(laptop.priceEgp - budget),
                              ),
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.warning,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (laptop.specs.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (final spec in laptop.specs)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.line),
                          ),
                          child: Text(
                            spec,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (laptop.reasons.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 13,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          l10n.localizedLaptopReason(laptop.reasons.first),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 9,
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (laptop.explanation.isNotEmpty ||
                    laptop.sources.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _RecommendationExplanation(
                    text: laptop.explanation.isNotEmpty
                        ? laptop.explanation
                        : laptop.reasons.isNotEmpty
                        ? l10n.localizedLaptopReason(laptop.reasons.first)
                        : l10n.laptopRecommendationDisclaimer,
                    sources: laptop.sources,
                  ),
                ],
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Text(
                      l10n.viewDetails,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      Icons.chevron_left_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const Spacer(),
                    Text(
                      laptop.merchantKey ?? l10n.bestAvailableOffer,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDetails(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        return Container(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.82),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.lineStrong,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    laptop.name,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 19,
                      height: 1.35,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${laptop.brand} · ${l10n.matchPercent('${laptop.fitScore}')}',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.formatEgp(laptop.priceEgp),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  if (laptop.specs.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      l10n.keySpecifications,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final spec in laptop.specs)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: AppColors.success,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                spec,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 11,
                                  height: 1.6,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.inkSoft,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (laptop.reasons.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      l10n.whyThisLaptop,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final reason in laptop.reasons)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: AppColors.accentDeep,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                l10n.localizedLaptopReason(reason),
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 11,
                                  height: 1.6,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.inkSoft,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (laptop.warnings.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    for (final warning in laptop.warnings)
                      Container(
                        margin: const EdgeInsets.only(bottom: 7),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.warningSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 15,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                l10n.localizedFinderWarning(warning),
                                style: TextStyle(
                                  fontFamily: AppTheme.fontFamily,
                                  fontSize: 10,
                                  height: 1.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.inkSoft,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (laptop.offerUrl != null) ...[
                    const SizedBox(height: 10),
                    SoftButton(
                      label: l10n.copyBestOfferLink,
                      icon: Icons.link_rounded,
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: laptop.offerUrl!),
                        );
                        AppSnack.show(
                          sheetContext,
                          l10n.copyOfferLinkSuccess,
                          icon: Icons.check_circle_rounded,
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 8),
                  LimeButton(
                    label: l10n.saveToFavorites,
                    icon: Icons.bookmark_add_rounded,
                    expand: true,
                    onPressed: () async {
                      Navigator.of(sheetContext).pop();
                      await _confirmAndSaveLaptop(context, laptop);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

Future<void> _confirmAndSaveDesktop(
  BuildContext context,
  FinderBuild finderBuild,
) async {
  final l10n = AppLocalizations.of(context)!;
  final name = await _showSaveNameDialog(
    context: context,
    initialName: l10n.saveNewBuild,
    title: l10n.saveBuildTitle,
    label: l10n.buildName,
    hint: l10n.buildNameExample,
  );
  if (name == null || name.isEmpty || !context.mounted) return;

  final productIds = finderBuild.components
      .map((component) => component.productId)
      .whereType<int>()
      .toSet()
      .toList(growable: false);

  if (productIds.isEmpty) {
    AppSnack.show(
      context,
      l10n.saveUnavailableNoProductIds,
      icon: Icons.info_outline_rounded,
    );
    return;
  }

  final item = SavedRecommendation(
    id: 'desktop-${DateTime.now().microsecondsSinceEpoch}',
    name: name,
    kind: 'desktop',
    createdAt: DateTime.now(),
    payload: {
      'product_ids': productIds,
      'components': finderBuild.components
          .where(
            (component) =>
                component.productId != null && component.priceEgp != null,
          )
          .map(
            (component) => {
              'slot': component.slot,
              'product_id': component.productId,
              'name': component.name,
              'brand': component.brand,
              'model': component.model,
              'price_egp': component.priceEgp,
              'merchant_key': component.merchantKey,
              'image_url': component.imageUrl,
            },
          )
          .toList(growable: false),
      'total_egp': finderBuild.totalEgp,
      'compatible': finderBuild.compatible,
      'complete': finderBuild.complete,
      'estimated_load_w': finderBuild.estimatedLoadW,
      'recommended_psu_w': finderBuild.recommendedPsuW,
    },
  );

  try {
    final saved = await context.read<SavedBuildRepository>().save(item);
    if (!context.mounted) return;
    AppSnack.show(
      context,
      l10n.savedToMyBuilds(saved.name),
      icon: Icons.bookmark_added_rounded,
    );
  } catch (_) {
    if (!context.mounted) return;
    AppSnack.show(
      context,
      l10n.saveBuildFailed,
      icon: Icons.error_outline_rounded,
    );
  }
}

Future<void> _confirmAndSaveLaptop(
  BuildContext context,
  FinderLaptop laptop,
) async {
  final l10n = AppLocalizations.of(context)!;
  final name = await _showSaveNameDialog(
    context: context,
    initialName: normalizeSavedRecommendationName(laptop.name),
    title: l10n.saveLaptopTitle,
    label: l10n.laptopChoiceName,
    hint: l10n.laptopNameExample,
  );
  if (name == null || name.isEmpty || !context.mounted) return;

  final item = SavedRecommendation(
    id: 'laptop-${DateTime.now().microsecondsSinceEpoch}',
    name: name,
    kind: 'laptop',
    createdAt: DateTime.now(),
    payload: {
      'laptop_id': laptop.id,
      'brand': laptop.brand,
      'model_name': laptop.name,
      'price_egp': laptop.priceEgp,
      'image_url': laptop.imageUrl,
      'match_percent': laptop.fitScore,
      'merchant_key': laptop.merchantKey,
      'offer_url': laptop.offerUrl,
      'specs': laptop.specs,
      'reasons': laptop.reasons,
      'warnings': laptop.warnings,
    },
  );

  try {
    await context.read<SavedBuildRepository>().save(item);
  } catch (_) {
    if (!context.mounted) return;
    AppSnack.show(
      context,
      l10n.saveLaptopFailed,
      icon: Icons.error_outline_rounded,
    );
    return;
  }
  if (!context.mounted) return;
  AppSnack.show(
    context,
    l10n.savedToMyBuilds(name),
    icon: Icons.bookmark_added_rounded,
  );
  context.read<NavigationCubit>().goHome();
  Navigator.of(context).popUntil((route) => route.isFirst);
}

Future<String?> _showSaveNameDialog({
  required BuildContext context,
  required String initialName,
  required String title,
  required String label,
  required String hint,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _SaveNameDialog(
      initialName: initialName,
      title: title,
      label: label,
      hint: hint,
    ),
  );
}

class _SaveNameDialog extends StatefulWidget {
  const _SaveNameDialog({
    required this.initialName,
    required this.title,
    required this.label,
    required this.hint,
  });

  final String initialName;
  final String title;
  final String label;
  final String hint;

  @override
  State<_SaveNameDialog> createState() => _SaveNameDialogState();
}

class _SaveNameDialogState extends State<_SaveNameDialog> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: normalizeSavedRecommendationName(widget.initialName),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _nameController,
        autofocus: true,
        maxLength: savedRecommendationNameMaxLength,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
        ),
        textDirection: Directionality.of(context),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(AppLocalizations.of(context)!.cancelAction),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context)
                  .pop(normalizeSavedRecommendationName(_nameController.text)),
          child: Text(AppLocalizations.of(context)!.saveAction),
        ),
      ],
    );
  }
}

bool _isMeaningfullyHigher(FinderBuild build, FinderBuild baseline) {
  final score = build.score;
  final baselineScore = baseline.score;
  return score != null &&
      baselineScore != null &&
      baselineScore > 0 &&
      score >= baselineScore * 1.05;
}

class _BuildResultCard extends StatefulWidget {
  const _BuildResultCard({
    required this.finderBuild,
    required this.rank,
    required this.budget,
    required this.isHigherPerformance,
  });

  final FinderBuild finderBuild;
  final int rank;
  final int budget;
  final bool isHigherPerformance;

  @override
  State<_BuildResultCard> createState() => _BuildResultCardState();
}

class _BuildResultCardState extends State<_BuildResultCard> {
  FinderBuild? _selectedGpuBuild;
  FinderComponent? _selectedCase;

  FinderBuild _activeBuild() => _selectedGpuBuild ?? widget.finderBuild;

  FinderBuild _displayBuild() {
    final original = _activeBuild();
    final selectedCase = _selectedCase;
    final originalCase = _caseComponent(original.components);
    if (selectedCase == null || originalCase == null) return original;

    final total = _totalWithCase(original, selectedCase);
    return original.copyWith(
      components: original.components
          .map(
            (component) =>
                _isCaseSlot(component.slot) ? selectedCase : component,
          )
          .toList(growable: false),
      overBudgetBy: total > widget.budget ? total - widget.budget : 0,
      totalEgp: total,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sourceBuild = widget.finderBuild;
    final selectedBuild = _activeBuild();
    final finderBuild = _displayBuild();
    final originalGpu = _gpuComponent(sourceBuild.components);
    final originalCase = _caseComponent(selectedBuild.components);
    final rank = widget.rank;
    final isBestValue = rank == 1;
    final badgeLabel = isBestValue
        ? l10n.bestValue
        : widget.isHigherPerformance
        ? l10n.higherPerformance
        : l10n.alternativeBuild;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: rank == 1
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.line,
          width: rank == 1 ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.04),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TagPill(
                label: badgeLabel,
                icon: isBestValue
                    ? Icons.savings_rounded
                    : widget.isHigherPerformance
                    ? Icons.rocket_launch_rounded
                    : Icons.tune_rounded,
                background: isBestValue ? AppColors.accent : AppColors.softBlue,
                foreground: AppColors.ink,
                fontSize: 8.5,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              const Spacer(),
              TagPill(
                label: finderBuild.compatible
                    ? l10n.compatible
                    : l10n.needsReview,
                icon: finderBuild.compatible
                    ? Icons.verified_rounded
                    : Icons.warning_amber_rounded,
                background: finderBuild.compatible
                    ? AppColors.successSoft
                    : AppColors.warningSoft,
                foreground: finderBuild.compatible
                    ? AppColors.success
                    : AppColors.warning,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                l10n.formatEgp(finderBuild.totalEgp),
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 22,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 7),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  l10n.partsCount('${finderBuild.components.length}'),
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
          if (finderBuild.isOverBudget) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.closestBuildOverBudget(
                        l10n.formatEgp(finderBuild.overBudgetBy),
                      ),
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 9,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 11),
          Row(
            children: [
              _BuildStat(
                icon: Icons.bolt_rounded,
                label: l10n.powerConsumption,
                value: finderBuild.estimatedLoadW == null
                    ? '—'
                    : '${finderBuild.estimatedLoadW}W',
              ),
              _BuildStat(
                icon: Icons.power_rounded,
                label: l10n.recommendedPsu,
                value: finderBuild.recommendedPsuW == null
                    ? '—'
                    : '${finderBuild.recommendedPsuW}W',
              ),
              _BuildStat(
                icon: Icons.memory_rounded,
                label: l10n.finderBuildStatus,
                value: finderBuild.complete
                    ? l10n.finderBuildComplete
                    : l10n.finderBuildIncomplete,
              ),
            ],
          ),
          if (finderBuild.issues.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 15,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.localizedBuildIssue(finderBuild.issues.first),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 9,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (finderBuild.explanation.isNotEmpty ||
              finderBuild.sources.isNotEmpty) ...[
            const SizedBox(height: 10),
            _RecommendationExplanation(
              text: finderBuild.explanation.isNotEmpty
                  ? finderBuild.explanation
                  : l10n.builderExplanationFallback,
              sources: finderBuild.sources,
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 6),
          for (final component in finderBuild.components)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.softBlue,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      componentIcon(component.slot),
                      size: 15,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.finderComponentName(component.slot),
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.muted,
                          ),
                        ),
                        Text(
                          component.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (component.priceEgp != null)
                    Text(
                      l10n.formatEgp(component.priceEgp!),
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                ],
              ),
            ),
          if (sourceBuild.gpuAlternatives.isNotEmpty) ...[
            const SizedBox(height: 4),
            Material(
              color: Colors.transparent,
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.videogame_asset_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
                title: Text(
                  l10n.gpuOptionsCount('${sourceBuild.gpuAlternatives.length}'),
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                children: [
                  if (originalGpu != null)
                    _BuildOptionRow(
                      name: originalGpu.name,
                      subtitle: l10n.originalGpu,
                      totalEgp: sourceBuild.totalEgp,
                      selected: _selectedGpuBuild == null,
                      onTap: () => setState(() {
                        _selectedGpuBuild = null;
                        _selectedCase = null;
                      }),
                    ),
                  for (final alternative in sourceBuild.gpuAlternatives)
                    _BuildOptionRow(
                      name:
                          _gpuComponent(alternative.components)?.name ??
                          l10n.componentGpu,
                      totalEgp: alternative.totalEgp,
                      selected: _selectedGpuBuild == alternative,
                      onTap: () => setState(() {
                        _selectedGpuBuild = alternative;
                        _selectedCase = null;
                      }),
                    ),
                ],
              ),
            ),
          ],
          if (selectedBuild.caseAlternatives.isNotEmpty) ...[
            const SizedBox(height: 4),
            Material(
              color: Colors.transparent,
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.computer_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
                title: Text(
                  l10n.caseOptionsCount(
                    '${selectedBuild.caseAlternatives.length}',
                  ),
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                children: [
                  if (originalCase != null)
                    _BuildOptionRow(
                      name: originalCase.name,
                      subtitle: l10n.originalCase,
                      totalEgp: _totalWithCase(selectedBuild, originalCase),
                      selected: _selectedCase == null,
                      onTap: () => setState(() => _selectedCase = null),
                    ),
                  for (final alternative in selectedBuild.caseAlternatives)
                    _BuildOptionRow(
                      name: alternative.name,
                      totalEgp: _totalWithCase(selectedBuild, alternative),
                      selected: _selectedCase == alternative,
                      onTap: () => setState(() => _selectedCase = alternative),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          LimeButton(
            label: l10n.saveToFavorites,
            icon: Icons.bookmark_add_rounded,
            expand: true,
            height: 44,
            onPressed: () => _confirmAndSaveDesktop(context, finderBuild),
          ),
          const SizedBox(height: 8),
          LimeButton(
            label: l10n.openBuildInBuilder,
            icon: Icons.build_circle_rounded,
            expand: true,
            height: 44,
            onPressed: () => _openInBuilder(context, finderBuild),
          ),
        ],
      ),
    );
  }
}

int _totalWithCase(FinderBuild build, FinderComponent selectedCase) {
  final originalCase = _caseComponent(build.components);
  final originalPrice = originalCase?.priceEgp;
  final selectedPrice = selectedCase.priceEgp;
  if (originalPrice == null || selectedPrice == null) return build.totalEgp;
  return build.totalEgp - originalPrice + selectedPrice;
}

FinderComponent? _caseComponent(List<FinderComponent> components) {
  for (final component in components) {
    if (_isCaseSlot(component.slot)) return component;
  }
  return null;
}

FinderComponent? _gpuComponent(List<FinderComponent> components) {
  for (final component in components) {
    if (component.slot == 'gpu') return component;
  }
  return null;
}

bool _isCaseSlot(String slot) => slot == 'case' || slot == 'pc_case';

class _BuildOptionRow extends StatelessWidget {
  const _BuildOptionRow({
    required this.name,
    required this.totalEgp,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String name;
  final String? subtitle;
  final int totalEgp;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppColors.primary : AppColors.muted,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 8,
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l10n.formatEgp(totalEgp),
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuildStat extends StatelessWidget {
  const _BuildStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 8,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _FinePrint extends StatelessWidget {
  const _FinePrint();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 15,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.finderPriceDisclaimer,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 9,
                height: 1.6,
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

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.onEdit, required this.onRestart});

  final VoidCallback onEdit;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 12, 20, 14),
        child: Row(
          children: [
            Expanded(
              child: SoftButton(
                label: l10n.editRequirements,
                icon: Icons.tune_rounded,
                height: 48,
                onPressed: onEdit,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LimeButton(
                label: l10n.newSearch,
                icon: Icons.refresh_rounded,
                expand: true,
                height: 48,
                onPressed: onRestart,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData componentIcon(String slot) => switch (slot) {
  'cpu' => Icons.memory_rounded,
  'motherboard' => Icons.developer_board_rounded,
  'gpu' => Icons.videogame_asset_rounded,
  'ram' => Icons.view_module_rounded,
  'psu' => Icons.bolt_rounded,
  'case' || 'pc_case' => Icons.computer_rounded,
  'cooler' => Icons.ac_unit_rounded,
  'storage' => Icons.storage_rounded,
  _ => Icons.extension_rounded,
};
