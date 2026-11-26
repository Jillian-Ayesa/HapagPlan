import 'package:flutter/material.dart';

import '../../../../core/constants/grocery_sections.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../data/models/models.dart';
import 'grocery_item_row.dart';

/// A section heading (e.g. "Gulay · Vegetables & fruit", "3 left") and a
/// glass card with its items.
class GrocerySectionCard extends StatelessWidget {
  const GrocerySectionCard({
    super.key,
    required this.section,
    required this.items,
    required this.onToggleBought,
    required this.onToggleHave,
    required this.onRemove,
  });

  final GroceryCategory section;
  final List<GroceryItem> items;
  final ValueChanged<GroceryItem> onToggleBought;
  final ValueChanged<GroceryItem> onToggleHave;
  final ValueChanged<GroceryItem> onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final left = items.where((i) => !i.alreadyHave && !i.purchased).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: section.tileColor,
                shape: BoxShape.circle,
              ),
              child: Icon(section.icon, size: 20, color: AppColors.text),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Semantics(
                header: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(section.label, style: textTheme.titleMedium),
                    Text(section.description, style: textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            Text(
              left == 0 ? 'All set' : '$left left',
              style: textTheme.labelLarge?.copyWith(
                color: left == 0 ? AppColors.success : AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.xs,
          ),
          // Gives the rows a surface for their tap ripples.
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      indent: 52,
                      color: AppColors.outline,
                    ),
                  GroceryItemRow(
                    key: ValueKey(items[i].id),
                    item: items[i],
                    onToggleBought: () => onToggleBought(items[i]),
                    onToggleHave: () => onToggleHave(items[i]),
                    onRemove: items[i].isCustom
                        ? () => onRemove(items[i])
                        : null,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
