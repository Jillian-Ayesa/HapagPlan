import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'ai_search_bar.dart';
import 'circle_icon_button.dart';
import 'nav_icon.dart';

/// Chat input in the [AiSearchBar] style: the AI sparkle on the left, a
/// text field that grows to a few lines, and a blue send button that is
/// enabled once there is text.
class AiMessageBar extends StatefulWidget {
  const AiMessageBar({
    super.key,
    required this.controller,
    required this.onSend,
    this.hintText = 'Ask about meals, budget or recipes...',
    this.enabled = true,
    this.focusNode,
  });

  final TextEditingController controller;

  /// Called with the trimmed text when the user sends.
  final ValueChanged<String> onSend;
  final String hintText;

  /// False while a reply is pending: typing works, sending waits.
  final bool enabled;
  final FocusNode? focusNode;

  @override
  State<AiMessageBar> createState() => _AiMessageBarState();
}

class _AiMessageBarState extends State<AiMessageBar> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(AiMessageBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    super.dispose();
  }

  void _onText() => setState(() {});

  bool get _canSend =>
      widget.enabled && widget.controller.text.trim().isNotEmpty;

  void _send() {
    if (!_canSend) return;
    widget.onSend(widget.controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canSend = _canSend;

    return DecoratedBox(
      decoration: AiSearchBar.decoration.copyWith(
        // Rounded rather than a full pill once the text wraps.
        borderRadius: const BorderRadius.all(Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const ExcludeSemantics(
              child: SizedBox.square(
                dimension: 44,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: NavIcon(
                      NavIconType.sparkle,
                      color: AppColors.text,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  style: textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            CircleIconButton(
              icon: Icons.arrow_upward_rounded,
              tooltip: 'Send',
              size: 44,
              backgroundColor: canSend
                  ? AppColors.primary
                  : AppColors.navButton,
              iconColor: canSend ? AppColors.onPrimary : AppColors.textMuted,
              onPressed: canSend ? _send : null,
            ),
          ],
        ),
      ),
    );
  }
}
