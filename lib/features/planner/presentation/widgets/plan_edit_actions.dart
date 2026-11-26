import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/models.dart';
import '../../application/meal_suggestions.dart';

/// Asks first, then deletes this week's plan with an Undo snackbar.
Future<void> deleteWeekPlan(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
      title: const Text('Delete this week’s plan?'),
      content: const Text(
        'Your meals and grocery ticks for this week are removed. Recipes, '
        'favourites and items you added yourself stay.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final actions = ref.read(planActionsProvider);
  final snapshot = actions.deletePlan();
  showUndoSnack(
    context,
    'This week’s plan was deleted',
    onUndo: () => actions.restorePlan(snapshot),
  );
}

/// Takes the meal out of [slot] with an Undo snackbar.
void removeMealFromPlan(BuildContext context, WidgetRef ref, PlanSlot slot) {
  final actions = ref.read(planActionsProvider);
  final removed = actions.removeMeal(slot);
  if (removed == null) return;
  showUndoSnack(
    context,
    'Removed ${slot.label}',
    onUndo: () => actions.restoreMeal(removed),
  );
}

void showUndoSnack(
  BuildContext context,
  String message, {
  required VoidCallback onUndo,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(label: 'Undo', onPressed: onUndo),
        // Longer than the default: there's time to notice and undo.
        duration: const Duration(seconds: 8),
        persist: false,
      ),
    );
}
