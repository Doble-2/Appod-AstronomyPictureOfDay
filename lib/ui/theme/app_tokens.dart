import 'package:flutter/material.dart';

/// Celestial Monograph design tokens (`AppTokens` V6).
///
/// Palomar Darkroom obsidian (`#050608`) with warm silver-gelatin bone (`#F4F1EA`)
/// in Dark mode, and Warm Museum Cotton Paper (`#F3EFE6`) with Carbon Ink
/// (`#111113`) in Light mode — reserving Celestial/Klein Cobalt (`#8AA8FF` /
/// `#1B3EC7`) strictly for orbital meridian needles, telemetry dots, and focus.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color text;
  final Color textMuted;
  final Color textSubtle;
  final Color border;
  final Color hairlineHi;
  final Color controlBorder;
  final Color action;
  final Color onAction;
  final Color actionSubtle;
  final Color onActionSubtle;
  final Color accentLabel;
  final Color focus;
  final Color danger;
  final Color onDanger;
  final Color success;
  final Color onSuccess;
  final Color scrim;
  final Color specular;
  final Color solarStart;
  final Color solarMid;
  final Color solarEnd;

  const AppTokens({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.text,
    required this.textMuted,
    required this.textSubtle,
    required this.border,
    required this.hairlineHi,
    required this.controlBorder,
    required this.action,
    required this.onAction,
    required this.actionSubtle,
    required this.onActionSubtle,
    required this.accentLabel,
    required this.focus,
    required this.danger,
    required this.onDanger,
    required this.success,
    required this.onSuccess,
    required this.scrim,
    required this.specular,
    this.solarStart = const Color(0xFFB8C4DC),
    this.solarMid = const Color(0xFFF4F1EA),
    this.solarEnd = const Color(0xFF8AA8FF),
  });

  static const dark = AppTokens(
    brightness: Brightness.dark,
    background: Color(0xFF050608),
    surface: Color(0xFF0C0E13),
    surfaceRaised: Color(0xFF151923),
    text: Color(0xFFF4F1EA),
    textMuted: Color(0xFFB5B2AA),
    textSubtle: Color(0xFF8C8A84),
    border: Color(0x1CF4F1EA),
    hairlineHi: Color(0x42F4F1EA),
    controlBorder: Color(0x389BB2FF),
    action: Color(0xFFF4F1EA),
    onAction: Color(0xFF050608),
    actionSubtle: Color(0xFF141B30),
    onActionSubtle: Color(0xFFF4F1EA),
    accentLabel: Color(0xFF8AA8FF),
    focus: Color(0xFF8AA8FF),
    danger: Color(0xFFF28B82),
    onDanger: Color(0xFF210708),
    success: Color(0xFF7AD8AE),
    onSuccess: Color(0xFF062016),
    scrim: Color(0xD9050608),
    specular: Color(0x1FF4F1EA),
  );

  static const light = AppTokens(
    brightness: Brightness.light,
    background: Color(0xFFF3EFE6),
    surface: Color(0xFFFAF8F2),
    surfaceRaised: Color(0xFFE9E4D8),
    text: Color(0xFF111113),
    textMuted: Color(0xFF47464A),
    textSubtle: Color(0xFF5D5C61),
    border: Color(0x1F111113),
    hairlineHi: Color(0x47111113),
    controlBorder: Color(0x38111113),
    action: Color(0xFF111113),
    onAction: Color(0xFFF3EFE6),
    actionSubtle: Color(0xFFE4E8F6),
    onActionSubtle: Color(0xFF1B3EC7),
    accentLabel: Color(0xFF1B3EC7),
    focus: Color(0xFF1B3EC7),
    danger: Color(0xFFB42318),
    onDanger: Color(0xFFFFFFFF),
    success: Color(0xFF0F766E),
    onSuccess: Color(0xFFFFFFFF),
    scrim: Color(0xBF050608),
    specular: Color(0xCCFFFFFF),
    solarStart: Color(0xFF6B6E78),
    solarMid: Color(0xFF111113),
    solarEnd: Color(0xFF1B3EC7),
  );

  LinearGradient get solarGradient => LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [solarStart, solarMid, solarEnd],
        stops: const [0.0, 0.52, 1.0],
      );

  @override
  AppTokens copyWith({
    Brightness? brightness,
    Color? background,
    Color? surface,
    Color? surfaceRaised,
    Color? text,
    Color? textMuted,
    Color? textSubtle,
    Color? border,
    Color? hairlineHi,
    Color? controlBorder,
    Color? action,
    Color? onAction,
    Color? actionSubtle,
    Color? onActionSubtle,
    Color? accentLabel,
    Color? focus,
    Color? danger,
    Color? onDanger,
    Color? success,
    Color? onSuccess,
    Color? scrim,
    Color? specular,
    Color? solarStart,
    Color? solarMid,
    Color? solarEnd,
  }) {
    return AppTokens(
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      textSubtle: textSubtle ?? this.textSubtle,
      border: border ?? this.border,
      hairlineHi: hairlineHi ?? this.hairlineHi,
      controlBorder: controlBorder ?? this.controlBorder,
      action: action ?? this.action,
      onAction: onAction ?? this.onAction,
      actionSubtle: actionSubtle ?? this.actionSubtle,
      onActionSubtle: onActionSubtle ?? this.onActionSubtle,
      accentLabel: accentLabel ?? this.accentLabel,
      focus: focus ?? this.focus,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      scrim: scrim ?? this.scrim,
      specular: specular ?? this.specular,
      solarStart: solarStart ?? this.solarStart,
      solarMid: solarMid ?? this.solarMid,
      solarEnd: solarEnd ?? this.solarEnd,
    );
  }

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      brightness: t < 0.5 ? brightness : other.brightness,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textSubtle: Color.lerp(textSubtle, other.textSubtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      hairlineHi: Color.lerp(hairlineHi, other.hairlineHi, t)!,
      controlBorder: Color.lerp(controlBorder, other.controlBorder, t)!,
      action: Color.lerp(action, other.action, t)!,
      onAction: Color.lerp(onAction, other.onAction, t)!,
      actionSubtle: Color.lerp(actionSubtle, other.actionSubtle, t)!,
      onActionSubtle: Color.lerp(onActionSubtle, other.onActionSubtle, t)!,
      accentLabel: Color.lerp(accentLabel, other.accentLabel, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      specular: Color.lerp(specular, other.specular, t)!,
      solarStart: Color.lerp(solarStart, other.solarStart, t)!,
      solarMid: Color.lerp(solarMid, other.solarMid, t)!,
      solarEnd: Color.lerp(solarEnd, other.solarEnd, t)!,
    );
  }
}

extension AppTokensContext on BuildContext {
  AppTokens get tokens =>
      Theme.of(this).extension<AppTokens>() ??
      (Theme.of(this).brightness == Brightness.light ? AppTokens.light : AppTokens.dark);
}
