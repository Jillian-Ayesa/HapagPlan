import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/info_pill.dart';

/// Empty slot in the week view, sized like a [MealPlanCard].
class AddMealCard extends StatelessWidget {
  const AddMealCard({
    super.key,
    required this.mealTypeLabel,
    required this.semanticLabel,
    required this.onTap,
  });

  /// e.g. "Dinner".
  final String mealTypeLabel;

  /// e.g. "Add Monday dinner".
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GlassCard(
        onTap: onTap,
        color: AppColors.card.withValues(alpha: 0.55),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            InfoPill(label: mealTypeLabel, backgroundColor: AppColors.surface),
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface.withValues(alpha: 0.6),
                border: Border.all(color: AppColors.outline, width: 1.5),
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 36,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Add meal', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text('Tap to pick', style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
