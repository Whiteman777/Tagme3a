import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/page_top_bar.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_extensions.dart';
import '../../domain/entities/finder_request.dart';
import '../bloc/finder_bloc.dart';
import '../bloc/finder_event.dart';
import '../bloc/finder_state.dart';
import '../widgets/finder_widgets.dart';
import 'finder_results_page.dart';

class RequirementsPage extends StatelessWidget {
  const RequirementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<FinderBloc, FinderState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == FinderStatus.success && state.result != null) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const FinderResultsPage()),
          );
        } else if (state.status == FinderStatus.failure &&
            state.errorMessage != null) {
          final l10n = AppLocalizations.of(context)!;
          final message = state.request.device == null
              ? l10n.chooseLaptopOrDesktop
              : state.request.usages.isEmpty
              ? l10n.chooseAtLeastOneUse
              : l10n.finderLoadError;
          AppSnack.show(context, message, icon: Icons.error_outline_rounded);
        }
      },
      child: BlocBuilder<FinderBloc, FinderState>(
        builder: (context, state) {
          final l10n = AppLocalizations.of(context)!;
          final request = state.request;
          final isLaptop = request.device == FinderDevice.laptop;
          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  PageTopBar(
                    title: l10n.requirementsTitle,
                    subtitle: l10n.stepTwoOfTwo,
                    leading: CircleIconButton(
                      icon: Icons.arrow_forward_rounded,
                      tooltip: l10n.back,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                      children: [
                        FinderProgress(
                          step: 2,
                          total: 2,
                          label: l10n.preferences,
                        ),
                        const SizedBox(height: 18),
                        _HeroBanner(l10n: l10n),
                        const SizedBox(height: 22),
                        _PriorityCard(request: request),
                        _PreferencesCard(request: request),
                        if (isLaptop) _BrandCard(request: request),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: _BottomBar(state: state),
          );
        },
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 150,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -18,
            bottom: -22,
            child: Icon(
              Icons.tune_rounded,
              size: 150,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.requirementsHeroTitle,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 21,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  l10n.requirementsHeroDescription,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 11,
                    height: 1.65,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityCard extends StatelessWidget {
  const _PriorityCard({required this.request});

  final FinderRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final device = request.device ?? FinderDevice.desktop;
    final priorities = prioritiesFor(device);
    return FinderSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FinderSectionHeading(
            icon: Icons.speed_rounded,
            title: l10n.priorityHeading,
            badge: l10n.chooseOne,
          ),
          const SizedBox(height: 14),
          Column(
            children: [
              for (var i = 0; i < priorities.length; i += 2) ...[
                Row(
                  children: [
                    Expanded(
                      child: _PriorityTile(
                        priority: priorities[i],
                        selected: request.priority == priorities[i],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: i + 1 < priorities.length
                          ? _PriorityTile(
                              priority: priorities[i + 1],
                              selected: request.priority == priorities[i + 1],
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
                if (i + 2 < priorities.length) const SizedBox(height: 10),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PriorityTile extends StatelessWidget {
  const _PriorityTile({required this.priority, required this.selected});

  final FinderPriority priority;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return GestureDetector(
      onTap: () =>
          context.read<FinderBloc>().add(FinderPriorityChanged(priority)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.softBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.line,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.primary : AppColors.muted,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.finderPriorityName(priority),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 10.5,
                  height: 1.35,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({required this.request});

  final FinderRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isLaptop = request.device == FinderDevice.laptop;
    final ramOptions = isLaptop
        ? const ['8 GB', '16 GB', '32 GB', '64 GB']
        : const ['8 GB', '16 GB', '32 GB', '64 GB', '128 GB'];
    final storageOptions = isLaptop
        ? const ['256 GB SSD', '512 GB SSD', '1 TB SSD', '2 TB SSD']
        : const [
            '256 GB SSD',
            '512 GB SSD',
            '1 TB SSD',
            '2 TB SSD',
            '4 TB SSD',
          ];
    final gpuOptions = isLaptop
        ? [l10n.finderIntegratedGraphics, 'NVIDIA GeForce RTX', 'AMD Radeon']
        : [
            l10n.finderIntegratedGraphics,
            'NVIDIA GeForce RTX',
            'AMD Radeon RX',
          ];
    final screenOptions = [
      l10n.finderLaptopScreen13to14,
      l10n.finderLaptopScreen15to16,
      l10n.finderLaptopScreen17plus,
    ];

    return FinderSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FinderSectionHeading(
            icon: Icons.tune_rounded,
            title: l10n.preferences,
            badge: l10n.optional,
          ),
          const SizedBox(height: 14),
          FinderPreferenceGroup(
            icon: Icons.memory_rounded,
            title: l10n.componentRam,
            options: ramOptions,
            selectedValue: request.ram,
            onSelected: (value) =>
                context.read<FinderBloc>().add(FinderRamChanged(value)),
          ),
          FinderPreferenceGroup(
            icon: Icons.storage_rounded,
            title: l10n.componentStorage,
            options: storageOptions,
            selectedValue: request.storage,
            onSelected: (value) =>
                context.read<FinderBloc>().add(FinderStorageChanged(value)),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4, bottom: 10),
            child: Text(
              l10n.finderExactStorageHint,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 9.5,
                height: 1.5,
                fontWeight: FontWeight.w500,
                color: AppColors.muted,
              ),
            ),
          ),
          FinderPreferenceGroup(
            icon: Icons.developer_board_rounded,
            title: l10n.componentGpu,
            options: gpuOptions,
            selectedValue: request.gpu,
            onSelected: (value) =>
                context.read<FinderBloc>().add(FinderGpuChanged(value)),
          ),
          if (isLaptop)
            FinderPreferenceGroup(
              icon: Icons.desktop_windows_rounded,
              title: l10n.specScreen,
              options: screenOptions,
              selectedValue: request.screen,
              onSelected: (value) =>
                  context.read<FinderBloc>().add(FinderScreenChanged(value)),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                l10n.desktopBuildExplanation,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 9.5,
                  height: 1.7,
                  fontWeight: FontWeight.w500,
                  color: AppColors.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BrandCard extends StatelessWidget {
  const _BrandCard({required this.request});

  final FinderRequest request;

  static const _brands = [
    'HP',
    'Dell',
    'Lenovo',
    'ASUS',
    'Acer',
    'MSI',
    'Apple',
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return FinderSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FinderSectionHeading(
            icon: Icons.laptop_rounded,
            title: l10n.brandPreference,
            badge: l10n.optional,
          ),
          const SizedBox(height: 14),
          _BrandOption(
            label: l10n.noPreference,
            selected: request.brand == null,
            onTap: () =>
                context.read<FinderBloc>().add(const FinderBrandChanged(null)),
          ),
          const SizedBox(height: 9),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 18) / 3;
              return Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  for (final brand in _brands)
                    SizedBox(
                      width: width,
                      child: _BrandOption(
                        label: brand,
                        selected: request.brand == brand,
                        onTap: () => context.read<FinderBloc>().add(
                          FinderBrandChanged(brand),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BrandOption extends StatelessWidget {
  const _BrandOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.softBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.line,
            width: selected ? 1.3 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? AppColors.primary : AppColors.muted,
              size: 18,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.state});

  final FinderState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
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
                label: AppLocalizations.of(context)!.back,
                icon: Icons.arrow_forward_rounded,
                height: 50,
                onPressed: state.isSubmitting
                    ? null
                    : () => Navigator.of(context).maybePop(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: state.isSubmitting
                  ? Container(
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: AppColors.ink,
                            ),
                          ),
                          SizedBox(width: 9),
                          Text(
                            AppLocalizations.of(context)!
                                .preparingRecommendations,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    )
                  : LimeButton(
                      label: AppLocalizations.of(context)!.showRecommendations,
                      icon: Icons.auto_awesome_rounded,
                      expand: true,
                      height: 50,
                      onPressed: () => context.read<FinderBloc>().add(
                        const FinderSubmitted(),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
