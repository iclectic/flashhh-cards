import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Motion tokens. Every duration, curve and spring in the app comes from
/// here, so the product moves as one family.
///
/// Rules (after Emil Kowalski's design-engineering guidance):
/// - Frequency decides motion. Actions repeated many times a session (grading,
///   list navigation, keyboard input) stay short or do not animate at all.
/// - Entering and exiting use a strong ease-out; on-screen movement uses a
///   strong ease-in-out; nothing user-facing uses ease-in.
/// - UI stays under 300ms; sheets and celebrations are the exceptions.
/// - Exits are faster than entrances.
/// - Gestures track 1:1 and hand their release velocity to a spring.
/// - Reduced motion keeps opacity, drops movement.
abstract final class AppMotion {
  // Durations.
  static const press = Duration(milliseconds: 120);
  static const release = Duration(milliseconds: 180);
  static const micro = Duration(milliseconds: 160);
  static const fast = Duration(milliseconds: 200);
  static const base = Duration(milliseconds: 240);
  static const exit = Duration(milliseconds: 180);
  static const flip = Duration(milliseconds: 320);
  static const page = Duration(milliseconds: 300);
  static const pageReverse = Duration(milliseconds: 240);
  static const sheet = Duration(milliseconds: 420);
  static const chart = Duration(milliseconds: 700);
  static const celebrate = Duration(milliseconds: 1100);

  /// Short stagger between grouped entrances (first-run moments only).
  static const stagger = Duration(milliseconds: 45);

  // Curves.
  /// Strong ease-out for anything entering, pressing or responding.
  static const easeOut = Cubic(0.23, 1, 0.32, 1);

  /// Strong ease-in-out for things moving on screen.
  static const easeInOut = Cubic(0.77, 0, 0.175, 1);

  /// iOS-sheet curve: very steep start, gentle settle.
  static const drawer = Cubic(0.32, 0.72, 0, 1);

  /// Softer ease-out for colour and opacity changes.
  static const ease = Cubic(0.25, 0.1, 0.25, 1);

  // Springs, in Apple's damping-ratio + response terms.
  /// Critically damped default: no overshoot.
  static final settle = spring(response: 0.4, dampingRatio: 1);

  /// After a drag or flick: momentum earns a little bounce.
  static final fling = spring(response: 0.42, dampingRatio: 0.78);

  /// Snappy snap-back when a gesture does not commit.
  static final snapBack = spring(response: 0.3, dampingRatio: 0.9);

  /// Builds a spring from Apple's designer-friendly parameters.
  /// [response] is roughly the time to reach the target, in seconds.
  static SpringDescription spring({
    required double response,
    required double dampingRatio,
    double mass = 1,
  }) {
    final stiffness = math.pow(2 * math.pi / response, 2) * mass;
    return SpringDescription.withDampingRatio(
      mass: mass,
      stiffness: stiffness.toDouble(),
      ratio: dampingRatio,
    );
  }

  /// True when the platform asks for reduced motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [normal] unless motion is reduced, then a short crossfade budget.
  static Duration of(BuildContext context, Duration normal) =>
      reduced(context) ? const Duration(milliseconds: 120) : normal;

  /// Rubber-band an overshoot past a boundary: the further past, the less
  /// it follows. [dimension] is the size of the draggable axis.
  static double rubberBand(
    double overshoot,
    double dimension, [
    double constant = 0.55,
  ]) {
    if (dimension <= 0) {
      return 0;
    }
    return (overshoot * dimension * constant) /
        (dimension + constant * overshoot.abs());
  }
}
