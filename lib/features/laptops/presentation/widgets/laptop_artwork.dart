import 'package:flutter/material.dart';

import '../../../../core/domain/entities/laptop.dart';
import '../../../../core/theme/app_colors.dart';

/// Shows the catalog image when available and falls back to the bundled
/// laptop artwork (or an icon) when the network image cannot load.
class LaptopArtwork extends StatelessWidget {
  const LaptopArtwork({
    super.key,
    required this.laptop,
    this.fit = BoxFit.contain,
    this.iconSize = 38,
  });

  final Laptop laptop;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final asset = Image.asset(
      laptop.imageAsset,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.laptop_mac_rounded,
        size: iconSize,
        color: AppColors.primary,
      ),
    );

    final url = laptop.imageUrl;
    if (url == null || url.isEmpty) {
      return asset;
    }

    return Image.network(
      url,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => asset,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : asset,
    );
  }
}
