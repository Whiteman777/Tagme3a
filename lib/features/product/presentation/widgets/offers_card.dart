import 'package:flutter/material.dart';

import '../../../../core/domain/entities/product.dart';
import '../../../../core/presentation/widgets/merchant_logo.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_extensions.dart';

class OffersCard extends StatelessWidget {
  const OffersCard({super.key, required this.offers, required this.onOfferTap});

  final List<MerchantOffer> offers;
  final ValueChanged<MerchantOffer> onOfferTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          for (var index = 0; index < offers.length; index++) ...[
            if (index > 0) const Divider(height: 1, indent: 14, endIndent: 14),
            InkWell(
              onTap: () => onOfferTap(offers[index]),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(index == 0 ? 20 : 0),
                bottom: Radius.circular(index == offers.length - 1 ? 20 : 0),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    MerchantLogo(
                      offer: offers[index],
                      isBest: offers[index].isBest,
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
                                  l10n.localizedMerchantName(
                                    offers[index].merchant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                              if (offers[index].isBest) ...[
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentSoft,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    l10n.bestPrice,
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontFamily,
                                      fontSize: 7.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            offers[index].inStock
                                ? '${l10n.inStock} · ${l10n.lastChecked(l10n.localizedRelativeTime(offers[index].lastSeen))}'
                                : l10n.unavailableLastChecked(
                                    l10n.localizedRelativeTime(
                                      offers[index].lastSeen,
                                    ),
                                  ),
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w500,
                              color: offers[index].inStock
                                  ? AppColors.muted
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          l10n.formatEgp(offers[index].price),
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: offers[index].inStock
                                ? AppColors.ink
                                : AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Icon(
                          offers[index].url == null
                              ? Icons.chevron_left_rounded
                              : Icons.open_in_new_rounded,
                          size: 15,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
