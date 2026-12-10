import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/ui/exploration/chromatic_lab.dart';
import 'package:nasa_apod/ui/exploration/typography_lab.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';

import 'helpers/v5_test_harness.dart';

void main() {
  if (!const bool.fromEnvironment('EXPORT_RENDERS')) {
    test('r3 typography lab skips unless EXPORT_RENDERS=true', () {});
    return;
  }

  testWidgets('Render R3 Typography Matrix (T1, T2, T3 across Dark + Light)', (tester) async {
    late ExplorationMediaFixture carina;
    await tester.runAsync(() async {
      await loadV5CandidateFonts();
      final loaded = await loadMediaAndSample('/tmp/appod_v5_media/carina_panoramic.jpg');
      carina = ExplorationMediaFixture(
        id: 'carina',
        date: 'Dec 8, 2026',
        title: 'Carina Nebula Complex from Roman Space Telescope',
        credit: 'NASA, STScI, Caltech/IPAC · Processing: J. DePasquale, A. Pagan',
        summary:
            'An infrared mosaic revealing towering cosmic dust pillars, glowing ionized gas cavities, and newly born stars inside Carina.',
        image: loaded.image,
        spectral: loaded.spectral,
      );
    });
    addTearDown(tester.view.reset);

    for (final spec in V5TypographySpec.all) {
      for (final b in [Brightness.dark, Brightness.light]) {
        final palette = V5ColorPalette.of(
          V5ChromaticTerritory.chromaticObservatory,
          b,
        );
        await captureWidgetPng(
          tester,
          size: const Size(1440, 920),
          outPath: 'docs/v5/explorations/r3/${spec.code}_${spec.id.name}_${b.name}.png',
          precache: [carina.image],
          child: R3TypographySpecimenPage(
            spec: spec,
            palette: palette,
            media: carina,
          ),
        );
      }
    }
  });
}
