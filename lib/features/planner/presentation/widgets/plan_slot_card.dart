import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/info_pill.dart';
import '../../../../data/models/models.dart';
import 'source_badge.dart';

/// A filled slot on the plan review screen: recipe, portions, approx. cost,
/// the AI reason, and lock / swap / pick actions.
class PlanSlotCard extends StatelessWidget {
  const PlanSlotCard({
    super.key,
    required this.meal,
    required this.recipe,
    required this.onToggleLock,
    required this.onSwap,
    required this.onPick,
    required this.onRemove,
    this.onOpen,
  });

  final PlannedMeal meal;
  final Recipe recipe;
  final VoidCallback onToggleLock;
  final VoidCallback onSwap;
  final VoidCallback onPick;

  /// Takes the meal out of the plan. Works for locked meals too.
  final VoidCallback onRemove;

  /// Opens the recipe.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final slot = meal.slot.label;
    final reason = meal.aiReason;
    final cost = formatApproxPeso(recipe.estCostFor(meal.portions));

    return GlassCard(
      glowColor: meal.isLocked ? AppColors.tileMint : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _header(textTheme, cost)),
              PressScale(
                scale: PressScale.iconScale,
                child: IconButton(
                  tooltip: 'Remove $slot from plan',
                  onPressed: onRemove,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          if (meal.source == MealSource.ai && reason != null) ...[
            const SizedBox(height: AppSpacing.md),
            _AiReason(reason),
          ],
          const SizedBox(height: AppSpacing.md),
          _actions(slot),
        ],
      ),
    );
  }

  Widget _header(TextTheme textTheme, String cost) {
    return Semantics(
      button: onOpen != null,
      label:
          '${meal.mealType.label}: ${recipe.title}, ${meal.source.label}, '
          '${meal.portions} portions, $cost'
          '${meal.isLocked ? ', locked' : ''}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(AppSpacing.md),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            FoodImage(imageUrl: recipe.imageUrl, size: 76),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      InfoPill(
                        label: meal.mealType.label,
                        backgroundColor: AppColors.surface,
                      ),
                      SourceBadge(source: meal.source),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    recipe.title,
                    style: textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${meal.portions} portions · $cost',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions(String slot) {
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Expanded(
          child: SlotActionButton(
            icon: meal.isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
            label: meal.isLocked ? 'Locked' : 'Lock',
            semanticLabel: meal.isLocked ? 'Unlock $slot' : 'Lock $slot',
            selected: meal.isLocked,
            onPressed: onToggleLock,
          ),
        ),
        Expanded(
          child: SlotActionButton(
            icon: Icons.autorenew_rounded,
            label: 'Swap',
            semanticLabel: 'Swap $slot for another AI pick',
            onPressed: meal.isLocked ? null : onSwap,
          ),
        ),
        Expanded(
          child: SlotActionButton(
            icon: Icons.search_rounded,
            label: 'Pick',
            semanticLabel: 'Pick $slot yourself',
            onPressed: onPick,
          ),
        ),
      ],
    );
  }
}

/// A slot with no meal yet, with "AI pick" and "Pick" actions.
class EmptySlotCard extends StatelessWidget {
  const EmptySlotCard({
    super.key,
    required this.slot,
    required this.onAiFill,
    required this.onPick,
  });

  final PlanSlot slot;
  final VoidCallback onAiFill;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GlassCard(
      color: AppColors.card.withValues(alpha: 0.55),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: AppSpacing.md,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.outline, width: 1.5),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  size: 30,
                  color: AppColors.textMuted,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InfoPill(
                      label: slot.mealType.label,
                      backgroundColor: AppColors.surface,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text('No meal yet', style: textTheme.titleMedium),
                    Text(
                      'Let AI pick, or choose one yourself.',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: SlotActionButton(
                  icon: Icons.auto_awesome_rounded,
                  label: 'AI pick',
                  semanticLabel: 'Let AI pick ${slot.label}',
                  onPressed: onAiFill,
                ),
              ),
              Expanded(
                child: SlotActionButton(
                  icon: Icons.search_rounded,
                  label: 'Pick',
                  semanticLabel: 'Pick ${slot.label} yourself',
                  onPressed: onPick,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AiReason extends StatelessWidget {
  const _AiReason(this.reason);

  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.aiGradientLavender.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppSpacing.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 14,
              color: AppColors.text,
            ),
          ),
          Expanded(
            child: Text(
              reason,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small grey pill action with an icon. Black when [selected]; faded when
/// [onPressed] is null.
class SlotActionButton extends StatelessWidget {
  const SlotActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = selected
        ? AppColors.onChipSelected
        : (enabled ? AppColors.text : AppColors.textMuted);

    return Semantics(
      button: true,
      enabled: enabled,
      toggled: selected ? true : null,
      label: semanticLabel,
      excludeSemantics: true,
      child: Tooltip(
        message: semanticLabel,
        excludeFromSemantics: true,
        child: Material(
          color: selected
              ? AppColors.chipSelected
              : AppColors.navButton.withValues(alpha: enabled ? 1 : 0.5),
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: AppSpacing.xs,
                  children: [
                    Icon(icon, size: 18, color: foreground),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: foreground, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
