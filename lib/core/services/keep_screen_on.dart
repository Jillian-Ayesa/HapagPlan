import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the display awake, e.g. while cooking with messy hands.
/// Behind a provider so tests can swap in a fake.
final keepScreenOnProvider = Provider<KeepScreenOn>(
  (ref) => const KeepScreenOn(),
);

class KeepScreenOn {
  const KeepScreenOn();

  Future<void> enable() => _toggle(true);

  Future<void> disable() => _toggle(false);

  /// A failure only means the screen may dim, so it is logged, not thrown.
  Future<void> _toggle(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (error) {
      debugPrint('KeepScreenOn: could not turn ${on ? 'on' : 'off'}: $error');
    }
  }
}
