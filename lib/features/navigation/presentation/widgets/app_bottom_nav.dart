import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../cubit/navigation_cubit.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  static const _barHeight = 74.0;
  static const _iconSlotHeight = 30.0;
  static const _labelSlotHeight = 15.0;
  static const _labelGap = 3.0;
  static const reservedContentHeight = _barHeight + 8.0;

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final centerGapWidth = math.min(148.0, constraints.maxWidth * 0.42);
          final tabWidth = (constraints.maxWidth - centerGapWidth) / 4;
          final contentHeight = _iconSlotHeight + _labelGap + _labelSlotHeight;
          final islandTop = (_barHeight - contentHeight) / 2;

          return Container(
            height: _barHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDeep.withValues(alpha: 0.08),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _SelectionIsland(
                  selectedIndex: selectedIndex,
                  width: constraints.maxWidth,
                  tabWidth: tabWidth,
                  centerGapWidth: centerGapWidth,
                  top: islandTop,
                ),
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Row(
                      children: [
                        Expanded(
                          child: _NavItem(
                            index: NavigationCubit.homeTab,
                            icon: Icons.home_outlined,
                            activeIcon: Icons.home_rounded,
                            label: l10n.home,
                            selected: selectedIndex == NavigationCubit.homeTab,
                            onTap: () => onSelected(NavigationCubit.homeTab),
                          ),
                        ),
                        Expanded(
                          child: _NavItem(
                            index: NavigationCubit.storeTab,
                            icon: Icons.storefront_outlined,
                            activeIcon: Icons.storefront_rounded,
                            label: l10n.store,
                            selected: selectedIndex == NavigationCubit.storeTab,
                            onTap: () => onSelected(NavigationCubit.storeTab),
                          ),
                        ),
                        SizedBox(width: centerGapWidth),
                        Expanded(
                          child: _NavItem(
                            index: NavigationCubit.buildsTab,
                            icon: Icons.collections_bookmark_outlined,
                            activeIcon: Icons.collections_bookmark_rounded,
                            label: l10n.myBuilds,
                            selected:
                                selectedIndex == NavigationCubit.buildsTab,
                            onTap: () => onSelected(NavigationCubit.buildsTab),
                          ),
                        ),
                        Expanded(
                          child: _NavItem(
                            index: NavigationCubit.accountTab,
                            icon: Icons.person_outline_rounded,
                            activeIcon: Icons.person_rounded,
                            label: l10n.myAccount,
                            selected:
                                selectedIndex == NavigationCubit.accountTab,
                            onTap: () => onSelected(NavigationCubit.accountTab),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Center(
                  child: SizedBox(
                    width: centerGapWidth,
                    child: _BuilderButton(
                      width: centerGapWidth,
                      onTap: () =>
                          Navigator.of(context).push(AppRoutes.finder()),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SelectionIsland extends StatefulWidget {
  const _SelectionIsland({
    required this.selectedIndex,
    required this.width,
    required this.tabWidth,
    required this.centerGapWidth,
    required this.top,
  });

  static const _width = 46.0;
  static const _height = 30.0;
  static const _expandedHeight = 58.0;
  static const _duration = Duration(milliseconds: 500);
  static const _expandedWidthPadding = 12.0;
  static const _expansionRamp = 0.28;

  final int selectedIndex;
  final double width;
  final double tabWidth;
  final double centerGapWidth;
  final double top;

  @override
  State<_SelectionIsland> createState() => _SelectionIslandState();
}

class _SelectionIslandState extends State<_SelectionIsland>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Rect _from;
  late Rect _to;
  var _expandsAcrossFinder = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _SelectionIsland._duration,
    );
    _from = _to = _targetRect(widget.selectedIndex);
  }

  @override
  void didUpdateWidget(covariant _SelectionIsland oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selectionChanged = oldWidget.selectedIndex != widget.selectedIndex;
    final geometryChanged =
        oldWidget.width != widget.width ||
        oldWidget.tabWidth != widget.tabWidth ||
        oldWidget.centerGapWidth != widget.centerGapWidth ||
        oldWidget.top != widget.top;
    if (!selectionChanged && !geometryChanged) return;

    _from = _currentRect;
    _to = _targetRect(widget.selectedIndex);
    _expandsAcrossFinder =
        (oldWidget.selectedIndex < NavigationCubit.buildsTab) !=
        (widget.selectedIndex < NavigationCubit.buildsTab);
    _controller.forward(from: 0);
  }

  Rect _targetRect(int index) {
    final center = index < NavigationCubit.buildsTab
        ? (index + 0.5) * widget.tabWidth
        : widget.centerGapWidth + (index + 0.5) * widget.tabWidth;
    return Rect.fromCenter(
      center: Offset(center, widget.top + _SelectionIsland._height / 2),
      width: _SelectionIsland._width,
      height: _SelectionIsland._height,
    );
  }

  Rect get _currentRect {
    final rawProgress = _controller.value;
    final progress = _expandsAcrossFinder
        ? Curves.easeInOutSine.transform(rawProgress)
        : Curves.easeOutBack.transform(rawProgress);
    final expansion = _expandsAcrossFinder ? _expansionAt(progress) : 0.0;
    final baseWidth = _from.width + (_to.width - _from.width) * progress;
    final baseHeight = _from.height + (_to.height - _from.height) * progress;
    final baseCenterY =
        _from.center.dy + (_to.center.dy - _from.center.dy) * progress;
    final expandedWidth = math
        .max(
          _SelectionIsland._width,
          math.min(
            widget.width,
            widget.centerGapWidth + _SelectionIsland._expandedWidthPadding,
          ),
        )
        .toDouble();
    final width = baseWidth + (expandedWidth - baseWidth) * expansion;
    final height =
        baseHeight +
        (_SelectionIsland._expandedHeight - baseHeight) * expansion;
    final centerX =
        _from.center.dx + (_to.center.dx - _from.center.dx) * progress;
    final centerY =
        baseCenterY + (AppBottomNav._barHeight / 2 - baseCenterY) * expansion;
    final boundedCenterX = centerX
        .clamp(width / 2, widget.width - width / 2)
        .toDouble();
    return Rect.fromCenter(
      center: Offset(boundedCenterX, centerY),
      width: width,
      height: height,
    );
  }

  double _expansionAt(double progress) {
    if (progress < _SelectionIsland._expansionRamp) {
      return Curves.easeInOutSine.transform(
        progress / _SelectionIsland._expansionRamp,
      );
    }
    if (progress > 1 - _SelectionIsland._expansionRamp) {
      return Curves.easeInOutSine.transform(
        (1 - progress) / _SelectionIsland._expansionRamp,
      );
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final rect = _currentRect;
        final morph =
            ((rect.height - _SelectionIsland._height) /
                    (_SelectionIsland._expandedHeight -
                        _SelectionIsland._height))
                .clamp(0.0, 1.0)
                .toDouble();
        final cornerRadius = 12 + (22 - 12) * morph;
        return PositionedDirectional(
          start: rect.left,
          top: rect.top,
          width: rect.width,
          height: rect.height,
          child: DecoratedBox(
            key: const Key('app-bottom-nav-island'),
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(cornerRadius),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.24),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.index,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const _iconSlotHeight = 30.0;
  static const _labelSlotHeight = 15.0;
  static const _labelGap = 3.0;

  final int index;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(
      fontFamily: AppTheme.fontFamily,
      fontSize: 10,
      height: 1.5,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      color: selected ? AppColors.primary : AppColors.muted,
    );

    return InkResponse(
      key: Key('app-bottom-nav-tab-$index'),
      onTap: onTap,
      containedInkWell: true,
      radius: 26,
      child: SizedBox(
        height: AppBottomNav._barHeight,
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: _iconSlotHeight,
              child: Center(
                child: TweenAnimationBuilder<Color?>(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOut,
                  tween: ColorTween(
                    end: selected ? Colors.white : AppColors.muted,
                  ),
                  builder: (context, color, child) => Icon(
                    selected ? activeIcon : icon,
                    key: Key('app-bottom-nav-icon-$index'),
                    size: 20,
                    color: color,
                  ),
                ),
              ),
            ),
            const SizedBox(height: _labelGap),
            SizedBox(
              height: _labelSlotHeight,
              child: Center(
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOut,
                  style: labelStyle,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuilderButton extends StatelessWidget {
  const _BuilderButton({required this.width, required this.onTap});

  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.buildYourPc;
    final horizontalPadding = math.min(18.0, math.max(8.0, (width - 112) / 2));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: AnimatedContainer(
          key: const Key('app-bottom-nav-finder-button'),
          duration: const Duration(milliseconds: 220),
          height: 47,
          width: width,
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: AppColors.accentDeep, width: 1.4),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withValues(alpha: 0.38),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.memory_rounded, size: 19, color: AppColors.ink),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    height: 1.3,
                    decoration: TextDecoration.none,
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
