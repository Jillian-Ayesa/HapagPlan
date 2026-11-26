import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'press_scale.dart';

/// Full-width white pill button with dark text, used next to a
/// [PrimaryPillButton] for the less prominent choice.
class SecondaryPillButton extends StatelessWidget {
  const SecondaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = enabled ? AppColors.text : AppColors.textMuted;

    return PressScale(
      enabled: enabled,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.pillAll,
          boxShadow: enabled ? AppTheme.softShadow : null,
        ),
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            shape: const StadiumBorder(),
            backgroundColor: AppColors.card,
            disabledBackgroundColor: AppColors.card.withValues(alpha: 0.5),
            foregroundColor: foreground,
            disabledForegroundColor: foreground,
            side: const BorderSide(color: AppColors.glassEdge),
            textStyle: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontSize: 16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.sm,
            children: [
              if (icon != null) Icon(icon, size: 20),
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
      ),
    );
  }
}
