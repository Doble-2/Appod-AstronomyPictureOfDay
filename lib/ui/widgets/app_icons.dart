import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Custom 1.65px astronomical telemetry icon set replacing generic Material glyphs.
enum AppGlyph {
  solarMeridian,
  solarOrbit,
  pulsarStar,
  pulsarStarFilled,
  bookmarkPlate,
  bookmarkPlateFilled,
  lunarCrescent,
  orbitalRings,
  reticle,
  calendarGrid,
  playFrame,
  downloadTray,
  shareUp,
  exploreLens,
  arrowRight,
  arrowLeft,
  externalArrow,
  chevronLeft,
  chevronRight,
}

/// Crisp vector glyph painted cleanly on a 24x24 virtual grid.
class AppIconGlyph extends StatelessWidget {
  final AppGlyph glyph;
  final double size;
  final Color? color;
  final double strokeWidth;

  const AppIconGlyph(
    this.glyph, {
    super.key,
    this.size = 18,
    this.color,
    this.strokeWidth = 1.65,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? IconTheme.of(context).color ?? const Color(0xFFEDF2FF);
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _AppGlyphPainter(
            glyph: glyph,
            color: resolvedColor,
            strokeWidth: strokeWidth,
          ),
        ),
      ),
    );
  }
}

class _AppGlyphPainter extends CustomPainter {
  final AppGlyph glyph;
  final Color color;
  final double strokeWidth;

  const _AppGlyphPainter({
    required this.glyph,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 24.0;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * (size.width / 24.0).clamp(0.85, 1.35)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    Offset p(double x, double y) => Offset(x * s, y * s);

    switch (glyph) {
      case AppGlyph.solarMeridian:
        canvas.drawCircle(p(12, 12), 3.3 * s, stroke);
        canvas.drawLine(p(12, 2.8), p(12, 5.6), stroke);
        canvas.drawLine(p(12, 18.4), p(12, 21.2), stroke);
        canvas.drawLine(p(2.8, 12), p(5.6, 12), stroke);
        canvas.drawLine(p(18.4, 12), p(21.2, 12), stroke);
      case AppGlyph.solarOrbit:
        canvas.save();
        canvas.translate(12 * s, 12 * s);
        canvas.rotate(-0.34);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 17.0 * s, height: 9.0 * s),
          stroke,
        );
        canvas.restore();
        canvas.drawCircle(p(12, 12), 1.6 * s, fill);
        canvas.drawCircle(p(18.6, 8.2), 1.9 * s, fill);
      case AppGlyph.pulsarStar:
      case AppGlyph.pulsarStarFilled:
        final path = Path()
          ..moveTo(12 * s, 2.5 * s)
          ..lineTo(14.5 * s, 9.5 * s)
          ..lineTo(21.5 * s, 12 * s)
          ..lineTo(14.5 * s, 14.5 * s)
          ..lineTo(12 * s, 21.5 * s)
          ..lineTo(9.5 * s, 14.5 * s)
          ..lineTo(2.5 * s, 12 * s)
          ..lineTo(9.5 * s, 9.5 * s)
          ..close();
        if (glyph == AppGlyph.pulsarStarFilled) {
          canvas.drawPath(path, fill);
        }
        canvas.drawPath(path, stroke);
      case AppGlyph.bookmarkPlate:
      case AppGlyph.bookmarkPlateFilled:
        final crispStroke = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke.strokeWidth
          ..strokeCap = StrokeCap.square
          ..strokeJoin = StrokeJoin.miter;
        final ribbon = Path()
          ..moveTo(6.2 * s, 3.5 * s)
          ..lineTo(17.8 * s, 3.5 * s)
          ..lineTo(17.8 * s, 20.5 * s)
          ..lineTo(12.0 * s, 15.8 * s)
          ..lineTo(6.2 * s, 20.5 * s)
          ..close();
        if (glyph == AppGlyph.bookmarkPlateFilled) {
          canvas.drawPath(ribbon, fill);
        }
        canvas.drawPath(ribbon, crispStroke);
      case AppGlyph.lunarCrescent:
        final crescent = Path()
          ..moveTo(15.2 * s, 4.4 * s)
          ..arcToPoint(
            p(19.6, 15.6),
            radius: Radius.circular(8.0 * s),
            clockwise: false,
            largeArc: true,
          )
          ..arcToPoint(
            p(15.2, 4.4),
            radius: Radius.circular(6.6 * s),
            clockwise: true,
          );
        canvas.drawPath(crescent, stroke);
      case AppGlyph.orbitalRings:
        canvas.drawCircle(p(12, 12), 3.1 * s, stroke);
        const radius = 8.4;
        const segments = 6;
        for (var i = 0; i < segments; i++) {
          final start = (i * (2 * math.pi / segments)) + 0.16;
          canvas.drawArc(
            Rect.fromCircle(center: p(12, 12), radius: radius * s),
            start,
            0.62,
            false,
            stroke,
          );
        }
      case AppGlyph.reticle:
        // 4 corner viewfinder brackets
        canvas.drawPath(
          Path()
            ..moveTo(4 * s, 9 * s)
            ..lineTo(4 * s, 4 * s)
            ..lineTo(9 * s, 4 * s)
            ..moveTo(15 * s, 4 * s)
            ..lineTo(20 * s, 4 * s)
            ..lineTo(20 * s, 9 * s)
            ..moveTo(4 * s, 15 * s)
            ..lineTo(4 * s, 20 * s)
            ..lineTo(9 * s, 20 * s)
            ..moveTo(15 * s, 20 * s)
            ..lineTo(20 * s, 20 * s)
            ..lineTo(20 * s, 15 * s),
          stroke,
        );
      case AppGlyph.calendarGrid:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(3.2 * s, 5.2 * s, 17.6 * s, 15.2 * s),
            Radius.circular(2.4 * s),
          ),
          stroke,
        );
        canvas.drawLine(p(3.2, 10.2), p(20.8, 10.2), stroke);
        canvas.drawLine(p(8, 3), p(8, 6.8), stroke);
        canvas.drawLine(p(16, 3), p(16, 6.8), stroke);
        canvas.drawCircle(p(12, 15.2), 1.4 * s, fill);
      case AppGlyph.playFrame:
        final tri = Path()
          ..moveTo(7.5 * s, 5.2 * s)
          ..lineTo(19.2 * s, 12 * s)
          ..lineTo(7.5 * s, 18.8 * s)
          ..close();
        canvas.drawPath(tri, fill);
        canvas.drawPath(tri, stroke);
      case AppGlyph.downloadTray:
        canvas.drawLine(p(12, 3.5), p(12, 15.5), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(7.2 * s, 11.2 * s)
            ..lineTo(12 * s, 16 * s)
            ..lineTo(16.8 * s, 11.2 * s),
          stroke,
        );
        canvas.drawLine(p(4.8, 19.5), p(19.2, 19.5), stroke);
      case AppGlyph.shareUp:
        canvas.drawLine(p(12, 15.5), p(12, 3.8), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(7.2 * s, 8.2 * s)
            ..lineTo(12 * s, 3.5 * s)
            ..lineTo(16.8 * s, 8.2 * s),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5 * s, 15 * s)
            ..lineTo(5 * s, 18.2 * s)
            ..quadraticBezierTo(5 * s, 20 * s, 6.8 * s, 20 * s)
            ..lineTo(17.2 * s, 20 * s)
            ..quadraticBezierTo(19 * s, 20 * s, 19 * s, 18.2 * s)
            ..lineTo(19 * s, 15 * s),
          stroke,
        );
      case AppGlyph.exploreLens:
        canvas.drawCircle(p(10.8, 10.8), 6.0 * s, stroke);
        canvas.drawLine(p(15.2, 15.2), p(20.2, 20.2), stroke);
      case AppGlyph.arrowRight:
        canvas.drawLine(p(4.5, 12), p(19.5, 12), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(13.5 * s, 6.2 * s)
            ..lineTo(19.5 * s, 12 * s)
            ..lineTo(13.5 * s, 17.8 * s),
          stroke,
        );
      case AppGlyph.arrowLeft:
        canvas.drawLine(p(19.5, 12), p(4.5, 12), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(10.5 * s, 6.2 * s)
            ..lineTo(4.5 * s, 12 * s)
            ..lineTo(10.5 * s, 17.8 * s),
          stroke,
        );
      case AppGlyph.externalArrow:
        canvas.drawLine(p(6.5, 17.5), p(17.5, 6.5), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(9.5 * s, 6.5 * s)
            ..lineTo(17.5 * s, 6.5 * s)
            ..lineTo(17.5 * s, 14.5 * s),
          stroke,
        );
      case AppGlyph.chevronLeft:
        canvas.drawPath(
          Path()
            ..moveTo(14.8 * s, 5.8 * s)
            ..lineTo(8.5 * s, 12 * s)
            ..lineTo(14.8 * s, 18.2 * s),
          stroke,
        );
      case AppGlyph.chevronRight:
        canvas.drawPath(
          Path()
            ..moveTo(9.2 * s, 5.8 * s)
            ..lineTo(15.5 * s, 12 * s)
            ..lineTo(9.2 * s, 18.2 * s),
          stroke,
        );
    }
  }

  @override
  bool shouldRepaint(_AppGlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
