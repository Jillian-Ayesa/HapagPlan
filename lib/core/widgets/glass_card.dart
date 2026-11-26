import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'press_scale.dart';

/// White, slightly transparent card with large rounded corners and a very
/// soft shadow. [glowColor] adds the pastel wash that fades down from the top
/// edge, as on the design's food cards.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderRadius = AppRadius.lgAll,
    this.color = AppColors.card,
    this.glowColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Color color;
  final Color? glowColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final glow = glowColor;
    Widget content = Padding(padding: padding, child: child);

    if (onTap != null) {
      content = Material(
        type: MaterialType.transparency,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: content),
      );
    }

    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: glow == null ? color : null,
        gradient: glow == null
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [glow, color],
                stops: const [0, 0.6],
              ),
        borderRadius: borderRadius,
        border: Border.all(color: AppColors.glassEdge),
        boxShadow: AppTheme.softShadow,
      ),
      child: content,
    );
    return PressScale(enabled: onTap != null, child: card);
  }
}
