import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/pill_chip.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../../data/models/models.dart';

/// What the user typed in [AddGroceryItemSheet].
typedef NewGroceryItem = ({
  String name,
  double quantity,
  String unit,
  GroceryCategory category,
  double estCost,
});

/// Bottom sheet for a custom grocery item: name, optional amount and unit,
/// section and optional approx. cost.
class AddGroceryItemSheet extends StatefulWidget {
  const AddGroceryItemSheet({super.key});

  static const units = ['pcs', 'g', 'kg', 'ml', 'L', 'pack', 'bundle'];

  static Future<NewGroceryItem?> show(BuildContext context) {
    return showModalBottomSheet<NewGroceryItem>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const AddGroceryItemSheet(),
    );
  }

  @override
  State<AddGroceryItemSheet> createState() => _AddGroceryItemSheetState();
}

class _AddGroceryItemSheetState extends State<AddGroceryItemSheet> {
  final _name = TextEditingController();
  final _quantity = TextEditingController();
  final _cost = TextEditingController();
  String _unit = AddGroceryItemSheet.units.first;
  GroceryCategory _category = GroceryCategory.gulay;
  bool _showErrors = false;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _cost.dispose();
    super.dispose();
  }

  static double? _parse(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  String? get _nameError =>
      _showErrors && _name.text.trim().isEmpty ? 'Enter a name' : null;

  String? get _quantityError {
    final text = _quantity.text.trim();
    if (!_showErrors || text.isEmpty) return null;
    final value = _parse(text);
    return value == null || value <= 0 ? 'Enter a number above 0' : null;
  }

  void _submit() {
    setState(() => _showErrors = true);
    if (_nameError != null || _quantityError != null) return;
    final quantity = _parse(_quantity.text) ?? 0;
    Navigator.of(context).pop<NewGroceryItem>((
      name: _name.text.trim(),
      quantity: quantity,
      // Without an amount the unit means nothing.
      unit: quantity > 0 ? _unit : '',
      category: _category,
      estCost: _parse(_cost.text) ?? 0,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // The sheet is white, so fields get a grey fill to stand out.
    const fill = AppColors.navButton;
    final numbers = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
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
                child: Text('Add item', style: textTheme.titleLarge),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _name,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Item',
                  hintText: 'e.g. Calamansi',
                  fillColor: fill,
                  errorText: _nameError,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _quantity,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: numbers,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Amount (optional)',
                        fillColor: fill,
                        errorText: _quantityError,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextField(
                      controller: _cost,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: numbers,
                      onSubmitted: (_) => _submit(),
                      decoration: const InputDecoration(
                        labelText: 'Cost (optional)',
                        prefixText: 'approx. ₱ ',
                        fillColor: fill,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const _Heading('Unit'),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final unit in AddGroceryItemSheet.units)
                    PillChip(
                      label: unit,
                      compact: true,
                      selected: unit == _unit,
                      onTap: () => setState(() => _unit = unit),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const _Heading('Section'),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final section in GroceryCategory.values)
                    PillChip(
                      label: section.label,
                      compact: true,
                      selected: section == _category,
                      onTap: () => setState(() => _category = section),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryPillButton(label: 'Add to list', onPressed: _submit),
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
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}
