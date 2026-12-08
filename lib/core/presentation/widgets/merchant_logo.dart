import 'package:flutter/material.dart';

import '../../domain/entities/product.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

class MerchantLogo extends StatelessWidget {
  const MerchantLogo({super.key, required this.offer, required this.isBest});

  final MerchantOffer offer;
  final bool isBest;

  Uri? get _faviconUri {
    final offerUri = Uri.tryParse(offer.url ?? '');
    if (offerUri == null ||
        !offerUri.hasAuthority ||
        (offerUri.scheme != 'http' && offerUri.scheme != 'https')) {
      return null;
    }
    return Uri(
      scheme: 'https',
      host: offerUri.host,
      port: offerUri.hasPort && offerUri.port != 80 && offerUri.port != 443
          ? offerUri.port
          : null,
      path: '/favicon.ico',
    );
  }

  @override
  Widget build(BuildContext context) {
    final background = isBest ? AppColors.primary : AppColors.softBlue;
    final foreground = isBest ? Colors.white : AppColors.primary;
    final fallback = Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        offer.initials,
        maxLines: 1,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );
    final faviconUri = _faviconUri;
    if (faviconUri == null) {
      return SizedBox(width: 40, height: 40, child: fallback);
    }

    return SizedBox(
      width: 40,
      height: 40,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            fallback,
            Padding(
              padding: const EdgeInsets.all(6),
              child: Image.network(
                faviconUri.toString(),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => fallback,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
