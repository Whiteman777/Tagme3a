import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class CircularProfileImage extends StatelessWidget {
  const CircularProfileImage({
    super.key,
    required this.photoUrl,
    required this.size,
    this.fallbackColor = Colors.white,
    this.backgroundColor = Colors.transparent,
  });

  final String? photoUrl;
  final double size;
  final Color fallbackColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();
    return SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: ColoredBox(
          color: backgroundColor,
          child: url == null || url.isEmpty
              ? Icon(
                  Icons.person_rounded,
                  size: size * 0.53,
                  color: fallbackColor,
                )
              : Image.network(
                  url,
                  key: ValueKey(url),
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    Icons.person_rounded,
                    size: size * 0.53,
                    color: fallbackColor,
                  ),
                ),
        ),
      ),
    );
  }
}

class ProfileAvatarButton extends StatelessWidget {
  const ProfileAvatarButton({
    super.key,
    required this.photoUrl,
    required this.onTap,
    required this.tooltip,
    this.size = 42,
  });

  final String? photoUrl;
  final VoidCallback onTap;
  final String tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF375DFF), Color(0xFF0F1E5C)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: CircularProfileImage(
                photoUrl: photoUrl,
                size: size,
                backgroundColor: Colors.transparent,
              ),
            ),
            PositionedDirectional(
              bottom: 0,
              end: 0,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
