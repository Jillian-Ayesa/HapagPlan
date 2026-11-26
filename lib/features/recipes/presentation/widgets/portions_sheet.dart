import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/portion_stepper.dart';
import '../../../../core/widgets/primary_pill_button.dart';

/// Bottom sheet with a [PortionStepper]. Changes go straight into
/// [portions], so the screen behind updates while the sheet is open.
class PortionsSheet extends StatelessWidget {
  const PortionsSheet({
    super.key,
    required this.portions,
    required this.costLabelFor,
  });

  final ValueNotifier<int> portions;

  /// Approx. cost text for a number of portions, e.g. "approx. ₱280".
  final String Function(int portions) costLabelFor;

  static const min = 1;
  static const max = 10;

  static Future<void> show(
    BuildContext context, {
    required ValueNotifier<int> portions,
    required String Function(int portions) costLabelFor,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) =>
          PortionsSheet(portions: portions, costLabelFor: costLabelFor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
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
            Semantics(
              header: true,
              child: Text('Portions', style: textTheme.titleLarge),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Ingredient amounts and the approx. cost update as you go.',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.xl),
            ValueListenableBuilder<int>(
              valueListenable: portions,
              builder: (context, value, _) => Column(
                children: [
                  PortionStepper(
                    value: value,
                    min: min,
                    max: max,
                    onChanged: (v) => portions.value = v,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    '${costLabelFor(value)} for $value',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryPillButton(
              label: 'Done',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
