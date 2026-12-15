/// 4-point spacing scale and layout breakpoints.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double smd = 12;
  static const double md = 16;
  static const double mdl = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double contentMaxWidth = 840;

  /// Reading measure for card content and long text.
  static const double readingMaxWidth = 620;

  /// Minimum touch target (WCAG 2.2 / platform guidance).
  static const double minTouch = 48;
}

abstract final class AppBreakpoints {
  static const double compact = 600;
  static const double medium = 840;
  static const double expanded = 1200;
}
