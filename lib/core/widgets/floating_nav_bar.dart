import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'nav_icon.dart';
import 'press_scale.dart';

/// The floating white pill bottom bar from the design: five round icon
/// buttons, no labels. The selected tab is a solid blue circle; the AI
/// assistant button has a pastel gradient when it is not selected.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const double buttonSize = 52;
  static const double _padding = 6;
  static const double _gap = 6;
  static const double _bottomMargin = AppSpacing.md;

  /// Space the bar covers above the system inset. Use it as bottom padding
  /// for scrolling content so the last item is not hidden behind the bar.
  static const double height = buttonSize + _padding * 2 + _bottomMargin;

  static const List<_NavItem> _items = [
    _NavItem(NavIconType.home, 'Home'),
    _NavItem(NavIconType.calendar, 'Planner'),
    _NavItem(NavIconType.sparkle, 'AI assistant', isAssistant: true),
    _NavItem(NavIconType.utensils, 'Recipes'),
    _NavItem(NavIconType.bag, 'Grocery'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset + _bottomMargin),
      child: Center(
        heightFactor: 1,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.pillAll,
            boxShadow: AppTheme.softShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.all(_padding),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: _gap,
              children: [
                for (var i = 0; i < _items.length; i++)
                  _NavButton(
                    item: _items[i],
                    selected: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.icon, this.label, {this.isAssistant = false});

  final NavIconType icon;
  final String label;
  final bool isAssistant;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  static const _assistantGradient = SweepGradient(
    colors: [
      AppColors.aiGradientBlue,
      AppColors.aiGradientLavender,
      AppColors.aiGradientPeach,
      AppColors.aiGradientPeach,
      AppColors.aiGradientBlue,
    ],
    stops: [0, 0.3, 0.6, 0.8, 1],
  );

  @override
  Widget build(BuildContext context) {
    final showGradient = item.isAssistant && !selected;

    return Semantics(
      selected: selected,
      child: Tooltip(
        message: item.label,
        child: PressScale(
          scale: PressScale.iconScale,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: FloatingNavBar.buttonSize,
            height: FloatingNavBar.buttonSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? AppColors.primary
                  : (showGradient ? null : AppColors.navButton),
              gradient: showGradient ? _assistantGradient : null,
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Center(
                  child: NavIcon(
                    item.icon,
                    size: 26,
                    color: selected ? AppColors.onPrimary : AppColors.text,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
