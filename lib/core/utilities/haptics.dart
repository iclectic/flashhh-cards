import 'package:flutter/services.dart';

/// Haptics on causal events only: the moment something commits. Fired on
/// the same frame as the visual change so touch and sight agree. Platforms
/// without a haptic engine ignore these calls.
abstract final class Haptics {
  /// A choice changed (selecting an option, flipping a card).
  static void selection() => HapticFeedback.selectionClick();

  /// A light commit (a grade recorded).
  static void light() => HapticFeedback.lightImpact();

  /// A firmer commit (a gesture crossed its threshold and will commit).
  static void medium() => HapticFeedback.mediumImpact();

  /// A rare, meaningful completion (a session or quiz finished).
  static void success() => HapticFeedback.heavyImpact();
}
