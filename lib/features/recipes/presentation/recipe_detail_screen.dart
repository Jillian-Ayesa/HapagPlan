import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/portion_scaler.dart';
import '../../../core/widgets/allergy_notice.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../core/widgets/primary_pill_button.dart';
import '../../../core/widgets/secondary_pill_button.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../../planner/application/meal_suggestions.dart';
import '../application/recipe_browser_provider.dart';
import 'widgets/add_to_plan_sheet.dart';
import 'widgets/allergen_section.dart';
import 'widgets/ingredients_card.dart';
import 'widgets/portions_sheet.dart';
import 'widgets/recipe_hero.dart';
import 'widgets/steps_preview.dart';

/// One recipe: photo, stats, allergens, ingredients scaled to the chosen
/// portions, a steps preview, and sticky "Start cooking" / "Add to plan".
class RecipeDetailScreen extends ConsumerStatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipeId});

  final String recipeId;

  @override
  ConsumerState<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends ConsumerState<RecipeDetailScreen> {
  /// Portions to cook. Starts at the household size; the Serves tile and
  /// the ingredients header change it.
  late final ValueNotifier<int> _portions;

  @override
  void initState() {
    super.initState();
    _portions = ValueNotifier(
      ref
          .read(userProfileProvider)
          .householdSize
          .clamp(PortionsSheet.min, PortionsSheet.max),
    );
  }

  @override
  void dispose() {
    _portions.dispose();
    super.dispose();
  }

  void _back() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.recipes);

  String _costLabel(Recipe recipe, int portions) => formatApproxPeso(
    estimatedCost(costPerServing: recipe.estCostPerServing, portions: portions),
  );

  void _editPortions(Recipe recipe) => PortionsSheet.show(
    context,
    portions: _portions,
    costLabelFor: (p) => _costLabel(recipe, p),
  );

  Future<void> _addToPlan(Recipe recipe) async {
    final portions = _portions.value;
    final slot = await AddToPlanSheet.show(
      context,
      recipe: recipe,
      portions: portions,
    );
    if (slot == null || !mounted) return;

    final added = ref
        .read(planActionsProvider)
        .addToPlan(slot, recipe, portions: portions);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text(
            added ? 'Added to ${slot.label}' : 'Couldn’t add to ${slot.label}',
          ),
          action: added
              ? SnackBarAction(
                  label: 'View plan',
                  onPressed: () => context.go(AppRoutes.planner),
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final recipe = ref.watch(recipeByIdProvider(widget.recipeId));
    if (recipe == null) return _NotFound(onBack: _back);

    final userAllergens = ref.watch(
      userProfileProvider.select((p) => p.allergens),
    );
    final matches = recipe.allergens.where(userAllergens.contains).toList();
    final isSafe = matches.isEmpty;
    final isFavourite = ref.watch(
      favoriteRecipesProvider.select((ids) => ids.contains(recipe.id)),
    );
    final padding = MediaQuery.paddingOf(context);

    return GradientBackground(
      child: Scaffold(
        extendBody: true,
        bottomNavigationBar: _BottomActions(
          onStartCooking: isSafe
              ? () => context.push(
                  AppRoutes.cook(recipe.id, portions: _portions.value),
                )
              : null,
          onAddToPlan: isSafe ? () => _addToPlan(recipe) : null,
        ),
        body: Builder(
          // The Scaffold adds the bottom bar's height to this padding.
          builder: (context) {
            final bottom = MediaQuery.paddingOf(context).bottom;
            return Stack(
              children: [
                ListenableBuilder(
                  listenable: _portions,
                  builder: (context, _) => ListView(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      padding.top + AppSpacing.sm,
                      AppSpacing.xl,
                      bottom + AppSpacing.lg,
                    ),
                    children: isSafe
                        ? _details(recipe, userAllergens)
                        : _unsafe(recipe, userAllergens, matches),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Stack(
                    children: [
                      // Soft fade so content scrolls away under the buttons
                      // and the status bar. Taps go through it.
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.gradientPeach.withValues(
                                    alpha: 0.95,
                                  ),
                                  AppColors.gradientPeach.withValues(alpha: 0),
                                ],
                                stops: const [0.55, 1],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          padding.top + AppSpacing.sm,
                          AppSpacing.xl,
                          AppSpacing.lg,
                        ),
                        child: _TopBar(
                          onBack: _back,
                          isFavourite: isFavourite,
                          onFavourite: () => ref
                              .read(favoriteRecipesProvider.notifier)
                              .toggle(recipe.id),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _details(Recipe recipe, List<Allergen> userAllergens) {
    final portions = _portions.value;
    final cost = estimatedCost(
      costPerServing: recipe.estCostPerServing,
      portions: portions,
    );

    return [
      RecipeHero(recipe: recipe),
      Center(
        child: InfoPill(
          label: recipe.category.label,
          icon: Icons.restaurant_menu_rounded,
          backgroundColor: AppColors.card,
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      _TitleBlock(recipe: recipe),
      const SizedBox(height: AppSpacing.xl),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.content_cut_rounded,
                label: 'Prep',
                value: '${recipe.prepMinutes}',
                unit: 'min',
                color: AppColors.tilePink,
                centered: true,
                valueAtBottom: true,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatTile(
                icon: Icons.soup_kitchen_outlined,
                label: 'Cook',
                value: '${recipe.cookMinutes}',
                unit: 'min',
                color: AppColors.tileBlue,
                centered: true,
                valueAtBottom: true,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatTile(
                icon: Icons.people_alt_outlined,
                label: 'Serves',
                value: '$portions',
                color: AppColors.tileGreen,
                centered: true,
                valueAtBottom: true,
                onTap: () => _editPortions(recipe),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatTile(
                icon: Icons.payments_outlined,
                label: 'Cost',
                valuePrefix: 'approx.',
                prefixAbove: true,
                value: formatPeso(roundApprox(cost)),
                color: AppColors.tileYellow,
                centered: true,
                valueAtBottom: true,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      AllergenBadges(allergens: recipe.allergens, userAllergens: userAllergens),
      const SizedBox(height: AppSpacing.xl),
      IngredientsCard(
        ingredients: recipe.ingredients,
        baseServings: recipe.baseServings,
        portions: portions,
        onEditPortions: () => _editPortions(recipe),
      ),
      const SizedBox(height: AppSpacing.md),
      const AllergyNotice(),
      const SizedBox(height: AppSpacing.xl),
      StepsPreview(steps: recipe.steps),
    ];
  }

  /// A recipe with one of the user's allergens. Allergens are a hard
  /// exclusion, so only the warning is shown, not the meal itself.
  List<Widget> _unsafe(
    Recipe recipe,
    List<Allergen> userAllergens,
    List<Allergen> matches,
  ) {
    return [
      const SizedBox(height: 48 + AppSpacing.xl),
      _TitleBlock(recipe: recipe, showDescription: false),
      const SizedBox(height: AppSpacing.xl),
      AllergenWarningBanner(matches: matches),
      const SizedBox(height: AppSpacing.lg),
      AllergenBadges(allergens: recipe.allergens, userAllergens: userAllergens),
    ];
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onBack,
    required this.isFavourite,
    required this.onFavourite,
  });

  final VoidCallback onBack;
  final bool isFavourite;
  final VoidCallback onFavourite;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleIconButton(
          icon: Icons.arrow_back_ios_new_rounded,
          iconSize: 18,
          tooltip: 'Back',
          onPressed: onBack,
        ),
        const Spacer(),
        CircleIconButton(
          icon: isFavourite
              ? Icons.bookmark_rounded
              : Icons.bookmark_border_rounded,
          tooltip: isFavourite ? 'Remove from favourites' : 'Add to favourites',
          onPressed: onFavourite,
        ),
      ],
    );
  }
}

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.recipe, this.showDescription = true});

  final Recipe recipe;
  final bool showDescription;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Semantics(
          header: true,
          child: Text(
            recipe.title,
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (showDescription && recipe.description.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Text(
              recipe.description,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ],
    );
  }
}

/// Sticky buttons over a soft fade, so content scrolls under them.
class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.onStartCooking,
    required this.onAddToPlan,
  });

  final VoidCallback? onStartCooking;
  final VoidCallback? onAddToPlan;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The fade lets taps through to the content under it.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.gradientBlue.withValues(alpha: 0),
                    AppColors.gradientBlue.withValues(alpha: 0.95),
                  ],
                  stops: const [0, 0.45],
                ),
              ),
            ),
          ),
        ),
        _buttons(),
      ],
    );
  }

  Widget _buttons() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xxl,
          AppSpacing.xl,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: SecondaryPillButton(
                label: 'Start cooking',
                onPressed: onStartCooking,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: PrimaryPillButton(
                label: 'Add to plan',
                icon: Icons.add_rounded,
                onPressed: onAddToPlan,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'Recipe not found',
                message: 'This recipe may have been removed.',
                actionLabel: 'Back to recipes',
                onAction: onBack,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
