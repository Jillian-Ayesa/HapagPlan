import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_pill.dart';
import '../../../../core/widgets/pill_chip.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../../data/models/models.dart';
import '../../application/recipe_browser_provider.dart';

/// Bottom sheet with diet tags, the allergen rule, max approx. cost per
/// serving and max cooking time. Edits a draft; "Show N recipes" applies it.
class RecipeFiltersSheet extends StatefulWidget {
  const RecipeFiltersSheet({
    super.key,
    required this.initial,
    required this.allergens,
    required this.countFor,
  });

  final RecipeFilters initial;
  final List<Allergen> allergens;

  /// How many recipes a draft would show, for the apply button.
  final int Function(RecipeFilters draft) countFor;

  /// Opens the sheet over the whole app (above the floating nav bar).
  /// Returns the chosen filters, or null when dismissed.
  static Future<RecipeFilters?> show(
    BuildContext context, {
    required RecipeFilters initial,
    required List<Allergen> allergens,
    required int Function(RecipeFilters draft) countFor,
  }) {
    return showModalBottomSheet<RecipeFilters>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => RecipeFiltersSheet(
        initial: initial,
        allergens: allergens,
        countFor: countFor,
      ),
    );
  }

  @override
  State<RecipeFiltersSheet> createState() => _RecipeFiltersSheetState();
}

class _RecipeFiltersSheetState extends State<RecipeFiltersSheet> {
  late RecipeFilters _draft = widget.initial;

  void _toggleDiet(DietTag tag) => setState(() {
    final tags = {..._draft.dietTags};
    tags.contains(tag) ? tags.remove(tag) : tags.add(tag);
    _draft = _draft.copyWith(dietTags: tags);
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final count = widget.countFor(_draft);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text('Filters', style: textTheme.titleLarge),
                    ),
                  ),
                  TextButton(
                    onPressed: _draft.sheetFilterCount == 0
                        ? null
                        : () => setState(
                            () => _draft = _draft.withSheet(
                              const RecipeFilters(),
                            ),
                          ),
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.sm,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Heading('Diet'),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final tag in DietTag.values)
                          PillChip(
                            label: tag.label,
                            compact: true,
                            icon: _draft.dietTags.contains(tag)
                                ? Icons.check_rounded
                                : null,
                            selected: _draft.dietTags.contains(tag),
                            onTap: () => _toggleDiet(tag),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _AllergenRule(allergens: widget.allergens),
                    const SizedBox(height: AppSpacing.xl),
                    const _Heading('Max approx. cost per serving'),
                    _OptionChips(
                      options: RecipeFilters.costOptions,
                      selected: _draft.maxCostPerServing,
                      labelFor: (v) => v == null ? 'Any' : formatPeso(v),
                      onSelected: (v) => setState(
                        () => _draft = _draft.copyWith(
                          maxCostPerServing: () => v,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const _Heading('Max cooking time'),
                    _OptionChips(
                      options: RecipeFilters.minuteOptions,
                      selected: _draft.maxMinutes,
                      labelFor: (v) => v == null ? 'Any' : formatMinutes(v),
                      onSelected: (v) => setState(
                        () => _draft = _draft.copyWith(maxMinutes: () => v),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Prep plus cooking.', style: textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              child: PrimaryPillButton(
                label: count == 1 ? 'Show 1 recipe' : 'Show $count recipes',
                onPressed: () => Navigator.of(context).pop(_draft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

/// Single-choice row of compact chips.
class _OptionChips extends StatelessWidget {
  const _OptionChips({
    required this.options,
    required this.selected,
    required this.labelFor,
    required this.onSelected,
  });

  final List<int?> options;
  final int? selected;
  final String Function(int? value) labelFor;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final option in options)
          PillChip(
            label: labelFor(option),
            compact: true,
            selected: option == selected,
            onTap: () => onSelected(option),
          ),
      ],
    );
  }
}

/// "Hide recipes with my allergens", locked on: allergens are a hard
/// exclusion in HapagPlan, so this can't be turned off here.
class _AllergenRule extends StatelessWidget {
  const _AllergenRule({required this.allergens});

  final List<Allergen> allergens;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final detail = allergens.isEmpty
        ? 'You haven’t set any allergens. You can add them in Settings.'
        : 'Recipes with '
              '${allergens.map((a) => a.label).join(', ')} are never shown.';

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.warningSoft,
          borderRadius: BorderRadius.circular(AppSpacing.lg),
        ),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            const Icon(Icons.health_and_safety_outlined, color: AppColors.text),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hide recipes with my allergens',
                    style: textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(detail, style: textTheme.bodySmall),
                ],
              ),
            ),
            // Locked on: there is no way to show allergens.
            const InfoPill(
              label: 'Always on',
              icon: Icons.lock_rounded,
              backgroundColor: AppColors.successSoft,
              foregroundColor: AppColors.success,
            ),
          ],
        ),
      ),
    );
  }
}
