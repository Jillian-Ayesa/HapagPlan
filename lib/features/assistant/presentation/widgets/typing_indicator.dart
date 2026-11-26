import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'ai_avatar.dart';
import 'message_bubble.dart';

/// Assistant bubble with three bouncing dots while a reply is on its way.
/// The dots stay still when the system asks for reduced motion.
class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'HapagPlan is thinking',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AiAvatar(),
          const SizedBox(width: AppSpacing.sm),
          AssistantBubbleShape(
            child: SizedBox(
              height: 22,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [for (var i = 0; i < 3; i++) _dot(i)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(int i) {
    // Each dot rises in turn.
    final phase = (_controller.value - i * 0.18) % 1.0;
    final lift = math.max(0.0, math.sin(phase * 2 * math.pi)) * 5;
    return Transform.translate(
      offset: Offset(0, -lift),
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: AppColors.textMuted.withValues(alpha: 0.5 + lift / 10),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
