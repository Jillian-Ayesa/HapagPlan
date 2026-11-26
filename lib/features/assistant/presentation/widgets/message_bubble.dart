import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../application/assistant_provider.dart';
import 'ai_avatar.dart';
import 'chat_recipe_cards.dart';

const _corner = Radius.circular(22);
const _tail = Radius.circular(6);

/// A chat message. The user's are blue on the right; the assistant's are
/// white glass on the left with the sparkle avatar and any recipe cards.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.announce = false,
  });

  final ChatMessage message;

  /// Reads the message out when it appears (for the newest reply).
  final bool announce;

  @override
  Widget build(BuildContext context) {
    return message.role == ChatRole.user
        ? _UserBubble(text: message.text)
        : _AssistantBubble(message: message, announce: announce);
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 56),
      child: Align(
        alignment: Alignment.centerRight,
        child: Semantics(
          label: 'You: $text',
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.only(
                topLeft: _corner,
                topRight: _corner,
                bottomLeft: _corner,
                bottomRight: _tail,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: AppColors.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AssistantBubble extends StatelessWidget {
  const _AssistantBubble({required this.message, required this.announce});

  final ChatMessage message;
  final bool announce;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AiAvatar(),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.xxl),
                child: Semantics(
                  liveRegion: announce,
                  label: 'HapagPlan: ${message.text}',
                  excludeSemantics: true,
                  child: AssistantBubbleShape(
                    child: Text(
                      message.text,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ),
              ),
              if (message.recipeIds.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                ChatRecipeCards(recipeIds: message.recipeIds),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// White glass bubble with its tail at the top left, next to the avatar.
class AssistantBubbleShape extends StatelessWidget {
  const AssistantBubbleShape({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.glassEdge),
        borderRadius: const BorderRadius.only(
          topLeft: _tail,
          topRight: _corner,
          bottomLeft: _corner,
          bottomRight: _corner,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: child,
      ),
    );
  }
}
