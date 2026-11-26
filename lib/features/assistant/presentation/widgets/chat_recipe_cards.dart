import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/recipe_grid_card.dart';
import '../../../../data/mock/mock_providers.dart';
import '../../../recipes/application/recipe_browser_provider.dart';

/// The recipes in an assistant reply, side by side. Tapping one opens it.
/// Recipes are checked against the user's allergens when shown, so a reply
/// written before an allergy was added never shows that meal.
class ChatRecipeCards extends ConsumerWidget {
  const ChatRecipeCards({super.key, required this.recipeIds});

  final List<String> recipeIds;

  static const _glows = [AppColors.tileLavender, AppColors.tileBlue];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final safe = {for (final r in ref.watch(safeRecipesProvider)) r.id: r};
    final favorites = ref.watch(favoriteRecipesProvider);
    final recipes = [for (final id in recipeIds) ?safe[id]];
    final hidden = recipeIds.length - recipes.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (recipes.isNotEmpty)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, recipe) in recipes.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: RecipeGridCard(
                      title: recipe.title,
                      imageUrl: recipe.imageUrl,
                      totalMinutes: recipe.totalMinutes,
                      glowColor: _glows[i % _glows.length],
                      isFavorite: favorites.contains(recipe.id),
                      onFavoriteTap: () => ref
                          .read(favoriteRecipesProvider.notifier)
                          .toggle(recipe.id),
                      onTap: () => context.push(AppRoutes.recipe(recipe.id)),
                    ),
                  ),
                ],
                // Keep a single card at half width.
                if (recipes.length == 1) ...[
                  const SizedBox(width: AppSpacing.sm),
                  const Spacer(),
                ],
              ],
            ),
          ),
        if (hidden > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            hidden == 1
                ? 'One suggestion is hidden because it has one of your '
                      'allergens.'
                : '$hidden suggestions are hidden because they have your '
                      'allergens.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
