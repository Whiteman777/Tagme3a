import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../../core/presentation/widgets/brand_wordmark.dart';
import '../../../../core/presentation/widgets/app_buttons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.onSearchTap,
    required this.onAlertsTap,
    required this.onRefreshTap,
    required this.onProfileTap,
    required this.onFilterTap,
    this.isRefreshing = false,
  });

  final VoidCallback onSearchTap;
  final VoidCallback onAlertsTap;
  final VoidCallback onRefreshTap;
  final VoidCallback onProfileTap;
  final VoidCallback onFilterTap;
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final photoUrl = context.select(
      (AuthBloc bloc) => bloc.state.user?.photoUrl,
    );
    return Container(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: Column(
            children: [
              Row(
                children: [
                  const BrandWordmark(size: 25),
                  const Spacer(),
                  CircleIconButton(
                    icon: Icons.refresh_rounded,
                    size: 36,
                    iconSize: 18,
                    onTap: onRefreshTap,
                    isLoading: isRefreshing,
                    tooltip: l10n.refresh,
                  ),
                  const SizedBox(width: 8),
                  CircleIconButton(
                    icon: Icons.notifications_none_rounded,
                    size: 36,
                    iconSize: 18,
                    onTap: onAlertsTap,
                    badge: '3',
                    tooltip: l10n.alerts,
                  ),
                  const SizedBox(width: 8),
                  _ProfileAvatar(photoUrl: photoUrl, onTap: onProfileTap),
                ],
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: onSearchTap,
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FC),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search_rounded,
                        size: 21,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          l10n.searchPartsPrompt,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.muted.withValues(alpha: 0.95),
                          ),
                        ),
                      ),
                      Container(width: 1, height: 24, color: AppColors.line),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: onFilterTap,
                        child: const Icon(
                          Icons.tune_rounded,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.photoUrl, required this.onTap});

  final String? photoUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFF375DFF), Color(0xFF0F1E5C)],
              ),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: photoUrl == null || photoUrl!.trim().isEmpty
                ? const Icon(
                    Icons.person_rounded,
                    size: 22,
                    color: Colors.white,
                  )
                : ClipOval(
                    child: Image.network(
                      photoUrl!,
                      key: ValueKey(photoUrl),
                      width: 42,
                      height: 42,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.person_rounded,
                        size: 22,
                        color: Colors.white,
                      ),
                    ),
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
    );
  }
}
