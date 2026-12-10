import 'package:flutter/material.dart';
import 'package:nasa_apod/ui/theme/app_motion.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';

/// Appod V5 Spectral Contemporary theme system:
/// Unified Geist display + UI typography (`tabularFigures` for archival precision),
/// Luminous Ink / Deep Cobalt actions, and refined architectural geometry.
class AppTheme {
  static const fontDisplay = 'Geist';
  static const fontUI = 'Geist';
  static const fontEditorial = 'Geist';
  static const fontMono = 'Geist';

  // Spacing scale (4 / 8 / 12 / 16 / 24 / 32 / 48 / 64)
  static const space4 = 4.0;
  static const space8 = 8.0;
  static const space12 = 12.0;
  static const space16 = 16.0;
  static const space24 = 24.0;
  static const space32 = 32.0;
  static const space48 = 48.0;
  static const space64 = 64.0;

  // Spectral Contemporary radii: sharp optical plates (3px), crisp UI controls (9px)
  static const radiusHero = 3.0;
  static const radius = 3.0;
  static const radiusControl = 9.0;
  static const radiusSheet = 14.0;
  static const radiusMark = 3.0;
  static const radiusPill = 999.0;

  // Motion durations synchronized with Orbital Continuity
  static const motionFast = AppMotion.micro;
  static const motionNormal = AppMotion.control;
  static const motionExpressive = AppMotion.layout;

  /// Same-width digits so dates and counts do not shift.
  static const tabular = [FontFeature.tabularFigures()];

  /// Crisp proportional tabular UI metadata style (retires legacy fixed-width courier look).
  static TextStyle monoStyle(
    BuildContext context, {
    double size = 11.5,
    Color? color,
    FontWeight weight = FontWeight.w500,
    double letterSpacing = 0.25,
  }) {
    final tokens = context.tokens;
    return TextStyle(
      fontFamily: fontUI,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: 1.3,
      fontFeatures: tabular,
      color: color ?? tokens.textMuted,
    );
  }

  /// Contemporary Geist display headline for complete titles.
  static TextStyle editorialDisplay(
    BuildContext context, {
    double size = 44,
    Color? color,
    double height = 1.06,
    bool italic = false,
  }) {
    final tokens = context.tokens;
    return TextStyle(
      fontFamily: fontDisplay,
      fontStyle: italic ? FontStyle.italic : FontStyle.normal,
      fontWeight: FontWeight.w600,
      fontSize: size,
      height: height,
      letterSpacing: -0.028 * size,
      color: color ?? tokens.text,
    );
  }

  /// Contemporary Geist secondary heading (retires antique serif italic emphasis).
  static TextStyle editorialItalic(
    BuildContext context, {
    double size = 28,
    Color? color,
    double height = 1.12,
  }) {
    final tokens = context.tokens;
    return TextStyle(
      fontFamily: fontDisplay,
      fontStyle: FontStyle.normal,
      fontWeight: FontWeight.w600,
      fontSize: size,
      height: height,
      letterSpacing: -0.025 * size,
      color: color ?? tokens.text,
    );
  }

  /// Renders the complete heading cleanly in [baseStyle] without random
  /// single-word italic swaps. Retained for smooth component evolution.
  static TextSpan hybridHeadlineSpan(
    BuildContext context, {
    required String text,
    required TextStyle baseStyle,
    String? accentWord,
    bool accentColor = false,
  }) {
    return TextSpan(text: text.trim(), style: baseStyle);
  }

  static final dark = _build(AppTokens.dark);
  static final light = _build(AppTokens.light);

  static ThemeData _build(AppTokens tokens) {
    final scheme = ColorScheme(
      brightness: tokens.brightness,
      primary: tokens.action,
      onPrimary: tokens.onAction,
      primaryContainer: tokens.actionSubtle,
      onPrimaryContainer: tokens.onActionSubtle,
      secondary: tokens.accentLabel,
      onSecondary: tokens.actionSubtle,
      error: tokens.danger,
      onError: tokens.onDanger,
      surface: tokens.background,
      onSurface: tokens.text,
      onSurfaceVariant: tokens.textMuted,
      surfaceContainer: tokens.surface,
      surfaceContainerHighest: tokens.surfaceRaised,
      outline: tokens.controlBorder,
      outlineVariant: tokens.border,
    );

    final on = tokens.text;
    final dim = tokens.textMuted;
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusControl),
    );

    final textTheme = TextTheme(
      displayLarge: TextStyle(
        fontFamily: fontDisplay,
        fontWeight: FontWeight.w600,
        fontSize: 56,
        height: 1.04,
        letterSpacing: -1.6,
        color: on,
      ),
      displayMedium: TextStyle(
        fontFamily: fontDisplay,
        fontWeight: FontWeight.w600,
        fontSize: 44,
        height: 1.05,
        letterSpacing: -1.25,
        color: on,
      ),
      displaySmall: TextStyle(
        fontFamily: fontDisplay,
        fontWeight: FontWeight.w600,
        fontSize: 38,
        height: 1.06,
        letterSpacing: -1.05,
        color: on,
      ),
      headlineLarge: TextStyle(
        fontFamily: fontDisplay,
        fontWeight: FontWeight.w600,
        fontSize: 32,
        height: 1.08,
        letterSpacing: -0.9,
        color: on,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontDisplay,
        fontWeight: FontWeight.w600,
        fontSize: 28,
        height: 1.09,
        letterSpacing: -0.75,
        color: on,
      ),
      headlineSmall: TextStyle(
        fontFamily: fontDisplay,
        fontWeight: FontWeight.w600,
        fontSize: 22,
        height: 1.15,
        letterSpacing: -0.5,
        color: on,
      ),
      titleLarge: TextStyle(
        fontFamily: fontUI,
        fontWeight: FontWeight.w600,
        fontSize: 19,
        height: 1.24,
        letterSpacing: -0.25,
        color: on,
      ),
      titleMedium: TextStyle(
        fontFamily: fontUI,
        fontWeight: FontWeight.w600,
        fontSize: 15,
        height: 1.35,
        color: on,
      ),
      titleSmall: TextStyle(
        fontFamily: fontUI,
        fontWeight: FontWeight.w600,
        fontSize: 13.5,
        height: 1.30,
        color: on,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontUI,
        fontWeight: FontWeight.w400,
        fontSize: 16,
        height: 1.72,
        color: on.withValues(alpha: 0.90),
      ),
      bodyMedium: TextStyle(
        fontFamily: fontUI,
        fontWeight: FontWeight.w400,
        fontSize: 14,
        height: 1.55,
        color: dim,
      ),
      bodySmall: TextStyle(
        fontFamily: fontUI,
        fontWeight: FontWeight.w400,
        fontSize: 12.5,
        height: 1.48,
        color: dim,
      ),
      labelLarge: TextStyle(
        fontFamily: fontUI,
        fontWeight: FontWeight.w600,
        fontSize: 13.5,
        letterSpacing: 0.05,
        color: on,
      ),
      labelMedium: TextStyle(
        fontFamily: fontUI,
        fontWeight: FontWeight.w500,
        fontSize: 12,
        letterSpacing: 0.25,
        fontFeatures: tabular,
        color: dim,
      ),
      labelSmall: TextStyle(
        fontFamily: fontUI,
        fontWeight: FontWeight.w500,
        fontSize: 11,
        height: 1.3,
        letterSpacing: 0.35,
        fontFeatures: tabular,
        color: dim,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      visualDensity: VisualDensity.standard,
      colorScheme: scheme,
      extensions: [tokens],
      fontFamily: fontUI,
      textTheme: textTheme,
      scaffoldBackgroundColor: tokens.background,
      splashFactory: InkRipple.splashFactory,
      splashColor: on.withValues(alpha: 0.05),
      highlightColor: on.withValues(alpha: 0.03),
      hoverColor: on.withValues(alpha: 0.04),
      focusColor: tokens.focus.withValues(alpha: 0.18),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: tokens.action,
        selectionColor: tokens.action.withValues(alpha: 0.25),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 500),
        textStyle: TextStyle(
          color: tokens.background,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          fontFamily: fontMono,
        ),
        decoration: BoxDecoration(
          color: on,
          borderRadius: BorderRadius.circular(radiusMark),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(5),
        radius: const Radius.circular(radiusMark),
        thumbColor: WidgetStatePropertyAll(on.withValues(alpha: 0.22)),
      ),
      dividerColor: tokens.border,
      dividerTheme: DividerThemeData(color: tokens.border, space: 1, thickness: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: on,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      // Luminous Ink in Dark / Astronomical Cobalt in Light CTA authority
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.action,
          foregroundColor: tokens.onAction,
          shape: controlShape,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: fontUI,
            fontWeight: FontWeight.w600,
            fontSize: 14,
            letterSpacing: 0.05,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: controlShape,
          foregroundColor: on,
          backgroundColor: Colors.transparent,
          side: BorderSide(color: tokens.hairlineHi),
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(
            fontFamily: fontUI,
            fontWeight: FontWeight.w500,
            fontSize: 13.5,
            letterSpacing: 0.05,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: on,
          shape: controlShape,
          minimumSize: const Size(44, 44),
          textStyle: const TextStyle(
            fontFamily: fontUI,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: on,
          shape: controlShape,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(controlShape),
          minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
          side: WidgetStatePropertyAll(BorderSide(color: tokens.border)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return tokens.surfaceRaised;
            return tokens.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return on;
            return dim;
          }),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surface,
        labelStyle: TextStyle(color: dim, fontFamily: fontUI, fontSize: 13.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: tokens.hairlineHi),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: tokens.focus, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: tokens.danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusControl),
          borderSide: BorderSide(color: tokens.danger, width: 2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusControl)),
        ),
        backgroundColor: tokens.surfaceRaised,
        contentTextStyle: TextStyle(color: on, fontFamily: fontUI, fontSize: 13.5),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSheet),
          side: BorderSide(color: tokens.hairlineHi),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSheet)),
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: tokens.surface,
        headerForegroundColor: on,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: tokens.action),
    );
  }
}
