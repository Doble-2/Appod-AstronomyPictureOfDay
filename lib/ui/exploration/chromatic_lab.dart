import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';

/// Shared fixture descriptor for visual exploration rounds.
class ExplorationMediaFixture {
  final String id;
  final String date;
  final String title;
  final String credit;
  final String summary;
  final ImageProvider image;
  final bool isVideo;
  final V5SpectralSample spectral;

  const ExplorationMediaFixture({
    required this.id,
    required this.date,
    required this.title,
    required this.credit,
    required this.summary,
    required this.image,
    required this.spectral,
    this.isVideo = false,
  });
}

/// Isolated Round 2 comparison surface displaying Today + Temporal strip under
/// identical photography, geometry, and typography while varying only color & atmosphere.
class R2ChromaticTodayCard extends StatelessWidget {
  final V5ColorPalette palette;
  final ExplorationMediaFixture media;
  final String displayFontFamily;
  final String uiFontFamily;

  const R2ChromaticTodayCard({
    super.key,
    required this.palette,
    required this.media,
    this.displayFontFamily = 'Geist',
    this.uiFontFamily = 'Geist',
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final isDark = p.brightness == Brightness.dark;
    final s = media.spectral;
    final diagramMode = s.mediaClass == SpectralMediaClass.brightDiagram;
    final effectiveSurface = p.dynamicSurfaceWash > 0
        ? Color.alphaBlend(
            (isDark ? s.ambientWash : s.lightHalo)
                .withValues(alpha: diagramMode ? 0.04 : p.dynamicSurfaceWash),
            p.surface,
          )
        : p.surface;

    return Container(
      decoration: BoxDecoration(
        color: p.canvasBg,
        border: Border.all(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Spectral Atmospheric Field derived directly from the observation.
          if (p.allowDynamicAtmosphere) ...[
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.56, -0.18),
                    radius: 1.05,
                    colors: [
                      (isDark ? s.primary : s.lightHalo).withValues(
                        alpha: diagramMode
                            ? (isDark ? 0.12 : 0.25)
                            : (p.territory == V5ChromaticTerritory.chromaticObservatory
                                ? (isDark ? 0.26 : 0.42)
                                : (isDark ? 0.14 : 0.22)),
                      ),
                      (isDark ? s.secondary : p.accent).withValues(
                        alpha: p.territory == V5ChromaticTerritory.chromaticObservatory
                            ? (isDark ? 0.12 : 0.12)
                            : (isDark ? 0.05 : 0.06),
                      ),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            if (isDark)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                      colors: [
                        s.ambientWash.withValues(
                          alpha: p.territory == V5ChromaticTerritory.chromaticObservatory
                              ? 0.22
                              : 0.08,
                        ),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(36, 20, 36, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(p, effectiveSurface),
                const SizedBox(height: 16),
                _buildTemporalStrip(p, effectiveSurface),
                const SizedBox(height: 22),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _buildCopyColumn(p, s, effectiveSurface),
                      ),
                      const SizedBox(width: 34),
                      Expanded(
                        flex: 7,
                        child: _buildPlateStage(p, s, effectiveSurface),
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

  Widget _buildHeader(V5ColorPalette p, Color surface) {
    return Row(
      children: [
        BrandMark(
          size: 24,
          color: p.ink,
          dotColor: p.accent,
        ),
        const SizedBox(width: 10),
        Text(
          'appod',
          style: TextStyle(
            fontFamily: displayFontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: p.ink,
          ),
        ),
        const SizedBox(width: 14),
        Container(width: 1, height: 14, color: p.borderStrong),
        const SizedBox(width: 14),
        Text(
          '${p.code} · ${p.name}',
          style: TextStyle(
            fontFamily: uiFontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: p.inkMuted,
          ),
        ),
        const Spacer(),
        _navLink(p, 'Today', active: true),
        const SizedBox(width: 24),
        _navLink(p, 'Favorites', active: false),
        const SizedBox(width: 24),
        _navLink(p, 'Settings', active: false),
      ],
    );
  }

  Widget _navLink(V5ColorPalette p, String label, {required bool active}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: uiFontFamily,
            fontSize: 13.5,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            color: active ? p.ink : p.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: active ? 18 : 0,
          height: 2,
          decoration: BoxDecoration(
            color: p.accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  Widget _buildTemporalStrip(V5ColorPalette p, Color surface) {
    final days = [
      ('Dec 10', false),
      ('Dec 9', false),
      ('Dec 8', true),
      ('Dec 7', false),
      ('Dec 6', false),
      ('Dec 5', false),
      ('Dec 4', false),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: p.glassTint,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Icon(Icons.chevron_left_rounded, size: 18, color: p.inkMuted),
              const SizedBox(width: 10),
              for (final (label, selected) in days) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected ? p.accentSoft : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: selected
                        ? Border.all(color: p.borderStrong)
                        : null,
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontFamily: uiFontFamily,
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? p.ink : p.inkMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Solar Index · Archive',
                      style: TextStyle(
                        fontFamily: uiFontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: p.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCopyColumn(
    V5ColorPalette p,
    V5SpectralSample s,
    Color effectiveSurface,
  ) {
    final badgeAccent = p.territory == V5ChromaticTerritory.chromaticObservatory
        ? s.primary
        : p.accent;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badgeAccent,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Observation · ${media.date}',
              style: TextStyle(
                fontFamily: uiFontFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                color: p.inkMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          media.title,
          style: TextStyle(
            fontFamily: displayFontFamily,
            fontSize: 38,
            height: 1.07,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.1,
            color: p.ink,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 14),
        Text(
          media.credit,
          style: TextStyle(
            fontFamily: uiFontFamily,
            fontSize: 12.5,
            height: 1.4,
            color: p.inkSubtle,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 16),
        Text(
          media.summary,
          style: TextStyle(
            fontFamily: uiFontFamily,
            fontSize: 14.5,
            height: 1.56,
            color: p.inkMuted,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    media.isVideo ? 'Watch observation' : 'Explore plate',
                    style: TextStyle(
                      fontFamily: uiFontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.accentInk,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 16, color: p.accentInk),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: effectiveSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.borderStrong),
              ),
              child: Icon(Icons.bookmark_border_rounded, size: 19, color: p.ink),
            ),
          ],
        ),
        const SizedBox(height: 18),
        // Extracted chromatic signature swatch row for transparent comparison
        Row(
          children: [
            Text(
              'Spectrum',
              style: TextStyle(
                fontFamily: uiFontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: p.inkSubtle,
              ),
            ),
            const SizedBox(width: 8),
            _swatch(p.canvasBg, p.border),
            _swatch(p.surface, p.border),
            _swatch(p.accent, p.borderStrong),
            _swatch(s.primary, p.border),
            _swatch(s.secondary, p.border),
          ],
        ),
      ],
    );
  }

  Widget _swatch(Color c, Color border) => Container(
        width: 14,
        height: 14,
        margin: const EdgeInsets.only(right: 5),
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: border),
        ),
      );

  Widget _buildPlateStage(
    V5ColorPalette p,
    V5SpectralSample s,
    Color effectiveSurface,
  ) {
    final isDiagram = s.mediaClass == SpectralMediaClass.brightDiagram;
    return AspectRatio(
      aspectRatio: 16 / 10,
      child: Container(
        decoration: BoxDecoration(
          color: isDiagram ? const Color(0xFFF6F8FC) : p.voidBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: p.territory == V5ChromaticTerritory.chromaticObservatory
                ? s.primary.withValues(alpha: 0.28)
                : p.borderStrong,
          ),
          boxShadow: [
            if (p.brightness == Brightness.dark && !isDiagram)
              BoxShadow(
                color: (p.territory == V5ChromaticTerritory.chromaticObservatory
                        ? s.primary
                        : p.accent)
                    .withValues(alpha: 0.14),
                blurRadius: 48,
                spreadRadius: -12,
                offset: const Offset(0, 12),
              ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(
              image: media.image,
              fit: BoxFit.contain,
            ),
            if (media.isVideo)
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.glassTint,
                        border: Border.all(color: p.borderStrong),
                      ),
                      child: Icon(Icons.play_arrow_rounded, size: 28, color: p.ink),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
