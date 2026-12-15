import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/ui/exploration/chromatic_lab.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';

import 'helpers/v5_test_harness.dart';

void main() {
  if (!const bool.fromEnvironment('EXPORT_RENDERS')) {
    test('r2 color lab skips unless EXPORT_RENDERS=true', () {});
    return;
  }

  test('WCAG AA contrast invariants hold across all 5 territories (dark & light)', () {
    for (final t in V5ColorPalette.all) {
      for (final b in [Brightness.dark, Brightness.light]) {
        final p = V5ColorPalette.of(t, b);
        expect(
          wcagContrastRatio(p.ink, p.canvasBg),
          greaterThanOrEqualTo(7.0),
          reason: '${p.name} $b ink vs canvasBg',
        );
        expect(
          wcagContrastRatio(p.inkMuted, p.surface),
          greaterThanOrEqualTo(4.5),
          reason: '${p.name} $b inkMuted vs surface',
        );
        expect(
          wcagContrastRatio(p.accentInk, p.accent),
          greaterThanOrEqualTo(4.5),
          reason: '${p.name} $b accentInk vs accent',
        );
      }
    }
  });

  testWidgets('Render R2 Chromatic Territories + Spectral Media Matrix', (tester) async {
    late ExplorationMediaFixture carina;
    late List<ExplorationMediaFixture> edgeFixtures;

    await tester.runAsync(() async {
      await loadV5CandidateFonts();

      Future<ExplorationMediaFixture> mk({
        required String id,
        required String file,
        required String date,
        required String title,
        required String credit,
        required String summary,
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
        id: 'carina',
        file: '/tmp/appod_v5_media/carina_panoramic.jpg',
        date: 'Dec 8, 2026',
        title: 'Carina Nebula Complex from Roman Space Telescope',
        credit: 'NASA, STScI, Caltech/IPAC · Processing: J. DePasquale, A. Pagan',
        summary:
            'An infrared mosaic revealing towering cosmic dust pillars, glowing ionized gas cavities, and newly born stars inside Carina.',
      );

      edgeFixtures = [
        await mk(
          id: 'blue',
          file: '/tmp/appod_v5_media/abell35_blue.jpg',
          date: 'Dec 2, 2026',
          title: 'The Curious Case of Abell 35',
          credit: 'Deep Sky Optical Survey',
          summary: 'Blue ionized shock waves sweeping ahead of a binary stellar core.',
        ),
        await mk(
          id: 'warm',
          file: '/tmp/appod_v5_media/galactic_warm.jpg',
          date: 'Dec 10, 2026',
          title: 'Toward the Galactic Center Roman',
          credit: 'NASA, Roman Space Telescope Science Team',
          summary: 'Infrared penetration across dense warm interstellar dust lanes.',
        ),
        await mk(
          id: 'mono',
          file: '/tmp/appod_v5_media/mercury_mono.jpg',
          date: 'Dec 4, 2026',
          title: 'Northern Mercury from BepiColombo',
          credit: 'ESA/JAXA BepiColombo M-CAM',
          summary: 'Monochrome impact basins casting crisp shadow relief along the limb.',
        ),
        await mk(
          id: 'lowres',
          file: '/tmp/appod_v5_media/lowres_320.jpg',
          date: 'Jun 20, 1995',
          title: 'Early Digital Wide-Field Mosaic (320px Archival)',
          credit: 'Archival Survey Plate',
          summary: 'Historical compressed frame preserved at authentic resolution.',
        ),
        await mk(
          id: 'video',
          file: '/tmp/appod_v5_media/gaia_video_thumb.jpg',
          date: 'Dec 9, 2026',
          title: 'Gaia Discovers Thousands of Potential Exoplanets',
          credit: 'ESA / Gaia DPAC',
          summary: 'Orbital transit sonification and astrometric survey visualization.',
          isVideo: true,
        ),
        await mk(
          id: 'diagram',
          file: '/tmp/appod_v5_media/white_bg_diagram.png',
          date: 'Dec 6, 2026',
          title: 'Main Sequence Luminosity-Temperature Distribution',
          credit: 'Archival Calibration Schematic',
          summary: 'High-luminance white-ground scientific chart requiring controlled halo.',
        ),
      ];
    });

    addTearDown(tester.view.reset);

    for (final territory in V5ColorPalette.all) {
      for (final brightness in [Brightness.dark, Brightness.light]) {
        final palette = V5ColorPalette.of(territory, brightness);
        await captureWidgetPng(
          tester,
          size: const Size(1280, 760),
          outPath: 'docs/v5/explorations/r2/${palette.code}_${territory.name}_${brightness.name}.png',
          precache: [carina.image],
          child: R2ChromaticTodayCard(palette: palette, media: carina),
        );
      }
    }

    final precacheAll = [for (final f in edgeFixtures) f.image];
    for (final brightness in [Brightness.dark, Brightness.light]) {
      final palette = V5ColorPalette.of(
        V5ChromaticTerritory.chromaticObservatory,
        brightness,
      );
      await captureWidgetPng(
        tester,
        size: const Size(1920, 1120),
        outPath: 'docs/v5/explorations/r2/spectral_media_6x_${brightness.name}.png',
        precache: precacheAll,
        child: Container(
          color: palette.voidBg,
          padding: const EdgeInsets.all(20),
          child: GridView.count(
            crossAxisCount: 3,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1280 / 760,
            children: [
              for (final fx in edgeFixtures)
                FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: 1280,
                    height: 760,
                    child: R2ChromaticTodayCard(palette: palette, media: fx),
                  ),
                ),
            ],
          ),
        ),
      );
    }
  });
}
