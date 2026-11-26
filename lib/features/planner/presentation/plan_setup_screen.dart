import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/ai_provider.dart';
import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/page_list_view.dart';
import '../../../core/widgets/budget_range_card.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/nav_icon.dart';
import '../../../core/widgets/pill_chip.dart';
import '../../../core/widgets/portion_stepper.dart';
import '../../../core/widgets/primary_pill_button.dart';
import '../../../core/widgets/secondary_pill_button.dart';
import '../../../core/widgets/section_card.dart';
import '../../../data/models/models.dart';
import '../application/meal_suggestions.dart';
import '../application/plan_setup_provider.dart';

/// "Plan your week": cooking days, meals, portions and a weekly budget, then
/// either an AI plan or manual picks.
class PlanSetupScreen extends ConsumerStatefulWidget {
  const PlanSetupScreen({super.key});

  /// Short wait for the built-in picks when real AI isn't available.
  static const aiDelay = Duration(seconds: 1);

  static const fallbackMessage =
      'Couldn’t reach the AI, so these are HapagPlan’s built-in picks.';

  @override
  ConsumerState<PlanSetupScreen> createState() => _PlanSetupScreenState();
}

class _PlanSetupScreenState extends ConsumerState<PlanSetupScreen> {
  bool _planning = false;

  Future<void> _planWithAi() async {
    FocusScope.of(context).unfocus();
    setState(() => _planning = true);
    final setup = ref.read(planSetupProvider);
    final actions = ref.read(planActionsProvider);
    final bool usedFallback;
    if (ref.read(aiServiceProvider) == null) {
      // No real AI (not signed in, or no Supabase): built-in picks.
      await Future<void>.delayed(PlanSetupScreen.aiDelay);
      if (!mounted) return;
      actions.createFromSetup(setup, withAi: true);
      usedFallback = false;
    } else {
      usedFallback = await actions.createWithAi(setup);
      if (!mounted) return;
    }
    setState(() => _planning = false);
    final messenger = ScaffoldMessenger.of(context);
    context.go(AppRoutes.mealPlan('current'));
    if (usedFallback) {
      messenger.showSnackBar(
        const SnackBar(content: Text(PlanSetupScreen.fallbackMessage)),
      );
    }
  }

  void _chooseMyself() {
    FocusScope.of(context).unfocus();
    _createPlan(withAi: false);
  }

  /// Replaces the active plan (AI picks, or empty slots to fill by hand)
  /// and opens it for review.
  void _createPlan({required bool withAi}) {
    ref
        .read(planActionsProvider)
        .createFromSetup(ref.read(planSetupProvider), withAi: withAi);
    context.go(AppRoutes.mealPlan('current'));
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.planner);
    }
  }

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(planSetupProvider);
    final notifier = ref.read(planSetupProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final canPlan = setup.isValid && !_planning;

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
            child: PageListView(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: CircleIconButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    iconSize: 18,
                    tooltip: 'Back',
                    onPressed: _back,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Semantics(
                  header: true,
                  child: Text('Plan your week', style: textTheme.displaySmall),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Choose when you cook and what you can spend. We’ll '
                  'suggest Filipino meals to match.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                _CookingDaysCard(
                  selected: setup.days,
                  onToggle: notifier.toggleDay,
                  onPreset: notifier.applyPreset,
                ),
                const SizedBox(height: AppSpacing.lg),
                _MealTypesCard(
                  selected: setup.mealTypes,
                  onToggle: notifier.toggleMealType,
                ),
                const SizedBox(height: AppSpacing.lg),
                _PortionsCard(
                  value: setup.portions,
                  onChanged: notifier.setPortions,
                ),
                const SizedBox(height: AppSpacing.lg),
                BudgetRangeCard(
                  min: setup.budgetMin,
                  max: setup.budgetMax,
                  onChanged: notifier.setBudget,
                ),
                const SizedBox(height: AppSpacing.xxl),
                _PlanSummary(setup: setup),
                const SizedBox(height: AppSpacing.xl),
                PrimaryPillButton(
                  label: 'Plan with AI',
                  icon: Icons.auto_awesome_rounded,
                  isLoading: _planning,
                  onPressed: canPlan ? _planWithAi : null,
                ),
                const SizedBox(height: AppSpacing.md),
                SecondaryPillButton(
                  label: 'I’ll choose',
                  icon: Icons.touch_app_outlined,
                  onPressed: canPlan ? _chooseMyself : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CookingDaysCard extends StatelessWidget {
  const _CookingDaysCard({
    required this.selected,
    required this.onToggle,
    required this.onPreset,
  });

  final Set<DayOfWeek> selected;
  final ValueChanged<DayOfWeek> onToggle;
  final ValueChanged<DayPreset> onPreset;

  @override
  Widget build(BuildContext context) {
    final count = selected.length;

    return SectionCard(
      icon: Icons.calendar_month_rounded,
      title: 'Cooking days',
      subtitle: 'When will you cook at home?',
      trailing: '$count ${count == 1 ? 'day' : 'days'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final day in DayOfWeek.values)
                Semantics(
                  label: day.label,
                  excludeSemantics: true,
                  button: true,
                  selected: selected.contains(day),
                  onTap: () => onToggle(day),
                  child: PillChip(
                    label: day.shortLabel,
                    selected: selected.contains(day),
                    onTap: () => onToggle(day),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Quick pick', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final preset in DayPreset.values)
                PillChip(
                  label: preset.label,
                  compact: true,
                  selected: preset.matches(selected),
                  onTap: () => onPreset(preset),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MealTypesCard extends StatelessWidget {
  const _MealTypesCard({required this.selected, required this.onToggle});

  final Set<MealType> selected;
  final ValueChanged<MealType> onToggle;

  static const _icons = {
    MealType.breakfast: Icons.wb_twilight_rounded,
    MealType.lunch: Icons.light_mode_outlined,
    MealType.dinner: Icons.dark_mode_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      icon: Icons.restaurant_rounded,
      iconColor: AppColors.gradientPeach,
      title: 'Meals',
      subtitle: 'Pick one or more',
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          for (final type in MealType.values)
            // Wider chips for longer labels, plus room for the icon.
            Expanded(
              flex: type.label.length + 4,
              child: PillChip(
                label: type.label,
                icon: _icons[type],
                expand: true,
                selected: selected.contains(type),
                onTap: () => onToggle(type),
              ),
            ),
        ],
      ),
    );
  }
}

class _PortionsCard extends StatelessWidget {
  const _PortionsCard({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GlassCard(
      child: Row(
        spacing: AppSpacing.md,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.tileLavender,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_outline_rounded,
              size: 22,
              color: AppColors.text,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text('Portions', style: textTheme.titleMedium),
                ),
                Text('Servings per meal', style: textTheme.bodySmall),
              ],
            ),
          ),
          PortionStepper(
            value: value,
            min: PlanSetupState.minPortions,
            max: PlanSetupState.maxPortions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// Live "6 meals this week, about ₱250 to ₱420 per meal" line, or the first
/// thing to fix.
class _PlanSummary extends StatelessWidget {
  const _PlanSummary({required this.setup});

  final PlanSetupState setup;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final meals = setup.mealCount;
    final problem = setup.problem;

    final String title;
    final String detail;
    if (meals == 0) {
      title = problem!;
      detail = 'Choose days and meals to see your budget per meal.';
    } else {
      title = '$meals ${meals == 1 ? 'meal' : 'meals'} this week';
      detail =
          problem ??
          'about ${formatPeso(roundApprox(setup.budgetMin! / meals))} to '
              '${formatPeso(roundApprox(setup.budgetMax! / meals))} per meal';
    }

    return Semantics(
      liveRegion: true,
      container: true,
      label: '$title, $detail',
      excludeSemantics: true,
      child: GlassCard(
        glowColor: problem == null ? AppColors.tileBlue : AppColors.dangerSoft,
        child: Row(
          spacing: AppSpacing.md,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: problem == null
                    ? const NavIcon(
                        NavIconType.sparkle,
                        color: AppColors.text,
                        size: 22,
                      )
                    : const Icon(
                        Icons.info_outline_rounded,
                        size: 22,
                        color: AppColors.danger,
                      ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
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
