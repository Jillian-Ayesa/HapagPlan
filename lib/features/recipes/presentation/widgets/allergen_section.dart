import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/info_pill.dart';
import '../../../../data/models/models.dart';

/// Allergen badges for a recipe. The user's own allergens are red.
class AllergenBadges extends StatelessWidget {
  const AllergenBadges({
    super.key,
    required this.allergens,
    required this.userAllergens,
  });

  final List<Allergen> allergens;
  final List<Allergen> userAllergens;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Allergens', style: Theme.of(context).textTheme.titleSmall),
        if (allergens.isEmpty)
          const InfoPill(
            label: 'None listed',
            icon: Icons.check_rounded,
            backgroundColor: AppColors.successSoft,
            foregroundColor: AppColors.success,
          )
        else
          for (final allergen in allergens)
            userAllergens.contains(allergen)
                ? InfoPill(
                    label: allergen.label,
                    icon: Icons.warning_amber_rounded,
                    backgroundColor: AppColors.dangerSoft,
                    foregroundColor: AppColors.danger,
                  )
                : InfoPill(
                    label: allergen.label,
                    backgroundColor: AppColors.card,
                  ),
      ],
    );
  }
}

/// Red banner shown when a recipe contains any of the user's allergens.
class AllergenWarningBanner extends StatelessWidget {
  const AllergenWarningBanner({super.key, required this.matches});

  /// The user's allergens found in the recipe.
  final List<Allergen> matches;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final names = matches.map((a) => a.label).join(', ');

    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: AppColors.danger),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.danger),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      'Contains your allergens: $names',
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                    Text(
                      'This recipe isn’t safe for you, so its ingredients '
                      'and steps are hidden and it can’t be added to your '
                      'plan.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
