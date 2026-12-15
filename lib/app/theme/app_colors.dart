import 'package:flutter/material.dart';

import '../../features/study/domain/study_models.dart';

/// Raw Flashhh palette. Screens never read these directly: they go through
/// [ColorScheme] or [FlashhhColors] so light and dark stay in step.
///
/// The identity is "ink and signal": a deep blue-green ink, a precise teal
/// that carries the brand, and a warm spark reserved for genuine progress
/// (streaks, celebrations). Grades get their own hues so recall reads at a
/// glance without implying that a hard card is a failure.
abstract final class FlashPalette {
  // Brand teal, evolved from the original #1F6B5A.
  static const teal50 = Color(0xFFE6F6F1);
  static const teal100 = Color(0xFFC9EDE3);
  static const teal300 = Color(0xFF6FD6BD);
  static const teal400 = Color(0xFF3FC2A4);
  static const teal600 = Color(0xFF0E7C6B);
  static const teal700 = Color(0xFF0A6457);
  static const teal900 = Color(0xFF053A33);

  // Ink: the dark ground and the light-mode text colour.
  static const ink950 = Color(0xFF091214);
  static const ink900 = Color(0xFF0D181B);
  static const ink850 = Color(0xFF122024);
  static const ink800 = Color(0xFF17282C);
  static const ink750 = Color(0xFF1D3135);
  static const ink700 = Color(0xFF263D42);
  static const ink600 = Color(0xFF3A5459);
  static const ink400 = Color(0xFF7D9599);
  static const ink300 = Color(0xFFA6B9BC);
  static const ink100 = Color(0xFFDCE6E5);

  // Paper: cool light grounds (deliberately not cream).
  static const paper0 = Color(0xFFFFFFFF);
  static const paper50 = Color(0xFFF4F7F6);
  static const paper100 = Color(0xFFEBF0EF);
  static const paper200 = Color(0xFFDDE5E4);

  static const textLight = Color(0xFF10262A);
  static const textMutedLight = Color(0xFF4D6468);
  static const textDark = Color(0xFFE4EFED);
  static const textMutedDark = Color(0xFF94ABAE);

  // Spark: warm signal for streaks and celebrations only.
  static const spark = Color(0xFFF5A524);
  static const sparkDeep = Color(0xFFB86E00);

  // Grade hues (light, dark).
  static const againLight = Color(0xFFC8463E);
  static const againDark = Color(0xFFFF8E84);
  static const hardLight = Color(0xFFA96500);
  static const hardDark = Color(0xFFF4B860);
  static const goodLight = Color(0xFF0E7C6B);
  static const goodDark = Color(0xFF5ED3B8);
  static const easyLight = Color(0xFF3A62C9);
  static const easyDark = Color(0xFF93B2FF);

  static const errorLight = Color(0xFFB3261E);
  static const errorDark = Color(0xFFFFB4AB);
}

/// Deck identity hues. A deck keeps its hue for life, derived from its id,
/// so no schema change is needed and the colour is stable across devices.
final class DeckHue {
  const DeckHue(this.name, this.light, this.dark);

  final String name;
  final Color light;
  final Color dark;

  Color resolve(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  static const all = <DeckHue>[
    DeckHue('teal', Color(0xFF0E7C6B), Color(0xFF5ED3B8)),
    DeckHue('violet', Color(0xFF6A55D8), Color(0xFFB2A5FF)),
    DeckHue('amber', Color(0xFFA66300), Color(0xFFF2B866)),
    DeckHue('coral', Color(0xFFC04A3C), Color(0xFFFF9C8C)),
    DeckHue('sky', Color(0xFF2770B5), Color(0xFF8CC6FF)),
    DeckHue('moss', Color(0xFF4E7D25), Color(0xFFADDB7E)),
    DeckHue('rose', Color(0xFFB33F78), Color(0xFFFF9CCB)),
    DeckHue('slate', Color(0xFF4A5D85), Color(0xFFAFC0E6)),
  ];

  /// Stable FNV-1a hash of the id, so the same deck is the same colour on
  /// every run and every platform (String.hashCode is not guaranteed stable).
  static DeckHue forId(String id) {
    var hash = 0x811c9dc5;
    for (final unit in id.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return all[hash % all.length];
  }
}

/// Semantic colour tokens that Material's [ColorScheme] has no slot for.
@immutable
final class FlashhhColors extends ThemeExtension<FlashhhColors> {
  const FlashhhColors({
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.hairline,
    required this.textPrimary,
    required this.textMuted,
    required this.spark,
    required this.onSpark,
    required this.again,
    required this.hard,
    required this.good,
    required this.easy,
    required this.success,
    required this.heatmap,
    required this.cardFace,
    required this.cardFaceRevealed,
    required this.onCardFaceRevealed,
    required this.shadow,
  });

  /// Page background.
  final Color canvas;

  /// Default container surface.
  final Color surface;

  /// Surfaces that sit above others (sheets, the active flashcard).
  final Color surfaceRaised;

  /// Wells and tracks (progress tracks, empty heatmap cells).
  final Color surfaceSunken;

  /// 1px separators and outlines.
  final Color hairline;
  final Color textPrimary;
  final Color textMuted;
  final Color spark;
  final Color onSpark;
  final Color again;
  final Color hard;
  final Color good;
  final Color easy;
  final Color success;

  /// Five steps, empty to most active.
  final List<Color> heatmap;

  /// Question face of a flashcard.
  final Color cardFace;

  /// Answer face of a flashcard.
  final Color cardFaceRevealed;
  final Color onCardFaceRevealed;
  final Color shadow;

  Color grade(RecallGrade grade) => switch (grade) {
    RecallGrade.again => again,
    RecallGrade.hard => hard,
    RecallGrade.good => good,
    RecallGrade.easy => easy,
  };

  static FlashhhColors of(BuildContext context) =>
      Theme.of(context).extension<FlashhhColors>()!;

  static const light = FlashhhColors(
    canvas: FlashPalette.paper50,
    surface: FlashPalette.paper0,
    surfaceRaised: FlashPalette.paper0,
    surfaceSunken: FlashPalette.paper100,
    hairline: FlashPalette.paper200,
    textPrimary: FlashPalette.textLight,
    textMuted: FlashPalette.textMutedLight,
    spark: FlashPalette.spark,
    onSpark: Color(0xFF2A1800),
    again: FlashPalette.againLight,
    hard: FlashPalette.hardLight,
    good: FlashPalette.goodLight,
    easy: FlashPalette.easyLight,
    success: FlashPalette.teal600,
    heatmap: [
      Color(0xFFE3EAE9),
      Color(0xFFB4E3D6),
      Color(0xFF6FCBB3),
      Color(0xFF239C83),
      Color(0xFF0A6457),
    ],
    cardFace: FlashPalette.paper0,
    cardFaceRevealed: Color(0xFF0B5F53),
    onCardFaceRevealed: Color(0xFFEFFBF7),
    shadow: Color(0xFF0B2A26),
  );

  static const dark = FlashhhColors(
    canvas: FlashPalette.ink950,
    surface: FlashPalette.ink900,
    surfaceRaised: FlashPalette.ink850,
    surfaceSunken: FlashPalette.ink800,
    hairline: FlashPalette.ink750,
    textPrimary: FlashPalette.textDark,
    textMuted: FlashPalette.textMutedDark,
    spark: FlashPalette.spark,
    onSpark: Color(0xFF2A1800),
    again: FlashPalette.againDark,
    hard: FlashPalette.hardDark,
    good: FlashPalette.goodDark,
    easy: FlashPalette.easyDark,
    success: FlashPalette.teal300,
    heatmap: [
      Color(0xFF16262A),
      Color(0xFF15433C),
      Color(0xFF1C6F60),
      Color(0xFF34A88D),
      Color(0xFF7FE3C9),
    ],
    cardFace: Color(0xFF1A2C30),
    cardFaceRevealed: Color(0xFF0F5A4E),
    onCardFaceRevealed: Color(0xFFE9FBF6),
    shadow: Color(0xFF000000),
  );

  @override
  FlashhhColors copyWith() => this;

  @override
  FlashhhColors lerp(FlashhhColors? other, double t) {
    if (other == null) {
      return this;
    }
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return FlashhhColors(
      canvas: c(canvas, other.canvas),
      surface: c(surface, other.surface),
      surfaceRaised: c(surfaceRaised, other.surfaceRaised),
      surfaceSunken: c(surfaceSunken, other.surfaceSunken),
      hairline: c(hairline, other.hairline),
      textPrimary: c(textPrimary, other.textPrimary),
      textMuted: c(textMuted, other.textMuted),
      spark: c(spark, other.spark),
      onSpark: c(onSpark, other.onSpark),
      again: c(again, other.again),
      hard: c(hard, other.hard),
      good: c(good, other.good),
      easy: c(easy, other.easy),
      success: c(success, other.success),
      heatmap: [
        for (var i = 0; i < heatmap.length; i++)
          c(heatmap[i], other.heatmap[i]),
      ],
      cardFace: c(cardFace, other.cardFace),
      cardFaceRevealed: c(cardFaceRevealed, other.cardFaceRevealed),
      onCardFaceRevealed: c(onCardFaceRevealed, other.onCardFaceRevealed),
      shadow: c(shadow, other.shadow),
    );
  }
}

/// Elevation as layered, tinted shadows. Dark mode leans on surface
/// lightness for depth and keeps shadows short and dense.
abstract final class AppShadows {
  static List<BoxShadow> level(BuildContext context, int level) {
    final colors = FlashhhColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = colors.shadow;
    return switch (level) {
      0 => const [],
      1 => [
        BoxShadow(
          color: base.withValues(alpha: dark ? 0.35 : 0.05),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
        BoxShadow(
          color: base.withValues(alpha: dark ? 0.25 : 0.06),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
      2 => [
        BoxShadow(
          color: base.withValues(alpha: dark ? 0.4 : 0.06),
          blurRadius: 3,
          offset: const Offset(0, 1),
        ),
        BoxShadow(
          color: base.withValues(alpha: dark ? 0.35 : 0.10),
          blurRadius: 28,
          offset: const Offset(0, 12),
        ),
      ],
      _ => [
        BoxShadow(
          color: base.withValues(alpha: dark ? 0.45 : 0.07),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: base.withValues(alpha: dark ? 0.45 : 0.16),
          blurRadius: 48,
          offset: const Offset(0, 24),
        ),
      ],
    };
  }
}
