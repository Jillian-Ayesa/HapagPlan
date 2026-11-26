import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../../core/widgets/info_pill.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../planner/application/meal_suggestions.dart';
import '../../application/budget_provider.dart';

/// Mock "Ask AI" result: cheaper recipes for the priciest unlocked meals.
/// Each can be swapped on its own, or all at once. Pops with the number
/// of meals swapped.
class CheaperSwapsSheet extends ConsumerStatefulWidget {
  const CheaperSwapsSheet({
    super.key,
    required this.swaps,
    required this.estimatedTotal,
    required this.budgetMax,
  });

  final List<CheaperSwap> swaps;
  final double estimatedTotal;
  final double budgetMax;

  static Future<int?> show(
    BuildContext context, {
    required List<CheaperSwap> swaps,
    required double estimatedTotal,
    required double budgetMax,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => CheaperSwapsSheet(
        swaps: swaps,
        estimatedTotal: estimatedTotal,
        budgetMax: budgetMax,
      ),
    );
  }

  @override
  ConsumerState<CheaperSwapsSheet> createState() => _CheaperSwapsSheetState();
}

class _CheaperSwapsSheetState extends ConsumerState<CheaperSwapsSheet> {
  final _swapped = <CheaperSwap>{};

  List<CheaperSwap> get _remaining =>
      widget.swaps.where((s) => !_swapped.contains(s)).toList();

  void _apply(CheaperSwap swap) {
    final done = ref
        .read(planActionsProvider)
        .replaceWithAi(
          swap.meal.slot,
          swap.replacement,
          reason:
              'Swapped in to save ${formatApproxPeso(swap.saving)} '
              'against ${swap.current.title}, to bring the week closer to '
              'your range.',
        );
    if (done) setState(() => _swapped.add(swap));
  }

  void _applyAll() {
    _remaining.forEach(_apply);
    Navigator.of(context).pop(_swapped.length);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final remaining = _remaining;
    final saving = remaining.fold(0.0, (sum, s) => sum + s.saving);
    final swappedSaving = _swapped.fold(0.0, (sum, s) => sum + s.saving);
    final newTotal = widget.estimatedTotal - swappedSaving - saving;

    final summary = widget.swaps.isEmpty
        ? 'Every unlocked meal is already the cheapest fit for its slot. '
              'Unlock meals or cook fewer portions to save more.'
        : remaining.isEmpty
        ? 'All swapped. Your week is now '
              '${formatApproxPeso(widget.estimatedTotal - swappedSaving)}.'
        : 'Swapping ${remaining.length == 1 ? 'this meal' : 'all '
                        '${remaining.length}'} saves '
              '${formatApproxPeso(saving)}, bringing the week to '
              '${formatApproxPeso(newTotal)}'
              '${newTotal <= widget.budgetMax ? ', within your range' : ''}.';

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
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text('Cheaper swaps', style: textTheme.titleLarge),
                  ),
                ),
                const InfoPill(
                  label: 'AI picks',
                  icon: Icons.auto_awesome_rounded,
                  backgroundColor: AppColors.tileLavender,
                  foregroundColor: AppColors.text,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              summary,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
            for (final swap in widget.swaps) ...[
              const SizedBox(height: AppSpacing.md),
              _SwapTile(
                swap: swap,
                swapped: _swapped.contains(swap),
                onSwap: () => _apply(swap),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            if (remaining.length > 1)
              PrimaryPillButton(
                label: 'Swap all ${remaining.length}',
                icon: Icons.swap_horiz_rounded,
                onPressed: _applyAll,
              )
            else
              PrimaryPillButton(
                label: 'Done',
                onPressed: () => Navigator.of(context).pop(_swapped.length),
              ),
          ],
        ),
      ),
    );
  }
}

/// One suggestion: the slot, current → new recipe, the saving and a Swap
/// button that turns into a "Swapped" tick.
class _SwapTile extends StatelessWidget {
  const _SwapTile({
    required this.swap,
    required this.swapped,
    required this.onSwap,
  });

  final CheaperSwap swap;
  final bool swapped;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: AppColors.textMuted);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.navButton,
        borderRadius: AppRadius.mdAll,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            FoodImage(imageUrl: swap.replacement.imageUrl, size: 52),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(swap.meal.slot.label, style: muted),
                    const SizedBox(height: 2),
                    Text(swap.replacement.title, style: textTheme.titleSmall),
                    Text(
                      'instead of ${swap.current.title}',
                      style: muted,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    // Wraps between the two parts, never inside a price.
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        Text(
                          'Saves ${formatApproxPeso(swap.saving)}',
                          style: textTheme.labelMedium?.copyWith(
                            color: AppColors.text,
                          ),
                        ),
                        Text(
                          'Now ${formatApproxPeso(swap.newCost)}',
                          style: textTheme.labelMedium?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            swapped
                ? Semantics(
                    label: 'Swapped',
                    excludeSemantics: true,
                    child: const Padding(
                      padding: EdgeInsets.all(AppSpacing.sm),
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                      ),
                    ),
                  )
                : _SwapButton(
                    semanticLabel: 'Swap in ${swap.replacement.title}',
                    onPressed: onSwap,
                  ),
          ],
        ),
      ),
    );
  }
}

class _SwapButton extends StatelessWidget {
  const _SwapButton({required this.semanticLabel, required this.onPressed});

  final String semanticLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onPressed,
      child: Material(
        color: AppColors.primary,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Center(
                widthFactor: 1,
                child: Text(
                  'Swap',
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: AppColors.onPrimary),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
