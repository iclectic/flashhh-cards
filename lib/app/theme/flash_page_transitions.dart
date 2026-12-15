import 'package:flutter/material.dart';

import 'app_motion.dart';

/// Direction-aware page transition for Android, desktop and web.
///
/// Forward: the new page enters from the right a short distance while
/// fading in; the page underneath drifts left, so the
/// user reads "deeper". Back plays the same path in reverse, so pages leave
/// the way they came. iOS and macOS keep the native Cupertino transition
/// and its edge-swipe back gesture.
///
/// Distances are small (a few percent of the width): this runs on every
/// navigation, so it informs direction without making the user wait.
final class FlashPageTransitionsBuilder extends PageTransitionsBuilder {
  const FlashPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.page;

  @override
  Duration get reverseTransitionDuration => AppMotion.pageReverse;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _FlashPageTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      reduced: AppMotion.reduced(context),
      child: child,
    );
  }
}

class _FlashPageTransition extends StatelessWidget {
  const _FlashPageTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.reduced,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final bool reduced;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: AppMotion.easeOut,
      reverseCurve: AppMotion.easeOut.flipped,
    );
    if (reduced) {
      return FadeTransition(opacity: enter, child: child);
    }
    final cover = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppMotion.easeOut,
      reverseCurve: AppMotion.easeOut.flipped,
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.05, 0),
      ).animate(cover),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.08, 0),
          end: Offset.zero,
        ).animate(enter),
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: const Interval(0, 0.6, curve: Curves.easeOut),
          ),
          child: child,
        ),
      ),
    );
  }
}
