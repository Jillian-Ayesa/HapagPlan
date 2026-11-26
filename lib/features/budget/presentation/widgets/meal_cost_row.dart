import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/food_image.dart';
import '../../application/budget_provider.dart';

/// A planned meal with its photo, day and meal, portions and approx. cost.
/// A thin bar under the name shows its share of the week's total.
class MealCostRow extends StatelessWidget {
  const MealCostRow({
    super.key,
    required this.item,
    required this.weekTotal,
    this.onTap,
  });

  final MealCost item;
  final double weekTotal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final meal = item.meal;
    final share = weekTotal <= 0 ? 0.0 : item.cost / weekTotal;
    final percent = (share * 100).round();
    final detail =
        '${meal.day.shortLabel} ${meal.mealType.label.toLowerCase()} · '
        '${meal.portions} ${meal.portions == 1 ? 'portion' : 'portions'}';
    final cost = formatApproxPeso(item.cost);

    return Semantics(
      button: onTap != null,
      label:
          '${item.recipe.title}, $detail${meal.isLocked ? ', locked' : ''}. '
          '$cost, $percent percent of the week.',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              FoodImage(imageUrl: item.recipe.imageUrl, size: 56),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.recipe.title,
                      style: textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            detail,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        if (meal.isLocked) ...[
                          const SizedBox(width: AppSpacing.xs),
                          const Icon(
                            Icons.lock_rounded,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: AppRadius.pillAll,
                      child: LinearProgressIndicator(
                        value: share.clamp(0, 1).toDouble(),
                        minHeight: 4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'approx.',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  Text(
                    formatPeso(roundApprox(item.cost)),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
