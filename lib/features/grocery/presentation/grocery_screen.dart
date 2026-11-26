import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/page_list_view.dart';
import '../../../core/widgets/secondary_pill_button.dart';
import '../../../core/widgets/stat_tile.dart';
import '../../../data/mock/mock_providers.dart';
import '../../../data/models/models.dart';
import '../application/grocery_list_provider.dart';
import 'widgets/add_grocery_item_sheet.dart';
import 'widgets/grocery_section_card.dart';

/// The week's merged grocery list, grouped by section, with "Bought" and
/// "Already have" ticks, custom items, and copy / share as plain text.
class GroceryScreen extends ConsumerWidget {
  const GroceryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(groceryListProvider);
    final summary = ref.watch(grocerySummaryProvider);
    final plan = ref.watch(mealPlanProvider);
    final checks = ref.read(groceryChecksProvider.notifier);
    final weekLabel = formatWeekRange(plan.weekStartDate);
    final meals = plan.meals.length;

    String listText() =>
        groceryListText(ref.read(groceryListProvider), weekLabel: weekLabel);

    return PageListView(
      children: [
        _Header(
          subtitle: 'For $weekLabel · $meals ${meals == 1 ? 'meal' : 'meals'}',
          onCopy: items.isEmpty ? null : () => _copy(context, ref, listText()),
          onShare: items.isEmpty
              ? null
              : () => _share(context, ref, listText()),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty) ...[
          const SizedBox(height: AppSpacing.xxl),
          EmptyState(
            icon: Icons.shopping_basket_outlined,
            title: 'No groceries yet',
            message:
                'Plan your week and the ingredients show up here, merged '
                'into one list. You can also add your own items.',
            actionLabel: 'Plan my week',
            onAction: () => context.go(AppRoutes.plannerSetup),
          ),
          const SizedBox(height: AppSpacing.md),
          _AddItemButton(onPressed: () => _addItem(context, ref)),
        ] else ...[
          _SummaryCard(summary: summary),
          const SizedBox(height: AppSpacing.lg),
          _AddItemButton(onPressed: () => _addItem(context, ref)),
          for (final section in GroceryCategory.values)
            if (sortedForSection(items, section) case final inSection
                when inSection.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xxl),
              GrocerySectionCard(
                section: section,
                items: inSection,
                onToggleBought: (item) => checks.toggleBought(item.id),
                onToggleHave: (item) => checks.toggleHave(item.id),
                onRemove: (item) => _remove(context, ref, item),
              ),
            ],
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Amounts are rounded up for shopping. Costs are rough '
            'estimates.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Future<void> _addItem(BuildContext context, WidgetRef ref) async {
    final added = await AddGroceryItemSheet.show(context);
    if (added == null || !context.mounted) return;
    ref
        .read(groceryChecksProvider.notifier)
        .addCustom(
          name: added.name,
          quantity: added.quantity,
          unit: added.unit,
          category: added.category,
          estCost: added.estCost,
        );
    _snack(context, 'Added ${added.name} to ${added.category.label}');
  }

  void _remove(BuildContext context, WidgetRef ref, GroceryItem item) {
    final checks = ref.read(groceryChecksProvider.notifier);
    final removed = [
      for (final c in ref.read(groceryChecksProvider).custom)
        if (c.id == item.id) c,
    ];
    checks.removeCustom(item.id);
    _snack(
      context,
      'Removed ${item.name}',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => checks.restoreCustom(removed),
      ),
    );
  }

  Future<void> _copy(BuildContext context, WidgetRef ref, String text) async {
    await ref.read(shareServiceProvider).copyText(text);
    if (context.mounted) _snack(context, 'Grocery list copied');
  }

  Future<void> _share(BuildContext context, WidgetRef ref, String text) async {
    final service = ref.read(shareServiceProvider);
    final shared = await service.shareText(
      text,
      subject: 'HapagPlan grocery list',
    );
    if (shared) return;
    // No share sheet: copying still gets the list out.
    await service.copyText(text);
    if (context.mounted) {
      _snack(context, 'Couldn’t open sharing, so the list was copied');
    }
  }

  void _snack(BuildContext context, String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), action: action, persist: false),
      );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.subtitle,
    required this.onCopy,
    required this.onShare,
  });

  final String subtitle;
  final VoidCallback? onCopy;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text('Grocery List', style: textTheme.headlineSmall),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        CircleIconButton(
          icon: Icons.copy_rounded,
          tooltip: 'Copy list',
          onPressed: onCopy,
          iconColor: onCopy == null ? AppColors.outline : AppColors.text,
        ),
        const SizedBox(width: AppSpacing.sm),
        CircleIconButton(
          icon: Icons.ios_share_rounded,
          tooltip: 'Share list',
          onPressed: onShare,
          iconColor: onShare == null ? AppColors.outline : AppColors.text,
        ),
      ],
    );
  }
}

/// Items left and the approx. estimate, with a bought progress bar.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final GrocerySummary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final progress = summary.toBuy == 0 ? 1.0 : summary.bought / summary.toBuy;

    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StatTile(
                    icon: Icons.shopping_basket_outlined,
                    label: 'Items left',
                    value: '${summary.left}',
                    caption: 'of ${summary.toBuy} to buy',
                    color: AppColors.tileBlue,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: StatTile(
                    icon: Icons.payments_outlined,
                    label: 'Estimate',
                    valuePrefix: 'approx.',
                    value: formatPeso(roundApprox(summary.estimate)),
                    caption: 'Without what you have',
                    color: AppColors.tileYellow,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Row(
              children: [
                Expanded(
                  child: ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: AppRadius.pillAll,
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  '${summary.bought} of ${summary.toBuy} bought',
                  style: textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddItemButton extends StatelessWidget {
  const _AddItemButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SecondaryPillButton(
      label: 'Add item',
      icon: Icons.add_rounded,
      onPressed: onPressed,
    );
  }
}
