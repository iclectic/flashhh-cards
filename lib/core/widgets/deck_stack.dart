import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../app/theme/app_typography.dart';
import 'motion.dart';

/// A deck drawn as a small stack of physical cards in the deck's own hue,
/// with progress on the front card. Layer count follows the real card
/// count (an empty deck is a single outline), so the glyph never implies
/// content that is not there.
///
/// [lifted] fans the back cards out (pressed or hovered), giving the stack
/// a little physical response without moving the layout.
class DeckStack extends StatelessWidget {
  const DeckStack({
    required this.deckId,
    required this.cardCount,
    this.progress,
    this.width = 120,
    this.lifted = false,
    this.heroTag,
    super.key,
  });

  final String deckId;
  final int cardCount;

  /// Share of cards reviewed at least once, 0..1. Null hides the ring.
  final double? progress;
  final double width;
  final bool lifted;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final hue = DeckHue.forId(deckId).resolve(brightness);
    final colors = FlashhhColors.of(context);
    final dark = brightness == Brightness.dark;
    final layers = cardCount <= 0
        ? 0
        : cardCount == 1
        ? 1
        : cardCount < 5
        ? 2
        : 3;
    final height = width * 1.18;
    final face = Color.alphaBlend(
      hue.withValues(alpha: dark ? 0.26 : 0.14),
      colors.surface,
    );
    final back = Color.alphaBlend(
      hue.withValues(alpha: dark ? 0.16 : 0.08),
      colors.surface,
    );
    final border = hue.withValues(alpha: dark ? 0.55 : 0.4);

    Widget card(Color fill, {Widget? child}) => DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(width * 0.12),
        border: Border.all(color: border, width: 1.2),
      ),
      child: child,
    );

    final front = card(
      cardCount <= 0 ? colors.surface : face,
      child: Padding(
        padding: EdgeInsets.all(width * 0.11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Two "text lines": a hint of a written card, in the deck hue.
            _Line(color: hue, width: width * 0.46, height: width * 0.05),
            SizedBox(height: width * 0.045),
            _Line(
              color: hue.withValues(alpha: 0.45),
              width: width * 0.3,
              height: width * 0.035,
            ),
            const Spacer(),
            if (progress != null && cardCount > 0)
              Align(
                alignment: Alignment.bottomCenter,
                child: ProgressRing(
                  value: progress!,
                  color: hue,
                  trackColor: hue.withValues(alpha: 0.18),
                  size: width * 0.42,
                  stroke: width * 0.045,
                  child: Text(
                    '${(progress! * 100).round()}%',
                    style: TextStyle(
                      fontFamily: AppTypography.body,
                      fontWeight: FontWeight.w700,
                      fontSize: width * (progress! >= 0.995 ? 0.085 : 0.1),
                      color: colors.textPrimary,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ),
              ),
            if (cardCount <= 0)
              Center(
                child: Icon(
                  Icons.add_rounded,
                  color: hue.withValues(alpha: 0.7),
                  size: width * 0.26,
                ),
              ),
            if (cardCount <= 0) const Spacer(),
          ],
        ),
      ),
    );

    Widget stack = SizedBox(
      width: width,
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: lifted ? 1 : 0),
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.easeOut,
        builder: (context, fan, _) {
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = layers - 1; i >= 1; i--)
                Positioned.fill(
                  child: Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.identity()
                      ..translateByDouble(
                        (i.isOdd ? -1 : 1) * width * (0.03 + 0.03 * fan) * i,
                        -width * (0.045 + 0.02 * fan) * i,
                        0,
                        1,
                      )
                      ..rotateZ((i.isOdd ? -1 : 1) * (0.045 + 0.035 * fan) * i),
                    child: card(back),
                  ),
                ),
              Positioned.fill(
                child: Transform.translate(
                  offset: Offset(0, -width * 0.03 * fan),
                  child: front,
                ),
              ),
            ],
          );
        },
      ),
    );
    if (heroTag != null) {
      stack = Hero(
        tag: heroTag!,
        // Keep the stack crisp while it flies between routes.
        flightShuttleBuilder: (_, _, _, _, toContext) => toContext.widget,
        child: stack,
      );
    }
    return ExcludeSemantics(child: stack);
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.color, required this.width, required this.height});

  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(height),
    ),
  );
}

/// Flashhh brand mark: two offset cards with a spark cut through the front,
/// "a card, flashed". Drawn in code so it is crisp at every size and
/// follows the theme.
class FlashMark extends StatelessWidget {
  const FlashMark({this.size = 40, this.color, super.key});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = FlashhhColors.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _FlashMarkPainter(
          front: color ?? scheme.primary,
          back: (color ?? scheme.primary).withValues(alpha: 0.35),
          spark: colors.spark,
          cut: colors.canvas,
        ),
      ),
    );
  }
}

class _FlashMarkPainter extends CustomPainter {
  _FlashMarkPainter({
    required this.front,
    required this.back,
    required this.spark,
    required this.cut,
  });

  final Color front;
  final Color back;
  final Color spark;
  final Color cut;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final r = Radius.circular(s * 0.14);
    canvas.save();
    canvas.translate(s * 0.5, s * 0.5);
    canvas.rotate(-0.16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(-s * 0.08, -s * 0.06),
          width: s * 0.58,
          height: s * 0.72,
        ),
        r,
      ),
      Paint()..color = back,
    );
    canvas.rotate(0.3);
    final frontRect = Rect.fromCenter(
      center: Offset(s * 0.08, s * 0.05),
      width: s * 0.58,
      height: s * 0.72,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(frontRect, r),
      Paint()..color = front,
    );
    // Spark: a lightning stroke across the front card.
    final c = frontRect.center;
    final w = frontRect.width;
    final h = frontRect.height;
    final bolt = Path()
      ..moveTo(c.dx + w * 0.08, c.dy - h * 0.32)
      ..lineTo(c.dx - w * 0.2, c.dy + h * 0.04)
      ..lineTo(c.dx + w * 0.02, c.dy + h * 0.04)
      ..lineTo(c.dx - w * 0.08, c.dy + h * 0.32)
      ..lineTo(c.dx + w * 0.22, c.dy - h * 0.06)
      ..lineTo(c.dx, c.dy - h * 0.06)
      ..close();
    canvas.drawPath(bolt, Paint()..color = spark);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FlashMarkPainter old) =>
      old.front != front || old.back != back || old.spark != spark;
}

/// A section heading with an optional trailing action. Plain sentence-case
/// type, no eyebrow labels: hierarchy comes from size and weight.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: theme.textTheme.titleLarge),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: theme.textTheme.bodyMedium),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
