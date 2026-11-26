import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/grocery_sections.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/portion_scaler.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../data/models/models.dart';

/// "Ingredients" heading and a card listing each ingredient with its
/// amount scaled from the recipe's base servings to [portions].
class IngredientsCard extends StatelessWidget {
  const IngredientsCard({
    super.key,
    required this.ingredients,
    required this.baseServings,
    required this.portions,
    required this.onEditPortions,
  });

  final List<RecipeIngredient> ingredients;
  final int baseServings;
  final int portions;
  final VoidCallback onEditPortions;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text('Ingredients', style: textTheme.titleMedium),
              ),
            ),
            TextButton.icon(
              onPressed: onEditPortions,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: Text(
                portions == 1 ? 'For 1 portion' : 'For $portions portions',
              ),
              style: TextButton.styleFrom(foregroundColor: AppColors.text),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        GlassCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            children: [
              for (var i = 0; i < ingredients.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.outline),
                IngredientRow(
                  ingredient: ingredients[i],
                  amount: scaleAmount(
                    ingredients[i].quantity,
                    ingredients[i].unit,
                    baseServings: baseServings,
                    portions: portions,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Icon, name and the amount on the right, e.g. "Pork belly  750 g".
class IngredientRow extends StatelessWidget {
  const IngredientRow({
    super.key,
    required this.ingredient,
    required this.amount,
  });

  final RecipeIngredient ingredient;
  final ScaledAmount amount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      label: '${ingredient.name}, ${amount.label}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.navButton,
                shape: BoxShape.circle,
              ),
              child: Icon(
                ingredient.groceryCategory.icon,
                size: 18,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(ingredient.name, style: textTheme.bodyLarge)),
            const SizedBox(width: AppSpacing.md),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: formatQuantity(amount.quantity),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (amount.unit.isNotEmpty)
                    TextSpan(
                      text: ' ${amount.unit}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.text,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
