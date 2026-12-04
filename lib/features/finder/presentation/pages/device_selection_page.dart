import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/page_top_bar.dart';
import '../../../../core/presentation/widgets/tag_pill.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency.dart';
import '../../domain/entities/finder_request.dart';
import '../bloc/finder_bloc.dart';
import '../bloc/finder_event.dart';
import '../bloc/finder_state.dart';
import '../widgets/finder_widgets.dart';
import 'requirements_page.dart';

class DeviceSelectionPage extends StatelessWidget {
  const DeviceSelectionPage({super.key});

  static const _budgetRanges = <({String label, int value, bool special})>[
    (label: '5 – 15 ألف', value: 10000, special: false),
    (label: '15 – 30 ألف', value: 22500, special: false),
    (label: '30 – 50 ألف', value: 40000, special: false),
    (label: '50 – 75 ألف', value: 62500, special: false),
    (label: '75 – 100 ألف', value: 87500, special: false),
    (label: '100 – 150 ألف', value: 125000, special: false),
    (label: 'أكثر من 150 ألف', value: 175000, special: true),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FinderBloc, FinderState>(
      builder: (context, state) {
        final request = state.request;
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                PageTopBar(
                  title: 'مساعد الاختيار',
                  subtitle: 'خطوتين ونجهّز لك أنسب ترشيحات',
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
                        step: 1,
                        total: 2,
                        label: 'الميزانية والجهاز',
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'اختار جهازك المناسب',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 24,
                          height: 1.3,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'ابدأ بميزانيتك، بعدها اختار نوع الجهاز والاستخدام.',
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12,
                          height: 1.7,
                          fontWeight: FontWeight.w500,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _BudgetCard(request: request),
                      _DeviceCard(request: request),
                      _UsageCard(request: request),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _BottomBar(
            onNext: () => _goToRequirements(context, request),
          ),
        );
      },
    );
  }

  void _goToRequirements(BuildContext context, FinderRequest request) {
    if (request.device == null) {
      AppSnack.show(
        context,
        'اختار لابتوب أو كمبيوتر مكتبي الأول.',
        icon: Icons.devices_rounded,
      );
      return;
    }
    if (request.usages.isEmpty) {
      AppSnack.show(
        context,
        'اختار استخدام واحد على الأقل.',
        icon: Icons.grid_view_rounded,
      );
      return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const RequirementsPage()));
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.request});

  final FinderRequest request;

  @override
  Widget build(BuildContext context) {
    return FinderSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FinderSectionHeading(
            icon: Icons.account_balance_wallet_outlined,
            title: 'ميزانيتك',
            badge: 'مطلوب',
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${formatNumber(request.budget)} ج.م',
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 30,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TagPill(
                  label: budgetTierLabel(request.budget),
                  background: AppColors.accent,
                  foreground: AppColors.ink,
                  fontSize: 10.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 6,
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.softBlueStrong,
              thumbColor: AppColors.surface,
              overlayColor: AppColors.primary.withValues(alpha: 0.12),
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 10,
                elevation: 2,
              ),
            ),
            child: Slider(
              value: request.budget.clamp(5000, 200000).toDouble(),
              min: 5000,
              max: 200000,
              divisions: 39,
              onChanged: (value) => context.read<FinderBloc>().add(
                FinderBudgetChanged(value.round()),
              ),
            ),
          ),
          const Row(
            children: [
              Text(
                '5,000 ج.م',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.muted,
                ),
              ),
              Spacer(),
              Text(
                '200,000 ج.م',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final half = (constraints.maxWidth - 9) / 2;
              return Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  for (final range in DeviceSelectionPage._budgetRanges)
                    SizedBox(
                      width: range.special ? constraints.maxWidth : half,
                      child: _BudgetChip(
                        label: range.label,
                        selected: request.budget == range.value,
                        special: range.special,
                        onTap: () => context.read<FinderBloc>().add(
                          FinderBudgetChanged(range.value),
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

class _BudgetChip extends StatelessWidget {
  const _BudgetChip({
    required this.label,
    required this.selected,
    required this.special,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool special;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.primary
          : (special ? AppColors.successSoft : AppColors.softBlue),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : (special
                        ? AppColors.success.withValues(alpha: 0.3)
                        : Colors.transparent),
              width: 1.1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected
                  ? Colors.white
                  : (special ? AppColors.success : AppColors.ink),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.request});

  final FinderRequest request;

  @override
  Widget build(BuildContext context) {
    return FinderSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FinderSectionHeading(
            icon: Icons.devices_rounded,
            title: 'نوع الجهاز',
            badge: 'اختر واحد',
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DeviceTile(
                  device: FinderDevice.laptop,
                  icon: Icons.laptop_mac_rounded,
                  selected: request.device == FinderDevice.laptop,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _DeviceTile(
                  device: FinderDevice.desktop,
                  icon: Icons.desktop_windows_rounded,
                  selected: request.device == FinderDevice.desktop,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.icon,
    required this.selected,
  });

  final FinderDevice device;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.read<FinderBloc>().add(FinderDeviceChanged(device)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        constraints: const BoxConstraints(minHeight: 168),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.softBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.surface
                          : AppColors.background,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(icon, size: 38, color: AppColors.primary),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    device.label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    device.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 10,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              PositionedDirectional(
                top: 0,
                end: 0,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 13,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _UsageCard extends StatelessWidget {
  const _UsageCard({required this.request});

  final FinderRequest request;

  @override
  Widget build(BuildContext context) {
    return FinderSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FinderSectionHeading(
            icon: Icons.grid_view_rounded,
            title: 'الاستخدام',
            badge: 'اختار كل المناسب',
          ),
          const SizedBox(height: 5),
          const Text(
            'هتستخدم الجهاز في إيه؟ اختار كل اللي ينطبق عليك.',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 10,
              height: 1.6,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: FinderUsage.values.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 9,
              mainAxisSpacing: 9,
              childAspectRatio: 2.55,
            ),
            itemBuilder: (context, index) {
              final usage = FinderUsage.values[index];
              final selected = request.usages.contains(usage);
              return _UsageTile(
                usage: usage,
                selected: selected,
                onTap: () =>
                    context.read<FinderBloc>().add(FinderUsageToggled(usage)),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _UsageTile extends StatelessWidget {
  const _UsageTile({
    required this.usage,
    required this.selected,
    required this.onTap,
  });

  final FinderUsage usage;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.softBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.line,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(usageIcon(usage), color: AppColors.primary, size: 21),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                usage.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 10.5,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 17,
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.onNext});

  final VoidCallback onNext;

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
        child: LimeButton(
          label: 'التالي',
          icon: Icons.arrow_back_rounded,
          expand: true,
          height: 52,
          onPressed: onNext,
        ),
      ),
    );
  }
}

String budgetTierLabel(int budget) {
  if (budget <= 15000) return 'اقتصادي';
  if (budget <= 30000) return 'متوسط';
  if (budget <= 50000) return 'متوسط – عالي';
  if (budget <= 75000) return 'عالي';
  return 'بريميوم';
}

IconData usageIcon(FinderUsage usage) => switch (usage) {
  FinderUsage.gaming => Icons.sports_esports_rounded,
  FinderUsage.programming => Icons.code_rounded,
  FinderUsage.design => Icons.palette_rounded,
  FinderUsage.videoEditing => Icons.movie_creation_rounded,
  FinderUsage.threeD => Icons.view_in_ar_rounded,
  FinderUsage.office => Icons.menu_book_rounded,
  FinderUsage.daily => Icons.laptop_rounded,
  FinderUsage.ai => Icons.memory_rounded,
};
