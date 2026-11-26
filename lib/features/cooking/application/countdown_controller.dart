import 'dart:async';

import 'package:flutter/foundation.dart';

/// A step timer that counts down from [duration] with start, pause and
/// reset. Listeners are told about every second and every state change.
class CountdownController extends ChangeNotifier {
  CountdownController(this.duration) : _remaining = duration;

  final Duration duration;
  Duration _remaining;
  Timer? _ticker;

  Duration get remaining => _remaining;
  bool get isRunning => _ticker != null;
  bool get isDone => _remaining == Duration.zero;

  /// True once started, until it is reset.
  bool get hasStarted => isRunning || _remaining != duration;

  /// From 0 (not started) to 1 (done).
  double get progress => duration == Duration.zero
      ? 1
      : 1 - _remaining.inMilliseconds / duration.inMilliseconds;

  void start() {
    if (isRunning || isDone) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
  }

  void pause() {
    if (!isRunning) return;
    _stop();
    notifyListeners();
  }

  void reset() {
    _stop();
    _remaining = duration;
    notifyListeners();
  }

  void _tick() {
    _remaining -= const Duration(seconds: 1);
    if (_remaining <= Duration.zero) {
      _remaining = Duration.zero;
      _stop();
    }
    notifyListeners();
  }

  void _stop() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}

/// `mm:ss`, or `h:mm:ss` from one hour, e.g. `09:30`, `1:05:00`.
String formatCountdown(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = d.inHours;
  final minutes = d.inMinutes % 60;
  final seconds = d.inSeconds % 60;
  return hours > 0
      ? '$hours:${two(minutes)}:${two(seconds)}'
      : '${two(minutes)}:${two(seconds)}';
}

/// Spoken form, e.g. "9 minutes 30 seconds".
String spokenCountdown(Duration d) {
  final parts = <String>[];
  final hours = d.inHours;
  final minutes = d.inMinutes % 60;
  final seconds = d.inSeconds % 60;
  String unit(int n, String word) => '$n $word${n == 1 ? '' : 's'}';
  if (hours > 0) parts.add(unit(hours, 'hour'));
  if (minutes > 0) parts.add(unit(minutes, 'minute'));
  if (seconds > 0 || parts.isEmpty) parts.add(unit(seconds, 'second'));
  return parts.join(' ');
}
