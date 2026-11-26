import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/budget_range.dart';
import '../utils/formatters.dart';
import 'section_card.dart';

/// "Weekly budget" card: Min and Max peso fields plus a range slider that
/// stay in step. Values are null while a field is empty.
class BudgetRangeCard extends StatefulWidget {
  const BudgetRangeCard({
    super.key,
    required this.min,
    required this.max,
    required this.onChanged,
    this.subtitle = 'In pesos, for all planned meals',
  });

  final int? min;
  final int? max;

  /// Called with the new (min, max) as the user types or drags.
  final void Function(int? min, int? max) onChanged;
  final String subtitle;

  @override
  State<BudgetRangeCard> createState() => _BudgetRangeCardState();
}

class _BudgetRangeCardState extends State<BudgetRangeCard> {
  late final _minController = TextEditingController(text: _text(widget.min));
  late final _maxController = TextEditingController(text: _text(widget.max));

  static const _floor = BudgetLimits.floor;
  static const _ceiling = BudgetLimits.ceiling;

  static String _text(int? value) => value == null ? '' : '$value';

  @override
  void didUpdateWidget(BudgetRangeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follow changes from outside (slider, presets) without fighting the
    // user's typing: only rewrite a field when its number differs.
    _sync(_minController, widget.min);
    _sync(_maxController, widget.max);
  }

  void _sync(TextEditingController controller, int? value) {
    if (int.tryParse(controller.text) != value) {
      controller.text = _text(value);
    }
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  /// Slider position for the current values, clamped and ordered so a
  /// half-typed amount never breaks the slider.
  RangeValues get _sliderValues {
    final a = (widget.min ?? _floor).clamp(_floor, _ceiling).toDouble();
    final b = (widget.max ?? _ceiling).clamp(_floor, _ceiling).toDouble();
    return RangeValues(math.min(a, b), math.max(a, b));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final errors = budgetErrorsFor(widget.min, widget.max);
    final values = _sliderValues;

    return SectionCard(
      icon: Icons.account_balance_wallet_outlined,
      iconColor: AppColors.tileMint,
      title: 'Weekly budget',
      subtitle: widget.subtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: _PesoField(
                  label: 'Min',
                  semanticLabel: 'Minimum weekly budget',
                  controller: _minController,
                  errorText: errors.min,
                  onChanged: (text) =>
                      widget.onChanged(int.tryParse(text), widget.max),
                ),
              ),
              Expanded(
                child: _PesoField(
                  label: 'Max',
                  semanticLabel: 'Maximum weekly budget',
                  controller: _maxController,
                  errorText: errors.max,
                  onChanged: (text) =>
                      widget.onChanged(widget.min, int.tryParse(text)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          RangeSlider(
            values: values,
            min: _floor.toDouble(),
            max: _ceiling.toDouble(),
            divisions: (_ceiling - _floor) ~/ BudgetLimits.step,
            labels: RangeLabels(
              formatPeso(values.start),
              formatPeso(values.end),
            ),
            semanticFormatterCallback: formatPeso,
            onChanged: (range) =>
                widget.onChanged(range.start.round(), range.end.round()),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(formatPeso(_floor), style: textTheme.bodySmall),
                Text(formatPeso(_ceiling), style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PesoField extends StatelessWidget {
  const _PesoField({
    required this.label,
    required this.semanticLabel,
    required this.controller,
    required this.errorText,
    required this.onChanged,
  });

  final String label;
  final String semanticLabel;
  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.md),
          child: ExcludeSemantics(
            child: Text(label, style: textTheme.bodySmall),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          style: textTheme.titleMedium,
          decoration: InputDecoration(
            labelText: semanticLabel,
            floatingLabelBehavior: FloatingLabelBehavior.never,
            labelStyle: textTheme.bodyMedium?.copyWith(
              color: AppColors.textMuted,
            ),
            prefixText: '₱ ',
            prefixStyle: textTheme.titleMedium,
            errorText: errorText,
            errorMaxLines: 2,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
          ),
        ),
      ],
    );
  }
}
