import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({
    super.key,
    this.size = 24,
    this.color,
    this.tagline = true,
    this.taglineColor,
    this.alignment = CrossAxisAlignment.end,
  });

  final double size;
  final Color? color;
  final bool tagline;
  final Color? taglineColor;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final wordmarkColor = color ?? AppColors.ink;
    final resolvedTaglineColor = taglineColor ?? AppColors.muted;
    return Column(
      crossAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (size <= 30) ...[
              ExcludeSemantics(
                child: Image.asset(
                  'docs/tagme3a_logo.png',
                  width: size * 1.3,
                  height: size * 1.3,
                  fit: BoxFit.contain,
                ),
              ),
              SizedBox(width: size * 0.2),
            ],
            Text(
              l10n.brandName,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: size,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: wordmarkColor,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(width: 3),
            Container(
              width: size * 0.22,
              height: size * 0.22,
              margin: EdgeInsets.only(top: size * 0.08),
              decoration: BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
        if (tagline) ...[
          const SizedBox(height: 2),
          Text(
            l10n.brandTagline,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: size * 0.36,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: resolvedTaglineColor,
            ),
          ),
        ],
      ],
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 52, this.background});

  final double size;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? AppColors.primary,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(size * 0.12),
        child: Image.asset('docs/tagme3a_logo.png', fit: BoxFit.contain),
      ),
    );
  }
}
