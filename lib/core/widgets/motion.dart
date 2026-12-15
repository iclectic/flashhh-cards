import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_typography.dart';

/// One-shot entrance: fade plus a short rise, played once when the widget
/// first mounts and never again on rebuild. For first-run moments and
/// low-frequency screens only. Content is interactive throughout (the
/// animation never blocks taps). Under reduced motion it only fades.
class Entrance extends StatefulWidget {
  const Entrance({
    required this.child,
    this.delay = Duration.zero,
    this.offset = 12,
    this.duration = const Duration(milliseconds: 420),
    super.key,
  });

  final Widget child;
  final Duration delay;
  final double offset;
  final Duration duration;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  // The delay is part of the timeline (an Interval), not a Timer, so it
  // is driven by the ticker and disappears with the widget.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.delay + widget.duration,
  )..forward();

  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      _delayFraction,
      1,
      curve: AppMotion.easeOut,
    ),
  );

  double get _delayFraction {
    final total = (widget.delay + widget.duration).inMicroseconds;
    return total == 0 ? 0 : widget.delay.inMicroseconds / total;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, reduced ? 0 : widget.offset * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

/// A number that counts to its new value when it changes, in tabular
/// figures so the width never jitters. First build shows the value at rest
/// unless [animateFromZero] is set (for a one-off reveal like a summary).
class AnimatedNumber extends StatelessWidget {
  const AnimatedNumber({
    required this.value,
    this.style,
    this.suffix = '',
    this.animateFromZero = false,
    this.duration = AppMotion.chart,
    this.semanticsLabel,
    super.key,
  });

  final num value;
  final TextStyle? style;
  final String suffix;
  final bool animateFromZero;
  final Duration duration;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final target = value.toDouble();
    final base = (style ?? DefaultTextStyle.of(context).style).copyWith(
      fontFeatures: AppTypography.tabular,
    );
    final label = semanticsLabel ?? '${value.round()}$suffix';
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: animateFromZero ? 0 : target, end: target),
        duration: AppMotion.of(context, duration),
        curve: AppMotion.easeOut,
        builder: (context, current, _) =>
            Text('${current.round()}$suffix', style: base),
      ),
    );
  }
}

/// Circular progress that eases to new values instead of jumping. Painted
/// directly (no layout work per frame). [value] is 0..1.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    required this.value,
    required this.color,
    this.size = 64,
    this.stroke = 6,
    this.trackColor,
    this.child,
    this.animateFromZero = false,
    this.semanticsLabel,
    super.key,
  });

  final double value;
  final Color color;
  final double size;
  final double stroke;
  final Color? trackColor;
  final Widget? child;
  final bool animateFromZero;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0.0, 1.0);
    final track = trackColor ?? FlashhhColors.of(context).surfaceSunken;
    return Semantics(
      label: semanticsLabel,
      value: '${(target * 100).round()} percent',
      child: SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: animateFromZero ? 0 : target, end: target),
          duration: AppMotion.of(context, AppMotion.chart),
          curve: AppMotion.easeOut,
          child: child == null ? null : Center(child: child),
          builder: (context, current, child) => CustomPaint(
            painter: _RingPainter(
              value: current,
              color: color,
              track: track,
              stroke: stroke,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.color,
    required this.track,
    required this.stroke,
  });

  final double value;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, trackPaint);
    if (value <= 0) {
      return;
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * value, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke;
}

/// Linear progress that eases between values. Used for session progress,
/// where the bar should glide forward card by card, never jump.
class SmoothProgressBar extends StatelessWidget {
  const SmoothProgressBar({
    required this.value,
    this.color,
    this.height = 6,
    this.semanticsLabel,
    super.key,
  });

  final double value;
  final Color? color;
  final double height;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final fill = color ?? Theme.of(context).colorScheme.primary;
    final target = value.clamp(0.0, 1.0);
    return Semantics(
      label: semanticsLabel,
      value: '${(target * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: target, end: target),
            duration: AppMotion.of(context, AppMotion.base),
            curve: AppMotion.easeOut,
            builder: (context, current, _) => CustomPaint(
              painter: _BarPainter(
                value: current,
                fill: fill,
                track: colors.surfaceSunken,
              ),
              size: Size.infinite,
            ),
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.value, required this.fill, required this.track});

  final double value;
  final Color fill;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r),
      Paint()..color = track,
    );
    if (value <= 0) {
      return;
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width * value, size.height),
        r,
      ),
      Paint()..color = fill,
    );
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.value != value || old.fill != fill || old.track != track;
}
