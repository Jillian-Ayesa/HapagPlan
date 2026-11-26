import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'press_scale.dart';

/// Round icon button used for menu, bell, back, bookmark and heart actions.
/// White by default; pass [backgroundColor] and [iconColor] for variants
/// such as the black arrow on the recipe feature card.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    this.icon,
    this.child,
    required this.tooltip,
    this.onPressed,
    this.size = 48,
    this.iconSize,
    this.backgroundColor = AppColors.surface,
    this.iconColor = AppColors.text,
  }) : assert(icon != null || child != null, 'Pass an icon or a child.');

  final IconData? icon;

  /// Custom content instead of [icon], e.g. a [NavIcon].
  final Widget? child;

  /// Shown on long press and read by screen readers.
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final double? iconSize;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        child: PressScale(
          enabled: onPressed != null,
          scale: PressScale.iconScale,
          child: Material(
            color: backgroundColor,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child:
                      child ??
                      Icon(
                        icon,
                        size: iconSize ?? size * 0.46,
                        color: iconColor,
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
