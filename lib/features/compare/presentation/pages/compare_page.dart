import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/category_icons.dart';
import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/empty_state.dart';
import '../../../../core/presentation/widgets/page_top_bar.dart';
import '../../../../core/presentation/widgets/tag_pill.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_extensions.dart';
import '../../domain/entities/compare_item.dart';
import '../bloc/compare_bloc.dart';
import '../bloc/compare_event.dart';
import '../bloc/compare_state.dart';

class ComparePage extends StatelessWidget {
  const ComparePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<CompareBloc, CompareState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              PageTopBar(
                title: l10n.comparisonTitle,
                subtitle: state.isEmpty
                    ? l10n.selectProductsToCompare
                    : l10n.compareSelectedCount(
                        '${state.items.length}',
                        '${state.maxItems}',
                      ),
                leading: CircleIconButton(
                  icon: Icons.arrow_forward_rounded,
                  tooltip: l10n.back,
                  onTap: () => Navigator.of(context).pop(),
                ),
                actions: [
                  if (!state.isEmpty)
                    CircleIconButton(
                      icon: Icons.delete_sweep_outlined,
                      tooltip: l10n.clearComparison,
                      onTap: () => context.read<CompareBloc>().add(
                        const CompareCleared(),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: state.isEmpty
                    ? EmptyState(
                        icon: Icons.compare_arrows_rounded,
                        title: l10n.noComparisonItems,
                        message: l10n.compareEmptyMessage,
                        actionLabel: l10n.back,
                        onAction: () => Navigator.of(context).pop(),
                      )
                    : _CompareBody(items: state.items),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CompareBody extends StatelessWidget {
  const _CompareBody({required this.items});

  final List<CompareItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bestPrice = items
        .map((item) => item.price)
        .reduce((a, b) => a < b ? a : b);
    final specRows = _specRows(items, l10n);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.compare_arrows_rounded,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.compareInstructions(
                    '${context.read<CompareBloc>().state.maxItems}',
                  ),
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 9.5,
                    height: 1.7,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 244,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) => _CompareCard(
              item: items[index],
              isBestPrice: items[index].price == bestPrice,
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          l10n.specsSideBySide,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeaderRow(items: items),
                for (var row = 0; row < specRows.length; row++)
                  _SpecRow(
                    label: l10n.localizedSpecLabel(specRows[row].label),
                    values: specRows[row].values,
                    shaded: row.isOdd,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CompareCard extends StatelessWidget {
  const _CompareCard({required this.item, required this.isBestPrice});

  final CompareItem item;
  final bool isBestPrice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: 172,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isBestPrice
              ? AppColors.primary.withValues(alpha: 0.4)
              : AppColors.line,
          width: isBestPrice ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isBestPrice)
                TagPill(
                  label: l10n.bestPrice,
                  background: AppColors.successSoft,
                  foreground: AppColors.success,
                  fontSize: 8,
                ),
              const Spacer(),
              InkWell(
                onTap: () => context.read<CompareBloc>().add(
                  CompareItemRemoved(item.id),
                ),
                borderRadius: BorderRadius.circular(100),
                child: const Padding(
                  padding: EdgeInsets.all(3),
                  child: Icon(
                    Icons.close_rounded,
                    size: 15,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 76,
            width: double.infinity,
            child: _CompareArtwork(item: item),
          ),
          const SizedBox(height: 8),
          Text(
            item.brand,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          Text(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 11.5,
              height: 1.4,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const Spacer(),
          Text(
            formatEgp(item.price),
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: isBestPrice ? AppColors.success : AppColors.ink,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Icon(
                item.inStock
                    ? Icons.check_circle_rounded
                    : Icons.schedule_rounded,
                size: 11,
                color: item.inStock ? AppColors.success : AppColors.warning,
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  item.inStock
                      ? l10n.storesCount('${item.stores}')
                      : l10n.unavailable,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.items});

  final List<CompareItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      color: const Color(0xFFF8F9FC),
      child: Row(
        children: [
          _Cell(
            width: 108,
            child: Text(
              l10n.product,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: AppColors.muted,
              ),
            ),
          ),
          for (final item in items)
            _Cell(
              width: 148,
              child: Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 9,
                  height: 1.4,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({
    required this.label,
    required this.values,
    required this.shaded,
  });

  final String label;
  final List<String> values;
  final bool shaded;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: shaded ? const Color(0xFFFCFCFE) : AppColors.surface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Cell(
            width: 108,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 9,
                height: 1.5,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ),
          for (final value in values)
            _Cell(
              width: 148,
              child: Text(
                value.isEmpty ? '—' : value,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 9.5,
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

class _Cell extends StatelessWidget {
  const _Cell({required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.line, width: 0.6),
          left: BorderSide(color: AppColors.line, width: 0.6),
        ),
      ),
      child: Align(alignment: AlignmentDirectional.centerStart, child: child),
    );
  }
}

class _CompareArtwork extends StatelessWidget {
  const _CompareArtwork({required this.item});

  final CompareItem item;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(item.category.icon, size: 34, color: AppColors.primary);
    final imageUrl = item.imageUrl;
    final imageAsset = item.imageAsset;

    if (imageAsset != null && imageAsset.isNotEmpty) {
      return Image.asset(
        imageAsset,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            imageUrl == null || imageUrl.isEmpty
            ? icon
            : Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => icon,
              ),
      );
    }
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => icon,
      );
    }
    return icon;
  }
}

class _SpecLine {
  const _SpecLine({required this.label, required this.values});

  final String label;
  final List<String> values;
}

List<_SpecLine> _specRows(List<CompareItem> items, AppLocalizations l10n) {
  final labels = <String>[];
  for (final item in items) {
    for (final label in item.specs.keys) {
      if (!labels.contains(label)) labels.add(label);
    }
  }
  return [
    for (final label in labels)
      _SpecLine(
        label: label,
        values: [
          for (final item in items)
            l10n.localizedSpecValue(item.specs[label] ?? ''),
        ],
      ),
  ];
}
