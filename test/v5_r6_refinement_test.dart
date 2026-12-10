import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/ui/exploration/brand_lab.dart';
import 'package:nasa_apod/ui/exploration/chromatic_lab.dart';
import 'package:nasa_apod/ui/exploration/temporal_lab.dart';
import 'package:nasa_apod/ui/exploration/today_lab.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';

import 'helpers/v5_test_harness.dart';

void main() {
  if (!const bool.fromEnvironment('EXPORT_RENDERS')) {
    test('r6 refinement suite skips unless EXPORT_RENDERS=true', () {});
    return;
  }

  test('R6 WCAG AA full foreground & subtle contrast verification', () {
    for (final b in [Brightness.dark, Brightness.light]) {
      final p = V5ColorPalette.of(V5ChromaticTerritory.chromaticObservatory, b);
      expect(wcagContrastRatio(p.ink, p.canvasBg), greaterThanOrEqualTo(11.0));
      expect(wcagContrastRatio(p.inkMuted, p.canvasBg), greaterThanOrEqualTo(6.0));
      expect(wcagContrastRatio(p.inkSubtle, p.canvasBg), greaterThanOrEqualTo(4.5));
      expect(wcagContrastRatio(p.accentInk, p.accent), greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('Render R6 Finalist Candidates & Refined Optical System', (tester) async {
    late ExplorationMediaFixture carina;
    late ExplorationMediaFixture mercury;
    late ExplorationMediaFixture diagram;
    late ImageProvider gaiaImg;
    late ImageProvider m83Img;

    await tester.runAsync(() async {
      await loadV5CandidateFonts();
      final c = await loadMediaAndSample('/tmp/appod_v5_media/carina_panoramic.jpg');
      final m = await loadMediaAndSample('/tmp/appod_v5_media/mercury_mono.jpg');
      final d = await loadMediaAndSample('/tmp/appod_v5_media/white_bg_diagram.png');
      gaiaImg = (await loadMediaAndSample('/tmp/appod_v5_media/gaia_video_thumb.jpg', isVideo: true)).image;
      m83Img = (await loadMediaAndSample('/tmp/appod_v5_media/m83_vertical.jpg')).image;

      carina = ExplorationMediaFixture(
        id: 'carina',
        date: 'Dec 8, 2026',
        title: 'Carina Nebula Complex from Roman Space Telescope',
        credit: 'NASA, STScI, Caltech/IPAC · Processing: J. DePasquale, A. Pagan',
        summary:
            'An infrared mosaic revealing towering cosmic dust pillars, glowing ionized gas cavities, and newly born stars inside Carina.',
        image: c.image,
        spectral: c.spectral,
      );
      mercury = ExplorationMediaFixture(
        id: 'mercury',
        date: 'Dec 4, 2026',
        title: 'Northern Mercury from BepiColombo',
        credit: 'ESA / JAXA BepiColombo M-CAM',
        summary: 'Oblique sunlight reveals impact basins along Mercury’s northern cratered plains.',
        image: m.image,
        spectral: m.spectral,
      );
      diagram = ExplorationMediaFixture(
        id: 'diagram',
        date: 'Dec 6, 2026',
        title: 'Main Sequence Luminosity-Temperature Distribution',
        credit: 'Archival Calibration Schematic',
        summary: 'High-luminance diagram normalized onto soft matte paper inside dark mode.',
        image: d.image,
        spectral: d.spectral,
      );
    });

    final selected = DateTime(2026, 12, 8);
    final today = DateTime(2026, 12, 10);
    final m3 = AnalemmaVariantSpec.variants[3];
    final pDark = V5ColorPalette.of(V5ChromaticTerritory.chromaticObservatory, Brightness.dark);
    final pLight = V5ColorPalette.of(V5ChromaticTerritory.chromaticObservatory, Brightness.light);
    addTearDown(tester.view.reset);

    // 1. Verify Time Lens omits any date strictly after todayDate
    final catalog = <String, TemporalDayItem>{
      '2026-12-10': TemporalDayItem(date: DateTime(2026, 12, 10), title: 'Galactic Center', thumbnail: carina.image, isCached: true),
      '2026-12-09': TemporalDayItem(date: DateTime(2026, 12, 9), title: 'Gaia Exoplanets', thumbnail: gaiaImg, isVideo: true, isCached: true),
      '2026-12-08': TemporalDayItem(date: DateTime(2026, 12, 8), title: carina.title, thumbnail: carina.image, isCached: true),
      '2026-12-07': TemporalDayItem(date: DateTime(2026, 12, 7), title: 'M83 Galaxy', thumbnail: m83Img, isCached: true),
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: R4TemporalNavPrototype(
            mode: V5TemporalMode.c2TimeLens,
            palette: pDark,
            selectedDate: selected,
            todayDate: today,
            windowDays: catalog.values.toList(),
            onSelectDate: (_) {},
            onOpenSolarIndex: () {},
            onOpenFullCalendar: () {},
          ),
        ),
      ),
    );
    expect(find.text('11'), findsNothing);
    expect(find.text('12'), findsNothing);

    // 2. Refined Brand Sheet + Fixed Solar Index (Dark & Light)
    await captureWidgetPng(
      tester,
      size: const Size(1440, 1080),
      outPath: 'docs/v5/explorations/r6/r6_brand_optical_sheet_dark.png',
      precache: [carina.image],
      child: R5BrandOpticalSheet(palette: pDark, samplePlate: carina.image),
    );

    for (final entry in [('dark', pDark), ('light', pLight)]) {
      await captureWidgetPng(
        tester,
        size: const Size(1280, 760),
        outPath: 'docs/v5/explorations/r6/r6_solar_index_desktop_${entry.$1}.png',
        precache: [carina.image, gaiaImg, m83Img],
        child: Container(
          color: entry.$2.voidBg,
          padding: const EdgeInsets.all(22),
          child: R4SolarIndexV5View(
            palette: entry.$2,
            initialDate: selected,
            todayDate: today,
            exploredIsoDates: const {
              '2026-12-10',
              '2026-12-09',
              '2026-12-08',
              '2026-12-07',
              '2026-06-21',
              '2026-03-20',
            },
            cachedCatalog: catalog,
            onCommitDate: (_) {},
          ),
        ),
      );
    }

    // 3. Finalist R6A (Luminous Paper CTA) vs R6B (Deep Spectral Cobalt CTA) on Desktop & Mobile
    for (final style in V5CtaStyle.values) {
      await captureWidgetPng(
        tester,
        size: const Size(1440, 900),
        outPath: 'docs/v5/explorations/r6/r6_${style.name}_desktop_dark.png',
        precache: [carina.image],
        child: R5TodayCompositionView(
          direction: V5TodayDirection.h3SpectralExperience,
          palette: pDark,
          media: carina,
          selectedDate: selected,
          todayDate: today,
          brandSpec: m3,
          ctaStyle: style,
        ),
      );
    }

    await captureWidgetPng(
      tester,
      size: const Size(1440, 900),
      outPath: 'docs/v5/explorations/r6/r6_desktop_light.png',
      precache: [carina.image],
      child: R5TodayCompositionView(
        direction: V5TodayDirection.h3SpectralExperience,
        palette: pLight,
        media: carina,
        selectedDate: selected,
        todayDate: today,
        brandSpec: m3,
        ctaStyle: V5CtaStyle.spectralCobalt,
      ),
    );

    await captureWidgetPng(
      tester,
      size: const Size(390, 844),
      outPath: 'docs/v5/explorations/r6/r6_mobile_dark.png',
      precache: [carina.image],
      child: R5TodayCompositionView(
        direction: V5TodayDirection.h3SpectralExperience,
        palette: pDark,
        media: carina,
        selectedDate: selected,
        todayDate: today,
        mobile: true,
        brandSpec: m3,
        ctaStyle: V5CtaStyle.luminousPaper,
      ),
    );

    await captureWidgetPng(
      tester,
      size: const Size(390, 844),
      outPath: 'docs/v5/explorations/r6/r6_mobile_light.png',
      precache: [carina.image],
      child: R5TodayCompositionView(
        direction: V5TodayDirection.h3SpectralExperience,
        palette: pLight,
        media: carina,
        selectedDate: selected,
        todayDate: today,
        mobile: true,
        brandSpec: m3,
        ctaStyle: V5CtaStyle.spectralCobalt,
      ),
    );

    // 4. Stress re-check: Mercury square + Bright Diagram dark mode non-glare
    for (final fx in [mercury, diagram]) {
      await captureWidgetPng(
        tester,
        size: const Size(1440, 900),
        outPath: 'docs/v5/explorations/r6/r6_media_${fx.id}_dark.png',
        precache: [fx.image],
        child: R5TodayCompositionView(
          direction: V5TodayDirection.h3SpectralExperience,
          palette: pDark,
          media: fx,
          selectedDate: selected,
          todayDate: today,
          brandSpec: m3,
          ctaStyle: V5CtaStyle.luminousPaper,
        ),
      );
    }
  });
}
