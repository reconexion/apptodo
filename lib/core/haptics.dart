import 'package:flutter/services.dart';

/// Vibraciones de la app. AppSettings actualiza [enabled].
class Haptics {
  const Haptics._();

  static bool enabled = true;

  static void selectionClick() => _run(HapticFeedback.selectionClick);
  static void lightImpact() => _run(HapticFeedback.lightImpact);
  static void mediumImpact() => _run(HapticFeedback.mediumImpact);
  static void heavyImpact() => _run(HapticFeedback.heavyImpact);

  static void _run(Future<void> Function() effect) {
    if (enabled) effect();
  }
}
