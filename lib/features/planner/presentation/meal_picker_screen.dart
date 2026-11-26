import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/page_list_view.dart';
import '../../../core/widgets/ai_search_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/pill_chip.dart';
import '../../../core/widgets/screen_header.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../application/meal_suggestions.dart';
import 'widgets/recipe_option_card.dart';

/// Pick a recipe for one slot. Only allergen-safe recipes are listed, and
/// the closest to the per-meal budget come first.
class MealPickerScreen extends ConsumerStatefulWidget {
  const MealPickerScreen({super.key, required this.slotId});

  /// A [PlanSlot.id], e.g. `monday-dinner`.
  final String slotId;

  @override
  ConsumerState<MealPickerScreen> createState() => _MealPickerScreenState();
}

class _MealPickerScreenState extends ConsumerState<MealPickerScreen> {
  final _search = TextEditingController();
  late Set<DietTag> _dietTags;
  bool _fitsMealOnly = true;

  @override
  void initState() {
    super.initState();
    _dietTags = {...ref.read(userProfileProvider).dietTags};
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() => setState(() {
    _search.clear();
    _dietTags = {};
    _fitsMealOnly = false;
  });

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutes.mealPlan('current'));

  void _choose(PlanSlot slot, Recipe recipe) {
    ref.read(planActionsProvider).pick(slot, recipe);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${slot.label}: ${recipe.title}')));
    _back();
  }

  List<Recipe> _results(
    List<Recipe> safe,
    PlanSlot slot,
    int portions,
    double target,
  ) {
    final query = _search.text.trim().toLowerCase();
    return sortByTarget(
      safe.where(
        (r) =>
            (!_fitsMealOnly || r.mealTypes.contains(slot.mealType)) &&
            r.hasAllDietTags(_dietTags) &&
            (query.isEmpty ||
                r.title.toLowerCase().contains(query) ||
                r.category.label.toLowerCase().contains(query)),
      ),
      portions: portions,
      target: target,
    );
  }

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(mealPlanProvider);
    final slot = PlanSlot.tryParse(widget.slotId);

    final Widget body;
    if (slot == null || !plan.slots.contains(slot)) {
      body = PageListView(
        children: [
          ScreenHeader(title: 'Pick a meal', onBack: _back),
          const SizedBox(height: AppSpacing.xxxl),
          EmptyState(
            icon: Icons.event_busy_rounded,
            title: 'This slot isn’t in your plan',
            message: 'Go back to your plan and pick a day and meal.',
            actionLabel: 'Back to plan',
            onAction: () => context.go(AppRoutes.mealPlan('current')),
          ),
        ],
      );
    } else {
      body = _buildPicker(context, plan, slot);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: GradientBackground(
        child: Scaffold(
          body: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            behavior: HitTestBehavior.translucent,
            child: body,
          ),
        ),
      ),
    );
  }

  Widget _buildPicker(BuildContext context, MealPlan plan, PlanSlot slot) {
    final textTheme = Theme.of(context).textTheme;
    final safe = ref.watch(safeRecipesProvider);
    final allergens = ref.watch(userProfileProvider).allergens;
    final current = plan.mealAt(slot);
    final portions = current?.portions ?? plan.portions;
    final target = perMealTarget(plan);
    final results = _results(safe, slot, portions, target);
    final mealName = slot.mealType.label.toLowerCase();

    return PageListView(
      children: [
        ScreenHeader(
          title: 'Pick a meal',
          subtitle: '${slot.label} · $portions portions',
          onBack: _back,
        ),
        const SizedBox(height: AppSpacing.xl),
        AiSearchBar(
          controller: _search,
          hintText: 'Search Filipino meals...',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.lg),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              PillChip(
                label: 'Fits $mealName',
                compact: true,
                icon: _fitsMealOnly ? Icons.check_rounded : null,
                selected: _fitsMealOnly,
                onTap: () => setState(() => _fitsMealOnly = !_fitsMealOnly),
              ),
              for (final tag in DietTag.values)
                PillChip(
                  label: tag.label,
                  compact: true,
                  icon: _dietTags.contains(tag) ? Icons.check_rounded : null,
                  selected: _dietTags.contains(tag),
                  onTap: () => setState(
                    () => _dietTags.contains(tag)
                        ? _dietTags.remove(tag)
                        : _dietTags.add(tag),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (allergens.isNotEmpty)
          _Note(
            icon: Icons.block_rounded,
            text:
                'Always hidden: meals with '
                '${allergens.map((a) => a.label).join(', ')}',
          ),
        _Note(
          icon: Icons.swap_vert_rounded,
          text:
              'Closest to your ${formatApproxPeso(target)} per-meal target '
              'first',
        ),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          liveRegion: true,
          child: Text(
            '${results.length} ${results.length == 1 ? 'meal' : 'meals'}',
            style: textTheme.titleMedium,
          ),
        ),
        if (results.isEmpty) ...[
          const SizedBox(height: AppSpacing.xxl),
          EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No meals match',
            message: 'Try a different search or fewer filters.',
            actionLabel: 'Clear filters',
            onAction: _clearFilters,
          ),
        ],
        for (final recipe in results) ...[
          const SizedBox(height: AppSpacing.md),
          RecipeOptionCard(
            recipe: recipe,
            portions: portions,
            target: target,
            isCurrent: recipe.id == current?.recipeId,
            onTap: () => _choose(slot, recipe),
          ),
        ],
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
