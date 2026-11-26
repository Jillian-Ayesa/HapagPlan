import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/press_scale.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/page_list_view.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/info_pill.dart';
import '../../../core/widgets/meal_plan_card.dart';
import '../../../core/widgets/screen_header.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import 'widgets/add_meal_card.dart';
import 'widgets/plan_edit_actions.dart';

/// Planner tab: the active week, day by day, with a card per meal slot.
class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(mealPlanProvider);
    final slots = plan.slots;
    final days = slots.map((s) => s.day).toSet().toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: PageListView(
        children: [
          ScreenHeader(
            title: 'Your week',
            subtitle: slots.isEmpty
                ? formatWeekRange(plan.weekStartDate)
                : '${formatWeekRange(plan.weekStartDate)} · '
                      '${plan.meals.length} of ${slots.length} meals planned',
            trailing: Row(
              spacing: AppSpacing.sm,
              children: [
                if (plan.meals.isNotEmpty)
                  CircleIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Delete this week’s plan',
                    onPressed: () => deleteWeekPlan(context, ref),
                  ),
                _NewPlanButton(
                  onPressed: () => context.push(AppRoutes.plannerSetup),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (slots.isEmpty)
            GlassCard(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: EmptyState(
                icon: Icons.calendar_month_rounded,
                title: 'No plan yet',
                message:
                    'Pick your cooking days, meals and budget, and we’ll '
                    'suggest Filipino meals for the week.',
                actionLabel: 'Plan my week',
                onAction: () => context.push(AppRoutes.plannerSetup),
              ),
            )
          else ...[
            const _WeekStats(),
            const SizedBox(height: AppSpacing.xxl),
            SectionHeader(
              title: 'Day by day',
              actionLabel: 'Review plan',
              onAction: () => context.push(AppRoutes.mealPlan('current')),
            ),
            for (final day in days) ...[
              const SizedBox(height: AppSpacing.md),
              _DayRow(day: day, plan: plan),
            ],
          ],
        ],
      ),
    );
  }
}

class _NewPlanButton extends StatelessWidget {
  const _NewPlanButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        ),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('New plan'),
      ),
    );
  }
}

class _WeekStats extends ConsumerWidget {
  const _WeekStats();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(mealPlanProvider);
    final estCost = ref.watch(mealPlanEstCostProvider);

    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 4,
              child: StatTile(
                icon: Icons.restaurant_rounded,
                label: 'Meals\nplanned',
                labelMaxLines: 2,
                value: '${plan.meals.length}',
                unit: 'of ${plan.slots.length}',
                color: AppColors.tileBlue,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 5,
              child: StatTile(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Estimated\ncost',
                labelMaxLines: 2,
                valuePrefix: 'approx.',
                value: formatPeso(roundApprox(estCost)),
                color: AppColors.tileMint,
                onTap: () => context.push(AppRoutes.mealPlan('current')),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 4,
              child: StatTile(
                icon: Icons.people_outline_rounded,
                label: 'Portions\nper meal',
                labelMaxLines: 2,
                value: '${plan.portions}',
                color: AppColors.tileLavender,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One cooking day: a header, then a card per meal type.
class _DayRow extends ConsumerWidget {
  const _DayRow({required this.day, required this.plan});

  final DayOfWeek day;
  final MealPlan plan;

  static const _glows = [
    AppColors.gradientPeach,
    AppColors.tileLavender,
    AppColors.tileBlue,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final isToday = DateTime.now().weekday == day.index + 1;
    final slots = plan.slots.where((s) => s.day == day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: AppSpacing.sm,
          children: [
            Semantics(
              header: true,
              child: Text(day.label, style: textTheme.titleMedium),
            ),
            Text(
              formatShortDate(plan.dateOf(day)),
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            if (isToday)
              const InfoPill(
                label: 'Today',
                backgroundColor: AppColors.primarySoft,
                foregroundColor: AppColors.primary,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                for (final slot in slots)
                  SizedBox(
                    width: 160,
                    child: _SlotCard(
                      slot: slot,
                      meal: plan.mealAt(slot),
                      glowColor: _glows[slot.mealType.index % _glows.length],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SlotCard extends ConsumerWidget {
  const _SlotCard({
    required this.slot,
    required this.meal,
    required this.glowColor,
  });

  final PlanSlot slot;
  final PlannedMeal? meal;
  final Color glowColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meal = this.meal;
    final recipe = meal == null
        ? null
        : ref.watch(recipeByIdProvider(meal.recipeId));

    if (meal == null || recipe == null) {
      return AddMealCard(
        mealTypeLabel: slot.mealType.label,
        semanticLabel: 'Add ${slot.label}',
        onTap: () => context.push(AppRoutes.slotPick(slot.id)),
      );
    }

    void remove() => removeMealFromPlan(context, ref, slot);

    return Semantics(
      label: meal.isLocked ? '${slot.label}, locked' : slot.label,
      onLongPressHint: 'show options',
      customSemanticsActions: {
        CustomSemanticsAction(label: 'Remove ${slot.label} from plan'): remove,
      },
      child: GestureDetector(
        onLongPress: () => _showOptions(context, recipe, remove),
        child: MealPlanCard(
          mealTypeLabel: slot.mealType.label,
          title: recipe.title,
          imageUrl: recipe.imageUrl,
          detail: formatApproxPeso(recipe.estCostFor(meal.portions)),
          detailIcon: meal.isLocked
              ? Icons.lock_rounded
              : Icons.payments_outlined,
          glowColor: glowColor,
          onTap: () => context.push(AppRoutes.recipe(recipe.id)),
        ),
      ),
    );
  }

  /// Long-press menu: open the recipe or take it out of the plan.
  void _showOptions(BuildContext context, Recipe recipe, VoidCallback remove) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text('Open ${recipe.title}'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.push(AppRoutes.recipe(recipe.id));
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.danger,
              ),
              title: Text('Remove ${slot.label} from plan'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                remove();
              },
            ),
          ],
        ),
      ),
    );
  }
}
