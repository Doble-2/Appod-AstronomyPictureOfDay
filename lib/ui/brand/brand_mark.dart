import 'package:flutter/material.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';

/// Visual variant of the Appod Analemma mark (v4 sculpted silhouette).
enum BrandVariant {
  /// Positive monochrome mark (Carbon ink + Cobalt coordinate marker on paper).
  core,

  /// Inverse monochrome mark (Chalk ink + Cobalt coordinate marker on obsidian).
  inverse,

  /// Luminous platinum-to-chalk trajectory + surgical Cobalt coordinate dot.
  solar,

  /// Optically reinforced mark for compact contexts (<= 24 px).
  micro,
}

enum BrandLockupLayout { horizontal, stacked, markOnly }

/// Single source of truth for the Appod Analemma symbol (v4).
///
/// Renders the sculpted variable-width trajectory from [SolarTrajectory] with
/// a crisp optical separation gap around the calibrated coordinate marker.
class BrandMark extends StatelessWidget {
  final BrandVariant variant;
  final double size;
  final bool decorative;
  final String? semanticLabel;
  final Color? color;
  final Color? dotColor;
  final double? progress;

  const BrandMark({
    super.key,
    this.variant = BrandVariant.core,
    this.size = 28,
    this.decorative = true,
    this.semanticLabel,
    this.color,
    this.dotColor,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isMicroSize = size <= 24;
    final resolvedVariant = (isMicroSize && variant != BrandVariant.solar)
        ? BrandVariant.micro
        : variant;
    final isSolar = resolvedVariant == BrandVariant.solar;
    final ink = color ??
        switch (resolvedVariant) {
          BrandVariant.core =>
            brightness == Brightness.dark ? const Color(0xFFF4F1EA) : const Color(0xFF111113),
          BrandVariant.inverse => const Color(0xFFF4F1EA),
          BrandVariant.micro =>
            brightness == Brightness.dark ? const Color(0xFFF4F1EA) : const Color(0xFF111113),
          BrandVariant.solar => const Color(0xFFF4F1EA),
        };
    final coordColor = dotColor ??
        (isSolar || resolvedVariant == BrandVariant.inverse || brightness == Brightness.dark
            ? const Color(0xFF8AA8FF)
            : const Color(0xFF1B3EC7));

    final painter = CustomPaint(
      size: Size.square(size),
      painter: _BrandMarkPainter(
        variant: resolvedVariant,
        ink: ink,
        dotColor: coordColor,
        solar: isSolar,
        progress: progress,
        micro: resolvedVariant == BrandVariant.micro || isMicroSize,
      ),
    );

    if (decorative) {
      return ExcludeSemantics(child: painter);
    }
    return Semantics(
      image: true,
      label: semanticLabel ?? 'Appod',
      child: ExcludeSemantics(child: painter),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  final BrandVariant variant;
  final Color ink;
  final Color dotColor;
  final bool solar;
  final double? progress;
  final bool micro;

  const _BrandMarkPainter({
    required this.variant,
    required this.ink,
    required this.dotColor,
    required this.solar,
    required this.progress,
    required this.micro,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final ribbon = SolarTrajectory.buildRibbonPath(size, micro: micro);
    final scale = size.width / SolarTrajectory.boxSize;
    final dotR = (micro ? 6.4 : 4.9) * scale;
    final gapR = (micro ? 11.2 : 9.6) * scale;

    final ribbonPaint = Paint()..style = PaintingStyle.fill;
    if (solar) {
      ribbonPaint.shader = const LinearGradient(
        begin: Alignment(-0.76, 0.84),
        end: Alignment(0.76, -0.84),
        colors: [Color(0xFFB8C4DC), Color(0xFFF4F1EA), Color(0xFF8AA8FF)],
        stops: [0.0, 0.54, 1.0],
      ).createShader(Offset.zero & size);
    } else {
      ribbonPaint.color = ink;
    }

    final dotCenter = progress == null
        ? SolarTrajectory.fixedMarkerPoint(size)
        : SolarTrajectory.pointAtProgress(progress!, size);

    // Optical separation gap cleanly breaks the orbit behind the coordinate dot.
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
  bool shouldRepaint(_BrandMarkPainter old) =>
      old.variant != variant ||
      old.ink != ink ||
      old.dotColor != dotColor ||
      old.solar != solar ||
      old.progress != progress ||
      old.micro != micro;
}

/// Authoritative brand lockup pairing the V5 M3 Analemma with poised
/// lowercase `appod` typography (`Geist w600`).
class BrandLockup extends StatelessWidget {
  final BrandVariant? variant;
  final BrandLockupLayout layout;
  final double markSize;
  final double? wordmarkSize;
  final double? spacing;
  final bool showTagline;
  final String? tagline;
  final bool decorative;
  final Color? color;

  const BrandLockup({
    super.key,
    this.variant,
    this.layout = BrandLockupLayout.horizontal,
    this.markSize = 24,
    this.wordmarkSize,
    this.spacing,
    this.showTagline = false,
    this.tagline,
    this.decorative = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final resolvedVariant = variant ??
        (brightness == Brightness.dark ? BrandVariant.solar : BrandVariant.core);
    final isLightText = resolvedVariant == BrandVariant.inverse ||
        resolvedVariant == BrandVariant.solar ||
        brightness == Brightness.dark;
    final textColor = color ??
        (isLightText ? const Color(0xFFF4F1EA) : const Color(0xFF111113));
    final mutedColor = isLightText
        ? const Color(0xFFB5B2AA)
        : const Color(0xFF47464A);

    final mark = BrandMark(
      variant: resolvedVariant,
      size: markSize,
      decorative: true,
      color: resolvedVariant == BrandVariant.solar ? null : color,
    );

    if (layout == BrandLockupLayout.markOnly) {
      return decorative
          ? mark
          : Semantics(label: 'appod', image: true, child: mark);
    }

    final fontSize = wordmarkSize ??
        markSize * (layout == BrandLockupLayout.stacked ? 0.68 : 0.80);
    final wordmarkStyle = TextStyle(
      fontFamily: 'Geist',
      fontWeight: FontWeight.w600,
      fontSize: fontSize,
      height: 1.0,
      letterSpacing: -0.025 * fontSize,
      color: textColor,
      decoration: TextDecoration.none,
    );

    final gap = spacing ?? markSize * 0.36;
    final content = layout == BrandLockupLayout.stacked
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              mark,
              SizedBox(height: gap * 1.1),
              Text('appod', style: wordmarkStyle),
              if (showTagline && (tagline ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  tagline!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Geist',
                    fontWeight: FontWeight.w400,
                    fontSize: 12,
                    letterSpacing: 0.1,
                    color: mutedColor,
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              mark,
              SizedBox(width: gap),
              Padding(
                padding: EdgeInsets.only(bottom: markSize * 0.04),
                child: Text('appod', style: wordmarkStyle),
              ),
            ],
          );

    if (decorative) return ExcludeSemantics(child: content);
    return Semantics(
      label: showTagline && (tagline ?? '').isNotEmpty ? 'appod. $tagline' : 'appod',
      child: ExcludeSemantics(child: content),
    );
  }
}

/// Platform app-icon surface: matte obsidian square with subtle hairline edge
/// and sculpted Solar Analemma (no radial neon glow).
class AppIcon extends StatelessWidget {
  final double size;
  final bool solar;

  const AppIcon({super.key, this.size = 64, this.solar = true});

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.22;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF050608),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0x388AA8FF)),
      ),
      child: Center(
        child: BrandMark(
          variant: solar ? BrandVariant.solar : BrandVariant.inverse,
          size: size * 0.77,
          decorative: true,
        ),
      ),
    );
  }
}
