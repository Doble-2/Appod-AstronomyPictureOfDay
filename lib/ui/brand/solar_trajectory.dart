import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Deterministic schematic solar analemma geometry (Iteration v5.0 — M3 Sculpted Balance)
/// shared across all brand marks, SVGs, and interactive trajectory surfaces.
///
/// Uses Equation-of-Time + solar declination harmonics with xGain=1.16,
/// northern lobe optical balance=0.30, 11.0 deg clockwise tilt, and 80-unit
/// normalized 100x100 bounding box matching `assets/brand/generate_analemma.py`.
/// This is a schematic annual curve for brand identity and date expression, not
/// a location-specific sky ephemeris.
class SolarTrajectory {
  SolarTrajectory._();

  static const int sampleCount = 360;
  static const double boxSize = 100.0;
  static const double boxSpan = 80.0;
  static const double xGain = 1.16;
  static const double tiltDegrees = 11.0;
  static const double lobeSymmetry = 0.30;

  static final List<Offset> _points = _computePoints();
  static final Offset _crossingCenter = _computeCrossingCenter(_points);
  static final int fixedMarkerIndex = _computeFixedMarkerIndex(_points);

  /// All 360 normalized vertices inside the `0..100` coordinate box.
  static List<Offset> get points => _points;

  /// Approximate waist crossing inside the `0..100` coordinate box.
  static Offset get crossingCenter => _crossingCenter;

  static Offset _rawPoint(double dayOfYear) {
    final b = 2.0 * math.pi * (dayOfYear - 81.0) / 365.0;
    var eq = 9.87 * math.sin(2.0 * b) - 7.53 * math.cos(b) - 1.5 * math.sin(b);
    final dec = 23.44 * math.sin(2.0 * math.pi * (284.0 + dayOfYear) / 365.0);
    if (lobeSymmetry > 0 && dec > 0) {
      final northFactor = (dec / 23.44).clamp(0.0, 1.0);
      eq *= 1.0 + lobeSymmetry * northFactor;
    }
    final x = eq * xGain;
    final y = -dec;
    const t = tiltDegrees * math.pi / 180.0;
    return Offset(
      x * math.cos(t) - y * math.sin(t),
      x * math.sin(t) + y * math.cos(t),
    );
  }

  static List<Offset> _computePoints() {
    final raw = List<Offset>.generate(
      sampleCount,
      (i) => _rawPoint(1.0 + i * 365.0 / sampleCount),
      growable: false,
    );
    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;
    for (final p in raw) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    final scale = boxSpan / math.max(maxX - minX, maxY - minY);
    final cx = (minX + maxX) / 2.0;
    final cy = (yminMax(minY, maxY));
    return List<Offset>.unmodifiable([
      for (final p in raw)
        Offset(
          50.0 + (p.dx - cx) * scale,
          50.0 + (p.dy - cy) * scale,
        ),
    ]);
  }

  static double yminMax(double a, double b) => (a + b) / 2.0;

  static Offset _computeCrossingCenter(List<Offset> pts) {
    var bestDist = double.infinity;
    var bestPt = const Offset(59.7, 34.7);
    const startA = sampleCount ~/ 5;
    const endA = (sampleCount * 2) ~/ 5;
    const startB = (sampleCount * 3) ~/ 5;
    const endB = (sampleCount * 4) ~/ 5;
    for (var i = startA; i < endA; i++) {
      for (var j = startB; j < endB; j++) {
        final dx = pts[i].dx - pts[j].dx;
        final dy = pts[i].dy - pts[j].dy;
        final d = dx * dx + dy * dy;
        if (d < bestDist) {
          bestDist = d;
          bestPt = Offset((pts[i].dx + pts[j].dx) * 0.5, (pts[i].dy + pts[j].dy) * 0.5);
        }
      }
    }
    return bestPt;
  }

  static int _computeFixedMarkerIndex(List<Offset> pts) {
    var bestIdx = 0;
    var bestX = double.negativeInfinity;
    for (var i = 0; i < pts.length; i++) {
      if (pts[i].dy < 20.0 || pts[i].dy > 38.0) continue;
      if (pts[i].dx > bestX) {
        bestX = pts[i].dx;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  /// Direction-aware progression solver preventing figure-8 waist intersection jumps
  /// during continuous interactive scrubbing.
  static double solveDragProgress(
    Offset localPointer,
    Size canvasSize,
    double currentProgress,
  ) {
    var bestIndex = 0;
    var bestScore = double.infinity;
    final diag = math.max(1.0, canvasSize.longestSide);
    final sx = canvasSize.width / boxSize;
    final sy = canvasSize.height / boxSize;

    for (var i = 0; i < sampleCount; i++) {
      final pt = Offset(_points[i].dx * sx, _points[i].dy * sy);
      final spatialNorm = (pt - localPointer).distance / diag;
      final candProgress = i / sampleCount;
      final rawDiff = (candProgress - currentProgress).abs();
      final circularDiff = math.min(rawDiff, 1.0 - rawDiff);
      final continuityPenalty =
          circularDiff > 0.24 ? circularDiff * 0.65 : circularDiff * 0.14;
      final score = spatialNorm + continuityPenalty;
      if (score < bestScore) {
        bestScore = score;
        bestIndex = i;
      }
    }
    return bestIndex / sampleCount;
  }

  /// Annual progress `[0.0, 1.0)` for [date], accounting for 365 vs 366 leap years.
  static double progressForDate(DateTime date) {
    final startOfYear = DateTime(date.year, 1, 1);
    final nextYear = DateTime(date.year + 1, 1, 1);
    final daysInYear = nextYear.difference(startOfYear).inDays;
    final dayOfYear = DateTime(date.year, date.month, date.day).difference(startOfYear).inDays;
    return (dayOfYear / daysInYear).clamp(0.0, 0.999999);
  }

  /// Static fixed solar marker coordinate scaled to [size].
  static Offset fixedMarkerPoint(Size size) {
    final p = _points[fixedMarkerIndex];
    return Offset(p.dx * size.width / boxSize, p.dy * size.height / boxSize);
  }

  /// Interpolated point along the analemma curve for normalized [progress] `[0..1)`.
  static Offset pointAtProgress(double progress, Size size) {
    final wrapped = (progress % 1.0 + 1.0) % 1.0;
    final exact = wrapped * sampleCount;
    final i0 = exact.floor() % sampleCount;
    final i1 = (i0 + 1) % sampleCount;
    final frac = exact - exact.floor();
    final p = Offset.lerp(_points[i0], _points[i1], frac)!;
    return Offset(p.dx * size.width / boxSize, p.dy * size.height / boxSize);
  }

  static void _addClosedCatmullRomSubpath(Path path, List<Offset> pts) {
    final n = pts.length;
    path.moveTo(pts[0].dx, pts[0].dy);
    for (var i = 0; i < n; i++) {
      final p0 = pts[(i - 1 + n) % n];
      final p1 = pts[i];
      final p2 = pts[(i + 1) % n];
      final p3 = pts[(i + 2) % n];
      final c1 = Offset(
        p1.dx + (p2.dx - p0.dx) / 6.0,
        p1.dy + (p2.dy - p0.dy) / 6.0,
      );
      final c2 = Offset(
        p2.dx - (p3.dx - p1.dx) / 6.0,
        p2.dy - (p3.dy - p1.dy) / 6.0,
      );
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    path.close();
  }

  /// Smooth closed Catmull-Rom cubic Bezier centerline [Path] scaled to [size].
  static Path buildPath(Size size) {
    final sx = size.width / boxSize;
    final sy = size.height / boxSize;
    final scaled = [
      for (final p in _points) Offset(p.dx * sx, p.dy * sy),
    ];
    final path = Path();
    _addClosedCatmullRomSubpath(path, scaled);
    return path;
  }

  /// Sculpted calligraphic variable-width ribbon [Path] matching V5 M3 `generate_analemma.py`.
  static Path buildRibbonPath(Size size, {bool micro = false}) {
    final minHw = micro ? 3.45 : 2.55;
    final maxHw = micro ? 4.75 : 3.95;
    final sx = size.width / boxSize;
    final sy = size.height / boxSize;

    final left = <Offset>[];
    final right = <Offset>[];
    for (var i = 0; i < sampleCount; i++) {
      final pPrev = _points[(i - 1 + sampleCount) % sampleCount];
      final pNext = _points[(i + 1) % sampleCount];
      var tx = pNext.dx - pPrev.dx;
      var ty = pNext.dy - pPrev.dy;
      final len = math.sqrt(tx * tx + ty * ty);
      if (len > 0) {
        tx /= len;
        ty /= len;
      }
      final nx = -ty;
      final ny = tx;

      final px = _points[i].dx;
      final py = _points[i].dy;
      final dxCross = px - _crossingCenter.dx;
      final dyCross = py - _crossingCenter.dy;
      final distCross = math.sqrt(dxCross * dxCross + dyCross * dyCross);
      final waistFactor = 1.0 - math.exp(-(distCross * distCross) / (23.0 * 23.0));
      final verticalBias = ((py - 12.0) / 76.0).clamp(0.0, 1.0);
      final swell = 0.88 * waistFactor + 0.12 * verticalBias;
      final hw = minHw + (maxHw - minHw) * swell;

      left.add(Offset((px + nx * hw) * sx, (py + ny * hw) * sy));
      right.add(Offset((px - nx * hw) * sx, (py - ny * hw) * sy));
    }

    final path = Path()..fillType = PathFillType.nonZero;
    _addClosedCatmullRomSubpath(path, left);
    _addClosedCatmullRomSubpath(path, right.reversed.toList(growable: false));
    return path;
  }
}

enum SolarTrajectoryMode {
  /// Displays the calibrated coordinate marker at the canonical upper-right shoulder.
  canonical,

  /// Displays a deterministic annual solar position for [date].
  daily,

  /// Slowly traverses the solar coordinate during loading, static under reduced motion.
  loading,
}

/// Interactive/expressive wrapper around [SolarTrajectory] for splash, loading,
/// and calendar indicators without altering the static app logo silhouette.
class SolarTrajectoryIndicator extends StatefulWidget {
  final double size;
  final SolarTrajectoryMode mode;
  final DateTime? date;
  final Color? trackColor;
  final Color? dotColor;
  final bool solarGradient;
  final double reveal;

  const SolarTrajectoryIndicator({
    super.key,
    this.size = 48,
    this.mode = SolarTrajectoryMode.canonical,
    this.date,
    this.trackColor,
    this.dotColor,
    this.solarGradient = true,
    this.reveal = 1.0,
  });

  @override
  State<SolarTrajectoryIndicator> createState() => _SolarTrajectoryIndicatorState();
}

class _SolarTrajectoryIndicatorState extends State<SolarTrajectoryIndicator>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncController();
  }

  @override
  void didUpdateWidget(SolarTrajectoryIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) _syncController();
  }

  void _syncController() {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.mode == SolarTrajectoryMode.loading && !reduce) {
      _controller ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2800),
      )..repeat();
    } else {
      _controller?.stop();
      _controller?.dispose();
      _controller = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final trackColor = widget.trackColor ??
        (dark ? const Color(0xFFF4F1EA) : const Color(0xFF111113)).withValues(alpha: 0.85);
    final dotColor = widget.dotColor ?? (dark ? const Color(0xFF8AA8FF) : const Color(0xFF1B3EC7));
    final resolvedReveal = reduce ? 1.0 : widget.reveal.clamp(0.0, 1.0);
    final isLooping = widget.mode == SolarTrajectoryMode.loading && _controller != null && !reduce;

    Widget paintWith(double? progress) {
      return CustomPaint(
        size: Size.square(widget.size),
        painter: _SolarTrajectoryPainter(
          progress: progress,
          trackColor: trackColor,
          dotColor: dotColor,
          solarGradient: widget.solarGradient,
          micro: widget.size <= 24,
          reveal: resolvedReveal,
          looping: isLooping,
        ),
      );
    }

    if (isLooping) {
      return AnimatedBuilder(
        animation: _controller!,
        builder: (context, _) => paintWith(_controller!.value),
      );
    }
    final progress = widget.mode == SolarTrajectoryMode.daily && widget.date != null
        ? SolarTrajectory.progressForDate(widget.date!)
        : null;
    return paintWith(progress);
  }
}

class _SolarTrajectoryPainter extends CustomPainter {
  final double? progress;
  final Color trackColor;
  final Color dotColor;
  final bool solarGradient;
  final bool micro;
  final double reveal;
  final bool looping;

  const _SolarTrajectoryPainter({
    required this.progress,
    required this.trackColor,
    required this.dotColor,
    required this.solarGradient,
    required this.micro,
    required this.reveal,
    this.looping = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final ribbon = SolarTrajectory.buildRibbonPath(size, micro: micro);
    final scale = size.width / SolarTrajectory.boxSize;
    final dotR = (micro ? 6.4 : 4.9) * scale;
    final gapR = (micro ? 11.2 : 9.6) * scale;

    final ribbonPaint = Paint()..style = PaintingStyle.fill;
    if (solarGradient) {
      ribbonPaint.shader = const LinearGradient(
        begin: Alignment(-0.76, 0.84),
        end: Alignment(0.76, -0.84),
        colors: [Color(0xFFB8C4DC), Color(0xFFF4F1EA), Color(0xFF8AA8FF)],
        stops: [0.0, 0.54, 1.0],
      ).createShader(Offset.zero & size);
    } else {
      ribbonPaint.color = trackColor;
    }

    final dotCenter = progress == null
        ? SolarTrajectory.fixedMarkerPoint(size)
        : SolarTrajectory.pointAtProgress(progress!, size);

    if (looping && progress != null) {
      final center = SolarTrajectory.buildPath(size);
      final strokeW = (micro ? 4.4 : 3.2) * scale;
      // Ghost orbital silhouette
      canvas.drawPath(
        center,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (micro ? 3.2 : 2.2) * scale
          ..color = trackColor.withValues(alpha: 0.18),
      );

      // Luminous trailing comet segment wrapping seamlessly around the figure-8
      final metrics = center.computeMetrics().toList();
      if (metrics.isNotEmpty) {
        final metric = metrics.first;
        final totalLen = metric.length;
        final head = (progress! % 1.0) * totalLen;
        final trailLen = totalLen * 0.28;
        final tail = head - trailLen;
        final trailPath = Path();
        if (tail >= 0) {
          trailPath.addPath(metric.extractPath(tail, head), Offset.zero);
        } else {
          trailPath.addPath(metric.extractPath(totalLen + tail, totalLen), Offset.zero);
          trailPath.addPath(metric.extractPath(0, head), Offset.zero);
        }
        canvas.drawPath(
          trailPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 1.9
            ..strokeCap = StrokeCap.round
            ..color = dotColor.withValues(alpha: 0.28),
        );
        canvas.drawPath(
          trailPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW
            ..strokeCap = StrokeCap.round
            ..shader = ribbonPaint.shader
            ..color = trackColor,
        );
      }

      canvas.drawCircle(
        dotCenter,
        dotR * 2.0,
        Paint()..color = dotColor.withValues(alpha: 0.22),
      );
      canvas.drawCircle(dotCenter, dotR * 0.9, Paint()..color = dotColor);
      canvas.drawCircle(
        dotCenter,
        dotR * 0.36,
        Paint()..color = const Color(0xFFF4F1EA),
      );
      return;
    }

    if (reveal < 0.999) {
      final center = SolarTrajectory.buildPath(size);
      final metrics = center.computeMetrics().toList();
      if (metrics.isNotEmpty) {
        final m = metrics.first;
        final traced = m.extractPath(0, m.length * reveal.clamp(0.0, 1.0));
        final strokeW = (micro ? 5.2 : 3.8) * scale;
        canvas.drawPath(
          traced,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW
            ..strokeCap = StrokeCap.round
            ..shader = ribbonPaint.shader
            ..color = trackColor,
        );
      }
      if (reveal > 0.02) {
        final endPt = progress == null
            ? SolarTrajectory.pointAtProgress(reveal, size)
            : dotCenter;
        canvas.drawCircle(
          endPt,
          dotR,
          Paint()
            ..style = PaintingStyle.fill
            ..color = dotColor,
        );
      }
      return;
    }

    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawPath(ribbon, ribbonPaint);
    canvas.drawCircle(dotCenter, gapR, Paint()..blendMode = BlendMode.clear);
    canvas.restore();

    canvas.drawCircle(
      dotCenter,
      dotR,
      Paint()
        ..style = PaintingStyle.fill
        ..color = dotColor,
    );
  }

  @override
  bool shouldRepaint(_SolarTrajectoryPainter old) =>
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.dotColor != dotColor ||
      old.solarGradient != solarGradient ||
      old.micro != micro ||
      old.reveal != reveal ||
      old.looping != looping;
}
