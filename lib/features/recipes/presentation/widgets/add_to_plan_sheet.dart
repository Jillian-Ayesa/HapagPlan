import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/pill_chip.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../../data/mock/mock_providers.dart';
import '../../../../data/models/models.dart';

/// Bottom sheet to choose a day and a meal for [recipe]. Pops with the
/// chosen [PlanSlot]; the caller adds the meal.
class AddToPlanSheet extends ConsumerStatefulWidget {
  const AddToPlanSheet({
    super.key,
    required this.recipe,
    required this.portions,
    this.initialDay,
  });

  final Recipe recipe;
  final int portions;

  /// Day selected when the sheet opens. Defaults to today.
  final DayOfWeek? initialDay;

  static Future<PlanSlot?> show(
    BuildContext context, {
    required Recipe recipe,
    required int portions,
  }) {
    return showModalBottomSheet<PlanSlot>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => AddToPlanSheet(recipe: recipe, portions: portions),
    );
  }

  @override
  ConsumerState<AddToPlanSheet> createState() => _AddToPlanSheetState();
}

class _AddToPlanSheetState extends ConsumerState<AddToPlanSheet> {
  late DayOfWeek _day =
      widget.initialDay ?? DayOfWeek.fromWeekday(DateTime.now().weekday);
  late MealType _mealType = _mealTypes.first;

  /// Only the meals this recipe suits.
  List<MealType> get _mealTypes => widget.recipe.mealTypes.isEmpty
      ? MealType.values
      : ([...widget.recipe.mealTypes]..sort((a, b) => a.index - b.index));

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final plan = ref.watch(mealPlanProvider);
    final slot = PlanSlot(_day, _mealType);
    final current = plan.mealAt(slot);
    final currentRecipe = current == null
        ? null
        : ref.watch(recipeByIdProvider(current.recipeId));
    final status = _statusFor(
      slot: slot,
      plan: plan,
      current: current,
      currentTitle: currentRecipe?.title,
    );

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
            Semantics(
              header: true,
              child: Text('Add to plan', style: textTheme.titleLarge),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${widget.recipe.title} · ${widget.portions} '
              '${widget.portions == 1 ? 'portion' : 'portions'}',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.xl),
            const _Heading('Day'),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final day in DayOfWeek.values)
                  PillChip(
                    label: day.shortLabel,
                    compact: true,
                    selected: day == _day,
                    onTap: () => setState(() => _day = day),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const _Heading('Meal'),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final type in _mealTypes)
                  PillChip(
                    label: type.label,
                    compact: true,
                    selected: type == _mealType,
                    onTap: () => setState(() => _mealType = type),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            _StatusNote(status),
            const SizedBox(height: AppSpacing.lg),
            PrimaryPillButton(
              label: status.buttonLabel ?? 'Add to ${slot.label}',
              onPressed: status.blocked
                  ? null
                  : () => Navigator.of(context).pop(slot),
            ),
          ],
        ),
      ),
    );
  }

  _SlotStatus _statusFor({
    required PlanSlot slot,
    required MealPlan plan,
    required PlannedMeal? current,
    required String? currentTitle,
  }) {
    if (current?.recipeId == widget.recipe.id) {
      return const _SlotStatus(
        icon: Icons.check_circle_outline_rounded,
        message: 'This recipe is already planned here.',
        color: AppColors.successSoft,
        blocked: true,
        buttonLabel: 'Already in your plan',
      );
    }
    if (current?.isLocked ?? false) {
      return const _SlotStatus(
        icon: Icons.lock_rounded,
        message: 'This meal is locked. Unlock it in the planner to change it.',
        color: AppColors.dangerSoft,
        blocked: true,
        buttonLabel: 'Slot is locked',
      );
    }
    if (currentTitle != null) {
      return _SlotStatus(
        icon: Icons.swap_horiz_rounded,
        message: 'Replaces $currentTitle.',
        color: AppColors.warningSoft,
      );
    }
    if (!plan.slots.contains(slot)) {
      final day = slot.day.label;
      final meal = slot.mealType.label.toLowerCase();
      final newDay = !plan.cookingDays.contains(slot.day);
      final newMeal = !plan.mealTypes.contains(slot.mealType);
      return _SlotStatus(
        icon: Icons.add_circle_outline_rounded,
        message: switch ((newDay, newMeal)) {
          (true, true) =>
            'Adds $day to your cooking days and $meal to your meals.',
          (true, false) => 'Adds $day to your cooking days.',
          _ => 'Adds $meal to your meals.',
        },
        color: AppColors.primarySoft,
      );
    }
    return const _SlotStatus(
      icon: Icons.event_available_rounded,
      message: 'This slot is free.',
      color: AppColors.successSoft,
    );
  }
}

class _SlotStatus {
  const _SlotStatus({
    required this.icon,
    required this.message,
    required this.color,
    this.blocked = false,
    this.buttonLabel,
  });

  final IconData icon;
  final String message;
  final Color color;
  final bool blocked;

  /// Replaces "Add to Monday dinner" when the slot can't take the recipe.
  final String? buttonLabel;
}

class _StatusNote extends StatelessWidget {
  const _StatusNote(this.status);

  final _SlotStatus status;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: status.color,
          borderRadius: AppRadius.mdAll,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              Icon(status.icon, size: 20, color: AppColors.text),
              Expanded(
                child: Text(
                  status.message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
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
