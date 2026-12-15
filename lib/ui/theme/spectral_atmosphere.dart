import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:nasa_apod/ui/theme/app_motion.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';

/// Content media category detected during spectral image inspection.
enum SpectralMediaClass { photographic, monochrome, brightDiagram, video }

/// Atmospheric light pair derived non-blockingly from photography, with
/// deterministic fallbacks for video, monochrome, or offline plates.
@immutable
class SpectralPalette {
  final Color primary;
  final Color secondary;
  final bool isFallback;
  final SpectralMediaClass mediaClass;

  const SpectralPalette({
    required this.primary,
    required this.secondary,
    this.isFallback = false,
    this.mediaClass = SpectralMediaClass.photographic,
  });

  bool get isBrightDiagram => mediaClass == SpectralMediaClass.brightDiagram;
  bool get isMonochrome => mediaClass == SpectralMediaClass.monochrome;

  static const fallbackNeutral = SpectralPalette(
    primary: Color(0xFF42589C),
    secondary: Color(0xFF232C46),
    isFallback: true,
    mediaClass: SpectralMediaClass.photographic,
  );

  static const fallbackVideo = SpectralPalette(
    primary: Color(0xFF4C5982),
    secondary: Color(0xFF202535),
    isFallback: true,
    mediaClass: SpectralMediaClass.video,
  );

  static const fallbackMonochrome = SpectralPalette(
    primary: Color(0xFF475066),
    secondary: Color(0xFF222631),
    isFallback: true,
    mediaClass: SpectralMediaClass.monochrome,
  );

  @override
  bool operator ==(Object other) =>
      other is SpectralPalette &&
      other.primary == primary &&
      other.secondary == secondary &&
      other.isFallback == isFallback &&
      other.mediaClass == mediaClass;

  @override
  int get hashCode => Object.hash(primary, secondary, isFallback, mediaClass);
}

/// Coordinates non-blocking chromatic extraction and cached image dimensions.
class SpectralAtmosphereController {
  SpectralAtmosphereController();

  final ValueNotifier<SpectralPalette> palette =
      ValueNotifier<SpectralPalette>(SpectralPalette.fallbackNeutral);
  final ValueNotifier<Map<String, double>> aspectRatios =
      ValueNotifier<Map<String, double>>(const {});

  final Map<String, SpectralPalette> _paletteCache = {};
  final Map<String, double> _ratioCache = {};
  final Set<String> _inFlight = {};
  final Set<String> _probeInFlight = {};
  String? _activeKey;

  double? aspectRatioFor(String? url) {
    if (url == null || url.isEmpty) return null;
    return _ratioCache[url];
  }

  String? get activeKey => _activeKey;

  SpectralPalette? paletteFor(String? url) {
    if (url == null || url.isEmpty) return null;
    return _paletteCache[url];
  }

  bool isBrightDiagramFor(String? url) {
    if (url == null || url.isEmpty) return false;
    return _paletteCache[url]?.isBrightDiagram ?? false;
  }

  /// Inspects decoded image luminance passively without altering the active
  /// hero [palette], so gallery/search thumbnails detect bright diagrams early.
  Future<void> probeBrightDiagramFor(String cacheKey, ui.Image image) async {
    if (cacheKey.isEmpty ||
        _paletteCache.containsKey(cacheKey) ||
        _probeInFlight.contains(cacheKey)) {
      return;
    }
    _probeInFlight.add(cacheKey);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (bytes == null) return;
      final extracted = extractFromRgba(bytes, image.width, image.height);
      _paletteCache[cacheKey] = extracted;
      aspectRatios.value = Map.unmodifiable(_ratioCache);
    } catch (_) {
      // Ignore luminance extraction failures for remote CORS or test stubs.
    } finally {
      _probeInFlight.remove(cacheKey);
    }
  }

  /// Records a natural image aspect ratio cleanly.
  void recordAspectRatio(String key, double width, double height) {
    if (width <= 0 || height <= 0) return;
    final ratio = (width / height).clamp(0.45, 3.2);
    if ((_ratioCache[key] ?? -1) == ratio) return;
    _ratioCache[key] = ratio;
    aspectRatios.value = Map.unmodifiable(_ratioCache);
  }

  void setFallbackForVideo(String key) {
    _activeKey = key;
    _paletteCache[key] = SpectralPalette.fallbackVideo;
    palette.value = SpectralPalette.fallbackVideo;
  }

  void clearActive() {
    _activeKey = null;
    palette.value = SpectralPalette.fallbackNeutral;
  }

  @visibleForTesting
  void setTestState({SpectralPalette? testPalette, Map<String, double>? ratios}) {
    if (testPalette != null) {
      palette.value = testPalette;
    }
    if (ratios != null) {
      _ratioCache
        ..clear()
        ..addAll(ratios);
      aspectRatios.value = Map.unmodifiable(_ratioCache);
    }
  }

  @visibleForTesting
  void clearForTest() {
    _activeKey = null;
    _inFlight.clear();
    _paletteCache.clear();
    _ratioCache.clear();
    palette.value = SpectralPalette.fallbackNeutral;
    aspectRatios.value = const {};
  }

  /// Extracts dominant + secondary atmospheric tones without blocking UI.
  Future<SpectralPalette> analyzeProvider(
    String cacheKey,
    ImageProvider provider, {
    bool isVideo = false,
  }) async {
    _activeKey = cacheKey;
    final cached = _paletteCache[cacheKey];
    if (cached != null) {
      palette.value = cached;
      return cached;
    }
    if (isVideo) {
      const fb = SpectralPalette.fallbackVideo;
      _paletteCache[cacheKey] = fb;
      if (_activeKey == cacheKey) palette.value = fb;
      return fb;
    }
    if (_inFlight.contains(cacheKey)) {
      return palette.value;
    }
    _inFlight.add(cacheKey);
    try {
      final image = await _resolveUiImage(provider);
      if (image == null) {
        return SpectralPalette.fallbackNeutral;
      }
      recordAspectRatio(cacheKey, image.width.toDouble(), image.height.toDouble());
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (bytes == null) {
        return SpectralPalette.fallbackNeutral;
      }
      final extracted = extractFromRgba(bytes, image.width, image.height);
      _paletteCache[cacheKey] = extracted;
      if (_activeKey == cacheKey) {
        palette.value = extracted;
      }
      return extracted;
    } catch (_) {
      const fb = SpectralPalette.fallbackNeutral;
      _paletteCache[cacheKey] = fb;
      if (_activeKey == cacheKey) palette.value = fb;
      return fb;
    } finally {
      _inFlight.remove(cacheKey);
    }
  }

  Future<ui.Image?> _resolveUiImage(ImageProvider provider) {
    final completer = Completer<ui.Image?>();
    final stream = provider.resolve(const ImageConfiguration(size: Size(96, 96)));
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        if (!completer.isCompleted) completer.complete(info.image);
      },
      onError: (_, __) {
        stream.removeListener(listener);
        if (!completer.isCompleted) completer.complete(null);
      },
    );
    stream.addListener(listener);
    return completer.future;
  }

  /// Deterministic hue-bucketed extraction tuned to Turrell-inspired ambient
  /// luminance so bright highlights never blow out contrast or tint buttons.
  static SpectralPalette extractFromRgba(ByteData bytes, int width, int height) {
    if (width <= 0 || height <= 0 || bytes.lengthInBytes < width * height * 4) {
      return SpectralPalette.fallbackNeutral;
    }
    const grid = 12;
    const buckets = 12;
    final weights = List<double>.filled(buckets, 0.0);
    final sumR = List<double>.filled(buckets, 0.0);
    final sumG = List<double>.filled(buckets, 0.0);
    final sumB = List<double>.filled(buckets, 0.0);
    var chromaticPixels = 0;
    var brightPixels = 0;
    var lumaSum = 0.0;

    for (var gy = 0; gy < grid; gy++) {
      final y = ((gy + 0.5) * height / grid).floor().clamp(0, height - 1);
      for (var gx = 0; gx < grid; gx++) {
        final x = ((gx + 0.5) * width / grid).floor().clamp(0, width - 1);
        final offset = (y * width + x) * 4;
        final r = bytes.getUint8(offset) / 255.0;
        final g = bytes.getUint8(offset + 1) / 255.0;
        final b = bytes.getUint8(offset + 2) / 255.0;
        final maxC = math.max(r, math.max(g, b));
        final minC = math.min(r, math.min(g, b));
        final delta = maxC - minC;
        final lum = (maxC + minC) * 0.5;
        lumaSum += lum;
        if (lum > 0.72) brightPixels++;
        final sat = delta < 1e-5 ? 0.0 : delta / (1.0 - (2.0 * lum - 1.0).abs());
        if (sat < 0.09 || lum < 0.06 || lum > 0.94) continue;

        chromaticPixels++;
        var hue = 0.0;
        if (delta > 0) {
          if (maxC == r) {
            hue = 60.0 * (((g - b) / delta) % 6.0);
          } else if (maxC == g) {
            hue = 60.0 * (((b - r) / delta) + 2.0);
          } else {
            hue = 60.0 * (((r - g) / delta) + 4.0);
          }
        }
        if (hue < 0) hue += 360.0;
        final idx = (hue / 30.0).floor().clamp(0, buckets - 1);
        final weight = (0.35 + sat) * (1.0 - (lum - 0.5).abs());
        weights[idx] += weight;
        sumR[idx] += r * weight;
        sumG[idx] += g * weight;
        sumB[idx] += b * weight;
      }
    }

    const totalSamples = grid * grid;
    final isBrightDiagram = (brightPixels / totalSamples) > 0.44 && (lumaSum / totalSamples) > 0.55;

    if (chromaticPixels < 3 && !isBrightDiagram) {
      return SpectralPalette.fallbackMonochrome;
    }

    var primaryIdx = 0;
    var secondaryIdx = 1;
    for (var i = 0; i < buckets; i++) {
      if (weights[i] > weights[primaryIdx]) primaryIdx = i;
    }
    var bestSecondaryScore = -1.0;
    for (var i = 0; i < buckets; i++) {
      if (weights[i] <= 0) continue;
      final angularDist = math.min(
        (i - primaryIdx).abs(),
        buckets - (i - primaryIdx).abs(),
      );
      if (angularDist >= 2 && weights[i] > bestSecondaryScore) {
        bestSecondaryScore = weights[i];
        secondaryIdx = i;
      }
    }

    Color normalizeBucket(int idx, {required double targetL, required double maxSat}) {
      if (weights[idx] <= 0) return SpectralPalette.fallbackNeutral.secondary;
      final base = Color.fromARGB(
        255,
        (sumR[idx] / weights[idx] * 255).round().clamp(0, 255),
        (sumG[idx] / weights[idx] * 255).round().clamp(0, 255),
        (sumB[idx] / weights[idx] * 255).round().clamp(0, 255),
      );
      final hsl = HSLColor.fromColor(base);
      return hsl
          .withSaturation(hsl.saturation.clamp(0.24, maxSat))
          .withLightness(hsl.lightness.clamp(targetL - 0.06, targetL + 0.08))
          .toColor();
    }

    final primary = chromaticPixels >= 3
        ? normalizeBucket(primaryIdx, targetL: isBrightDiagram ? 0.34 : 0.44, maxSat: isBrightDiagram ? 0.30 : 0.68)
        : SpectralPalette.fallbackNeutral.primary;
    final secondary = (chromaticPixels >= 3 && bestSecondaryScore > 0)
        ? normalizeBucket(secondaryIdx, targetL: 0.30, maxSat: isBrightDiagram ? 0.24 : 0.50)
        : HSLColor.fromColor(primary)
            .withHue((HSLColor.fromColor(primary).hue + 38.0) % 360.0)
            .withLightness(0.26)
            .toColor();

    return SpectralPalette(
      primary: primary,
      secondary: secondary,
      mediaClass: isBrightDiagram ? SpectralMediaClass.brightDiagram : SpectralMediaClass.photographic,
    );
  }
}

final spectralAtmosphere = SpectralAtmosphereController();

/// Peripheral atmospheric light field inspired by reflected gallery light
/// (never saturating content chrome or competing with buttons/links).
class SpectralAtmosphereBackdrop extends StatelessWidget {
  const SpectralAtmosphereBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    final dur = AppMotion.duration(context, AppMotion.atmosphere);

    return ValueListenableBuilder<SpectralPalette>(
      valueListenable: spectralAtmosphere.palette,
      builder: (context, active, _) {
        final damp = active.isBrightDiagram ? 0.35 : 1.0;
        final primaryAlpha = (dark ? 0.30 : 0.13) * damp;
        final secondaryAlpha = (dark ? 0.18 : 0.07) * damp;
        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: tokens.background),
            AnimatedContainer(
              duration: dur,
              curve: AppMotion.orbitalCurve,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.55, -0.35),
                  radius: 1.15,
                  colors: [
                    active.primary.withValues(alpha: primaryAlpha),
                    active.primary.withValues(alpha: primaryAlpha * 0.28),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
            AnimatedContainer(
              duration: dur,
              curve: AppMotion.orbitalCurve,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.75, 0.65),
                  radius: 1.05,
                  colors: [
                    active.secondary.withValues(alpha: secondaryAlpha),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 1.0],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
