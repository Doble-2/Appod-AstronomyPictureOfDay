import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';

/// Parametric optical configuration for exploring refined Analemma mark variants (§12).
class AnalemmaVariantSpec {
  final String code;
  final String name;
  final String rationale;
  final double xGain;
  final double tiltDeg;
  final double lobeSymmetry; // 0 = natural astronomical asymmetry, 0.35 = optical balance
  final double minHalfWidth;
  final double maxHalfWidth;
  final double microMinHalfWidth;
  final double microMaxHalfWidth;
  final double dotRadius;
  final double microDotRadius;
  final double gapRadius;
  final double microGapRadius;
  final bool crossClearance;

  const AnalemmaVariantSpec({
    required this.code,
    required this.name,
    required this.rationale,
    required this.xGain,
    required this.tiltDeg,
    required this.lobeSymmetry,
    required this.minHalfWidth,
    required this.maxHalfWidth,
    required this.microMinHalfWidth,
    required this.microMaxHalfWidth,
    required this.dotRadius,
    required this.microDotRadius,
    required this.gapRadius,
    required this.microGapRadius,
    this.crossClearance = false,
  });

  static const variants = <AnalemmaVariantSpec>[
    AnalemmaVariantSpec(
      code: 'V0',
      name: 'V4 Baseline',
      rationale: 'xGain 0.90 · 18° · hw 1.65..2.55 · Asymmetric thin waist',
      xGain: 0.90,
      tiltDeg: 18.0,
      lobeSymmetry: 0.0,
      minHalfWidth: 1.65,
      maxHalfWidth: 2.55,
      microMinHalfWidth: 2.50,
      microMaxHalfWidth: 3.55,
      dotRadius: 3.8,
      microDotRadius: 5.4,
      gapRadius: 7.0,
      microGapRadius: 8.5,
    ),
    AnalemmaVariantSpec(
      code: 'M1',
      name: 'Optical Monolith',
      rationale: 'xGain 1.12 · 12° · balanced lobe ratio + bold node',
      xGain: 1.12,
      tiltDeg: 12.0,
      lobeSymmetry: 0.24,
      minHalfWidth: 2.40,
      maxHalfWidth: 3.70,
      microMinHalfWidth: 3.20,
      microMaxHalfWidth: 4.50,
      dotRadius: 4.8,
      microDotRadius: 6.2,
      gapRadius: 8.2,
      microGapRadius: 9.8,
    ),
    AnalemmaVariantSpec(
      code: 'M2',
      name: 'Instrument Precision',
      rationale: 'xGain 1.08 · 14° · uniform machined stroke + crossing clearance',
      xGain: 1.08,
      tiltDeg: 14.0,
      lobeSymmetry: 0.20,
      minHalfWidth: 2.95,
      maxHalfWidth: 3.35,
      microMinHalfWidth: 3.60,
      microMaxHalfWidth: 4.10,
      dotRadius: 4.9,
      microDotRadius: 6.3,
      gapRadius: 8.3,
      microGapRadius: 10.0,
      crossClearance: true,
    ),
    AnalemmaVariantSpec(
      code: 'M3',
      name: 'Sculpted Balance',
      rationale: 'xGain 1.16 · 11° · smooth crossing taper + clean dot gap',
      xGain: 1.16,
      tiltDeg: 11.0,
      lobeSymmetry: 0.30,
      minHalfWidth: 2.55,
      maxHalfWidth: 3.95,
      microMinHalfWidth: 3.45,
      microMaxHalfWidth: 4.75,
      dotRadius: 4.9,
      microDotRadius: 6.4,
      gapRadius: 9.6,
      microGapRadius: 11.2,
    ),
  ];

  static const int _n = 360;

  List<Offset> computeNormalizedPoints() {
    final raw = <Offset>[];
    final t = tiltDeg * math.pi / 180.0;
    for (var i = 0; i < _n; i++) {
      final day = 1.0 + i * 365.0 / _n;
      final b = 2.0 * math.pi * (day - 81.0) / 365.0;
      var eq = 9.87 * math.sin(2.0 * b) - 7.53 * math.cos(b) - 1.5 * math.sin(b);
      final dec = 23.44 * math.sin(2.0 * math.pi * (284.0 + day) / 365.0);

      // Gentle optical boost to the northern (upper) loop breadth so the crossing
      // never pinches shut at 16px/24px icons while retaining astronomical silhouette.
      if (lobeSymmetry > 0 && dec > 0) {
        final northFactor = (dec / 23.44).clamp(0.0, 1.0);
        eq *= 1.0 + lobeSymmetry * northFactor;
      }

      final x = eq * xGain;
      final y = -dec;
      raw.add(Offset(
        x * math.cos(t) - y * math.sin(t),
        x * math.sin(t) + y * math.cos(t),
      ));
    }

    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    for (final p in raw) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    final scale = 80.0 / math.max(maxX - minX, maxY - minY);
    final cx = (minX + maxX) / 2.0;
    final cy = (minY + maxY) / 2.0;
    return [
      for (final p in raw) Offset(50.0 + (p.dx - cx) * scale, 50.0 + (p.dy - cy) * scale),
    ];
  }
}

class RefinedAnalemmaMark extends StatelessWidget {
  final AnalemmaVariantSpec spec;
  final double size;
  final Color ink;
  final Color dotColor;
  final double? progress;

  const RefinedAnalemmaMark({
    super.key,
    required this.spec,
    required this.size,
    required this.ink,
    required this.dotColor,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _RefinedAnalemmaPainter(
        spec: spec,
        ink: ink,
        dotColor: dotColor,
        micro: size <= 24,
        progress: progress,
      ),
    );
  }
}

class _RefinedAnalemmaPainter extends CustomPainter {
  final AnalemmaVariantSpec spec;
  final Color ink;
  final Color dotColor;
  final bool micro;
  final double? progress;

  const _RefinedAnalemmaPainter({
    required this.spec,
    required this.ink,
    required this.dotColor,
    required this.micro,
    this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pts = spec.computeNormalizedPoints();
    final n = pts.length;
    final sx = size.width / 100.0;
    final sy = size.height / 100.0;

    // Crossing estimation
    var bestDist = double.infinity;
    var cross = const Offset(55, 36);
    var crossIdxA = n ~/ 3;
    for (var i = n ~/ 5; i < (n * 2) ~/ 5; i++) {
      for (var j = (n * 3) ~/ 5; j < (n * 4) ~/ 5; j++) {
        final d = (pts[i] - pts[j]).distanceSquared;
        if (d < bestDist) {
          bestDist = d;
          cross = (pts[i] + pts[j]) * 0.5;
          crossIdxA = i;
        }
      }
    }

    // Calibrated marker point on right upper shoulder
    Offset marker = pts[crossIdxA];
    var bestX = -double.infinity;
    for (final p in pts) {
      if (p.dy >= 20 && p.dy <= 38 && p.dx > bestX) {
        bestX = p.dx;
        marker = p;
      }
    }
    if (progress != null) {
      final idx = ((progress! % 1.0 + 1.0) % 1.0 * n).floor() % n;
      marker = pts[idx];
    }

    final minHw = micro ? spec.microMinHalfWidth : spec.minHalfWidth;
    final maxHw = micro ? spec.microMaxHalfWidth : spec.maxHalfWidth;
    final left = <Offset>[];
    final right = <Offset>[];
    for (var i = 0; i < n; i++) {
      final pPrev = pts[(i - 1 + n) % n];
      final pNext = pts[(i + 1) % n];
      var tx = pNext.dx - pPrev.dx;
      var ty = pNext.dy - pPrev.dy;
      final len = math.sqrt(tx * tx + ty * ty);
      if (len > 0) {
        tx /= len;
        ty /= len;
      }
      final nx = -ty;
      final ny = tx;
      final distCross = (pts[i] - cross).distance;
      final waistFactor = 1.0 - math.exp(-(distCross * distCross) / (23.0 * 23.0));
      final verticalBias = ((pts[i].dy - 12.0) / 76.0).clamp(0.0, 1.0);
      final swell = 0.88 * waistFactor + 0.12 * verticalBias;
      final hw = minHw + (maxHw - minHw) * swell;
      left.add(Offset((pts[i].dx + nx * hw) * sx, (pts[i].dy + ny * hw) * sy));
      right.add(Offset((pts[i].dx - nx * hw) * sx, (pts[i].dy - ny * hw) * sy));
    }

    final path = Path()..fillType = PathFillType.nonZero;
    _addCatmullRom(path, left);
    _addCatmullRom(path, right.reversed.toList(growable: false));

    final dotPt = Offset(marker.dx * sx, marker.dy * sy);
    final dotR = (micro ? spec.microDotRadius : spec.dotRadius) * sx;
    final gapR = (micro ? spec.microGapRadius : spec.gapRadius) * sx;

    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawPath(path, Paint()..color = ink..style = PaintingStyle.fill);
    if (spec.crossClearance) {
      // Crisp micro gap behind one overlapping strand at intersection
      canvas.drawCircle(
        Offset(cross.dx * sx, cross.dy * sy),
        (micro ? 5.2 : 4.2) * sx,
        Paint()..blendMode = BlendMode.clear,
      );
      // Redraw ascending strand cleanly through the gap
      final strand = Path();
      final from = (crossIdxA - 18 + n) % n;
      for (var k = 0; k <= 36; k++) {
        final p = pts[(from + k) % n];
        if (k == 0) {
          strand.moveTo(p.dx * sx, p.dy * sy);
        } else {
          strand.lineTo(p.dx * sx, p.dy * sy);
        }
      }
      canvas.drawPath(
        strand,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = ((minHw + maxHw) * 0.95) * sx
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(dotPt, gapR, Paint()..blendMode = BlendMode.clear);
    canvas.restore();

    canvas.drawCircle(dotPt, dotR, Paint()..color = dotColor);
  }

  void _addCatmullRom(Path path, List<Offset> pts) {
    final n = pts.length;
    path.moveTo(pts[0].dx, pts[0].dy);
    for (var i = 0; i < n; i++) {
      final p0 = pts[(i - 1 + n) % n];
      final p1 = pts[i];
      final p2 = pts[(i + 1) % n];
      final p3 = pts[(i + 2) % n];
      final c1 = Offset(p1.dx + (p2.dx - p0.dx) / 6.0, p1.dy + (p2.dy - p0.dy) / 6.0);
      final c2 = Offset(p2.dx - (p3.dx - p1.dx) / 6.0, p2.dy - (p3.dy - p1.dy) / 6.0);
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    path.close();
  }

  @override
  bool shouldRepaint(covariant _RefinedAnalemmaPainter old) =>
      old.spec != spec ||
      old.ink != ink ||
      old.dotColor != dotColor ||
      old.micro != micro ||
      old.progress != progress;
}

/// Complete R5 Optical Sheet evaluating 4 Analemma variants from 16px to 128px,
/// wordmark lettering options, App Icon, Splash, Header lockup & Share card.
class R5BrandOpticalSheet extends StatelessWidget {
  final V5ColorPalette palette;
  final ImageProvider samplePlate;

  const R5BrandOpticalSheet({
    super.key,
    required this.palette,
    required this.samplePlate,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final sizes = [16.0, 24.0, 32.0, 48.0, 64.0, 128.0];

    return Container(
      color: p.canvasBg,
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'BRAND OPTICAL REFINEMENT SHEET · ANALEMMA GEOMETRY & WORDMARK',
                style: TextStyle(
                  fontFamily: 'Geist',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.7,
                  color: p.accent,
                ),
              ),
              const Spacer(),
              Text(
                '16 · 24 · 32 · 48 · 64 · 128 px',
                style: TextStyle(
                  fontFamily: 'Geist',
                  fontSize: 12,
                  color: p.inkSubtle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // 4 Analemma Scale Matrix Rows
          Expanded(
            flex: 16,
            child: Column(
              children: [
                for (final spec in AnalemmaVariantSpec.variants)
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: spec.code == 'M3' ? p.borderStrong : p.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 280,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '${spec.code} · ${spec.name}',
                                      style: TextStyle(
                                        fontFamily: 'Geist',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: p.ink,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  spec.rationale,
                                  style: TextStyle(
                                    fontFamily: 'Geist',
                                    fontSize: 11.5,
                                    color: p.inkSubtle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                for (final sz in sizes)
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      RefinedAnalemmaMark(
                                        spec: spec,
                                        size: sz,
                                        ink: p.ink,
                                        dotColor: p.accent,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${sz.toInt()}',
                                        style: TextStyle(
                                          fontFamily: 'Geist',
                                          fontSize: 10,
                                          color: p.inkSubtle,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Bottom Application Contexts: Wordmark Lettering, App Icon, Header, Shareable Card
          Expanded(
            flex: 6,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Wordmarks comparison
                Expanded(
                  flex: 4,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'WORDMARK COMPARISON',
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.7,
                            color: p.accent,
                          ),
                        ),
                        _wordmarkRow(p, AnalemmaVariantSpec.variants[3], 'Geist', 'Geist w600 (-0.025em)', -0.55),
                        _wordmarkRow(p, AnalemmaVariantSpec.variants[2], 'PlusJakartaSans', 'Plus Jakarta w600', -0.9),
                        _wordmarkRow(p, AnalemmaVariantSpec.variants[0], 'SpaceGrotesk', 'Space Grotesk V4', -0.7),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // App Icon + Splash tile
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'APP ICON & SPLASH',
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.7,
                            color: p.accent,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Obsidian spectral App Icon
                            Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(19),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF131928), Color(0xFF07080D)],
                                ),
                                border: Border.all(color: const Color(0x368CA6FF)),
                              ),
                              child: Center(
                                child: RefinedAnalemmaMark(
                                  spec: AnalemmaVariantSpec.variants[3],
                                  size: 58,
                                  ink: const Color(0xFFF3F5FA),
                                  dotColor: const Color(0xFF8CA6FF),
                                ),
                              ),
                            ),
                            // Light Mineral App Icon
                            Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(19),
                                color: const Color(0xFFF6F8FC),
                                border: Border.all(color: const Color(0x2010131C)),
                              ),
                              child: Center(
                                child: RefinedAnalemmaMark(
                                  spec: AnalemmaVariantSpec.variants[3],
                                  size: 58,
                                  ink: const Color(0xFF10131C),
                                  dotColor: const Color(0xFF2649DB),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Sculpted M3 (68% fill) · Cobalt coordinate',
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 11,
                            color: p.inkSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Shareable Card context preview (uncropped 16:10 plate + credit + Day NNN)
                Expanded(
                  flex: 4,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF080A0F),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0x366B88FF)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: SizedBox(
                              width: double.infinity,
                              child: Image(image: samplePlate, fit: BoxFit.contain),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Carina Nebula Complex',
                                    style: TextStyle(
                                      fontFamily: 'Geist',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'NASA, STScI, Caltech/IPAC · Day 342 · 2026-12-08',
                                    style: TextStyle(
                                      fontFamily: 'Geist',
                                      fontSize: 10,
                                      color: Color(0xFF9FB0CE),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            RefinedAnalemmaMark(
                              spec: AnalemmaVariantSpec.variants[3],
                              size: 16,
                              ink: Colors.white,
                              dotColor: const Color(0xFF6B8AFF),
                            ),
                            const SizedBox(width: 5),
                            const Text(
                              'appod',
                              style: TextStyle(
                                fontFamily: 'Geist',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.3,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _wordmarkRow(
    V5ColorPalette p,
    AnalemmaVariantSpec spec,
    String family,
    String note,
    double tracking,
  ) {
    return Row(
      children: [
        RefinedAnalemmaMark(spec: spec, size: 22, ink: p.ink, dotColor: p.accent),
        const SizedBox(width: 9),
        Text(
          'appod',
          style: TextStyle(
            fontFamily: family,
            fontSize: 22,
            fontWeight: FontWeight.w600,
            letterSpacing: tracking,
            height: 1.0,
            color: p.ink,
          ),
        ),
        const Spacer(),
        Text(
          note,
          style: TextStyle(fontFamily: 'Geist', fontSize: 11, color: p.inkSubtle),
        ),
      ],
    );
  }
}
