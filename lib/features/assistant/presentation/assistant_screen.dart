import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/ai_message_bar.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/pill_chip.dart';
import '../../../data/mock/mock_providers.dart';
import '../application/assistant_provider.dart';
import '../application/mock_assistant.dart';
import 'widgets/ai_avatar.dart';
import 'widgets/message_bubble.dart';
import 'widgets/typing_indicator.dart';

/// The centre tab: chat with the (mock) AI assistant. Replies can include
/// recipe cards that open the recipe.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  static const disclaimer =
      'AI suggestions may be wrong. Always check allergens.';

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (ref.read(assistantProvider.notifier).send(text)) _input.clear();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final end = _scroll.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scroll.jumpTo(end);
      } else {
        _scroll.animateTo(
          end,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(assistantProvider);
    final name = ref.watch(userProfileProvider.select((p) => p.name));
    final padding = MediaQuery.paddingOf(context);
    ref.listen(
      assistantProvider.select((s) => (s.messages.length, s.isReplying)),
      (_, _) => _scrollToEnd(),
    );

    final messages = chat.messages;
    final lastAssistant = messages.lastIndexWhere(
      (m) => m.role == ChatRole.assistant,
    );

    return Padding(
      padding: EdgeInsets.only(top: padding.top),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.sm,
            ),
            child: _Header(
              onNewChat: messages.isEmpty
                  ? null
                  : () {
                      ref.read(assistantProvider.notifier).clear();
                      _input.clear();
                    },
            ),
          ),
          Expanded(
            child: messages.isEmpty
                ? _Intro(name: name)
                : ListView.separated(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.md,
                      AppSpacing.xl,
                      AppSpacing.lg,
                    ),
                    itemCount: messages.length + (chat.isReplying ? 1 : 0),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.lg),
                    itemBuilder: (context, i) => i == messages.length
                        ? const TypingIndicator()
                        : MessageBubble(
                            key: ValueKey(messages[i].id),
                            message: messages[i],
                            announce: i == lastAssistant,
                          ),
                  ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              0,
              AppSpacing.sm,
              0,
              padding.bottom + AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Suggestions(onTap: chat.isReplying ? null : _send),
                const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                  ),
                  child: AiMessageBar(
                    controller: _input,
                    enabled: !chat.isReplying,
                    onSend: _send,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const _Disclaimer(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onNewChat});

  final VoidCallback? onNewChat;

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
                child: Text('Ask HapagPlan', style: textTheme.headlineSmall),
              ),
              const SizedBox(height: 2),
              Text(
                'Your Filipino meal helper',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        if (onNewChat != null)
          CircleIconButton(
            icon: Icons.add_comment_outlined,
            tooltip: 'New chat',
            onPressed: onNewChat,
          ),
      ],
    );
  }
}

/// Greeting shown before the first message.
class _Intro extends StatelessWidget {
  const _Intro({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final greeting = name.trim().isEmpty ? 'Hi!' : 'Hi $name!';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxl,
          vertical: AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AiAvatar(size: 72),
            const SizedBox(height: AppSpacing.lg),
            Text(
              '$greeting What are we cooking?',
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Ask for meal ideas, ways to save, or what to cook with what '
              'you have. I only suggest meals without your allergens.',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Starter prompts as a row of chips that scrolls sideways.
class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.onTap});

  /// Null while a reply is pending.
  final ValueChanged<String>? onTap;

  @override
  Widget build(BuildContext context) {
    final onTap = this.onTap;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          for (final suggestion in assistantSuggestions)
            PillChip(
              label: suggestion,
              compact: true,
              onTap: onTap == null ? null : () => onTap(suggestion),
            ),
        ],
      ),
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              AssistantScreen.disclaimer,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
