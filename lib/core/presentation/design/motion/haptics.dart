import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'enums/saddle_haptic.dart';

export 'enums/saddle_haptic.dart';

abstract final class Haptics {
  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  static Future<void> play(SaddleHaptic haptic) async {
    if (!enabled.value) {
      return;
    }
    switch (haptic) {
      case SaddleHaptic.selection:
        await HapticFeedback.selectionClick();
      case SaddleHaptic.light:
        await HapticFeedback.lightImpact();
      case SaddleHaptic.medium:
        await HapticFeedback.mediumImpact();
      case SaddleHaptic.heavy:
        await HapticFeedback.heavyImpact();
      case SaddleHaptic.success:
        await HapticFeedback.lightImpact();
        await Future<void>.delayed(const Duration(milliseconds: 70));
        if (enabled.value) {
          await HapticFeedback.mediumImpact();
        }
      case SaddleHaptic.warning:
        await HapticFeedback.mediumImpact();
        await Future<void>.delayed(const Duration(milliseconds: 110));
        if (enabled.value) {
          await HapticFeedback.lightImpact();
        }
      case SaddleHaptic.error:
        await HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 90));
        if (enabled.value) {
          await HapticFeedback.heavyImpact();
        }
    }
  }
}
