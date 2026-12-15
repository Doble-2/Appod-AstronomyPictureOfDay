import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/exploration/chromatic_lab.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';

/// Crisp stroke-consistent vector UI glyphs avoiding system/fallback icon tofu.
enum V5GlyphKind {
  arrowRight,
  bookmark,
  play,
  chevronLeft,
  calendar,
  solarOrbit,
  solarMeridian,
  expand,
  sparkles,
}

class V5Glyph extends StatelessWidget {
  final V5GlyphKind kind;
  final double size;
  final Color color;
  final bool filled;

  const V5Glyph(
    this.kind, {
    super.key,
    this.size = 18,
    required this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _V5GlyphPainter(kind: kind, color: color, filled: filled),
    );
  }
}

class _V5GlyphPainter extends CustomPainter {
  final V5GlyphKind kind;
  final Color color;
  final bool filled;

  const _V5GlyphPainter({
    required this.kind,
    required this.color,
    required this.filled,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, s * 0.095)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case V5GlyphKind.arrowRight:
        canvas.drawLine(Offset(s * 0.18, s * 0.5), Offset(s * 0.80, s * 0.5), stroke);
        final head = Path()
          ..moveTo(s * 0.54, s * 0.24)
          ..lineTo(s * 0.82, s * 0.5)
          ..lineTo(s * 0.54, s * 0.76);
        canvas.drawPath(head, stroke);
      case V5GlyphKind.bookmark:
        final p = Path()
          ..moveTo(s * 0.25, s * 0.16)
          ..lineTo(s * 0.75, s * 0.16)
          ..lineTo(s * 0.75, s * 0.84)
          ..lineTo(s * 0.50, s * 0.67)
          ..lineTo(s * 0.25, s * 0.84)
          ..close();
        if (filled) {
          canvas.drawPath(p, Paint()..color = color..style = PaintingStyle.fill);
        } else {
          canvas.drawPath(p, stroke);
        }
      case V5GlyphKind.play:
        final p = Path()
          ..moveTo(s * 0.34, s * 0.24)
          ..lineTo(s * 0.78, s * 0.50)
          ..lineTo(s * 0.34, s * 0.76)
          ..close();
        canvas.drawPath(p, Paint()..color = color..style = PaintingStyle.fill);
      case V5GlyphKind.chevronLeft:
        final p = Path()
          ..moveTo(s * 0.62, s * 0.22)
          ..lineTo(s * 0.34, s * 0.50)
          ..lineTo(s * 0.62, s * 0.78);
        canvas.drawPath(p, stroke);
      case V5GlyphKind.calendar:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(s * 0.16, s * 0.22, s * 0.68, s * 0.62),
            Radius.circular(s * 0.10),
          ),
          stroke,
        );
        canvas.drawLine(Offset(s * 0.16, s * 0.42), Offset(s * 0.84, s * 0.42), stroke);
        canvas.drawLine(Offset(s * 0.34, s * 0.14), Offset(s * 0.34, s * 0.28), stroke);
        canvas.drawLine(Offset(s * 0.66, s * 0.14), Offset(s * 0.66, s * 0.28), stroke);
      case V5GlyphKind.expand:
        final p = Path()
          ..moveTo(s * 0.18, s * 0.38)
          ..lineTo(s * 0.18, s * 0.18)
          ..lineTo(s * 0.38, s * 0.18)
          ..moveTo(s * 0.62, s * 0.18)
          ..lineTo(s * 0.82, s * 0.18)
          ..lineTo(s * 0.82, s * 0.38)
          ..moveTo(s * 0.82, s * 0.62)
          ..lineTo(s * 0.82, s * 0.82)
          ..lineTo(s * 0.62, s * 0.82)
          ..moveTo(s * 0.38, s * 0.82)
          ..lineTo(s * 0.18, s * 0.82)
          ..lineTo(s * 0.18, s * 0.62);
        canvas.drawPath(p, stroke);
      case V5GlyphKind.sparkles:
        canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.16, stroke);
        canvas.drawLine(Offset(s * 0.5, s * 0.12), Offset(s * 0.5, s * 0.24), stroke);
        canvas.drawLine(Offset(s * 0.5, s * 0.76), Offset(s * 0.5, s * 0.88), stroke);
        canvas.drawLine(Offset(s * 0.12, s * 0.5), Offset(s * 0.24, s * 0.5), stroke);
        canvas.drawLine(Offset(s * 0.76, s * 0.5), Offset(s * 0.88, s * 0.5), stroke);
      case V5GlyphKind.solarOrbit:
        // Simplified orbital eclipse + coordinate point dedicated to Solar Index
        canvas.save();
        canvas.translate(s * 0.5, s * 0.5);
        canvas.rotate(-0.35);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: s * 0.72, height: s * 0.38),
          stroke,
        );
        canvas.restore();
        canvas.drawCircle(
          Offset(s * 0.5, s * 0.5),
          s * 0.08,
          Paint()..color = color..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          Offset(s * 0.78, s * 0.34),
          s * 0.09,
          Paint()..color = color..style = PaintingStyle.fill,
        );
      case V5GlyphKind.solarMeridian:
        // Solar zenith reticle glyph for Today navigation tab (distinct from wordmark Analemma)
        canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.14, stroke);
        canvas.drawLine(Offset(s * 0.5, s * 0.12), Offset(s * 0.5, s * 0.24), stroke);
        canvas.drawLine(Offset(s * 0.5, s * 0.76), Offset(s * 0.5, s * 0.88), stroke);
        canvas.drawLine(Offset(s * 0.12, s * 0.5), Offset(s * 0.24, s * 0.5), stroke);
        canvas.drawLine(Offset(s * 0.76, s * 0.5), Offset(s * 0.88, s * 0.5), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _V5GlyphPainter old) =>
      old.kind != kind || old.color != color || old.filled != filled;
}

enum V5TypoTreatment {
  t1ContemporaryGrotesk,
  t2ScientificExpressive,
  t3SoftPrecision,
}

class V5TypographySpec {
  final V5TypoTreatment id;
  final String code;
  final String label;
  final String displayFont;
  final String uiFont;
  final String numericFont;
  final String pairingSummary;
  final double displayLetterSpacing;
  final double displayHeight;
  final FontWeight displayWeight;
  final double bodyHeight;

  const V5TypographySpec({
    required this.id,
    required this.code,
    required this.label,
    required this.displayFont,
    required this.uiFont,
    required this.numericFont,
    required this.pairingSummary,
    required this.displayLetterSpacing,
    required this.displayHeight,
    required this.displayWeight,
    required this.bodyHeight,
  });

  static List<V5TypographySpec> get all => const [
        V5TypographySpec(
          id: V5TypoTreatment.t1ContemporaryGrotesk,
          code: 'T1',
          label: 'Contemporary Grotesk',
          displayFont: 'Geist',
          uiFont: 'Geist',
          numericFont: 'Geist',
          pairingSummary: 'Geist Display w600 (-0.03em) · Geist UI · Tabular figures only for archive coordinates',
          displayLetterSpacing: -1.15,
          displayHeight: 1.06,
          displayWeight: FontWeight.w600,
          bodyHeight: 1.56,
        ),
        V5TypographySpec(
          id: V5TypoTreatment.t2ScientificExpressive,
          code: 'T2',
          label: 'Scientific Expressive',
          displayFont: 'SpaceGrotesk',
          uiFont: 'InstrumentSans',
          numericFont: 'JetBrainsMono',
          pairingSummary: 'Space Grotesk Display w700 (-0.025em) · Instrument Sans UI · Restrained tabular coordinates',
          displayLetterSpacing: -1.0,
          displayHeight: 1.08,
          displayWeight: FontWeight.w700,
          bodyHeight: 1.55,
        ),
        V5TypographySpec(
          id: V5TypoTreatment.t3SoftPrecision,
          code: 'T3',
          label: 'Soft Precision',
          displayFont: 'PlusJakartaSans',
          uiFont: 'InterTight',
          numericFont: 'PlusJakartaSans',
          pairingSummary: 'Plus Jakarta Sans Display w600 (-0.02em) · Inter Tight UI · Warm humanist precision',
          displayLetterSpacing: -0.9,
          displayHeight: 1.09,
          displayWeight: FontWeight.w600,
          bodyHeight: 1.58,
        ),
      ];
}

/// Renders one typography treatment across full Today hero, text-only architectural card
/// (proving modern identity even without a photograph), and 7 real APOD title edge cases.
class R3TypographySpecimenPage extends StatelessWidget {
  final V5TypographySpec spec;
  final V5ColorPalette palette;
  final ExplorationMediaFixture media;

  const R3TypographySpecimenPage({
    super.key,
    required this.spec,
    required this.palette,
    required this.media,
  });

  static const titleStressCases = <(String kind, String title, String meta)>[
    ('SHORT', 'Solar Eclipse over Patagonia', '2020-12-14'),
    ('LONG', 'Carina Nebula Complex from Roman Space Telescope', '2026-12-08'),
    (
      'EXTREME',
      'Deep Wide-Field Emission Filament Complex Across the Northern Cygnus Rift and Veil Supernova Remnant Arcs',
      '2026-12-04',
    ),
    ('SCIENTIFIC', 'NGC 6357: Ionization Fronts Around Pismis 24-1 & OB3 Cluster', '2025-07-19'),
    ('NUMERIC / COORDS', 'JWST NIRCam 4.44 μm + 2.00 μm Composite · SN 1987A (RA 05h 35m)', '2024-09-01'),
    ('INTERNATIONAL ES', 'Nebulosa del Velo: Filamentos de Oxígeno Ionizado en Cisne — Misión Sofía', '2026-11-12'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = media.spectral;
    const tabular = [FontFeature.tabularFigures()];

    return Container(
      color: p.canvasBg,
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top specimen banner
          Row(
            children: [
              BrandMark(size: 22, color: p.ink, dotColor: p.accent),
              const SizedBox(width: 10),
              Text(
                '${spec.code} · ${spec.label}',
                style: TextStyle(
                  fontFamily: spec.displayFont,
                  fontSize: 18,
                  fontWeight: spec.displayWeight,
                  letterSpacing: -0.4,
                  color: p.ink,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                spec.pairingSummary,
                style: TextStyle(
                  fontFamily: spec.uiFont,
                  fontSize: 12,
                  color: p.inkSubtle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Upper band: Live Today Composition + Text-Only Architectural Specimen
          Expanded(
            flex: 11,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left: Real Today stage with photography
                Expanded(
                  flex: 7,
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.voidBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: const Alignment(0.62, -0.2),
                                radius: 1.0,
                                colors: [
                                  s.primary.withValues(alpha: 0.22),
                                  s.secondary.withValues(alpha: 0.08),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'December 8, 2026',
                                      style: TextStyle(
                                        fontFamily: spec.uiFont,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: p.accent,
                                        fontFeatures: tabular,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      media.title,
                                      style: TextStyle(
                                        fontFamily: spec.displayFont,
                                        fontSize: 34,
                                        fontWeight: spec.displayWeight,
                                        height: spec.displayHeight,
                                        letterSpacing: spec.displayLetterSpacing,
                                        color: p.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      media.credit,
                                      style: TextStyle(
                                        fontFamily: spec.uiFont,
                                        fontSize: 12.5,
                                        color: p.inkSubtle,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      media.summary,
                                      style: TextStyle(
                                        fontFamily: spec.uiFont,
                                        fontSize: 14,
                                        height: spec.bodyHeight,
                                        color: p.inkMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 11,
                                          ),
                                          decoration: BoxDecoration(
                                            color: p.accent,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'Explore plate',
                                                style: TextStyle(
                                                  fontFamily: spec.uiFont,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: p.accentInk,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              V5Glyph(
                                                V5GlyphKind.arrowRight,
                                                size: 16,
                                                color: p.accentInk,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: p.surface,
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(color: p.borderStrong),
                                          ),
                                          child: Center(
                                            child: V5Glyph(
                                              V5GlyphKind.bookmark,
                                              size: 18,
                                              color: p.ink,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                flex: 6,
                                child: AspectRatio(
                                  aspectRatio: 1280 / 796,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image(image: media.image, fit: BoxFit.contain),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                // Right: Photo-less modern archive identity card (§09)
                Expanded(
                  flex: 4,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'WITHOUT PHOTOGRAPHY · SETTINGS / ARCHIVE',
                              style: TextStyle(
                                fontFamily: spec.uiFont,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.7,
                                color: p.accent,
                              ),
                            ),
                            BrandMark(size: 18, color: p.ink, dotColor: p.accent),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Every observation preserved since 1995.',
                          style: TextStyle(
                            fontFamily: spec.displayFont,
                            fontSize: 25,
                            fontWeight: spec.displayWeight,
                            height: 1.12,
                            letterSpacing: spec.displayLetterSpacing * 0.75,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Independent interface hierarchy tested cleanly without hero photography: balanced UI Sans labels paired with selective tabular archive precision.',
                          style: TextStyle(
                            fontFamily: spec.uiFont,
                            fontSize: 13,
                            height: 1.52,
                            color: p.inkMuted,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: p.elevated,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: p.border),
                          ),
                          child: Column(
                            children: [
                              _specRow(p, 'Archive span', '1995-06-16 → Present', tabular),
                              const SizedBox(height: 8),
                              _specRow(p, 'Sync status', 'Local + Cloud Active', tabular),
                              const SizedBox(height: 8),
                              _specRow(p, 'Temporal mode', 'Solar Index + Calendar', tabular),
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
          const SizedBox(height: 18),
          // Bottom band: Real APOD 6 title stress test cards
          Expanded(
            flex: 9,
            child: GridView.count(
              crossAxisCount: 3,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 2.35,
              children: [
                for (final (kind, title, date) in titleStressCases)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              kind,
                              style: TextStyle(
                                fontFamily: spec.uiFont,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.6,
                                color: p.accent,
                              ),
                            ),
                            Text(
                              date,
                              style: TextStyle(
                                fontFamily: spec.numericFont,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                fontFeatures: tabular,
                                color: p.inkSubtle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontFamily: spec.displayFont,
                              fontSize: title.length > 72 ? 19 : 23,
                              fontWeight: spec.displayWeight,
                              height: spec.displayHeight * 1.05,
                              letterSpacing: spec.displayLetterSpacing * 0.65,
                              color: p.ink,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _specRow(
    V5ColorPalette p,
    String k,
    String v,
    List<FontFeature> tabular,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          k,
          style: TextStyle(
            fontFamily: spec.uiFont,
            fontSize: 12.5,
            color: p.inkMuted,
          ),
        ),
        Text(
          v,
          style: TextStyle(
            fontFamily: spec.numericFont,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            fontFeatures: tabular,
            color: p.ink,
          ),
        ),
      ],
    );
  }
}
