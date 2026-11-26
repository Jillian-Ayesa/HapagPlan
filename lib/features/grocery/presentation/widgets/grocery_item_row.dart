import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../data/models/models.dart';
import '../../application/grocery_list_provider.dart';

/// A grocery line: a "Bought" checkbox with the name and amount, and an
/// "Already have" toggle that greys the item out. Custom items can be
/// swiped away when [onRemove] is set.
class GroceryItemRow extends StatelessWidget {
  const GroceryItemRow({
    super.key,
    required this.item,
    required this.onToggleBought,
    required this.onToggleHave,
    this.onRemove,
  });

  final GroceryItem item;
  final VoidCallback onToggleBought;
  final VoidCallback onToggleHave;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final have = item.alreadyHave;
    final bought = item.purchased && !have;
    final amount = groceryAmountLabel(item);
    final detail = [
      if (amount.isNotEmpty) amount,
      if (have) 'Not in estimate',
      if (item.isCustom && !have) 'Your item',
    ].join(' · ');

    Widget row = Row(
      children: [
        Expanded(
          child: Opacity(
            opacity: have ? 0.45 : 1,
            child: MergeSemantics(
              child: InkWell(
                onTap: have ? null : onToggleBought,
                borderRadius: AppRadius.mdAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      Checkbox(
                        value: bought,
                        onChanged: have ? null : (_) => onToggleBought(),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: textTheme.bodyLarge?.copyWith(
                                color: bought
                                    ? AppColors.textMuted
                                    : AppColors.text,
                                decoration: bought
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: AppColors.textMuted,
                              ),
                            ),
                            if (detail.isNotEmpty)
                              Text(detail, style: textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _HaveToggle(name: item.name, selected: have, onTap: onToggleHave),
      ],
    );

    final remove = onRemove;
    if (remove != null) {
      row = Semantics(
        customSemanticsActions: {
          const CustomSemanticsAction(label: 'Remove'): remove,
        },
        child: Dismissible(
          key: ValueKey('grocery-${item.id}'),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => remove(),
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            decoration: const BoxDecoration(
              color: AppColors.dangerSoft,
              borderRadius: AppRadius.mdAll,
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.danger,
            ),
          ),
          child: row,
        ),
      );
    }
    return row;
  }
}

/// Small pill that marks an item as already in the pantry.
class _HaveToggle extends StatelessWidget {
  const _HaveToggle({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.onChipSelected : AppColors.text;

    return Semantics(
      button: true,
      toggled: selected,
      label: 'Already have $name',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? AppColors.chipSelected : AppColors.navButton,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.xs,
                children: [
                  Icon(
                    selected ? Icons.check_rounded : Icons.kitchen_outlined,
                    size: 16,
                    color: foreground,
                  ),
                  Text(
                    'Already have',
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: foreground),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
