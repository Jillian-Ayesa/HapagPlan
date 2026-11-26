import 'package:flutter/material.dart';

import '../../data/models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'pill_chip.dart';

/// Heading, description and chips for picking diet preferences. Used in
/// onboarding and in Settings.
class DietTagPicker extends StatelessWidget {
  const DietTagPicker({
    super.key,
    required this.selected,
    required this.onToggle,
  });

  final Set<DietTag> selected;
  final ValueChanged<DietTag> onToggle;

  @override
  Widget build(BuildContext context) {
    return _PickerGroup(
      title: 'Diet preferences',
      description: 'Meals will match all the preferences you pick.',
      chips: [
        for (final tag in DietTag.values)
          PillChip(
            label: tag.label,
            icon: selected.contains(tag) ? Icons.check_rounded : null,
            selected: selected.contains(tag),
            onTap: () => onToggle(tag),
          ),
      ],
    );
  }
}

/// Heading, description and chips for picking allergens. Allergens are a
/// hard exclusion. Used in onboarding and in Settings.
class AllergenPicker extends StatelessWidget {
  const AllergenPicker({
    super.key,
    required this.selected,
    required this.onToggle,
  });

  final Set<Allergen> selected;
  final ValueChanged<Allergen> onToggle;

  @override
  Widget build(BuildContext context) {
    return _PickerGroup(
      title: 'Allergies',
      description: 'Meals with these are never suggested.',
      chips: [
        for (final allergen in Allergen.values)
          PillChip(
            label: allergen.label,
            icon: selected.contains(allergen) ? Icons.block_rounded : null,
            selected: selected.contains(allergen),
            onTap: () => onToggle(allergen),
          ),
      ],
    );
  }
}

class _PickerGroup extends StatelessWidget {
  const _PickerGroup({
    required this.title,
    required this.description,
    required this.chips,
  });

  final String title;
  final String description;
  final List<Widget> chips;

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
        const SizedBox(height: AppSpacing.xs),
        Text(
          description,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: chips,
        ),
      ],
    );
  }
}
