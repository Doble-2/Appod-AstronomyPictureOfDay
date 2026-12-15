import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/ui/exploration/brand_lab.dart';
import 'package:nasa_apod/ui/exploration/chromatic_lab.dart';
import 'package:nasa_apod/ui/exploration/today_lab.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';

import 'helpers/v5_test_harness.dart';

void main() {
  if (!const bool.fromEnvironment('EXPORT_RENDERS')) {
    test('r5 brand & today lab skips unless EXPORT_RENDERS=true', () {});
    return;
  }

  testWidgets('Render R5 Brand Optical Sheet & H1/H2/H3 Today Explorations', (tester) async {
    late ExplorationMediaFixture carina;
    late ExplorationMediaFixture m83Vertical;
    late ExplorationMediaFixture mercuryMono;
    late ExplorationMediaFixture gaiaVideo;
    late ExplorationMediaFixture diagram;

    await tester.runAsync(() async {
      await loadV5CandidateFonts();

      Future<ExplorationMediaFixture> mk(
        String id,
        String file,
        String date,
        String title,
        String credit,
        String summary, {
        bool isVideo = false,
      }) async {
        final loaded = await loadMediaAndSample(file, isVideo: isVideo);
        return ExplorationMediaFixture(
          id: id,
          date: date,
          title: title,
          credit: credit,
          summary: summary,
          image: loaded.image,
          spectral: loaded.spectral,
          isVideo: isVideo,
        );
      }

      carina = await mk(
        'carina',
        '/tmp/appod_v5_media/carina_panoramic.jpg',
        'Dec 8, 2026',
        'Carina Nebula Complex from Roman Space Telescope',
        'NASA, STScI, Caltech/IPAC · Processing: J. DePasquale, A. Pagan',
        'An infrared mosaic revealing towering cosmic dust pillars, glowing ionized gas cavities, and newly born stars inside Carina.',
      );
      m83Vertical = await mk(
        'm83',
        '/tmp/appod_v5_media/m83_vertical.jpg',
        'Dec 7, 2026',
        'M83: The Southern Pinwheel Galaxy',
        'European Southern Observatory (VLT ANTU + FORS1)',
        'Spiraling magenta star-forming knots and dust lanes across M83 with archival ESO frame preserved intact.',
      );
      mercuryMono = await mk(
        'mercury',
        '/tmp/appod_v5_media/mercury_mono.jpg',
        'Dec 4, 2026',
        'Northern Mercury from BepiColombo',
        'ESA / JAXA BepiColombo M-CAM',
        'Sunlight strikes Mercury’s northern cratered plains along a stark monochrome terminator.',
      );
      gaiaVideo = await mk(
        'gaia',
        '/tmp/appod_v5_media/gaia_video_thumb.jpg',
        'Dec 9, 2026',
        'Gaia Discovers Thousands of Potential Exoplanets',
        'ESA / Gaia DPAC · Astrometry & Transit Analysis',
        'All-sky stellar map highlighting periodic planetary transit signatures across our galaxy.',
        isVideo: true,
      );
      diagram = await mk(
        'diagram',
        '/tmp/appod_v5_media/white_bg_diagram.png',
        'Dec 6, 2026',
        'Main Sequence Luminosity-Temperature Distribution',
        'Archival Calibration Schematic',
        'Bright-ground luminosity chart handled without glare or dirty contrast wash.',
      );
    });

    addTearDown(tester.view.reset);

    final selected = DateTime(2026, 12, 8);
    final today = DateTime(2026, 12, 10);
    final m3 = AnalemmaVariantSpec.variants[3];

    for (final brightness in [Brightness.dark, Brightness.light]) {
      final p = V5ColorPalette.of(
        V5ChromaticTerritory.chromaticObservatory,
        brightness,
      );

      // Brand optical sheet (Dark & Light)
      await captureWidgetPng(
        tester,
        size: const Size(1440, 1080),
        outPath: 'docs/v5/explorations/r5/brand_optical_sheet_${brightness.name}.png',
        precache: [carina.image],
        child: R5BrandOpticalSheet(palette: p, samplePlate: carina.image),
      );

      // H1, H2, H3 Desktop & Mobile renders
      for (final dir in V5TodayDirection.values) {
        await captureWidgetPng(
          tester,
          size: const Size(1440, 900),
          outPath: 'docs/v5/explorations/r5/${dir.name}_desktop_${brightness.name}.png',
          precache: [carina.image],
          child: R5TodayCompositionView(
            direction: dir,
            palette: p,
            media: carina,
            selectedDate: selected,
            todayDate: today,
            brandSpec: m3,
          ),
        );

        await captureWidgetPng(
          tester,
          size: const Size(390, 844),
          outPath: 'docs/v5/explorations/r5/${dir.name}_mobile_${brightness.name}.png',
          precache: [carina.image],
          child: R5TodayCompositionView(
            direction: dir,
            palette: p,
            media: carina,
            selectedDate: selected,
            todayDate: today,
            mobile: true,
            brandSpec: m3,
          ),
        );
      }
    }

    // H3 content-variation matrix (Vertical M83, Mono Mercury, Video Gaia, Diagram)
    final pDark = V5ColorPalette.of(V5ChromaticTerritory.chromaticObservatory, Brightness.dark);
    for (final fx in [m83Vertical, mercuryMono, gaiaVideo, diagram]) {
      await captureWidgetPng(
        tester,
        size: const Size(1440, 900),
        outPath: 'docs/v5/explorations/r5/h3_media_${fx.id}_dark.png',
        precache: [fx.image],
        child: R5TodayCompositionView(
          direction: V5TodayDirection.h3SpectralExperience,
          palette: pDark,
          media: fx,
          selectedDate: selected,
          todayDate: today,
          brandSpec: m3,
        ),
      );
    }
  });
}
