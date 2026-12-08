import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/domain/entities/product.dart';
import '../../../../core/presentation/category_icons.dart';
import '../../../../core/presentation/load_status.dart';
import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/presentation/widgets/app_snack.dart';
import '../../../../core/presentation/widgets/price_text.dart';
import '../../../../core/presentation/widgets/product_artwork.dart';
import '../../../../core/presentation/widgets/tag_pill.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_extensions.dart';
import '../../../alerts/presentation/bloc/alerts_bloc.dart';
import '../../../alerts/presentation/bloc/alerts_event.dart';
import '../../../alerts/presentation/bloc/alerts_state.dart';
import '../../../builder/presentation/widgets/add_to_build_sheet.dart';
import '../../../compare/domain/entities/compare_item.dart';
import '../../../compare/presentation/bloc/compare_bloc.dart';
import '../../../compare/presentation/bloc/compare_state.dart';
import '../../../compare/presentation/compare_actions.dart';
import '../../../favorites/presentation/bloc/favorites_cubit.dart';
import '../../../product/domain/repositories/product_repository.dart';
import '../../../product/domain/usecases/get_product_details.dart';
import '../../../saved_builds/data/saved_build_repository.dart';
import '../../../saved_builds/domain/saved_build.dart';
import '../bloc/product_bloc.dart';
import '../bloc/product_event.dart';
import '../bloc/product_state.dart';
import '../widgets/offers_card.dart';
import '../widgets/price_history_chart.dart';

class ProductDetailsScreen extends StatelessWidget {
  const ProductDetailsScreen({
    super.key,
    required this.product,
    this.savedBuildRepository,
  });

  final Product product;
  final SavedBuildRepository? savedBuildRepository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ProductBloc(
        getProductDetails: GetProductDetails(context.read<ProductRepository>()),
      )..add(ProductRequested(product.id)),
      child: _ProductDetailsView(
        preview: product,
        savedBuildRepository: savedBuildRepository,
      ),
    );
  }
}

class _ProductDetailsView extends StatelessWidget {
  const _ProductDetailsView({required this.preview, this.savedBuildRepository});

  final Product preview;
  final SavedBuildRepository? savedBuildRepository;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocListener<AlertsBloc, AlertsState>(
      listenWhen: (previous, current) =>
          previous.actionMessage != current.actionMessage ||
          previous.errorMessage != current.errorMessage,
      listener: (context, state) {
        final rawMessage = state.actionMessage ?? state.errorMessage;
        final message = rawMessage == null
            ? null
            : l10n.localizedAlertsMessage(rawMessage);
        if (message == null) return;
        AppSnack.show(
          context,
          message,
          icon: state.errorMessage == null
              ? Icons.notifications_active_rounded
              : Icons.error_outline_rounded,
        );
      },
      child: BlocBuilder<ProductBloc, ProductState>(
        builder: (context, state) {
          final product = state.product ?? preview;
          return Scaffold(
            backgroundColor: AppColors.background,
            body: CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  elevation: 0,
                  scrolledUnderElevation: 0.5,
                  backgroundColor: AppColors.surface,
                  surfaceTintColor: AppColors.surface,
                  leadingWidth: 64,
                  leading: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 16),
                    child: Center(
                      child: CircleIconButton(
                        icon: Icons.arrow_forward_rounded,
                        tooltip: l10n.back,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                  titleSpacing: 6,
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          l10n.productDetailsTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      if (state.status == LoadStatus.loading) ...[
                        const SizedBox(width: 8),
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 1.8),
                        ),
                      ],
                    ],
                  ),
                  actions: [
                    BlocBuilder<CompareBloc, CompareState>(
                      builder: (context, compareState) {
                        final selected = compareState.contains(product.id);
                        return CircleIconButton(
                          icon: Icons.compare_arrows_rounded,
                          tooltip: selected
                              ? l10n.removeFromComparison
                              : l10n.addToComparison,
                          background: selected
                              ? AppColors.accent
                              : AppColors.surface,
                          onTap: () => toggleCompare(
                            context,
                            CompareItem.fromProduct(product),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    CircleIconButton(
                      icon: Icons.ios_share_rounded,
                      tooltip: l10n.shareBuild,
                      onTap: () => AppSnack.show(
                        context,
                        l10n.copiedProductLink(product.name),
                        icon: Icons.link_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    BlocBuilder<FavoritesCubit, FavoritesState>(
                      builder: (context, favorites) {
                        final isFavorite = favorites.contains(product.id);
                        return CircleIconButton(
                          icon: isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          tooltip: isFavorite
                              ? l10n.removeFromFavorites
                              : l10n.addToFavorites,
                          background: isFavorite
                              ? AppColors.dangerSoft
                              : AppColors.surface,
                          foreground: isFavorite
                              ? AppColors.danger
                              : AppColors.inkSoft,
                          onTap: () async {
                            final saved = await context
                                .read<FavoritesCubit>()
                                .toggle(product);
                            if (!context.mounted || !saved) return;
                            AppSnack.show(
                              context,
                              isFavorite
                                  ? l10n.removedProductFromFavorites(
                                      product.name,
                                    )
                                  : l10n.addedProductToFavorites(product.name),
                              icon: Icons.favorite_rounded,
                            );
                          },
                        );
                      },
                    ),
                    const SizedBox(width: 16),
                  ],
                ),
                SliverToBoxAdapter(child: _ProductBody(product: product)),
              ],
            ),
            bottomNavigationBar: _BottomCta(
              product: product,
              savedBuildRepository: savedBuildRepository,
            ),
          );
        },
      ),
    );
  }
}

class _ProductBody extends StatelessWidget {
  const _ProductBody({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ArtworkPanel(product: product),
          const SizedBox(height: 18),
          Row(
            children: [
              TagPill(
                label: l10n.categoryName(product.category),
                icon: product.category.icon,
                background: AppColors.softBlue,
                foreground: AppColors.primary,
                fontSize: 10,
              ),
              const SizedBox(width: 6),
              TagPill(
                label: product.brand,
                background: AppColors.surface,
                foreground: AppColors.inkSoft,
                borderColor: AppColors.line,
                fontSize: 10,
              ),
              const Spacer(),
              if (product.reviews > 0) ...[
                const Icon(Icons.star_rounded, size: 17, color: AppColors.gold),
                const SizedBox(width: 3),
                Text(
                  product.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 3),
                Text(
                  '(${product.reviews})',
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            product.name,
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 23,
              height: 1.4,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            l10n.localizedProductTagline(product.tagline),
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 11.5,
              height: 1.6,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
          if (product.badges.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final badge in product.badges)
                  TagPill(
                    label: l10n.localizedProductBadge(badge),
                    icon: Icons.verified_rounded,
                    background: AppColors.accentSoft,
                    foreground: AppColors.ink,
                    fontSize: 9.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          _PricePanel(product: product),
          const SizedBox(height: 22),
          _SectionTitle(
            title: l10n.keySpecifications,
            subtitle: l10n.quickSummaryBeforeBuying,
          ),
          const SizedBox(height: 10),
          _HighlightsCard(product: product),
          const SizedBox(height: 22),
          _SectionTitle(
            title: l10n.availableOffers,
            subtitle: product.priceSpread != null && product.priceSpread! > 0
                ? l10n.trustedStorePriceSpread(
                    '${product.stores}',
                    formatEgp(product.priceSpread!),
                  )
                : l10n.trustedStoresUpdated('${product.stores}'),
            trailing: TagPill(
              label: l10n.bestPriceAmount(formatEgp(product.lowestOffer)),
              background: AppColors.successSoft,
              foreground: AppColors.success,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 10),
          OffersCard(
            offers: product.offers,
            onOfferTap: (offer) => _openMerchantOffer(context, offer),
          ),
          if (product.priceHistory.length > 1) ...[
            const SizedBox(height: 22),
            _SectionTitle(
              title: l10n.priceHistoryTitle,
              subtitle: l10n.last30DaysDaily,
              trailing: TagPill(
                label: product.change30dPercent == null
                    ? l10n.stable
                    : '${product.change30dPercent!}%',
                icon: (product.change30dPercent ?? 0) <= 0
                    ? Icons.south_east_rounded
                    : Icons.north_east_rounded,
                background: (product.change30dPercent ?? 0) <= 0
                    ? AppColors.successSoft
                    : AppColors.dangerSoft,
                foreground: (product.change30dPercent ?? 0) <= 0
                    ? AppColors.success
                    : AppColors.danger,
                fontSize: 9,
              ),
            ),
            const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final history = product.priceHistory;
                if (history.isEmpty) return const SizedBox.shrink();
                final avg =
                    history.map((p) => p.price).reduce((a, b) => a + b) ~/
                    history.length;
                if (avg <= 0) return const SizedBox.shrink();
                final diff = ((avg - product.price) * 100 / avg).round();
                if (diff <= 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    l10n.below30DayAverage('$diff'),
                    style: const TextStyle(
                      color: AppColors.success,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              },
            ),
            Builder(
              builder: (context) {
                final low = product.low30d ?? product.price;
                final high = product.high30d ?? product.price;
                if (high <= low) return const SizedBox.shrink();
                final pos = ((product.price - low) / (high - low)).clamp(
                  0.0,
                  1.0,
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: pos,
                          minHeight: 6,
                          backgroundColor: AppColors.line,
                          color: AppColors.success,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            formatEgp(low),
                            style: const TextStyle(fontSize: 11),
                          ),
                          Text(
                            formatEgp(high),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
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
                      _PriceStat(
                        label: l10n.lowestPrice,
                        value: product.low30d ?? product.price,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 18),
                      _PriceStat(
                        label: l10n.highestPrice,
                        value: product.high30d ?? product.price,
                        color: AppColors.muted,
                      ),
                      const Spacer(),
                      Text(
                        l10n.currentPrice,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatEgp(product.price),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PriceHistoryChart(points: product.priceHistory),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          _SectionTitle(title: l10n.aboutProduct),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.line),
            ),
            child: Text(
              l10n.localizedProductDescription(product.description),
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 12.5,
                height: 1.9,
                fontWeight: FontWeight.w500,
                color: AppColors.inkSoft,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.priceVerificationDisclaimer,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 9.5,
                    height: 1.7,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted.withValues(alpha: 0.95),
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

class _ArtworkPanel extends StatelessWidget {
  const _ArtworkPanel({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      width: double.infinity,
      height: 300,
      child: Stack(
        children: [
          Center(
            child: ProductArtwork(
              product: product,
              width: double.infinity,
              height: 280,
              radius: 0,
              padding: EdgeInsets.zero,
              background: Colors.transparent,
            ),
          ),
          if (product.discountPercent != null)
            PositionedDirectional(
              top: 14,
              start: 14,
              child: DiscountBadge(percent: product.discountPercent!),
            ),
          PositionedDirectional(
            top: 14,
            end: 14,
            child: TagPill(
              label: l10n.storesCount('${product.stores}'),
              icon: Icons.storefront_rounded,
              background: Colors.white.withValues(alpha: 0.94),
              foreground: AppColors.inkSoft,
              borderColor: AppColors.line,
              fontSize: 9.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PricePanel extends StatelessWidget {
  const _PricePanel({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              PriceText(
                value: product.price,
                oldValue: product.oldPrice,
                size: 28,
                oldSize: 12,
              ),
              const SizedBox(width: 8),
              if (product.change30dPercent != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: TagPill(
                    label: l10n.monthlyChange('${product.change30dPercent!}'),
                    icon: (product.change30dPercent ?? 0) <= 0
                        ? Icons.trending_down_rounded
                        : Icons.trending_up_rounded,
                    background: (product.change30dPercent ?? 0) <= 0
                        ? AppColors.successSoft
                        : AppColors.dangerSoft,
                    foreground: (product.change30dPercent ?? 0) <= 0
                        ? AppColors.success
                        : AppColors.danger,
                    fontSize: 8.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                  ),
                ),
              const Spacer(),
              if (product.discountPercent != null)
                DiscountBadge(percent: product.discountPercent!, compact: true),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  size: 17,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.offers.isEmpty
                          ? l10n.bestAvailablePrice
                          : l10n.bestPriceFromMerchant(
                              l10n.localizedMerchantName(
                                product.offers.first.merchant,
                              ),
                            ),
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      l10n.lastUpdatedWarranty(
                        product.offers.isEmpty
                            ? l10n.minutesAgo('12')
                            : l10n.localizedRelativeTime(
                                product.offers.first.lastSeen,
                              ),
                      ),
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              TagPill(
                label: product.inStock ? l10n.inStock : l10n.outOfStock,
                icon: product.inStock
                    ? Icons.check_circle_rounded
                    : Icons.cancel_rounded,
                background: product.inStock
                    ? AppColors.successSoft
                    : AppColors.dangerSoft,
                foreground: product.inStock
                    ? AppColors.success
                    : AppColors.danger,
                fontSize: 9,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HighlightsCard extends StatelessWidget {
  const _HighlightsCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: [
          for (final highlight in product.highlights)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8FC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_rounded,
                    size: 13,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    l10n.localizedProductHighlight(highlight),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSoft,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 17,
                  height: 1.4,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _PriceStat extends StatelessWidget {
  const _PriceStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 8.5,
            fontWeight: FontWeight.w500,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          formatEgp(value),
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _BottomCta extends StatelessWidget {
  const _BottomCta({required this.product, this.savedBuildRepository});

  final Product product;
  final SavedBuildRepository? savedBuildRepository;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDeep.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                height: 50,
                child: Material(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: () {
                      context.read<AlertsBloc>().add(
                        AlertAddedForProduct(product),
                      );
                      AppSnack.show(
                        context,
                        l10n.addingAlertFor(product.name),
                        icon: Icons.notifications_none_rounded,
                      );
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LimeButton(
                  label: product.isLaptop
                      ? l10n.addLaptopToCompare
                      : l10n.addToBuildPrice(formatEgp(product.price)),
                  icon: product.isLaptop
                      ? Icons.compare_arrows_rounded
                      : Icons.add_rounded,
                  expand: true,
                  onPressed: () {
                    if (product.isLaptop) {
                      toggleCompare(context, CompareItem.fromProduct(product));
                      return;
                    }
                    showAddToBuildFlow(context, product);
                  },
                ),
              ),
              if (product.isLaptop) ...[
                const SizedBox(width: 10),
                _SaveLaptopButton(
                  product: product,
                  repository: savedBuildRepository,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SaveLaptopButton extends StatefulWidget {
  const _SaveLaptopButton({required this.product, this.repository});

  final Product product;
  final SavedBuildRepository? repository;

  @override
  State<_SaveLaptopButton> createState() => _SaveLaptopButtonState();
}

class _SaveLaptopButtonState extends State<_SaveLaptopButton> {
  late final SavedBuildRepository _repository =
      widget.repository ?? SavedBuildRepository();
  bool _isSaved = false;
  bool _isChecking = true;
  bool _isSaving = false;
  bool _statusUnknown = false;

  @override
  void initState() {
    super.initState();
    _refreshSavedState();
  }

  String get _productId =>
      widget.product.backendId?.toString() ?? widget.product.id;

  Future<void> _refreshSavedState() async {
    try {
      final saved = await _repository.getAll();
      final isSaved = saved.any(
        (item) =>
            item.kind == 'laptop' &&
            item.payload['laptop_id']?.toString() == _productId,
      );
      if (mounted) {
        setState(() {
          _isSaved = isSaved;
          _isChecking = false;
          _statusUnknown = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isChecking = false;
          _statusUnknown = true;
        });
      }
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;
    if (_isSaved) {
      AppSnack.show(
        context,
        l10n.savedToMyBuilds(widget.product.name),
        icon: Icons.bookmark_added_rounded,
      );
      return;
    }

    setState(() => _isSaving = true);
    final item = SavedRecommendation(
      id: 'laptop-${DateTime.now().microsecondsSinceEpoch}',
      name: widget.product.name,
      kind: 'laptop',
      createdAt: DateTime.now(),
      payload: {
        'laptop_id': _productId,
        'brand': widget.product.brand,
        'model_name': widget.product.name,
        'price_egp': widget.product.price,
        'image_url': widget.product.imageUrl,
        'specs': widget.product.specs.entries
            .map((entry) => '${entry.key}: ${entry.value}')
            .toList(growable: false),
        'reasons': const <String>[],
        'warnings': const <String>[],
      },
    );

    try {
      await _repository.save(item);
      if (!mounted) return;
      setState(() {
        _isSaved = true;
        _statusUnknown = false;
      });
      AppSnack.show(
        context,
        l10n.savedToMyBuilds(widget.product.name),
        icon: Icons.bookmark_added_rounded,
      );
    } catch (_) {
      if (!mounted) return;
      AppSnack.show(
        context,
        l10n.saveLaptopFailed,
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final background = _isSaved
        ? AppColors.successSoft
        : _statusUnknown
        ? AppColors.warningSoft
        : AppColors.softBlue;
    final foreground = _isSaved
        ? AppColors.success
        : _statusUnknown
        ? AppColors.warning
        : AppColors.primary;
    return Tooltip(
      message: _isSaved
          ? l10n.savedToMyBuilds(widget.product.name)
          : _statusUnknown
          ? l10n.savedBuildLoadError
          : l10n.addLaptopToMyBuilds,
      child: SizedBox(
        width: 52,
        height: 50,
        child: Material(
          key: const ValueKey('save-laptop-to-build'),
          color: background,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: _isChecking || _isSaving ? null : _save,
            borderRadius: BorderRadius.circular(16),
            child: Center(
              child: _isChecking || _isSaving
                  ? SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      ),
                    )
                  : Icon(
                      _isSaved
                          ? Icons.bookmark_added_rounded
                          : _statusUnknown
                          ? Icons.sync_problem_rounded
                          : Icons.bookmark_add_rounded,
                      color: foreground,
                      size: 21,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a retailer offer in the external browser, falling back to a message
/// when the backend has no URL or the platform cannot handle it.
Future<void> _openMerchantOffer(
  BuildContext context,
  MerchantOffer offer,
) async {
  final l10n = AppLocalizations.of(context)!;
  final raw = offer.url;
  final uri = raw == null || raw.isEmpty ? null : Uri.tryParse(raw);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    AppSnack.show(
      context,
      l10n.merchantLinkUnavailable(l10n.localizedMerchantName(offer.merchant)),
      icon: Icons.link_off_rounded,
    );
    return;
  }

  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      AppSnack.show(
        context,
        l10n.couldNotOpenMerchant(l10n.localizedMerchantName(offer.merchant)),
        icon: Icons.error_outline_rounded,
      );
    }
  } catch (_) {
    if (context.mounted) {
      AppSnack.show(
        context,
        l10n.couldNotOpenMerchant(l10n.localizedMerchantName(offer.merchant)),
        icon: Icons.error_outline_rounded,
      );
    }
  }
}
