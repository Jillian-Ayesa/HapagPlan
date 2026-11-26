import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

/// Shrinks [child] slightly while a finger is down on it, then springs
/// back. Wrap tappable cards and buttons with it. Doesn't take the tap
/// itself.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = cardScale,
  });

  /// Pressed size for cards and wide buttons.
  static const cardScale = 0.97;

  /// Pressed size for small round buttons, which need a little more.
  static const iconScale = 0.9;

  final Widget child;
  final bool enabled;

  /// Size while pressed, as a fraction of the normal size.
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;
  Offset _start = Offset.zero;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  void _onDown(PointerDownEvent event) {
    _start = event.position;
    _set(true);
  }

  /// A drag is a scroll, not a press: spring back.
  void _onMove(PointerMoveEvent event) {
    if ((event.position - _start).distance > kTouchSlop) _set(false);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return Listener(
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: Duration(milliseconds: _down ? 90 : 220),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}
