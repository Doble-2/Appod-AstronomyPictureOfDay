import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nasa_apod/ui/exploration/brand_lab.dart';
import 'package:nasa_apod/ui/exploration/chromatic_lab.dart';
import 'package:nasa_apod/ui/exploration/temporal_lab.dart';
import 'package:nasa_apod/ui/exploration/typography_lab.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';

enum V5TodayDirection {
  h1ImmersiveCanvas,
  h2ContemporaryExhibition,
  h3SpectralExperience,
}

enum V5CtaStyle {
  luminousPaper, // F1: Luminous Chalk/Ink CTA + Spectral Cobalt ambient/focus accents
  spectralCobalt, // F2: Rich Deep Spectral Cobalt CTA (#3E63FF) + white ink
}

/// Refined Round 5/6 Today composition explorer incorporating every A9 Design Jury fix:
/// - R6 Finalist modes compare Luminous Paper CTA vs Deep Spectral Cobalt CTA on H3
/// - Zero 14px card-clipped astrophotography (3px precision archival edge)
/// - Light mode seats dark photography inside an obsidian archival mat; Dark mode dampens bright diagrams
/// - Mobile restores generous full-width plate presence, 3-tab dock (`Today · Favorites · Settings`), and zero duplicate buttons
class R5TodayCompositionView extends StatelessWidget {
  final V5TodayDirection direction;
  final V5ColorPalette palette;
  final ExplorationMediaFixture media;
  final DateTime selectedDate;
  final DateTime todayDate;
  final bool mobile;
  final AnalemmaVariantSpec brandSpec;
  final V5CtaStyle ctaStyle;
  final String displayFont;
  final String uiFont;

  const R5TodayCompositionView({
    super.key,
    required this.direction,
    required this.palette,
    required this.media,
    required this.selectedDate,
    required this.todayDate,
    this.mobile = false,
    required this.brandSpec,
    this.ctaStyle = V5CtaStyle.luminousPaper,
    this.displayFont = 'Geist',
    this.uiFont = 'Geist',
  });

  @override
  Widget build(BuildContext context) {
    return mobile ? _buildMobileH3(context) : _buildDesktopH3(context);
  }

  Widget _buildDesktopH3(BuildContext context) {
    final p = palette;
    final s = media.spectral;
    final isDark = p.brightness == Brightness.dark;
    final isDiagram = s.mediaClass == SpectralMediaClass.brightDiagram;

    return Container(
      color: p.canvasBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _ambientAuraOverlay(p, s, peakAlpha: isDark ? 0.22 : 0.14),
          Padding(
            padding: const EdgeInsets.fromLTRB(48, 22, 48, 22),
            child: Column(
              children: [
                _desktopHeader(p),
                const SizedBox(height: 14),
                R4TemporalNavPrototype(
                  mode: V5TemporalMode.c2TimeLens,
                  palette: p,
                  selectedDate: selectedDate,
                  todayDate: todayDate,
                  windowDays: const [],
                  onSelectDate: (_) {},
                  onOpenSolarIndex: () {},
                  onOpenFullCalendar: () {},
                ),
                const SizedBox(height: 22),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _editorialSpecimenColumn(p, s),
                      ),
                      const SizedBox(width: 44),
                      Expanded(
                        flex: 7,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 560),
                            child: _exhibitionPlateFrame(
                              p,
                              s,
                              isDiagram: isDiagram,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _quietArchiveFooterBar(p),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileH3(BuildContext context) {
    final p = palette;
    final s = media.spectral;
    final isDark = p.brightness == Brightness.dark;
    final isDiagram = s.mediaClass == SpectralMediaClass.brightDiagram;
    final dayOfYear = selectedDate.difference(DateTime(selectedDate.year, 1, 1)).inDays + 1;

    return Container(
      color: p.canvasBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _ambientAuraOverlay(p, s, peakAlpha: isDark ? 0.22 : 0.14),
          Column(
            children: [
              // Clean brand header (no duplicate date pill beside wordmark)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                child: Row(
                  children: [
                    RefinedAnalemmaMark(spec: brandSpec, size: 20, ink: p.ink, dotColor: p.accent),
                    const SizedBox(width: 8),
                    Text(
                      'appod',
                      style: TextStyle(
                        fontFamily: displayFont,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.45,
                        color: p.ink,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Day $dayOfYear',
                      style: TextStyle(
                        fontFamily: uiFont,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: p.inkSubtle,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: R4TemporalNavPrototype(
                  mode: V5TemporalMode.c2TimeLens,
                  palette: p,
                  selectedDate: selectedDate,
                  todayDate: todayDate,
                  windowDays: const [],
                  onSelectDate: (_) {},
                  onOpenSolarIndex: () {},
                  onOpenFullCalendar: () {},
                  compact: true,
                ),
              ),
              const SizedBox(height: 10),
              // Generous full-width-weighted photography + full specimen + zero duplicate boxes
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Full-bleed edge-crisp observation plate without 115px dead voids
                      Container(
                        width: double.infinity,
                        color: isDiagram
                            ? const Color(0xFFE6E9F0)
                            : const Color(0xFF06080D),
                        padding: isDark
                            ? EdgeInsets.zero
                            : const EdgeInsets.symmetric(vertical: 4),
                        child: AspectRatio(
                          aspectRatio: 16 / 10,
                          child: _diagramSafeImage(isDark: isDark, isDiagram: isDiagram),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Day $dayOfYear · ${DateFormat('MMMM d, yyyy').format(selectedDate)}',
                              style: TextStyle(
                                fontFamily: uiFont,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                fontFeatures: const [FontFeature.tabularFigures()],
                                color: p.accent,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              media.title,
                              style: TextStyle(
                                fontFamily: displayFont,
                                fontSize: 27,
                                fontWeight: FontWeight.w600,
                                height: 1.07,
                                letterSpacing: -0.75,
                                color: p.ink,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              media.credit,
                              style: TextStyle(
                                fontFamily: uiFont,
                                fontSize: 12.5,
                                height: 1.38,
                                color: p.inkSubtle,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              media.summary,
                              style: TextStyle(
                                fontFamily: uiFont,
                                fontSize: 14,
                                height: 1.5,
                                color: p.inkMuted,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                _primaryButton(p, label: 'Open observation'),
                                const SizedBox(width: 10),
                                _iconTile(p, V5GlyphKind.bookmark),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _balancedMobileDock3Tabs(p),
            ],
          ),
        ],
      ),
    );
  }

  Widget _diagramSafeImage({required bool isDark, required bool isDiagram}) {
    final img = Image(image: media.image, fit: BoxFit.contain);
    if (isDark && isDiagram) {
      return ColorFiltered(
        colorFilter: const ColorFilter.mode(Color(0xFFE6E9F0), BlendMode.modulate),
        child: img,
      );
    }
    return img;
  }

  Widget _ambientAuraOverlay(
    V5ColorPalette p,
    V5SpectralSample s, {
    required double peakAlpha,
  }) {
    final isDark = p.brightness == Brightness.dark;
    final tint = isDark ? s.primary : s.lightHalo;
    final comp = isDark ? s.secondary : p.accent;
    final effectivePeak = s.mediaClass == SpectralMediaClass.brightDiagram
        ? peakAlpha * 0.28
        : peakAlpha;

    return Positioned.fill(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.54, -0.14),
              radius: 1.05,
              colors: [
                tint.withValues(alpha: effectivePeak),
                comp.withValues(alpha: effectivePeak * 0.35),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _desktopHeader(V5ColorPalette p) {
    return Row(
      children: [
        RefinedAnalemmaMark(spec: brandSpec, size: 24, ink: p.ink, dotColor: p.accent),
        const SizedBox(width: 10),
        Text(
          'appod',
          style: TextStyle(
            fontFamily: displayFont,
            fontSize: 19,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.45,
            color: p.ink,
          ),
        ),
        const SizedBox(width: 14),
        Container(width: 1, height: 14, color: p.borderStrong),
        const SizedBox(width: 14),
        Text(
          ctaStyle == V5CtaStyle.luminousPaper
              ? 'R6A · Luminous Ink CTA'
              : 'R6B · Deep Cobalt CTA',
          style: TextStyle(fontFamily: uiFont, fontSize: 12, color: p.inkSubtle),
        ),
        const Spacer(),
        _topNavChip(p, 'Today', active: true),
        const SizedBox(width: 24),
        _topNavChip(p, 'Favorites', active: false),
        const SizedBox(width: 24),
        _topNavChip(p, 'Settings', active: false),
      ],
    );
  }

  Widget _topNavChip(V5ColorPalette p, String label, {required bool active}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: uiFont,
            fontSize: 13.5,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            color: active ? p.ink : p.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: active ? 18 : 0,
          height: 2,
          decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(2)),
        ),
      ],
    );
  }

  Widget _exhibitionPlateFrame(
    V5ColorPalette p,
    V5SpectralSample s, {
    required bool isDiagram,
  }) {
    final isDark = p.brightness == Brightness.dark;
    // Museum archival matte in Light mode protects dark space photographs with stepped mosaics
    final frameBg = isDiagram
        ? (isDark ? const Color(0xFFE6E9F0) : const Color(0xFFF9FAFD))
        : const Color(0xFF07090E);

    return Container(
      padding: (!isDark && !isDiagram) ? const EdgeInsets.all(6) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: frameBg,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(
          color: isDark ? p.border : const Color(0x300E1320),
        ),
        boxShadow: [
          BoxShadow(
            color: s.primary.withValues(alpha: isDark ? 0.22 : 0.14),
            blurRadius: 54,
            spreadRadius: -14,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _diagramSafeImage(isDark: isDark, isDiagram: isDiagram),
          // Subtle expand cue on bottom right (image itself opens viewer—no duplicate CTA row button)
          Positioned(
            right: 12,
            bottom: 12,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0x8A080A0F),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Center(
                    child: V5Glyph(V5GlyphKind.expand, size: 13, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _editorialSpecimenColumn(V5ColorPalette p, V5SpectralSample s) {
    final dayOfYear = selectedDate.difference(DateTime(selectedDate.year, 1, 1)).inDays + 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Day $dayOfYear · ${DateFormat('MMMM d, yyyy').format(selectedDate)}',
          style: TextStyle(
            fontFamily: uiFont,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: p.accent,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          media.title,
          style: TextStyle(
            fontFamily: displayFont,
            fontSize: 40,
            fontWeight: FontWeight.w600,
            height: 1.05,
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
            fontFamily: uiFont,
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
            fontFamily: uiFont,
            fontSize: 15,
            height: 1.56,
            color: p.inkMuted,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            _primaryButton(p, label: 'Open observation'),
            const SizedBox(width: 12),
            _iconTile(p, V5GlyphKind.bookmark),
          ],
        ),
      ],
    );
  }

  Widget _quietArchiveFooterBar(V5ColorPalette p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          V5Glyph(V5GlyphKind.solarOrbit, size: 15, color: p.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'APOD Archive · 1995–2026 · Explore what appeared on your birthday or any past date',
              style: TextStyle(fontFamily: uiFont, fontSize: 12.5, color: p.inkMuted),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: p.elevated,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: p.borderStrong),
            ),
            child: Text(
              'Find a date',
              style: TextStyle(
                fontFamily: uiFont,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: p.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Balanced 3-tab mobile navigation dock: translucent surface with crisp active dot,
  /// zero chunky box pill outline, dedicated solar zenith icon for Today.
  Widget _balancedMobileDock3Tabs(V5ColorPalette p) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: p.glassTint,
            border: Border(top: BorderSide(color: p.border)),
          ),
          child: Row(
            children: [
              _dockTab(p, 'Today', V5GlyphKind.solarMeridian, active: true),
              _dockTab(p, 'Favorites', V5GlyphKind.bookmark, active: false),
              _dockTab(p, 'Settings', V5GlyphKind.sparkles, active: false),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dockTab(
    V5ColorPalette p,
    String label,
    V5GlyphKind glyph, {
    required bool active,
  }) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          V5Glyph(
            glyph,
            size: 16,
            color: active ? p.ink : p.inkSubtle,
            filled: active && glyph == V5GlyphKind.bookmark,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontFamily: uiFont,
              fontSize: 11,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? p.ink : p.inkSubtle,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: active ? 16 : 0,
            height: 2,
            decoration: BoxDecoration(
              color: p.accent,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton(V5ColorPalette p, {required String label}) {
    final isDark = p.brightness == Brightness.dark;
    final useLuminousPaper = isDark && ctaStyle == V5CtaStyle.luminousPaper;
    final bg = useLuminousPaper ? p.ink : p.accent;
    final fg = useLuminousPaper ? p.canvasBg : p.accentInk;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: uiFont,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
          const SizedBox(width: 8),
          V5Glyph(V5GlyphKind.arrowRight, size: 15, color: fg),
        ],
      ),
    );
  }

  Widget _iconTile(V5ColorPalette p, V5GlyphKind kind) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: p.borderStrong),
      ),
      child: Center(child: V5Glyph(kind, size: 18, color: p.ink)),
    );
  }
}
