import 'package:flutter/widgets.dart';

/// Radii scale with surface size: small controls are crisp, large surfaces
/// (the flashcard, sheets) are soft. One radius on everything reads as a kit.
abstract final class AppRadius {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;

  static const borderXs = BorderRadius.all(Radius.circular(xs));
  static const borderSm = BorderRadius.all(Radius.circular(sm));
  static const borderMd = BorderRadius.all(Radius.circular(md));
  static const borderLg = BorderRadius.all(Radius.circular(lg));
  static const borderXl = BorderRadius.all(Radius.circular(xl));
  static const borderPill = BorderRadius.all(Radius.circular(pill));
}
