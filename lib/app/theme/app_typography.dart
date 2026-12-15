import 'package:flutter/material.dart';

/// Type system.
///
/// Bricolage Grotesque carries headings: an expressive grotesque with a
/// little ink-trap character, tightened as it grows. Figtree carries the
/// interface and long-form card content: geometric, open apertures and
/// calm at reading sizes. Both are bundled (OFL), so studying offline never
/// falls back to a different face.
abstract final class AppTypography {
  static const display = 'BricolageGrotesque';
  static const body = 'Figtree';

  /// Numbers that change in place (counts, timers) must not jitter.
  static const tabular = [FontFeature.tabularFigures()];

  static TextTheme textTheme(Color primary, Color muted) {
    TextStyle d(double size, FontWeight weight, double height, double track) =>
        TextStyle(
          fontFamily: display,
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: size * track,
          color: primary,
        );
    TextStyle b(
      double size,
      FontWeight weight,
      double height, [
      double track = 0,
      Color? color,
    ]) => TextStyle(
      fontFamily: body,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: track,
      color: color ?? primary,
    );
    return TextTheme(
      displayLarge: d(56, FontWeight.w800, 1.0, -0.035),
      displayMedium: d(44, FontWeight.w800, 1.04, -0.03),
      displaySmall: d(36, FontWeight.w700, 1.08, -0.025),
      headlineLarge: d(30, FontWeight.w700, 1.12, -0.022),
      headlineMedium: d(26, FontWeight.w700, 1.15, -0.02),
      headlineSmall: d(22, FontWeight.w700, 1.2, -0.015),
      titleLarge: d(19, FontWeight.w700, 1.25, -0.01),
      titleMedium: b(16, FontWeight.w600, 1.3, -0.1),
      titleSmall: b(14, FontWeight.w600, 1.3, -0.05),
      bodyLarge: b(16, FontWeight.w400, 1.5),
      bodyMedium: b(14.5, FontWeight.w400, 1.45, 0, muted),
      bodySmall: b(12.5, FontWeight.w500, 1.4, 0.1, muted),
      labelLarge: b(15, FontWeight.w600, 1.2, 0),
      labelMedium: b(13, FontWeight.w600, 1.2, 0.1),
      labelSmall: b(11.5, FontWeight.w600, 1.2, 0.3, muted),
    );
  }

  /// Flashcard content: generous size and leading for reading under
  /// concentration; shrinks for long technical answers.
  static TextStyle cardText(BuildContext context, int length, Color color) {
    final size = length > 320
        ? 17.0
        : length > 180
        ? 19.0
        : length > 90
        ? 22.0
        : 26.0;
    return TextStyle(
      fontFamily: length > 90 ? body : display,
      fontSize: size,
      fontWeight: length > 90 ? FontWeight.w500 : FontWeight.w700,
      height: length > 90 ? 1.5 : 1.22,
      letterSpacing: length > 90 ? 0 : -0.3,
      color: color,
    );
  }
}
