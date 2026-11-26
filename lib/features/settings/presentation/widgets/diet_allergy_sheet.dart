import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/allergy_notice.dart';
import '../../../../core/widgets/diet_allergy_pickers.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../../data/models/models.dart';

/// What the user picked in [DietAllergySheet].
typedef DietAllergyChoice = ({Set<DietTag> dietTags, Set<Allergen> allergens});

/// The onboarding chip pickers in a bottom sheet. Changes apply on Save.
class DietAllergySheet extends StatefulWidget {
  const DietAllergySheet({
    super.key,
    required this.dietTags,
    required this.allergens,
  });

  final Set<DietTag> dietTags;
  final Set<Allergen> allergens;

  static Future<DietAllergyChoice?> show(
    BuildContext context, {
    required Set<DietTag> dietTags,
    required Set<Allergen> allergens,
  }) {
    return showModalBottomSheet<DietAllergyChoice>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) =>
          DietAllergySheet(dietTags: dietTags, allergens: allergens),
    );
  }

  @override
  State<DietAllergySheet> createState() => _DietAllergySheetState();
}

class _DietAllergySheetState extends State<DietAllergySheet> {
  late final Set<DietTag> _dietTags = {...widget.dietTags};
  late final Set<Allergen> _allergens = {...widget.allergens};

  void _toggle<T>(Set<T> set, T value) =>
      setState(() => set.contains(value) ? set.remove(value) : set.add(value));

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DietTagPicker(
              selected: _dietTags,
              onToggle: (tag) => _toggle(_dietTags, tag),
            ),
            const SizedBox(height: AppSpacing.xxl),
            AllergenPicker(
              selected: _allergens,
              onToggle: (allergen) => _toggle(_allergens, allergen),
            ),
            const SizedBox(height: AppSpacing.xl),
            const AllergyNotice(),
            const SizedBox(height: AppSpacing.xl),
            PrimaryPillButton(
              label: 'Save',
              onPressed: () => Navigator.of(context).pop<DietAllergyChoice>((
                dietTags: _dietTags,
                allergens: _allergens,
              )),
            ),
          ],
        ),
      ),
    );
  }
}
