import 'package:flutter/material.dart';

/// Motion identity: Orbital Continuity.
///
/// Motion expresses spatial continuity, chronological progression, and
/// observatory calm without bouncy cartoon overshoots.
class AppMotion {
  AppMotion._();

  static const micro = Duration(milliseconds: 140);
  static const control = Duration(milliseconds: 200);
  static const layout = Duration(milliseconds: 380);
  static const immersive = Duration(milliseconds: 580);
  static const atmosphere = Duration(milliseconds: 650);

  static const orbitalCurve = Cubic(0.22, 1.0, 0.36, 1.0);
  static const settleCurve = Curves.easeOutCubic;

  /// Returns [Duration.zero] when reduced motion is enabled in the OS.
  static Duration duration(BuildContext context, Duration normal) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return reduce ? Duration.zero : normal;
  }
}
