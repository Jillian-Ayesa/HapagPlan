import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/portion_scaler.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/info_pill.dart';
import '../../../../data/models/models.dart';

/// First cooking page: the dish and a checklist of ingredients, with
/// amounts scaled to [portions].
class IngredientChecklistPage extends StatelessWidget {
  const IngredientChecklistPage({
    super.key,
    required this.recipe,
    required this.portions,
    required this.checked,
    required this.onToggle,
  });

  final Recipe recipe;
  final int portions;

  /// Indexes into [Recipe.ingredients] that are ticked.
  final Set<int> checked;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ingredients = recipe.ingredients;
    final ready = checked.length;
    final allReady = ready == ingredients.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      children: [
        Center(
          child: FoodImage(
            imageUrl: recipe.imageUrl,
            size: 200,
            semanticLabel: recipe.title,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          recipe.title,
          textAlign: TextAlign.center,
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Gather everything for $portions '
          '${portions == 1 ? 'portion' : 'portions'}.',
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text('Ingredients', style: textTheme.titleMedium),
              ),
            ),
            InfoPill(
              label: '$ready of ${ingredients.length} ready',
              icon: allReady ? Icons.check_rounded : null,
              backgroundColor: allReady
                  ? AppColors.successSoft
                  : AppColors.card,
              foregroundColor: allReady ? AppColors.success : AppColors.text,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          // Gives the rows a surface for their tap ripples.
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (var i = 0; i < ingredients.length; i++)
                  _ChecklistRow(
                    ingredient: ingredients[i],
                    amount: scaleAmount(
                      ingredients[i].quantity,
                      ingredients[i].unit,
                      baseServings: recipe.baseServings,
                      portions: portions,
                    ),
                    checked: checked.contains(i),
                    onChanged: () => onToggle(i),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.ingredient,
    required this.amount,
    required this.checked,
    required this.onChanged,
  });

  final RecipeIngredient ingredient;
  final ScaledAmount amount;
  final bool checked;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = checked ? AppColors.textMuted : AppColors.text;

    return CheckboxListTile(
      value: checked,
      onChanged: (_) => onChanged(),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      title: Text(
        ingredient.name,
        style: textTheme.bodyLarge?.copyWith(
          color: muted,
          decoration: checked ? TextDecoration.lineThrough : null,
          decorationColor: AppColors.textMuted,
        ),
      ),
      secondary: Text(
        amount.label,
        style: textTheme.titleSmall?.copyWith(color: muted),
      ),
    );
  }
}
