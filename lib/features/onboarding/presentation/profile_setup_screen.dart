import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/portion_stepper.dart';
import '../../../core/widgets/primary_pill_button.dart';
import '../application/onboarding_provider.dart';
import 'widgets/onboarding_scaffold.dart';

/// Onboarding step 1 of 3: name and household size.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    // Start from the saved answer so coming back keeps the name.
    _nameController = TextEditingController(
      text: ref.read(onboardingProvider).name,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _next() {
    FocusScope.of(context).unfocus();
    context.push(AppRoutes.onboardingDiet);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    return OnboardingScaffold(
      step: 1,
      totalSteps: 3,
      title: 'Who’s cooking?',
      subtitle:
          'Tell us about your household so we can size portions, the '
          'grocery list and your budget.',
      bottom: PrimaryPillButton(
        label: 'Next',
        onPressed: state.hasName ? _next : null,
      ),
      children: [
        Text('Your name', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _nameController,
          onChanged: notifier.setName,
          onSubmitted: (_) {
            if (ref.read(onboardingProvider).hasName) _next();
          },
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.givenName],
          maxLength: 30,
          style: textTheme.bodyLarge,
          decoration: const InputDecoration(
            hintText: 'e.g. Ana',
            prefixIcon: Icon(Icons.person_outline_rounded),
            counterText: '',
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.tileBlue,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.people_outline_rounded,
                      size: 22,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Household size', style: textTheme.titleMedium),
                        Text('Including you', style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                  PortionStepper(
                    label: 'Household size',
                    value: state.householdSize,
                    min: OnboardingState.minHouseholdSize,
                    max: OnboardingState.maxHouseholdSize,
                    onChanged: notifier.setHouseholdSize,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'We’ll plan portions for ${state.householdSize} '
                '${state.householdSize == 1 ? 'person' : 'people'}. '
                'You can change this for any meal later.',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
