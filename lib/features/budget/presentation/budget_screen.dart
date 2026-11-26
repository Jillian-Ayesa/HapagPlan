import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/budget_range_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/page_list_view.dart';
import '../../../core/widgets/primary_pill_button.dart';
import '../../../core/widgets/screen_header.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../application/budget_provider.dart';
import 'widgets/budget_history_chart.dart';
import 'widgets/cheaper_swaps_sheet.dart';
import 'widgets/meal_cost_row.dart';

/// The week's estimated cost against the budget range, the meals by cost,
/// cheaper AI swaps when over the range, and the last four weeks.
/// Opened from the Home budget tile.
class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  static const costNote =
      'Costs are estimates and may differ from actual '
      'prices.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(mealPlanProvider);
    final total = ref.watch(mealPlanEstCostProvider);
    final meals = ref.watch(plannedMealCostsProvider);
    final weeks = ref.watch(weeklyEstimatesProvider);
    final status = BudgetStatus.of(total, plan.budgetMin, plan.budgetMax);
    final textTheme = Theme.of(context).textTheme;

    return PageListView(
      children: [
        ScreenHeader(
          title: 'Budget',
          subtitle: 'For ${formatWeekRange(plan.weekStartDate)}',
          onBack: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
        const SizedBox(height: AppSpacing.xxl),
        GlassCard(
          glowColor: status.softColor,
          child: BudgetRangeBar(
            estimatedTotal: total,
            budgetMin: plan.budgetMin,
            budgetMax: plan.budgetMax,
            large: true,
          ),
        ),
        if (status == BudgetStatus.above) ...[
          const SizedBox(height: AppSpacing.lg),
          PrimaryPillButton(
            label: 'Ask AI for cheaper swaps',
            icon: Icons.auto_awesome_rounded,
            onPressed: () => _askForSwaps(context, ref),
          ),
        ],
        if (meals.isEmpty) ...[
          const SizedBox(height: AppSpacing.xxl),
          EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No meals planned yet',
            message:
                'Plan your week and each meal’s approx. cost shows up here.',
            actionLabel: 'Plan my week',
            onAction: () => context.go(AppRoutes.plannerSetup),
          ),
        ] else ...[
          const SizedBox(height: AppSpacing.lg),
          _StatsRow(plan: plan, total: total, mealCount: meals.length),
          const SizedBox(height: AppSpacing.xxl),
          const _SectionTitle(
            title: 'Meals by cost',
            subtitle: 'Most expensive first',
          ),
          const SizedBox(height: AppSpacing.md),
          GlassCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              children: [
                for (final (i, item) in meals.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  MealCostRow(
                    item: item,
                    weekTotal: total,
                    onTap: () => context.push(AppRoutes.recipe(item.recipe.id)),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        const _SectionTitle(
          title: 'Last 4 weeks',
          subtitle: 'Estimated totals. Tap a bar for its amount.',
        ),
        const SizedBox(height: AppSpacing.md),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BudgetHistoryChart(
                weeks: weeks,
                budgetMin: plan.budgetMin,
                budgetMax: plan.budgetMax,
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.md),
                child: _RangeKey(
                  label:
                      'Your range ${formatPeso(plan.budgetMin)} – '
                      '${formatPeso(plan.budgetMax)}',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(child: Text(costNote, style: textTheme.bodySmall)),
          ],
        ),
      ],
    );
  }

  Future<void> _askForSwaps(BuildContext context, WidgetRef ref) async {
    final plan = ref.read(mealPlanProvider);
    final swapped = await CheaperSwapsSheet.show(
      context,
      swaps: ref.read(cheaperSwapsProvider),
      estimatedTotal: ref.read(mealPlanEstCostProvider),
      budgetMax: plan.budgetMax,
    );
    if (swapped == null || swapped == 0 || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Swapped $swapped ${swapped == 1 ? 'meal' : 'meals'}. '
            'Your grocery list is updated too.',
          ),
        ),
      );
  }
}

/// Meals planned, average cost per meal and the per-meal target.
class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.plan,
    required this.total,
    required this.mealCount,
  });

  final MealPlan plan;
  final double total;
  final int mealCount;

  @override
  Widget build(BuildContext context) {
    final average = mealCount == 0 ? 0.0 : total / mealCount;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: StatTile(
              icon: Icons.restaurant_rounded,
              label: 'Meals',
              value: '$mealCount',
              caption: 'planned',
              color: AppColors.tileBlue,
              prefixAbove: true,
              valueAtBottom: true,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: StatTile(
              icon: Icons.payments_outlined,
              label: 'Average',
              valuePrefix: 'approx.',
              value: formatPeso(roundApprox(average)),
              caption: 'per meal',
              color: AppColors.tileYellow,
              prefixAbove: true,
              valueAtBottom: true,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: StatTile(
              icon: Icons.track_changes_rounded,
              label: 'Target',
              valuePrefix: 'approx.',
              value: formatPeso(roundApprox(plan.perMealTarget)),
              caption: 'per meal',
              color: AppColors.tileMint,
              prefixAbove: true,
              valueAtBottom: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: textTheme.titleLarge),
        ),
        if (subtitle case final subtitle?) ...[
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ],
    );
  }
}

/// Swatch that explains the green band in the chart.
class _RangeKey extends StatelessWidget {
  const _RangeKey({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              color: AppColors.successSoft,
              borderRadius: BorderRadius.all(Radius.circular(4)),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
