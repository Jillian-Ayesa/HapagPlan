import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/info_pill.dart';
import '../../../../data/models/models.dart';

/// How a recipe's cost compares with the per-meal budget target.
enum BudgetFit {
  under(AppColors.primarySoft, AppColors.primary),
  onTarget(AppColors.successSoft, AppColors.success),
  over(AppColors.warningSoft, AppColors.text);

  const BudgetFit(this.background, this.foreground);

  final Color background;
  final Color foreground;

  /// Within 15% of [target] counts as on target.
  static BudgetFit of(double cost, double target) {
    if (cost < target * 0.85) return under;
    if (cost > target * 1.15) return over;
    return onTarget;
  }
}

/// A recipe in the meal picker: photo, title, approx. cost and time, and
/// how it fits the per-meal target.
class RecipeOptionCard extends StatelessWidget {
  const RecipeOptionCard({
    super.key,
    required this.recipe,
    required this.portions,
    required this.target,
    required this.onTap,
    this.isCurrent = false,
  });

  final Recipe recipe;
  final int portions;
  final double target;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cost = recipe.estCostFor(portions);
    final fit = BudgetFit.of(cost, target);
    final fitLabel = switch (fit) {
      BudgetFit.onTarget => 'On target',
      BudgetFit.under => '${formatApproxPeso(target - cost)} under',
      BudgetFit.over => '${formatApproxPeso(cost - target)} over',
    };
    final details =
        '${formatApproxPeso(cost)} · ${formatMinutes(recipe.totalMinutes)}';

    return Semantics(
      button: true,
      label:
          '${recipe.title}, $details, $fitLabel'
          '${isCurrent ? ', in this slot now' : ''}',
      excludeSemantics: true,
      child: GlassCard(
        onTap: onTap,
        glowColor: isCurrent ? AppColors.tileBlue : null,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            FoodImage(imageUrl: recipe.imageUrl, size: 72),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    style: textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(details, style: textTheme.bodySmall),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      InfoPill(
                        label: fitLabel,
                        backgroundColor: fit.background,
                        foregroundColor: fit.foreground,
                      ),
                      if (isCurrent)
                        const InfoPill(
                          label: 'In this slot',
                          icon: Icons.check_rounded,
                          backgroundColor: AppColors.surface,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              isCurrent ? Icons.check_circle_rounded : Icons.add_circle_outline,
              color: isCurrent ? AppColors.primary : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
