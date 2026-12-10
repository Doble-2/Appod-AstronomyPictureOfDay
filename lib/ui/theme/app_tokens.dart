import 'package:flutter/material.dart';

/// Spectral Contemporary design tokens (`AppTokens`).
///
/// Predominantly neutral obsidian/paper architecture letting astronomy
/// photography radiate atmosphere while Astronomical Cobalt (`#82A0FF` dark /
/// `#2346D9` light) anchors identity, state, and temporal orientation.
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
    this.solarStart = const Color(0xFFC8D4EA),
    this.solarMid = const Color(0xFFF3F5FA),
    this.solarEnd = const Color(0xFF82A0FF),
  });

  static const dark = AppTokens(
    brightness: Brightness.dark,
    background: Color(0xFF090B10),
    surface: Color(0xFF131722),
    surfaceRaised: Color(0xFF1C2232),
    text: Color(0xFFF3F5FA),
    textMuted: Color(0xFFC2CAE0),
    textSubtle: Color(0xFF9AA4C0),
    border: Color(0x1AE8EEFF),
    hairlineHi: Color(0x3699B2FF),
    controlBorder: Color(0x3899B2FF),
    action: Color(0xFFF3F5FA),
    onAction: Color(0xFF090B10),
    actionSubtle: Color(0xFF1A223A),
    onActionSubtle: Color(0xFFF3F5FA),
    accentLabel: Color(0xFF82A0FF),
    focus: Color(0xFF6B8BFF),
    danger: Color(0xFFF08B8B),
    onDanger: Color(0xFF240A0B),
    success: Color(0xFF7ED6AD),
    onSuccess: Color(0xFF062117),
    scrim: Color(0xD1090B10),
    specular: Color(0x1CFFFFFF),
  );

  static const light = AppTokens(
    brightness: Brightness.light,
    background: Color(0xFFF6F8FC),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFEAEFF7),
    text: Color(0xFF10131C),
    textMuted: Color(0xFF3E4559),
    textSubtle: Color(0xFF515A72),
    border: Color(0x1810131C),
    hairlineHi: Color(0x382346D9),
    controlBorder: Color(0x2910131C),
    action: Color(0xFF2346D9),
    onAction: Color(0xFFFFFFFF),
    actionSubtle: Color(0xFFE9EEFC),
    onActionSubtle: Color(0xFF2346D9),
    accentLabel: Color(0xFF2346D9),
    focus: Color(0xFF2346D9),
    danger: Color(0xFFB42318),
    onDanger: Color(0xFFFFFFFF),
    success: Color(0xFF0F766E),
    onSuccess: Color(0xFFFFFFFF),
    scrim: Color(0xB3090B10),
    specular: Color(0xCCFFFFFF),
    solarStart: Color(0xFF6E7894),
    solarMid: Color(0xFF10131C),
    solarEnd: Color(0xFF2346D9),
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
