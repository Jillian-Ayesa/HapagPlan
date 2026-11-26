import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'circle_icon_button.dart';

/// Minus / number / plus control for portions, limited to [min]–[max].
class PortionStepper extends StatelessWidget {
  const PortionStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 10,
    this.label = 'Portions',
  }) : assert(min <= max);

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  /// Read by screen readers, e.g. "Portions".
  final String label;

  @override
  Widget build(BuildContext context) {
    final canDecrease = value > min;
    final canIncrease = value < max;

    return Semantics(
      label: label,
      value: '$value',
      increasedValue: canIncrease ? '${value + 1}' : null,
      decreasedValue: canDecrease ? '${value - 1}' : null,
      onIncrease: canIncrease ? () => onChanged(value + 1) : null,
      onDecrease: canDecrease ? () => onChanged(value - 1) : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: AppColors.glassEdge),
          boxShadow: AppTheme.softShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StepButton(
                icon: Icons.remove_rounded,
                tooltip: 'Fewer $label'.toLowerCase(),
                onPressed: canDecrease ? () => onChanged(value - 1) : null,
              ),
              ExcludeSemantics(
                child: SizedBox(
                  width: 48,
                  child: Text(
                    '$value',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              _StepButton(
                icon: Icons.add_rounded,
                tooltip: 'More $label'.toLowerCase(),
                onPressed: canIncrease ? () => onChanged(value + 1) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return CircleIconButton(
      icon: icon,
      tooltip: tooltip,
      size: 40,
      backgroundColor: AppColors.navButton,
      iconColor: onPressed == null ? AppColors.outline : AppColors.text,
      onPressed: onPressed,
    );
  }
}
