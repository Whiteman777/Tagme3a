import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/page_top_bar.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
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
          AppSnack.show(
            context,
            state.errorMessage!,
            icon: Icons.error_outline_rounded,
          );
        }
      },
      child: BlocBuilder<FinderBloc, FinderState>(
        builder: (context, state) {
          final request = state.request;
          final isLaptop = request.device == FinderDevice.laptop;
          return Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  PageTopBar(
                    title: 'متطلباتك',
                    subtitle: 'الخطوة 2 من 2',
                    leading: CircleIconButton(
                      icon: Icons.arrow_forward_rounded,
                      tooltip: 'رجوع',
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                      children: [
                        const FinderProgress(
                          step: 2,
                          total: 2,
                          label: 'التفضيلات',
                        ),
                        const SizedBox(height: 18),
                        const _HeroBanner(),
                        const SizedBox(height: 22),
                        _PriorityCard(request: request),
                        _PreferencesCard(request: request),
                        _MarketCard(request: request),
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
  const _HeroBanner();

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
                const Text(
                  'قولنا احتياجاتك',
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
                  'اختار الأولوية والتفضيلات، وإحنا نرشّح الأنسب '
                  'لميزانيتك من المتاجر المصرية.',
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
    final device = request.device ?? FinderDevice.desktop;
    final priorities = prioritiesFor(device);
    return FinderSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FinderSectionHeading(
            icon: Icons.speed_rounded,
            title: 'أهم أولوية',
            badge: 'اختر واحدة',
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
                priority.label,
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
    final isLaptop = request.device == FinderDevice.laptop;
    final ramOptions = isLaptop
        ? const ['8 GB', '16 GB', '32 GB', '64 GB']
        : const ['16 GB', '32 GB', '64 GB', '128 GB'];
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
        ? const ['جرافيك مدمج', 'NVIDIA GeForce RTX', 'AMD Radeon']
        : const ['جرافيك مدمج', 'NVIDIA GeForce RTX', 'AMD Radeon RX'];
    final screenOptions = const [
      '13 – 14 بوصة',
      '15 – 16 بوصة',
      '17 بوصة أو أكثر',
    ];

    return FinderSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FinderSectionHeading(
            icon: Icons.tune_rounded,
            title: 'تفضيلات إضافية',
            badge: 'اختياري',
          ),
          const SizedBox(height: 14),
          FinderPreferenceGroup(
            icon: Icons.memory_rounded,
            title: 'الرامات',
            options: ramOptions,
            selectedValue: request.ram,
            onSelected: (value) =>
                context.read<FinderBloc>().add(FinderRamChanged(value)),
          ),
          FinderPreferenceGroup(
            icon: Icons.storage_rounded,
            title: 'التخزين',
            options: storageOptions,
            selectedValue: request.storage,
            onSelected: (value) =>
                context.read<FinderBloc>().add(FinderStorageChanged(value)),
          ),
          FinderPreferenceGroup(
            icon: Icons.developer_board_rounded,
            title: 'كارت الشاشة',
            options: gpuOptions,
            selectedValue: request.gpu,
            onSelected: (value) =>
                context.read<FinderBloc>().add(FinderGpuChanged(value)),
          ),
          if (isLaptop)
            FinderPreferenceGroup(
              icon: Icons.desktop_windows_rounded,
              title: 'حجم الشاشة',
              options: screenOptions,
              selectedValue: request.screen,
              onSelected: (value) =>
                  context.read<FinderBloc>().add(FinderScreenChanged(value)),
            )
          else
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                'التجميعة المكتبية بتتكوّن من قطع منفصلة، فبنختار كل قطعة '
                'على حدة حسب الميزانية.',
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

class _MarketCard extends StatelessWidget {
  const _MarketCard({required this.request});

  final FinderRequest request;

  @override
  Widget build(BuildContext context) {
    return FinderSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FinderSectionHeading(
            icon: Icons.storefront_rounded,
            title: 'تفضيلات السوق المصري',
            badge: 'اختياري',
          ),
          const SizedBox(height: 5),
          const Text(
            'ساعدنا نختار خيارات تناسب احتياجك.',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 10,
              height: 1.6,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 12),
          for (final preference in FinderMarketPreference.values)
            _MarketTile(
              preference: preference,
              selected: request.marketPreferences.contains(preference),
            ),
        ],
      ),
    );
  }
}

class _MarketTile extends StatelessWidget {
  const _MarketTile({required this.preference, required this.selected});

  final FinderMarketPreference preference;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () =>
          context.read<FinderBloc>().add(FinderMarketToggled(preference)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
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
              preferenceIcon(preference),
              color: AppColors.primary,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    preference.label,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    preference.description,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 9.5,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? AppColors.primary : AppColors.lineStrong,
              size: 20,
            ),
          ],
        ),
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
    return FinderSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FinderSectionHeading(
            icon: Icons.laptop_rounded,
            title: 'العلامة التجارية',
            badge: 'اختياري',
          ),
          const SizedBox(height: 14),
          _BrandOption(
            label: 'بدون تفضيل',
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
                label: 'رجوع',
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
                      child: const Row(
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
                            'بنجهّز الترشيحات…',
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
                      label: 'اعرض الترشيحات',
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

IconData preferenceIcon(FinderMarketPreference preference) =>
    switch (preference) {
      FinderMarketPreference.bestValue => Icons.price_check_rounded,
      FinderMarketPreference.pickupOrShipping => Icons.local_shipping_outlined,
      FinderMarketPreference.localWarranty => Icons.verified_user_outlined,
    };
