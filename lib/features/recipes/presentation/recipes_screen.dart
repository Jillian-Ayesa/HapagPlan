import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/ai_search_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_list_view.dart';
import '../../../core/widgets/pill_chip.dart';
import '../../../core/widgets/recipe_feature_card.dart';
import '../../../core/widgets/recipe_grid_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../application/recipe_browser_provider.dart';
import 'widgets/recipe_filters_sheet.dart';

/// Recipes tab: search, category chips, one recommended recipe and a grid
/// of the rest. Only allergen-safe recipes are ever listed.
class RecipesScreen extends ConsumerStatefulWidget {
  const RecipesScreen({super.key});

  @override
  ConsumerState<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends ConsumerState<RecipesScreen> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: ref.read(recipeFiltersProvider).query,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final safe = ref.read(safeRecipesProvider);
    final current = ref.read(recipeFiltersProvider);
    final chosen = await RecipeFiltersSheet.show(
      context,
      initial: current,
      allergens: ref.read(userProfileProvider).allergens,
      countFor: (draft) => filterRecipes(safe, current.withSheet(draft)).length,
    );
    if (chosen != null) {
      ref.read(recipeFiltersProvider.notifier).applySheet(chosen);
    }
  }

  void _clearAll() {
    _search.clear();
    ref.read(recipeFiltersProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(recipeFiltersProvider);
    final notifier = ref.read(recipeFiltersProvider.notifier);
    final results = ref.watch(filteredRecipesProvider);
    final recommended = ref.watch(recommendedRecipeProvider);
    final popular = [
      for (final r in results)
        if (r.id != recommended?.id) r,
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: PageListView(
          children: [
            Semantics(
              header: true,
              child: Text(
                'Recipes',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AiSearchBar(
              controller: _search,
              onChanged: notifier.setQuery,
              onAiTap: () => context.go(AppRoutes.assistant),
              onFilterTap: _openFilters,
              activeFilterCount: filters.sheetFilterCount,
            ),
            const SizedBox(height: AppSpacing.lg),
            _ChipRow(selected: filters.chip, onSelected: notifier.setChip),
            const SizedBox(height: AppSpacing.xxl),
            if (results.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xl),
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No recipes match',
                  message: 'Try another search, or loosen your filters.',
                  actionLabel: 'Clear filters',
                  onAction: _clearAll,
                ),
              )
            else ...[
              if (recommended != null) ...[
                const SectionHeader(title: 'Recommended for You'),
                const SizedBox(height: AppSpacing.md),
                _FeaturedRecipe(recipe: recommended),
                const SizedBox(height: AppSpacing.xxl),
              ],
              if (popular.isNotEmpty) ...[
                const SectionHeader(title: 'Popular Recipes'),
                const SizedBox(height: AppSpacing.md),
                _RecipeGrid(recipes: popular),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.selected, required this.onSelected});

  final RecipeChip selected;
  final ValueChanged<RecipeChip> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          for (final chip in RecipeChip.values)
            PillChip(
              label: chip.label,
              selected: chip == selected,
              onTap: () => onSelected(chip),
            ),
        ],
      ),
    );
  }
}

class _FeaturedRecipe extends ConsumerWidget {
  const _FeaturedRecipe({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portions = ref.watch(mealPlanProvider.select((p) => p.portions));
    final isFavorite = ref.watch(
      favoriteRecipesProvider.select((ids) => ids.contains(recipe.id)),
    );

    return RecipeFeatureCard(
      title: recipe.title,
      imageUrl: recipe.imageUrl,
      totalMinutes: recipe.totalMinutes,
      estCost: recipe.estCostFor(portions),
      tag: recipe.dietTags.isEmpty
          ? recipe.category.label
          : recipe.dietTags.first.label,
      isFavorite: isFavorite,
      onFavoriteTap: () =>
          ref.read(favoriteRecipesProvider.notifier).toggle(recipe.id),
      onTap: () => context.push(AppRoutes.recipe(recipe.id)),
    );
  }
}

/// Two-column grid built from rows, so it can sit inside the page list.
class _RecipeGrid extends ConsumerWidget {
  const _RecipeGrid({required this.recipes});

  final List<Recipe> recipes;

  static const _glows = [
    AppColors.gradientLavender,
    AppColors.gradientPeach,
    AppColors.tileBlue,
    AppColors.gradientPink,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoriteRecipesProvider);

    Widget cell(int i) {
      final recipe = recipes[i];
      return RecipeGridCard(
        title: recipe.title,
        imageUrl: recipe.imageUrl,
        totalMinutes: recipe.totalMinutes,
        isFavorite: favorites.contains(recipe.id),
        glowColor: _glows[i % _glows.length],
        onFavoriteTap: () =>
            ref.read(favoriteRecipesProvider.notifier).toggle(recipe.id),
        onTap: () => context.push(AppRoutes.recipe(recipe.id)),
      );
    }

    return Column(
      spacing: AppSpacing.md,
      children: [
        for (var i = 0; i < recipes.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cell(i)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: i + 1 < recipes.length
                      ? cell(i + 1)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
