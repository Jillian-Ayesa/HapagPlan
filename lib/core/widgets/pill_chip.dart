import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'press_scale.dart';

/// Selectable pill for categories, meal types, diet tags, allergens and
/// days. White when idle, solid black with white text when selected.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
    this.compact = false,
    this.expand = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  /// Smaller padding and text, for secondary chips such as presets.
  final bool compact;

  /// Centres the content so the chip can fill an [Expanded] slot.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.onChipSelected : AppColors.text;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontSize: compact ? 14 : 15,
      fontWeight: FontWeight.w500,
      color: foreground,
    );

    return Semantics(
      button: true,
      selected: selected,
      child: PressScale(
        enabled: onTap != null,
        scale: 0.94,
        child: Material(
          color: selected ? AppColors.chipSelected : AppColors.surface,
          // A faint outline keeps idle chips visible on white surfaces.
          shape: StadiumBorder(
            side: selected
                ? BorderSide.none
                : const BorderSide(color: AppColors.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact
                    ? AppSpacing.md + 2
                    : (expand ? AppSpacing.sm : AppSpacing.xl),
                vertical: compact ? AppSpacing.sm : AppSpacing.md,
              ),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.xs + 2,
                children: [
                  if (icon != null) Icon(icon, size: 16, color: foreground),
                  Flexible(
                    child: Text(
                      label,
                      style: style,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
