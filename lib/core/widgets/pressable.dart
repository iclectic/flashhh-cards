import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_motion.dart';

/// Tactile press feedback for any custom tappable surface.
///
/// Scales to [pressedScale] the instant the pointer lands (not on release),
/// and springs back fast when it lifts or slides away. Fully interruptible:
/// the scale always animates from its current value. Keyboard and switch
/// users get the same action through Enter/Space and a visible focus ring.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.child,
    required this.onPressed,
    this.semanticLabel,
    this.pressedScale = 0.97,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.focusColor,
    this.enabled = true,
    this.selected,
    this.excludeChildSemantics = false,
    super.key,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final double pressedScale;
  final BorderRadius borderRadius;
  final Color? focusColor;
  final bool enabled;
  final bool? selected;
  final bool excludeChildSemantics;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scale = AnimationController(
    vsync: this,
    duration: AppMotion.press,
    reverseDuration: AppMotion.release,
  );
  var _focused = false;

  bool get _active => widget.enabled && widget.onPressed != null;

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  void _down() {
    if (_active && !AppMotion.reduced(context)) {
      _scale.forward();
    }
  }

  void _up() {
    if (_scale.value > 0) {
      _scale.reverse();
    }
  }

  void _activate() {
    if (_active) {
      widget.onPressed!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final focusColor =
        widget.focusColor ?? Theme.of(context).colorScheme.primary;
    final curved = CurvedAnimation(
      parent: _scale,
      curve: AppMotion.easeOut,
      reverseCurve: AppMotion.easeOut.flipped,
    );
    return Semantics(
      button: true,
      enabled: _active,
      selected: widget.selected,
      label: widget.semanticLabel,
      excludeSemantics: widget.excludeChildSemantics,
      child: FocusableActionDetector(
        enabled: _active,
        mouseCursor: _active
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _down(),
          onTapUp: (_) => _up(),
          onTapCancel: _up,
          onTap: _active ? _activate : null,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: 1,
              end: widget.pressedScale,
            ).animate(curved),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: widget.borderRadius,
                border: _focused
                    ? Border.all(color: focusColor, width: 2.5)
                    : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
