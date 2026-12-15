import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_motion.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';
import 'flash_page_transitions.dart';

/// Flashhh theme. Material 3 is the component foundation; the palette, type,
/// shapes and motion are Flashhh's own. Dark mode is designed, not inverted:
/// depth comes from surface lightness on an ink ground, not from shadows.
abstract final class AppTheme {
  /// Kept for anything that still needs the brand colour as a seed.
  static const seed = FlashPalette.teal600;

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ColorScheme _scheme(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const ColorScheme(
        brightness: Brightness.dark,
        primary: FlashPalette.teal300,
        onPrimary: Color(0xFF00382F),
        primaryContainer: Color(0xFF0E4A41),
        onPrimaryContainer: FlashPalette.teal100,
        secondary: Color(0xFFB2A5FF),
        onSecondary: Color(0xFF241A66),
        secondaryContainer: Color(0xFF2E2766),
        onSecondaryContainer: Color(0xFFE4DFFF),
        tertiary: FlashPalette.spark,
        onTertiary: Color(0xFF2A1800),
        tertiaryContainer: Color(0xFF4A3000),
        onTertiaryContainer: Color(0xFFFFDDB0),
        error: FlashPalette.errorDark,
        onError: Color(0xFF690005),
        errorContainer: Color(0xFF5C1712),
        onErrorContainer: Color(0xFFFFDAD6),
        surface: FlashPalette.ink950,
        onSurface: FlashPalette.textDark,
        onSurfaceVariant: FlashPalette.textMutedDark,
        surfaceContainerLowest: Color(0xFF070F11),
        surfaceContainerLow: FlashPalette.ink900,
        surfaceContainer: FlashPalette.ink850,
        surfaceContainerHigh: FlashPalette.ink800,
        surfaceContainerHighest: FlashPalette.ink750,
        outline: FlashPalette.ink600,
        outlineVariant: FlashPalette.ink750,
        inverseSurface: FlashPalette.textDark,
        onInverseSurface: FlashPalette.ink900,
        inversePrimary: FlashPalette.teal600,
        shadow: Colors.black,
        scrim: Colors.black,
        surfaceTint: Colors.transparent,
      );
    }
    return const ColorScheme(
      brightness: Brightness.light,
      primary: FlashPalette.teal600,
      onPrimary: Colors.white,
      primaryContainer: FlashPalette.teal100,
      onPrimaryContainer: FlashPalette.teal900,
      secondary: Color(0xFF6A55D8),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFE8E3FF),
      onSecondaryContainer: Color(0xFF241A66),
      tertiary: FlashPalette.sparkDeep,
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFFFFE6C2),
      onTertiaryContainer: Color(0xFF3A2400),
      error: FlashPalette.errorLight,
      onError: Colors.white,
      errorContainer: Color(0xFFFCE3E0),
      onErrorContainer: Color(0xFF5C1712),
      surface: FlashPalette.paper50,
      onSurface: FlashPalette.textLight,
      onSurfaceVariant: FlashPalette.textMutedLight,
      surfaceContainerLowest: FlashPalette.paper0,
      surfaceContainerLow: FlashPalette.paper0,
      surfaceContainer: FlashPalette.paper100,
      surfaceContainerHigh: Color(0xFFE4EAE9),
      surfaceContainerHighest: FlashPalette.paper200,
      outline: Color(0xFF8FA3A6),
      outlineVariant: FlashPalette.paper200,
      inverseSurface: FlashPalette.ink850,
      onInverseSurface: FlashPalette.textDark,
      inversePrimary: FlashPalette.teal300,
      shadow: Color(0xFF0B2A26),
      scrim: Color(0xFF0B1A1C),
      surfaceTint: Colors.transparent,
    );
  }

  static ThemeData _build(Brightness brightness) {
    final scheme = _scheme(brightness);
    final flash = brightness == Brightness.dark
        ? FlashhhColors.dark
        : FlashhhColors.light;
    final text = AppTypography.textTheme(
      scheme.onSurface,
      scheme.onSurfaceVariant,
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: AppRadius.borderMd,
      borderSide: BorderSide(color: flash.hairline),
    );
    const buttonShape = RoundedRectangleBorder(
      borderRadius: AppRadius.borderMd,
    );
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.mdl,
      vertical: AppSpacing.smd,
    );
    // Hover/press overlays are kept faint: press feedback is carried by the
    // scale in Pressable, not by a Material ink splash.
    WidgetStateProperty<Color?> overlay(Color base) =>
        WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return base.withValues(alpha: 0.12);
          }
          if (states.contains(WidgetState.focused)) {
            return base.withValues(alpha: 0.12);
          }
          if (states.contains(WidgetState.hovered)) {
            return base.withValues(alpha: 0.06);
          }
          return null;
        });

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      extensions: [flash],
      fontFamily: AppTypography.body,
      textTheme: text,
      primaryTextTheme: text,
      scaffoldBackgroundColor: flash.canvas,
      canvasColor: flash.canvas,
      splashFactory: InkSparkle.constantTurbulenceSeedSplashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      dividerTheme: DividerThemeData(color: flash.hairline, thickness: 1),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: FlashPageTransitionsBuilder(),
          TargetPlatform.linux: FlashPageTransitionsBuilder(),
          TargetPlatform.windows: FlashPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FlashPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: flash.canvas,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: AppSpacing.md,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: flash.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: BorderSide(color: flash.hairline),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      listTileTheme: ListTileThemeData(
        minTileHeight: 56,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
        iconColor: scheme.onSurfaceVariant,
        titleTextStyle: text.titleSmall?.copyWith(fontSize: 15),
        subtitleTextStyle: text.bodyMedium,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: flash.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderXl),
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyLarge?.copyWith(color: flash.textMuted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: flash.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: flash.surfaceRaised,
        showDragHandle: true,
        dragHandleColor: flash.hairline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: scheme.inversePrimary,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: AppRadius.borderSm,
        ),
        textStyle: text.labelMedium?.copyWith(color: scheme.onInverseSurface),
        waitDuration: const Duration(milliseconds: 400),
        exitDuration: Duration.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: flash.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        disabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        labelStyle: text.bodyLarge?.copyWith(color: flash.textMuted),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) {
          return text.labelLarge!.copyWith(
            color: states.contains(WidgetState.error)
                ? scheme.error
                : states.contains(WidgetState.focused)
                ? scheme.primary
                : flash.textMuted,
          );
        }),
        hintStyle: text.bodyLarge?.copyWith(
          color: flash.textMuted.withValues(alpha: 0.7),
        ),
        prefixIconColor: flash.textMuted,
        suffixIconColor: flash.textMuted,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: text.labelLarge,
          elevation: 0,
          animationDuration: AppMotion.micro,
        ).copyWith(overlayColor: overlay(scheme.onPrimary)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: buttonPadding,
          shape: buttonShape,
          foregroundColor: scheme.onSurface,
          backgroundColor: flash.surface,
          side: BorderSide(color: flash.hairline, width: 1.2),
          textStyle: text.labelLarge,
          animationDuration: AppMotion.micro,
        ).copyWith(overlayColor: overlay(scheme.onSurface)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: buttonShape,
          textStyle: text.labelLarge,
        ).copyWith(overlayColor: overlay(scheme.primary)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: scheme.onSurface,
          shape: buttonShape,
        ).copyWith(overlayColor: overlay(scheme.onSurface)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 1,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
        extendedTextStyle: text.labelLarge,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: flash.surface,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: flash.hairline),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderPill),
        labelStyle: text.labelMedium?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: text.labelMedium?.copyWith(
          color: scheme.onPrimaryContainer,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: flash.surface,
          selectedBackgroundColor: scheme.primaryContainer,
          selectedForegroundColor: scheme.onPrimaryContainer,
          side: BorderSide(color: flash.hairline),
          textStyle: text.labelMedium,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : flash.hairline,
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : flash.surfaceSunken,
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: scheme.primary,
        inactiveTrackColor: flash.surfaceSunken,
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: 0.12),
        valueIndicatorColor: scheme.inverseSurface,
        valueIndicatorTextStyle: text.labelMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        showValueIndicator: ShowValueIndicator.onDrag,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: flash.surfaceSunken,
        circularTrackColor: Colors.transparent,
        linearMinHeight: 6,
        borderRadius: AppRadius.borderPill,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: flash.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: flash.shadow.withValues(alpha: 0.3),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderMd,
          side: BorderSide(color: flash.hairline),
        ),
        textStyle: text.bodyLarge,
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(flash.surfaceRaised),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppRadius.borderMd,
              side: BorderSide(color: flash.hairline),
            ),
          ),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(flash.surfaceRaised),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderXs),
        side: BorderSide(color: scheme.outline, width: 1.5),
      ),
      focusColor: scheme.primary.withValues(alpha: 0.14),
      hoverColor: scheme.onSurface.withValues(alpha: 0.04),
      highlightColor: Colors.transparent,
    );
  }
}
