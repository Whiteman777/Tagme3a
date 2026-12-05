import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/empty_state.dart';
import '../../../../core/presentation/widgets/page_top_bar.dart';
import '../../../../core/presentation/widgets/tag_pill.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency.dart';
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
                  title: 'ترشيحاتك',
                  subtitle: result == null
                      ? 'بنجهّز لك أفضل الخيارات'
                      : '${result.request.device?.label ?? ''} · ${formatEgp(result.request.budget)}',
                  leading: CircleIconButton(
                    icon: Icons.arrow_forward_rounded,
                    tooltip: 'رجوع',
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  actions: [
                    CircleIconButton(
                      icon: Icons.tune_rounded,
                      tooltip: 'تعديل المتطلبات',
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

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 14),
          Text(
            'بندوّر على أفضل ترشيحات…',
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
  const _EmptyView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.search_off_rounded,
      title: 'مفيش ترشيحات مناسبة حالياً',
      message:
          'الأسعار الحالية لم تجتز شروط المخزون أو التحديث أو التوافق. جرّب ميزانية أعلى أو استخداماً أقل طلباً، أو عد المحاولة بعد تحديث الأسعار.',
      actionLabel: 'إعادة المحاولة',
      onAction: onRetry,
    );
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({required this.result});

  final FinderResult result;

  @override
  Widget build(BuildContext context) {
    final isLaptop = result.request.device == FinderDevice.laptop;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        _RequestSummary(result: result),
        const SizedBox(height: 14),
        _SourceBanner(result: result),
        const SizedBox(height: 18),
        Row(
          children: [
            Flexible(
              child: Text(
                isLaptop ? 'أفضل اختيارات اللابتوب' : 'تجميعات مقترحة',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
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
              const Text(
                'ملخص طلبك',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              TagPill(
                label: request.device?.label ?? 'جهاز',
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
            formatEgp(request.budget),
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
                    usage.label,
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
              const Icon(
                Icons.flag_outlined,
                size: 14,
                color: AppColors.accent,
              ),
              const SizedBox(width: 5),
              Text(
                request.priority.label,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.82),
                ),
              ),
              const Spacer(),
              if (request.marketPreferences.isNotEmpty)
                Text(
                  '${request.marketPreferences.length} تفضيل سوق',
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.62),
                  ),
                ),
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
              isLive
                  ? 'الترشيحات جاية مباشرة من خادم تجميعة بأسعار المتاجر.'
                  : (result.notice ??
                        'تعذر الوصول للخادم — دي ترشيحات محلية تقريبية.'),
              style: const TextStyle(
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
                Row(
                  children: [
                    TagPill(
                      label: rank == 1 ? 'الاختيار الأول' : '#$rank',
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
                    const Spacer(),
                    TagPill(
                      label: 'تطابق ${laptop.matchPercent}%',
                      icon: Icons.auto_awesome_rounded,
                      background: AppColors.successSoft,
                      foreground: AppColors.success,
                      fontSize: 9,
                    ),
                  ],
                ),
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
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13.5,
                              height: 1.35,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            formatEgp(laptop.priceEgp),
                            style: const TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          if (overBudget) ...[
                            const SizedBox(height: 3),
                            Text(
                              'أعلى من الميزانية بـ ${formatEgp(laptop.priceEgp - budget)}',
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
                            style: const TextStyle(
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
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 13,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          laptop.reasons.first,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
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
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Text(
                      'اعرف التفاصيل',
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(
                      Icons.chevron_left_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const Spacer(),
                    Text(
                      laptop.merchantKey ?? 'أفضل سعر متاح',
                      style: const TextStyle(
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        return Container(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.82),
          decoration: const BoxDecoration(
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
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 19,
                      height: 1.35,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${laptop.brand} · تطابق ${laptop.matchPercent}%',
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    formatEgp(laptop.priceEgp),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  if (laptop.specs.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'المواصفات',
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
                                style: const TextStyle(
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
                    const Text(
                      'ليه الاختيار ده؟',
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
                            const Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: AppColors.accentDeep,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                reason,
                                style: const TextStyle(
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
                                warning,
                                style: const TextStyle(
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
                      label: 'انسخ رابط أفضل عرض',
                      icon: Icons.link_rounded,
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: laptop.offerUrl!),
                        );
                        AppSnack.show(
                          sheetContext,
                          'تم نسخ رابط العرض.',
                          icon: Icons.check_circle_rounded,
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 8),
                  LimeButton(
                    label: 'اعجبني واحفظ',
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
  final nameController = TextEditingController(text: 'تجميعة جديدة');
  final name = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('احفظ التجميعة'),
      content: TextField(
        controller: nameController,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'اسم التجميعة',
          hintText: 'مثال: تجميعة الألعاب',
        ),
        textDirection: TextDirection.rtl,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(dialogContext).pop(nameController.text.trim()),
          child: const Text('احفظ'),
        ),
      ],
    ),
  );
  nameController.dispose();
  if (name == null || name.isEmpty || !context.mounted) return;

  final productIds = finderBuild.components
      .map((component) => component.productId)
      .whereType<int>()
      .toSet()
      .toList(growable: false);

  if (productIds.isEmpty) {
    AppSnack.show(
      context,
      'الحفظ غير متاح لأن النتيجة لا تحتوي على معرفات منتجات صريحة.',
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
      'total_egp': finderBuild.totalEgp,
      'compatible': finderBuild.compatible,
      'complete': finderBuild.complete,
      'estimated_load_w': finderBuild.estimatedLoadW,
      'recommended_psu_w': finderBuild.recommendedPsuW,
    },
  );

  await SavedBuildRepository().save(item);
  AppSnack.show(
    context,
    'تم حفظ "$name" في تجميعاتي',
    icon: Icons.bookmark_added_rounded,
  );
}

Future<void> _confirmAndSaveLaptop(
  BuildContext context,
  FinderLaptop laptop,
) async {
  final nameController = TextEditingController(text: laptop.name);
  final name = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('احفظ اللابتوب'),
      content: TextField(
        controller: nameController,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'اسم الاختيار',
          hintText: 'مثال: لابتوب المونتاج',
        ),
        textDirection: TextDirection.rtl,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(dialogContext).pop(nameController.text.trim()),
          child: const Text('احفظ'),
        ),
      ],
    ),
  );
  nameController.dispose();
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
      'match_percent': laptop.matchPercent,
      'merchant_key': laptop.merchantKey,
      'offer_url': laptop.offerUrl,
      'specs': laptop.specs,
      'reasons': laptop.reasons,
      'warnings': laptop.warnings,
    },
  );

  await SavedBuildRepository().save(item);
  AppSnack.show(
    context,
    'تم حفظ "$name" في تجميعاتي',
    icon: Icons.bookmark_added_rounded,
  );
}

class _BuildResultCard extends StatelessWidget {
  const _BuildResultCard({
    required this.finderBuild,
    required this.rank,
    required this.budget,
  });

  final FinderBuild finderBuild;
  final int rank;
  final int budget;

  @override
  Widget build(BuildContext context) {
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
                label: rank == 1 ? 'أفضل قيمة' : 'أداء أعلى',
                icon: rank == 1
                    ? Icons.savings_rounded
                    : Icons.rocket_launch_rounded,
                background: rank == 1 ? AppColors.accent : AppColors.softBlue,
                foreground: AppColors.ink,
                fontSize: 8.5,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              const Spacer(),
              TagPill(
                label: finderBuild.compatible ? 'متوافقة' : 'تحتاج مراجعة',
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
                formatEgp(finderBuild.totalEgp),
                style: const TextStyle(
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
                  '${finderBuild.components.length} قطع',
                  style: const TextStyle(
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
                      'أقرب تجميعة أعلى من ميزانيتك بـ '
                      '${formatEgp(finderBuild.overBudgetBy)}',
                      style: const TextStyle(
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
                label: 'الاستهلاك',
                value: finderBuild.estimatedLoadW == null
                    ? '—'
                    : '${finderBuild.estimatedLoadW}W',
              ),
              _BuildStat(
                icon: Icons.power_rounded,
                label: 'المزود المقترح',
                value: finderBuild.recommendedPsuW == null
                    ? '—'
                    : '${finderBuild.recommendedPsuW}W',
              ),
              _BuildStat(
                icon: Icons.memory_rounded,
                label: 'التوافق',
                value: '${finderBuild.compatibilityPercent}%',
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
                      finderBuild.issues.first,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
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
                          component.slotLabel,
                          style: const TextStyle(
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
                          style: const TextStyle(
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
                      formatEgp(component.priceEgp!),
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          LimeButton(
            label: 'اعجبني واحفظ',
            icon: Icons.bookmark_add_rounded,
            expand: true,
            height: 44,
            onPressed: () => _confirmAndSaveDesktop(context, finderBuild),
          ),
          const SizedBox(height: 8),
          LimeButton(
            label: 'افتح التجميعة في المُجمّع',
            icon: Icons.build_circle_rounded,
            expand: true,
            height: 44,
            onPressed: () {
              context.read<NavigationCubit>().select(NavigationCubit.buildsTab);
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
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
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: const TextStyle(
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
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 15, color: AppColors.primary),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'الأسعار استرشادية وبتتغير حسب المتجر والتوفر. '
              'أكّد السعر النهائي قبل الشراء.',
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
                label: 'عدّل المتطلبات',
                icon: Icons.tune_rounded,
                height: 48,
                onPressed: onEdit,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LimeButton(
                label: 'بحث جديد',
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
