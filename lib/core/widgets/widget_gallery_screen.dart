import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/mock_providers.dart';
import '../../features/grocery/application/grocery_list_provider.dart';
import '../../data/models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/formatters.dart';
import 'ai_search_bar.dart';
import 'allergy_notice.dart';
import 'budget_range_bar.dart';
import 'circle_icon_button.dart';
import 'empty_state.dart';
import 'glass_card.dart';
import 'gradient_background.dart';
import 'meal_plan_card.dart';
import 'pill_chip.dart';
import 'portion_stepper.dart';
import 'primary_pill_button.dart';
import 'recipe_feature_card.dart';
import 'recipe_grid_card.dart';
import 'section_header.dart';
import 'stat_tile.dart';

/// TEMPORARY: shows every shared widget with mock data. Remove this screen
/// and its /gallery route once the real screens exist.
class WidgetGalleryScreen extends ConsumerStatefulWidget {
  const WidgetGalleryScreen({super.key});

  @override
  ConsumerState<WidgetGalleryScreen> createState() =>
      _WidgetGalleryScreenState();
}

class _WidgetGalleryScreenState extends ConsumerState<WidgetGalleryScreen> {
  RecipeCategory? _category;
  MealType _mealType = MealType.dinner;
  final Set<DietTag> _dietTags = {DietTag.halal};
  final Set<Allergen> _allergens = {Allergen.shellfish};
  final Set<DayOfWeek> _days = {
    DayOfWeek.monday,
    DayOfWeek.wednesday,
    DayOfWeek.friday,
  };
  final Set<String> _favorites = {'sinigang_na_baboy'};
  int _portions = 4;
  bool _loading = false;

  void _toggleFavorite(String id) => setState(
    () => _favorites.contains(id) ? _favorites.remove(id) : _favorites.add(id),
  );

  Future<void> _fakeLoad() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _loading = false);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final recipes = ref.watch(recipesProvider);
    final plan = ref.watch(mealPlanProvider);
    final planCost = ref.watch(mealPlanEstCostProvider);
    final featured = recipes.first;
    final glows = [
      AppColors.tileBlue,
      AppColors.gradientPink,
      AppColors.gradientLavender,
    ];

    return GradientBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text('Widget gallery')),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xxxl + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            const _Label('CircleIconButton'),
            Row(
              spacing: AppSpacing.md,
              children: [
                CircleIconButton(
                  icon: Icons.menu_rounded,
                  tooltip: 'Menu',
                  onPressed: () => _snack('Menu'),
                ),
                CircleIconButton(
                  icon: Icons.notifications_none_rounded,
                  tooltip: 'Notifications',
                  onPressed: () => _snack('Notifications'),
                ),
                CircleIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Back',
                  iconSize: 18,
                  onPressed: () => _snack('Back'),
                ),
                CircleIconButton(
                  icon: Icons.bookmark_border_rounded,
                  tooltip: 'Save recipe',
                  onPressed: () => _snack('Bookmark'),
                ),
                CircleIconButton(
                  icon: Icons.favorite_border_rounded,
                  tooltip: 'Add to favourites',
                  onPressed: () => _snack('Heart'),
                ),
              ],
            ),

            const _Label('AiSearchBar'),
            AiSearchBar(
              onSubmitted: (q) => _snack('Search: $q'),
              onAiTap: () => _snack('Ask AI'),
              onMicTap: () => _snack('Voice search'),
            ),

            const _Label('PillChip — categories'),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  PillChip(
                    label: 'All',
                    selected: _category == null,
                    onTap: () => setState(() => _category = null),
                  ),
                  for (final c in RecipeCategory.values)
                    PillChip(
                      label: c.label,
                      selected: _category == c,
                      onTap: () => setState(() => _category = c),
                    ),
                ],
              ),
            ),
            const _Label('PillChip — meal types'),
            _ChipWrap(
              children: [
                for (final m in MealType.values)
                  PillChip(
                    label: m.label,
                    selected: _mealType == m,
                    onTap: () => setState(() => _mealType = m),
                  ),
              ],
            ),
            const _Label('PillChip — diet tags'),
            _ChipWrap(
              children: [
                for (final t in DietTag.values)
                  PillChip(
                    label: t.label,
                    selected: _dietTags.contains(t),
                    onTap: () => setState(
                      () => _dietTags.contains(t)
                          ? _dietTags.remove(t)
                          : _dietTags.add(t),
                    ),
                  ),
              ],
            ),
            const _Label('PillChip — allergens'),
            _ChipWrap(
              children: [
                for (final a in Allergen.values)
                  PillChip(
                    label: a.label,
                    selected: _allergens.contains(a),
                    onTap: () => setState(
                      () => _allergens.contains(a)
                          ? _allergens.remove(a)
                          : _allergens.add(a),
                    ),
                  ),
              ],
            ),
            const _Label('PillChip — days'),
            _ChipWrap(
              children: [
                for (final d in DayOfWeek.values)
                  PillChip(
                    label: d.shortLabel,
                    selected: _days.contains(d),
                    onTap: () => setState(
                      () => _days.contains(d) ? _days.remove(d) : _days.add(d),
                    ),
                  ),
              ],
            ),

            const _Label('StatTile — home'),
            GlassCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: Text(
                      'This Week at a Glance',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Expanded(
                        child: StatTile(
                          icon: Icons.calendar_month_outlined,
                          label: 'Meals',
                          value: '${plan.meals.length}',
                          color: AppColors.tileBlue,
                        ),
                      ),
                      Expanded(
                        child: StatTile(
                          icon: Icons.menu_book_outlined,
                          label: 'Recipes',
                          value: '${recipes.length}',
                          color: AppColors.tileLavender,
                        ),
                      ),
                      Expanded(
                        child: StatTile(
                          icon: Icons.shopping_bag_outlined,
                          label: 'Grocery',
                          value: '${ref.watch(groceryListProvider).length}',
                          color: AppColors.tileMint,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const _Label('StatTile — recipe detail'),
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: StatTile(
                    centered: true,
                    icon: Icons.content_cut_rounded,
                    label: 'Prep',
                    value: '${featured.prepMinutes}',
                    unit: 'min',
                    color: AppColors.tilePink,
                  ),
                ),
                Expanded(
                  child: StatTile(
                    centered: true,
                    icon: Icons.soup_kitchen_outlined,
                    label: 'Cook',
                    value: '${featured.cookMinutes}',
                    unit: 'min',
                    color: AppColors.tileBlue,
                  ),
                ),
                Expanded(
                  child: StatTile(
                    centered: true,
                    icon: Icons.people_outline_rounded,
                    label: 'Serves',
                    value: '${featured.baseServings}',
                    color: AppColors.tileGreen,
                  ),
                ),
                Expanded(
                  child: StatTile(
                    centered: true,
                    icon: Icons.local_fire_department_outlined,
                    label: 'Calories',
                    value: '${featured.caloriesPerServing}',
                    unit: 'kcal',
                    color: AppColors.tileYellow,
                  ),
                ),
              ],
            ),

            const _Label('SectionHeader + RecipeFeatureCard'),
            SectionHeader(
              title: 'Recommended for You',
              onAction: () => _snack('View All'),
            ),
            const SizedBox(height: AppSpacing.sm),
            RecipeFeatureCard(
              title: featured.title,
              imageUrl: featured.imageUrl,
              totalMinutes: featured.totalMinutes,
              estCost: featured.estCostFor(_portions),
              tag: featured.dietTags.isEmpty
                  ? null
                  : featured.dietTags.first.label,
              isFavorite: _favorites.contains(featured.id),
              onFavoriteTap: () => _toggleFavorite(featured.id),
              onTap: () => _snack('Open ${featured.title}'),
            ),

            const _Label('RecipeGridCard'),
            Row(
              spacing: AppSpacing.md,
              children: [
                for (final (i, r) in recipes.skip(1).take(2).indexed)
                  Expanded(
                    child: RecipeGridCard(
                      title: r.title,
                      imageUrl: r.imageUrl,
                      totalMinutes: r.totalMinutes,
                      glowColor: glows[(i + 1) % glows.length],
                      isFavorite: _favorites.contains(r.id),
                      onFavoriteTap: () => _toggleFavorite(r.id),
                      onTap: () => _snack('Open ${r.title}'),
                    ),
                  ),
              ],
            ),

            const _Label('MealPlanCard'),
            SizedBox(
              height: 236,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: plan.meals.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, i) {
                  final meal = plan.meals[i];
                  final recipe = ref.watch(recipeByIdProvider(meal.recipeId));
                  if (recipe == null) return const SizedBox.shrink();
                  return SizedBox(
                    width: 164,
                    child: MealPlanCard(
                      mealTypeLabel:
                          '${meal.day.shortLabel} · ${meal.mealType.label}',
                      title: recipe.title,
                      imageUrl: recipe.imageUrl,
                      detail: formatApproxPeso(
                        recipe.estCostFor(meal.portions),
                      ),
                      detailIcon: null,
                      glowColor: glows[i % glows.length],
                      onTap: () => _snack('Open ${recipe.title}'),
                    ),
                  );
                },
              ),
            ),

            const _Label('PortionStepper'),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Portions',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                PortionStepper(
                  value: _portions,
                  onChanged: (v) => setState(() => _portions = v),
                ),
              ],
            ),

            const _Label('BudgetRangeBar — below / within / above'),
            for (final total in [planCost, 1980.0, 2760.0])
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: GlassCard(
                  child: BudgetRangeBar(
                    estimatedTotal: total,
                    budgetMin: plan.budgetMin,
                    budgetMax: plan.budgetMax,
                  ),
                ),
              ),

            const _Label('PrimaryPillButton'),
            PrimaryPillButton(
              label: 'Generate my plan',
              isLoading: _loading,
              onPressed: _fakeLoad,
            ),
            const SizedBox(height: AppSpacing.md),
            const PrimaryPillButton(label: 'Disabled', onPressed: null),

            const _Label('EmptyState'),
            GlassCard(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: EmptyState(
                icon: Icons.shopping_bag_outlined,
                title: 'Your grocery list is empty',
                message:
                    'Plan a few meals and we will build one merged list '
                    'for the week.',
                actionLabel: 'Plan meals',
                onAction: () => _snack('Plan meals'),
              ),
            ),

            const _Label('AllergyNotice'),
            const AllergyNotice(),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.xxl,
        bottom: AppSpacing.md,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}

class _ChipWrap extends StatelessWidget {
  const _ChipWrap({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: children,
    );
  }
}
