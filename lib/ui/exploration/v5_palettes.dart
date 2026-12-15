import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Chromatic territory IDs mandated by Appod V5 section 07.
enum V5ChromaticTerritory {
  eventHorizon,
  ultraviolet,
  cryosphere,
  silverSpectrum,
  chromaticObservatory,
}

/// Complete surface, hierarchy, border, glass and chromatic token bundle for one
/// exploration territory and brightness mode.
class V5ColorPalette {
  final V5ChromaticTerritory territory;
  final String code;
  final String name;
  final Brightness brightness;
  final Color voidBg;
  final Color canvasBg;
  final Color surface;
  final Color elevated;
  final Color glassTint;
  final Color ink;
  final Color inkMuted;
  final Color inkSubtle;
  final Color accent;
  final Color accentSoft;
  final Color accentInk;
  final Color border;
  final Color borderStrong;
  final Color highlightEdge;
  final Color danger;
  final Color warning;
  final Color success;
  final bool allowDynamicAtmosphere;
  final double dynamicSurfaceWash;

  const V5ColorPalette({
    required this.territory,
    required this.code,
    required this.name,
    required this.brightness,
    required this.voidBg,
    required this.canvasBg,
    required this.surface,
    required this.elevated,
    required this.glassTint,
    required this.ink,
    required this.inkMuted,
    required this.inkSubtle,
    required this.accent,
    required this.accentSoft,
    required this.accentInk,
    required this.border,
    required this.borderStrong,
    required this.highlightEdge,
    this.danger = const Color(0xFFE05260),
    this.warning = const Color(0xFFE3A64B),
    this.success = const Color(0xFF3FB984),
    this.allowDynamicAtmosphere = false,
    this.dynamicSurfaceWash = 0.0,
  });

  static List<V5ChromaticTerritory> get all => V5ChromaticTerritory.values;

  static V5ColorPalette of(V5ChromaticTerritory t, Brightness b) {
    final isDark = b == Brightness.dark;
    return switch (t) {
      V5ChromaticTerritory.eventHorizon => isDark
          ? const V5ColorPalette(
              territory: V5ChromaticTerritory.eventHorizon,
              code: 'A',
              name: 'Event Horizon',
              brightness: Brightness.dark,
              voidBg: Color(0xFF07090E),
              canvasBg: Color(0xFF090B10),
              surface: Color(0xFF131722),
              elevated: Color(0xFF1C2333),
              glassTint: Color(0xB8141A28),
              ink: Color(0xFFF1F3FA),
              inkMuted: Color(0xFFB4BCD2),
              inkSubtle: Color(0xFF838CA6),
              accent: Color(0xFF88A1FF),
              accentSoft: Color(0x2888A1FF),
              accentInk: Color(0xFF07090F),
              border: Color(0x18D6E0FF),
              borderStrong: Color(0x369BB2FF),
              highlightEdge: Color(0x22FFFFFF),
              allowDynamicAtmosphere: true,
              dynamicSurfaceWash: 0.04,
            )
          : const V5ColorPalette(
              territory: V5ChromaticTerritory.eventHorizon,
              code: 'A',
              name: 'Event Horizon',
              brightness: Brightness.light,
              voidBg: Color(0xFFF2F5FA),
              canvasBg: Color(0xFFF6F8FC),
              surface: Color(0xFFFFFFFF),
              elevated: Color(0xFFE9EEF7),
              glassTint: Color(0xD9FFFFFF),
              ink: Color(0xFF0E1320),
              inkMuted: Color(0xFF424C66),
              inkSubtle: Color(0xFF5D6782),
              accent: Color(0xFF284AE0),
              accentSoft: Color(0x1A284AE0),
              accentInk: Color(0xFFFFFFFF),
              border: Color(0x170E1320),
              borderStrong: Color(0x38284AE0),
              highlightEdge: Color(0x99FFFFFF),
              danger: Color(0xFFC2303F),
              warning: Color(0xFFA66B12),
              success: Color(0xFF187E55),
              allowDynamicAtmosphere: true,
              dynamicSurfaceWash: 0.03,
            ),
      V5ChromaticTerritory.ultraviolet => isDark
          ? const V5ColorPalette(
              territory: V5ChromaticTerritory.ultraviolet,
              code: 'B',
              name: 'Ultraviolet',
              brightness: Brightness.dark,
              voidBg: Color(0xFF09070F),
              canvasBg: Color(0xFF0B0912),
              surface: Color(0xFF161322),
              elevated: Color(0xFF221D34),
              glassTint: Color(0xB8181427),
              ink: Color(0xFFF3EFFB),
              inkMuted: Color(0xFFBCB3D4),
              inkSubtle: Color(0xFF8B82A6),
              accent: Color(0xFFB3A3FF),
              accentSoft: Color(0x2AB3A3FF),
              accentInk: Color(0xFF0B0814),
              border: Color(0x1BE2D9FF),
              borderStrong: Color(0x3AB3A3FF),
              highlightEdge: Color(0x22FFFFFF),
              allowDynamicAtmosphere: true,
              dynamicSurfaceWash: 0.04,
            )
          : const V5ColorPalette(
              territory: V5ChromaticTerritory.ultraviolet,
              code: 'B',
              name: 'Ultraviolet',
              brightness: Brightness.light,
              voidBg: Color(0xFFF4F3FA),
              canvasBg: Color(0xFFF8F7FC),
              surface: Color(0xFFFFFFFF),
              elevated: Color(0xFFECE9F7),
              glassTint: Color(0xD9FFFFFF),
              ink: Color(0xFF130F21),
              inkMuted: Color(0xFF494366),
              inkSubtle: Color(0xFF635B82),
              accent: Color(0xFF563AE0),
              accentSoft: Color(0x18563AE0),
              accentInk: Color(0xFFFFFFFF),
              border: Color(0x17130F21),
              borderStrong: Color(0x36563AE0),
              highlightEdge: Color(0x99FFFFFF),
              danger: Color(0xFFC2303F),
              warning: Color(0xFFA66B12),
              success: Color(0xFF187E55),
              allowDynamicAtmosphere: true,
              dynamicSurfaceWash: 0.03,
            ),
      V5ChromaticTerritory.cryosphere => isDark
          ? const V5ColorPalette(
              territory: V5ChromaticTerritory.cryosphere,
              code: 'C',
              name: 'Cryosphere',
              brightness: Brightness.dark,
              voidBg: Color(0xFF070C0F),
              canvasBg: Color(0xFF090F13),
              surface: Color(0xFF131F26),
              elevated: Color(0xFF1C2C35),
              glassTint: Color(0xBA122027),
              ink: Color(0xFFEBF4F5),
              inkMuted: Color(0xFFAEC4C8),
              inkSubtle: Color(0xFF7B959A),
              accent: Color(0xFF83DFDE),
              accentSoft: Color(0x2483DFDE),
              accentInk: Color(0xFF061114),
              border: Color(0x18D6F3F5),
              borderStrong: Color(0x3883DFDE),
              highlightEdge: Color(0x20FFFFFF),
              allowDynamicAtmosphere: true,
              dynamicSurfaceWash: 0.04,
            )
          : const V5ColorPalette(
              territory: V5ChromaticTerritory.cryosphere,
              code: 'C',
              name: 'Cryosphere',
              brightness: Brightness.light,
              voidBg: Color(0xFFF1F7F8),
              canvasBg: Color(0xFFF6FAFB),
              surface: Color(0xFFFFFFFF),
              elevated: Color(0xFFE6F0F2),
              glassTint: Color(0xDBFFFFFF),
              ink: Color(0xFF0B181C),
              inkMuted: Color(0xFF3E555C),
              inkSubtle: Color(0xFF566E75),
              accent: Color(0xFF0A7377),
              accentSoft: Color(0x180A7377),
              accentInk: Color(0xFFFFFFFF),
              border: Color(0x170B181C),
              borderStrong: Color(0x380A7377),
              highlightEdge: Color(0x99FFFFFF),
              danger: Color(0xFFC2303F),
              warning: Color(0xFFA66B12),
              success: Color(0xFF187E55),
              allowDynamicAtmosphere: true,
              dynamicSurfaceWash: 0.03,
            ),
      V5ChromaticTerritory.silverSpectrum => isDark
          ? const V5ColorPalette(
              territory: V5ChromaticTerritory.silverSpectrum,
              code: 'D',
              name: 'Silver Spectrum',
              brightness: Brightness.dark,
              voidBg: Color(0xFF08090B),
              canvasBg: Color(0xFF0B0C0F),
              surface: Color(0xFF181A20),
              elevated: Color(0xFF242730),
              glassTint: Color(0xBA1A1D24),
              ink: Color(0xFFF5F6F8),
              inkMuted: Color(0xFFB5BAC5),
              inkSubtle: Color(0xFF838998),
              accent: Color(0xFFCFD8E8),
              accentSoft: Color(0x22CFD8E8),
              accentInk: Color(0xFF090A0D),
              border: Color(0x18FFFFFF),
              borderStrong: Color(0x34CFD8E8),
              highlightEdge: Color(0x26FFFFFF),
              allowDynamicAtmosphere: true,
              dynamicSurfaceWash: 0.03,
            )
          : const V5ColorPalette(
              territory: V5ChromaticTerritory.silverSpectrum,
              code: 'D',
              name: 'Silver Spectrum',
              brightness: Brightness.light,
              voidBg: Color(0xFFF3F4F7),
              canvasBg: Color(0xFFF8F9FB),
              surface: Color(0xFFFFFFFF),
              elevated: Color(0xFFE9ECF1),
              glassTint: Color(0xDDFFFFFF),
              ink: Color(0xFF111318),
              inkMuted: Color(0xFF474D5C),
              inkSubtle: Color(0xFF5D6475),
              accent: Color(0xFF25324B),
              accentSoft: Color(0x1625324B),
              accentInk: Color(0xFFFFFFFF),
              border: Color(0x16111318),
              borderStrong: Color(0x3625324B),
              highlightEdge: Color(0xAAFFFFFF),
              danger: Color(0xFFC2303F),
              warning: Color(0xFFA66B12),
              success: Color(0xFF187E55),
              allowDynamicAtmosphere: true,
              dynamicSurfaceWash: 0.02,
            ),
      V5ChromaticTerritory.chromaticObservatory => isDark
          ? const V5ColorPalette(
              territory: V5ChromaticTerritory.chromaticObservatory,
              code: 'E',
              name: 'Chromatic Observatory',
              brightness: Brightness.dark,
              voidBg: Color(0xFF07080C),
              canvasBg: Color(0xFF0A0C12),
              surface: Color(0xFF141822),
              elevated: Color(0xFF1E2433),
              glassTint: Color(0xBC151A26),
              ink: Color(0xFFF3F5FA),
              inkMuted: Color(0xFFC2CAE0),
              inkSubtle: Color(0xFF9AA4C0),
              accent: Color(0xFF3E63FF),
              accentSoft: Color(0x284D70FF),
              accentInk: Color(0xFFFFFFFF),
              border: Color(0x1AE8EEFF),
              borderStrong: Color(0x3C99B2FF),
              highlightEdge: Color(0x28FFFFFF),
              allowDynamicAtmosphere: true,
              dynamicSurfaceWash: 0.11,
            )
          : const V5ColorPalette(
              territory: V5ChromaticTerritory.chromaticObservatory,
              code: 'E',
              name: 'Chromatic Observatory',
              brightness: Brightness.light,
              voidBg: Color(0xFFF2F4F8),
              canvasBg: Color(0xFFF6F8FC),
              surface: Color(0xFFFFFFFF),
              elevated: Color(0xFFEAEFF7),
              glassTint: Color(0xDDFFFFFF),
              ink: Color(0xFF10131C),
              inkMuted: Color(0xFF3E4559),
              inkSubtle: Color(0xFF515A72),
              accent: Color(0xFF2346D9),
              accentSoft: Color(0x182346D9),
              accentInk: Color(0xFFFFFFFF),
              border: Color(0x1610131C),
              borderStrong: Color(0x382346D9),
              highlightEdge: Color(0xAAFFFFFF),
              danger: Color(0xFFC2303F),
              warning: Color(0xFFA66B12),
              success: Color(0xFF187E55),
              allowDynamicAtmosphere: true,
              dynamicSurfaceWash: 0.08,
            ),
    };
  }
}

enum SpectralMediaClass { photographic, monochrome, brightDiagram, video, lowRes }

/// Result of V5 image color extraction calibrated for surface lighting,
/// monochrome fallback, and bright white-background scientific diagrams.
class V5SpectralSample {
  final Color primary;
  final Color secondary;
  final Color ambientWash;
  final Color lightHalo;
  final SpectralMediaClass mediaClass;
  final double meanLuma;
  final double meanChroma;

  const V5SpectralSample({
    required this.primary,
    required this.secondary,
    required this.ambientWash,
    required this.lightHalo,
    required this.mediaClass,
    required this.meanLuma,
    required this.meanChroma,
  });

  static const fallback = V5SpectralSample(
    primary: Color(0xFF6B8AFF),
    secondary: Color(0xFF3E568E),
    ambientWash: Color(0xFF162038),
    lightHalo: Color(0xFFD9E3FA),
    mediaClass: SpectralMediaClass.photographic,
    meanLuma: 0.25,
    meanChroma: 0.35,
  );
}

/// Upgraded deterministic spectral extractor for V5 exploration.
///
/// Respects:
/// - Monochrome plates (low chroma -> cool optical platinum atmosphere)
/// - White-background scientific diagrams (high meanLuma + high white share -> clean halo, zero muddy wash)
/// - Video frames & low-resolution frames (damped aura so typography & video scrim never clip)
class V5SpectralEngine {
  V5SpectralEngine._();

  static Future<V5SpectralSample> analyzeBytes(
    Uint8List encodedBytes, {
    bool isVideo = false,
  }) async {
    final codec = await ui.instantiateImageCodec(
      encodedBytes,
      targetWidth: 24,
      targetHeight: 24,
    );
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final w = image.width;
    final h = image.height;
    image.dispose();
    codec.dispose();
    if (byteData == null) return V5SpectralSample.fallback;
    return extractFromRgba(
      byteData,
      w,
      h,
      isVideo: isVideo,
      isLowRes: encodedBytes.lengthInBytes < 35000,
    );
  }

  static V5SpectralSample extractFromRgba(
    ByteData rgba,
    int width,
    int height, {
    bool isVideo = false,
    bool isLowRes = false,
  }) {
    final total = width * height;
    if (total == 0) return V5SpectralSample.fallback;

    const bucketCount = 12;
    final weights = List<double>.filled(bucketCount, 0);
    final sumR = List<double>.filled(bucketCount, 0);
    final sumG = List<double>.filled(bucketCount, 0);
    final sumB = List<double>.filled(bucketCount, 0);

    double lumaSum = 0;
    double chromaSum = 0;
    int nearWhiteCount = 0;

    for (var i = 0; i < total; i++) {
      final o = i * 4;
      final a = rgba.getUint8(o + 3);
      if (a < 24) continue;
      final r = rgba.getUint8(o);
      final g = rgba.getUint8(o + 1);
      final b = rgba.getUint8(o + 2);

      final c = Color.fromARGB(255, r, g, b);
      final luma = c.computeLuminance();
      lumaSum += luma;
      if (luma > 0.72) nearWhiteCount++;

      final hsl = HSLColor.fromColor(c);
      chromaSum += hsl.saturation;
      if (hsl.saturation < 0.08 || hsl.lightness < 0.06 || hsl.lightness > 0.94) {
        continue;
      }
      final bucket = ((hsl.hue / 30.0).floor()) % bucketCount;
      final weight =
          (0.35 + hsl.saturation * 1.45) * (1.0 - (hsl.lightness - 0.5).abs());
      weights[bucket] += weight;
      sumR[bucket] += r * weight;
      sumG[bucket] += g * weight;
      sumB[bucket] += b * weight;
    }

    final meanLuma = lumaSum / total;
    final meanChroma = chromaSum / total;
    final whiteRatio = nearWhiteCount / total;

    final SpectralMediaClass mediaClass;
    if (whiteRatio > 0.42 && meanLuma > 0.55) {
      mediaClass = SpectralMediaClass.brightDiagram;
    } else if (meanChroma < 0.08) {
      mediaClass = SpectralMediaClass.monochrome;
    } else if (isVideo) {
      mediaClass = SpectralMediaClass.video;
    } else if (isLowRes) {
      mediaClass = SpectralMediaClass.lowRes;
    } else {
      mediaClass = SpectralMediaClass.photographic;
    }

    if (mediaClass == SpectralMediaClass.monochrome) {
      return V5SpectralSample(
        primary: const Color(0xFFB5C0D4),
        secondary: const Color(0xFF5D6A82),
        ambientWash: const Color(0xFF1A202D),
        lightHalo: const Color(0xFFDCE3EE),
        mediaClass: mediaClass,
        meanLuma: meanLuma,
        meanChroma: meanChroma,
      );
    }

    int best = -1;
    double bestW = 0;
    for (var i = 0; i < bucketCount; i++) {
      if (weights[i] > bestW) {
        bestW = weights[i];
        best = i;
      }
    }
    if (best < 0 || bestW < 0.25) {
      return V5SpectralSample(
        primary: V5SpectralSample.fallback.primary,
        secondary: V5SpectralSample.fallback.secondary,
        ambientWash: V5SpectralSample.fallback.ambientWash,
        lightHalo: V5SpectralSample.fallback.lightHalo,
        mediaClass: mediaClass,
        meanLuma: meanLuma,
        meanChroma: meanChroma,
      );
    }

    Color avgBucket(int idx) {
      final w = math.max(weights[idx], 0.001);
      return Color.fromARGB(
        255,
        (sumR[idx] / w).round().clamp(0, 255),
        (sumG[idx] / w).round().clamp(0, 255),
        (sumB[idx] / w).round().clamp(0, 255),
      );
    }

    final rawPrimary = avgBucket(best);
    final pHsl = HSLColor.fromColor(rawPrimary);
    final primary = pHsl
        .withSaturation(pHsl.saturation.clamp(0.32, 0.72))
        .withLightness(0.60)
        .toColor();

    int second = -1;
    double secondW = 0;
    for (var i = 0; i < bucketCount; i++) {
      final diff = (i - best).abs();
      final wrapped = math.min(diff, bucketCount - diff);
      if (wrapped < 2) continue;
      if (weights[i] > secondW) {
        secondW = weights[i];
        second = i;
      }
    }
    final Color secondary;
    if (second >= 0 && secondW >= bestW * 0.14) {
      final sHsl = HSLColor.fromColor(avgBucket(second));
      secondary = sHsl
          .withSaturation(sHsl.saturation.clamp(0.24, 0.62))
          .withLightness(0.46)
          .toColor();
    } else {
      secondary = pHsl
          .withHue((pHsl.hue + 28.0) % 360.0)
          .withSaturation(0.38)
          .withLightness(0.42)
          .toColor();
    }

    final washSat = mediaClass == SpectralMediaClass.brightDiagram ? 0.22 : 0.44;
    final ambientWash =
        pHsl.withSaturation(washSat).withLightness(0.26).toColor();
    final lightHalo =
        pHsl.withSaturation(mediaClass == SpectralMediaClass.brightDiagram ? 0.18 : 0.36).withLightness(0.84).toColor();

    return V5SpectralSample(
      primary: primary,
      secondary: secondary,
      ambientWash: ambientWash,
      lightHalo: lightHalo,
      mediaClass: mediaClass,
      meanLuma: meanLuma,
      meanChroma: meanChroma,
    );
  }
}

/// Computes WCAG 2.x relative contrast ratio between two opaque/composited colors.
double wcagContrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final light = math.max(l1, l2);
  final dark = math.min(l1, l2);
  return (light + 0.05) / (dark + 0.05);
}
