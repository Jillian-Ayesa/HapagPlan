import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/page_list_view.dart';
import '../../../core/widgets/budget_range_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/primary_pill_button.dart';
import '../../../core/widgets/screen_header.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../application/meal_suggestions.dart';
import 'widgets/plan_edit_actions.dart';
import 'widgets/plan_slot_card.dart';

/// The generated plan for review: budget check at the top, then every slot
/// with lock, swap and pick actions.
class GeneratedPlanScreen extends ConsumerWidget {
  const GeneratedPlanScreen({super.key, required this.planId});

  /// Only one plan exists for now, so this is not used yet.
  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(mealPlanProvider);
    final estCost = ref.watch(mealPlanEstCostProvider);
    final slots = plan.slots;
    final days = slots.map((s) => s.day).toSet().toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: GradientBackground(
        child: Scaffold(
          body: PageListView(
            children: [
              ScreenHeader(
                title: 'Review your plan',
                subtitle:
                    '${formatWeekRange(plan.weekStartDate)}. Lock the meals '
                    'you love and swap the rest.',
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.planner),
              ),
              const SizedBox(height: AppSpacing.xxl),
              GlassCard(
                child: BudgetRangeBar(
                  estimatedTotal: estCost,
                  budgetMin: plan.budgetMin,
                  budgetMax: plan.budgetMax,
                ),
              ),
              if (slots.isEmpty) ...[
                const SizedBox(height: AppSpacing.xxl),
                EmptyState(
                  icon: Icons.calendar_month_rounded,
                  title: 'No meals to review',
                  message: 'Set up your week first.',
                  actionLabel: 'Plan my week',
                  onAction: () => context.go(AppRoutes.plannerSetup),
                ),
              ],
              for (final day in days) ...[
                const SizedBox(height: AppSpacing.xxl),
                _DayHeader(day: day, date: plan.dateOf(day)),
                for (final slot in slots.where((s) => s.day == day)) ...[
                  const SizedBox(height: AppSpacing.md),
                  _Slot(slot: slot),
                ],
              ],
              const SizedBox(height: AppSpacing.xxl),
              PrimaryPillButton(
                label: 'Build grocery list',
                icon: Icons.shopping_bag_outlined,
                onPressed: plan.meals.isEmpty
                    ? null
                    : () => context.go(AppRoutes.grocery),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.date});

  final DayOfWeek day;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: day.label, style: textTheme.titleLarge),
            TextSpan(
              text: '  ${formatShortDate(date)}',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slot extends ConsumerWidget {
  const _Slot({required this.slot});

  final PlanSlot slot;

  void _swap(BuildContext context, WidgetRef ref) {
    final recipe = ref.read(planActionsProvider).swap(slot);
    _toast(
      context,
      recipe == null
          ? 'No other meals fit ${slot.label}'
          : '${slot.label}: ${recipe.title}',
    );
  }

  static void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meal = ref.watch(mealPlanProvider.select((p) => p.mealAt(slot)));
    final recipe = meal == null
        ? null
        : ref.watch(recipeByIdProvider(meal.recipeId));
    void pick() => context.push(AppRoutes.slotPick(slot.id));

    if (meal == null || recipe == null) {
      return EmptySlotCard(
        slot: slot,
        onAiFill: () => _swap(context, ref),
        onPick: pick,
      );
    }

    return PlanSlotCard(
      meal: meal,
      recipe: recipe,
      onToggleLock: () => ref.read(mealPlanProvider.notifier).toggleLock(slot),
      onSwap: () => _swap(context, ref),
      onPick: pick,
      onRemove: () => removeMealFromPlan(context, ref, slot),
      onOpen: () => context.push(AppRoutes.recipe(recipe.id)),
    );
  }
}
