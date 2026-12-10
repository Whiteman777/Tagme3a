import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../cubit/navigation_cubit.dart';

const _activeNavBlue = Color(0xFF2563EB);
const _inactiveNavGray = Color(0xFF718096);
const _fabDarkSlate = Color(0xFF1A202C);
const _fabLimeStart = Color(0xFFD8FF33);
const _fabLimeEnd = Color(0xFFB4E615);

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  static const _barHeight = 80.0;
  static const _iconSlotHeight = 36.0;
  static const _labelSlotHeight = 18.0;
  static const _labelGap = 2.0;
  static const _finderButtonDiameter = 64.0;
  static const _finderProtrusion = _finderButtonDiameter / 2;
  static const _finderNotchDepth = _finderButtonDiameter / 2 + 8;
  static const _finderLabelTop =
      _finderProtrusion +
      (_barHeight - (_iconSlotHeight + _labelGap + _labelSlotHeight)) / 2 +
      _iconSlotHeight +
      _labelGap;
  static const reservedContentHeight = _barHeight + _finderProtrusion + 8.0;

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
          final tabWidth = constraints.maxWidth / 5;
          final centerGapWidth = tabWidth;
          final contentHeight = _iconSlotHeight + _labelGap + _labelSlotHeight;
          final islandTop = (_barHeight - contentHeight) / 2;
          final navSlots = <Widget>[
            Expanded(
              key: const ValueKey('app-bottom-nav-home-slot'),
              child: _NavItem(
                tabKey: 'home',
                index: NavigationCubit.homeTab,
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: l10n.home,
                selected: selectedIndex == NavigationCubit.homeTab,
                onTap: () => onSelected(NavigationCubit.homeTab),
              ),
            ),
            Expanded(
              key: const ValueKey('app-bottom-nav-store-slot'),
              child: _NavItem(
                tabKey: 'store',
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
              key: const ValueKey('app-bottom-nav-builds-slot'),
              child: _NavItem(
                tabKey: 'builds',
                index: NavigationCubit.buildsTab,
                icon: Icons.collections_bookmark_outlined,
                activeIcon: Icons.collections_bookmark_rounded,
                label: l10n.myBuilds,
                selected: selectedIndex == NavigationCubit.buildsTab,
                onTap: () => onSelected(NavigationCubit.buildsTab),
              ),
            ),
            Expanded(
              key: const ValueKey('app-bottom-nav-account-slot'),
              child: _NavItem(
                tabKey: 'account',
                index: NavigationCubit.accountTab,
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: l10n.myAccount,
                selected: selectedIndex == NavigationCubit.accountTab,
                onTap: () => onSelected(NavigationCubit.accountTab),
              ),
            ),
          ];

          return SizedBox(
            height: _barHeight + _finderProtrusion,
            width: double.infinity,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  top: _finderProtrusion,
                  height: _barHeight,
                  child: PhysicalShape(
                    key: const Key('app-bottom-nav-bar'),
                    clipper: const _CradleNotchClipper(),
                    clipBehavior: Clip.antiAlias,
                    color: Colors.white,
                    elevation: 10,
                    shadowColor: const Color(0x14000000),
                    child: const SizedBox.expand(),
                  ),
                ),
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  top: _finderProtrusion,
                  height: _barHeight,
                  child: ClipPath(
                    key: const Key('app-bottom-nav-selection-clip'),
                    clipper: const _CradleNotchClipper(),
                    child: Stack(
                      children: [
                        _SelectionIsland(
                          selectedIndex: selectedIndex,
                          width: constraints.maxWidth,
                          tabWidth: tabWidth,
                          centerGapWidth: centerGapWidth,
                          top: islandTop,
                        ),
                      ],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  top: _finderProtrusion,
                  height: _barHeight,
                  child: ClipPath(
                    clipper: const _CradleNotchClipper(),
                    child: Row(
                      textDirection: TextDirection.ltr,
                      children: navSlots,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: centerGapWidth,
                      height: _barHeight + _finderProtrusion,
                      child: _BuilderButton(
                        width: centerGapWidth,
                        onTap: () =>
                            Navigator.of(context).push(AppRoutes.finder()),
                      ),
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

class _CradleNotchClipper extends CustomClipper<Path> {
  const _CradleNotchClipper();

  @override
  Path getClip(Size size) {
    const outerRadius = 28.0;
    const notchShoulder = 56.0;
    const notchBaseHalfWidth = 20.0;
    final radius = math.min(outerRadius, size.height / 2);
    final center = size.width / 2;
    final notchDepth = AppBottomNav._finderNotchDepth;
    final path = Path()
      ..moveTo(0, radius)
      ..quadraticBezierTo(0, 0, radius, 0)
      ..lineTo(center - notchShoulder, 0)
      ..cubicTo(center - 47, 0, center - 42, 7, center - 39, 17)
      ..cubicTo(
        center - 36,
        28,
        center - 32,
        notchDepth,
        center - notchBaseHalfWidth,
        notchDepth,
      )
      ..lineTo(center + notchBaseHalfWidth, notchDepth)
      ..cubicTo(center + 32, notchDepth, center + 36, 28, center + 39, 17)
      ..cubicTo(center + 42, 7, center + 47, 0, center + notchShoulder, 0)
      ..lineTo(size.width - radius, 0)
      ..quadraticBezierTo(size.width, 0, size.width, radius)
      ..lineTo(size.width, size.height - radius)
      ..quadraticBezierTo(
        size.width,
        size.height,
        size.width - radius,
        size.height,
      )
      ..lineTo(radius, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - radius)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant _CradleNotchClipper oldClipper) => false;
}

class _SelectionIsland extends StatefulWidget {
  const _SelectionIsland({
    required this.selectedIndex,
    required this.width,
    required this.tabWidth,
    required this.centerGapWidth,
    required this.top,
  });

  static const _width = 56.0;
  static const _height = 36.0;
  static const _expandedHeight = 20.0;
  static const _duration = Duration(milliseconds: 460);
  static const _expandedWidthPadding = 20.0;
  static const _crossingStart = 0.18;
  static const _crossingEnd = 0.82;
  static const _crossingDipEnd = 0.08;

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
        ? Curves.easeInOutCubic.transform(rawProgress)
        : Curves.easeOutCubic.transform(rawProgress);
    final expansion = _expandsAcrossFinder ? _crossingPulse(progress) : 0.0;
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
    final finderDip = _expandsAcrossFinder
        ? _smoothStep(0, _SelectionIsland._crossingDipEnd, progress) *
              (1 - _smoothStep(_SelectionIsland._crossingEnd, 1, progress))
        : 0.0;
    final clearCenterY =
        AppBottomNav._finderLabelTop -
        AppBottomNav._finderProtrusion +
        AppBottomNav._labelSlotHeight / 2;
    final centerY = baseCenterY + (clearCenterY - baseCenterY) * finderDip;
    final boundedCenterX = centerX
        .clamp(width / 2, widget.width - width / 2)
        .toDouble();
    return Rect.fromCenter(
      center: Offset(boundedCenterX, centerY),
      width: width,
      height: height,
    );
  }

  double _crossingPulse(double progress) {
    if (progress <= _SelectionIsland._crossingStart ||
        progress >= _SelectionIsland._crossingEnd) {
      return 0;
    }
    final distance =
        (progress - _SelectionIsland._crossingStart) /
        (_SelectionIsland._crossingEnd - _SelectionIsland._crossingStart);
    final sine = math.sin(math.pi * distance);
    return sine * sine;
  }

  double _smoothStep(double start, double end, double progress) {
    final t = ((progress - start) / (end - start)).clamp(0.0, 1.0).toDouble();
    return t * t * (3 - 2 * t);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final rect = _currentRect;
        return Positioned(
          left: rect.left,
          top: rect.top,
          width: rect.width,
          height: rect.height,
          child: IgnorePointer(
            child: DecoratedBox(
              key: const Key('app-bottom-nav-island'),
              decoration: BoxDecoration(
                color: _activeNavBlue,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: _activeNavBlue.withValues(alpha: 0.24),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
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
    required this.tabKey,
    required this.index,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const _iconSlotHeight = 36.0;
  static const _labelSlotHeight = 18.0;
  static const _labelGap = 2.0;

  final String tabKey;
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
      fontSize: 12,
      height: 1.3,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      color: selected ? _activeNavBlue : _inactiveNavGray,
    );

    return InkResponse(
      key: Key('app-bottom-nav-tab-$tabKey'),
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
                    end: selected ? Colors.white : _inactiveNavGray,
                  ),
                  builder: (context, color, child) => Icon(
                    selected ? activeIcon : icon,
                    key: Key('app-bottom-nav-icon-$tabKey'),
                    size: 24,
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

class _BuilderButton extends StatefulWidget {
  const _BuilderButton({required this.width, required this.onTap});

  final double width;
  final VoidCallback onTap;

  @override
  State<_BuilderButton> createState() => _BuilderButtonState();
}

class _BuilderButtonState extends State<_BuilderButton> {
  var _pressed = false;

  void _setPressed(bool pressed) {
    if (_pressed == pressed) return;
    setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.brandName;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: widget.width,
          height: AppBottomNav._barHeight + AppBottomNav._finderProtrusion,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              PositionedDirectional(
                start: 0,
                end: 0,
                top: 0,
                height: AppBottomNav._finderButtonDiameter,
                child: Center(
                  child: AnimatedScale(
                    key: const Key('app-bottom-nav-finder-scale'),
                    scale: _pressed ? 0.94 : 1,
                    duration: const Duration(milliseconds: 120),
                    curve: Curves.easeOutCubic,
                    child: Container(
                      key: const Key('app-bottom-nav-finder-button'),
                      width: AppBottomNav._finderButtonDiameter,
                      height: AppBottomNav._finderButtonDiameter,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_fabLimeStart, _fabLimeEnd],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.42),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _fabLimeEnd.withValues(alpha: 0.45),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.center,
                                  colors: [
                                    Color(0x99FFFFFF),
                                    Color(0x00FFFFFF),
                                  ],
                                ),
                              ),
                            ),
                            Icon(
                              Icons.memory_rounded,
                              size: 28,
                              color: _fabDarkSlate,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                end: 0,
                top: AppBottomNav._finderLabelTop,
                height: AppBottomNav._labelSlotHeight,
                child: Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _fabDarkSlate,
                      height: 1.2,
                      decoration: TextDecoration.none,
                    ),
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
