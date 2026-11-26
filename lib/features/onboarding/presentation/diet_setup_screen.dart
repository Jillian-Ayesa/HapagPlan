import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/allergy_notice.dart';
import '../../../core/widgets/diet_allergy_pickers.dart';
import '../../../core/widgets/primary_pill_button.dart';
import '../application/onboarding_provider.dart';
import 'widgets/onboarding_scaffold.dart';

/// Onboarding step 2 of 3: diet preferences and allergens.
class DietSetupScreen extends ConsumerWidget {
  const DietSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);

    return OnboardingScaffold(
      step: 2,
      totalSteps: 3,
      showBack: true,
      title: 'Any food rules?',
      subtitle:
          'We’ll only suggest Filipino meals that fit. Pick as many as you '
          'like, or none.',
      bottom: PrimaryPillButton(
        label: 'Next',
        onPressed: () => context.push(AppRoutes.onboardingBudget),
      ),
      children: [
        DietTagPicker(
          selected: state.dietTags,
          onToggle: notifier.toggleDietTag,
        ),
        const SizedBox(height: AppSpacing.xxxl),
        AllergenPicker(
          selected: state.allergens,
          onToggle: notifier.toggleAllergen,
        ),
        const SizedBox(height: AppSpacing.xxl),
        const AllergyNotice(),
      ],
    );
  }
}
