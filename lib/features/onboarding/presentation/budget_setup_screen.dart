import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/budget_range_card.dart';
import '../../../core/widgets/primary_pill_button.dart';
import '../../../data/mock/mock_providers.dart';
import '../application/onboarding_provider.dart';
import 'widgets/onboarding_scaffold.dart';

/// Onboarding step 3: the usual weekly food budget as a range. New plans
/// start from it.
class BudgetSetupScreen extends ConsumerWidget {
  const BudgetSetupScreen({super.key});

  void _finish(BuildContext context, WidgetRef ref) {
    final profile = ref.read(onboardingProvider).toUserProfile();
    ref.read(savedProfileProvider.notifier).save(profile);
    ref
        .read(mealPlanProvider.notifier)
        .setBudget(profile.weeklyBudgetMin, profile.weeklyBudgetMax);
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);

    return OnboardingScaffold(
      step: 3,
      totalSteps: 3,
      showBack: true,
      title: 'What’s your weekly budget?',
      subtitle:
          'For all the meals you plan in a week. We’ll suggest meals that '
          'fit, and you can change it every time you plan.',
      bottom: PrimaryPillButton(
        label: 'Finish',
        onPressed: state.hasValidBudget ? () => _finish(context, ref) : null,
      ),
      children: [
        BudgetRangeCard(
          min: state.budgetMin,
          max: state.budgetMax,
          onChanged: notifier.setBudget,
        ),
        if (state.hasValidBudget) ...[
          const SizedBox(height: AppSpacing.lg),
          _PerPersonHint(
            min: state.budgetMin!,
            max: state.budgetMax!,
            people: state.householdSize,
          ),
        ],
      ],
    );
  }
}

/// "That's approx. ₱54–₱89 per person a day for 4 people."
class _PerPersonHint extends StatelessWidget {
  const _PerPersonHint({
    required this.min,
    required this.max,
    required this.people,
  });

  final int min;
  final int max;
  final int people;

  @override
  Widget build(BuildContext context) {
    String perDay(int weekly) => formatPeso((weekly / 7 / people).round());
    final who = people == 1 ? 'for 1 person' : 'for $people people';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 18,
          color: AppColors.textMuted,
        ),
        Expanded(
          child: Text(
            'That’s approx. ${perDay(min)}–${perDay(max)} per person a day '
            '$who.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}
