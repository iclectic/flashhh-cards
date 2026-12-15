import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';

/// Completion badge: a ring that settles in, then a check that draws
/// itself, then a single, small burst of confetti that falls away. Plays
/// once per mount. It marks a rare, earned moment (a finished session or
/// exam), so it is allowed more expression than everyday UI, but it stays
/// short (~1.1s) and never blocks the buttons beside it.
///
/// Under reduced motion the badge appears at rest with no particles.
class CompletionBadge extends StatefulWidget {
  const CompletionBadge({
    this.size = 120,
    this.color,
    this.celebrate = true,
    this.icon,
    super.key,
  });

  final double size;
  final Color? color;

  /// False for neutral completions (e.g. nothing was due): no confetti.
  final bool celebrate;

  /// Optional replacement for the check mark.
  final IconData? icon;

  @override
  State<CompletionBadge> createState() => _CompletionBadgeState();
}

class _CompletionBadgeState extends State<CompletionBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.celebrate,
  );
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final random = math.Random(7);
    _particles = List.generate(22, (i) {
      final angle = (i / 22) * math.pi * 2 + random.nextDouble() * 0.4;
      return _Particle(
        angle: angle,
        distance: 0.62 + random.nextDouble() * 0.38,
        spin: (random.nextDouble() - 0.5) * 6,
        colorIndex: i % 5,
        isDot: i % 3 == 0,
        size: 0.035 + random.nextDouble() * 0.03,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = FlashhhColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final color = widget.color ?? colors.success;
    final palette = [
      colors.good,
      colors.easy,
      colors.spark,
      colors.hard,
      color,
    ];
    final reduced = AppMotion.reduced(context);
    final canvasSize = widget.size * 2.1;
    return ExcludeSemantics(
      child: SizedBox(
        width: canvasSize,
        height: canvasSize,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final ring = AppMotion.easeOut.transform((t / 0.45).clamp(0, 1));
            final check = Curves.easeInOut.transform(
              ((t - 0.3) / 0.35).clamp(0, 1),
            );
            return CustomPaint(
              painter: _BadgePainter(
                ring: ring,
                check: check,
                burst: widget.celebrate && !reduced ? t : 0,
                color: color,
                onColor: scheme.surface,
                halo: color.withValues(alpha: 0.16),
                particles: _particles,
                palette: palette,
                badgeSize: widget.size,
                icon: widget.icon,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.angle,
    required this.distance,
    required this.spin,
    required this.colorIndex,
    required this.isDot,
    required this.size,
  });

  final double angle;
  final double distance;
  final double spin;
  final int colorIndex;
  final bool isDot;
  final double size;
}

class _BadgePainter extends CustomPainter {
  _BadgePainter({
    required this.ring,
    required this.check,
    required this.burst,
    required this.color,
    required this.onColor,
    required this.halo,
    required this.particles,
    required this.palette,
    required this.badgeSize,
    required this.icon,
  });

  final double ring;
  final double check;
  final double burst;
  final Color color;
  final Color onColor;
  final Color halo;
  final List<_Particle> particles;
  final List<Color> palette;
  final double badgeSize;
  final IconData? icon;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = badgeSize / 2;

    // Particles: burst outward with ease-out, drift down, fade in the tail.
    if (burst > 0.18) {
      final p = ((burst - 0.18) / 0.82).clamp(0.0, 1.0);
      final travel = AppMotion.easeOut.transform(p);
      final fade = p < 0.6 ? 1.0 : 1 - (p - 0.6) / 0.4;
      for (final particle in particles) {
        final d = r * (1.05 + particle.distance * travel);
        final pos =
            center +
            Offset(
              math.cos(particle.angle) * d,
              math.sin(particle.angle) * d + r * 0.35 * p * p,
            );
        final paint = Paint()
          ..color = palette[particle.colorIndex].withValues(alpha: fade);
        final s = badgeSize * particle.size;
        if (particle.isDot) {
          canvas.drawCircle(pos, s * 0.45, paint);
        } else {
          canvas.save();
          canvas.translate(pos.dx, pos.dy);
          canvas.rotate(particle.angle + particle.spin * p);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: s * 1.8,
                height: s * 0.7,
              ),
              Radius.circular(s * 0.2),
            ),
            paint,
          );
          canvas.restore();
        }
      }
    }

    // Halo and disc: scale from 0.85 (never from zero) with opacity.
    final scale = 0.85 + 0.15 * ring;
    canvas.drawCircle(
      center,
      r * 1.28 * scale,
      Paint()..color = halo.withValues(alpha: halo.a * ring),
    );
    canvas.drawCircle(
      center,
      r * scale,
      Paint()..color = color.withValues(alpha: ring),
    );

    if (icon != null) {
      final painter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(icon!.codePoint),
          style: TextStyle(
            fontFamily: icon!.fontFamily,
            package: icon!.fontPackage,
            fontSize: r * 0.95,
            color: onColor.withValues(alpha: check),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        center - Offset(painter.width / 2, painter.height / 2),
      );
      return;
    }

    // Check mark draws itself along its path.
    if (check > 0) {
      final path = Path()
        ..moveTo(center.dx - r * 0.38, center.dy + r * 0.02)
        ..lineTo(center.dx - r * 0.1, center.dy + r * 0.3)
        ..lineTo(center.dx + r * 0.42, center.dy - r * 0.26);
      final metric = path.computeMetrics().first;
      final partial = metric.extractPath(0, metric.length * check);
      canvas.drawPath(
        partial,
        Paint()
          ..color = onColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.16
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_BadgePainter old) =>
      old.ring != ring ||
      old.check != check ||
      old.burst != burst ||
      old.color != color;
}
