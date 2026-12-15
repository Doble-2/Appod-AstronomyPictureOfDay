import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';
import 'package:nasa_apod/ui/exploration/temporal_lab.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';

import 'helpers/v5_test_harness.dart';

void main() {
  if (!const bool.fromEnvironment('EXPORT_RENDERS')) {
    test('r4 temporal lab skips unless EXPORT_RENDERS=true', () {});
    return;
  }

  test('solveAnalemmaDragProgress preserves branch continuity near figure-8 crossing', () {
    const canvas = Size(400, 400);
    final crossPt = Offset(
      SolarTrajectory.crossingCenter.dx * 4.0,
      SolarTrajectory.crossingCenter.dy * 4.0,
    );
    final pSpring = solveAnalemmaDragProgress(crossPt, canvas, 0.26);
    final pAutumn = solveAnalemmaDragProgress(crossPt, canvas, 0.76);
    expect((pSpring - 0.26).abs(), lessThan(0.24));
    expect((pAutumn - 0.76).abs(), lessThan(0.24));
    expect((pSpring - pAutumn).abs(), greaterThan(0.25));
  });

  testWidgets('Render R4 Temporal Nav (C1..C4 Desktop+Mobile) & Solar Index V5', (tester) async {
    late ImageProvider carinaImg;
    late ImageProvider gaiaImg;
    late ImageProvider m83Img;

    await tester.runAsync(() async {
      await loadV5CandidateFonts();
      carinaImg = (await loadMediaAndSample('/tmp/appod_v5_media/carina_panoramic.jpg')).image;
      gaiaImg = (await loadMediaAndSample('/tmp/appod_v5_media/gaia_video_thumb.jpg')).image;
      m83Img = (await loadMediaAndSample('/tmp/appod_v5_media/m83_vertical.jpg')).image;
    });

    final today = DateTime(2026, 12, 10);
    final selected = DateTime(2026, 12, 8);
    final catalog = <String, TemporalDayItem>{
      '2026-12-10': TemporalDayItem(
        date: DateTime(2026, 12, 10),
        title: 'Toward the Galactic Center Roman',
        thumbnail: carinaImg,
        isCached: true,
      ),
      '2026-12-09': TemporalDayItem(
        date: DateTime(2026, 12, 9),
        title: 'Gaia Discovers Potential Exoplanets',
        thumbnail: gaiaImg,
        isVideo: true,
        isCached: true,
      ),
      '2026-12-08': TemporalDayItem(
        date: DateTime(2026, 12, 8),
        title: 'Carina Nebula Complex from Roman Space Telescope',
        thumbnail: carinaImg,
        isCached: true,
      ),
      '2026-12-07': TemporalDayItem(
        date: DateTime(2026, 12, 7),
        title: 'M83: The Southern Pinwheel Galaxy',
        thumbnail: m83Img,
        isCached: true,
      ),
      '2026-12-06': TemporalDayItem(date: DateTime(2026, 12, 6), isCached: false),
      '2026-12-05': TemporalDayItem(date: DateTime(2026, 12, 5), isCached: false),
      '2026-12-04': TemporalDayItem(date: DateTime(2026, 12, 4), isCached: true),
      '2026-12-03': TemporalDayItem(date: DateTime(2026, 12, 3), isCached: false),
      '2026-12-02': TemporalDayItem(date: DateTime(2026, 12, 2), isCached: false),
    };
    final windowDays = catalog.values.toList();
    addTearDown(tester.view.reset);

    for (final brightness in [Brightness.dark, Brightness.light]) {
      final p = V5ColorPalette.of(
        V5ChromaticTerritory.chromaticObservatory,
        brightness,
      );

      // Interactive desktop board comparing C1..C4 side-by-side
      await captureWidgetPng(
        tester,
        size: const Size(1380, 620),
        outPath: 'docs/v5/explorations/r4/calendar_desktop_4x_${brightness.name}.png',
        precache: [carinaImg, gaiaImg, m83Img],
        child: Container(
          color: p.canvasBg,
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final entry in [
                ('C1 · TEMPORAL FILMSTRIP', V5TemporalMode.c1TemporalFilmstrip),
                ('C2 · TIME LENS (CENTRAL OPTICAL SCRUB)', V5TemporalMode.c2TimeLens),
                ('C3 · VISUAL HISTORY (CACHED PLATES)', V5TemporalMode.c3VisualHistory),
                ('C4 · TEMPORAL MINIMALISM', V5TemporalMode.c4TemporalMinimalism),
              ]) ...[
                Text(
                  entry.$1,
                  style: TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                    color: p.accent,
                  ),
                ),
                const SizedBox(height: 6),
                R4TemporalNavPrototype(
                  mode: entry.$2,
                  palette: p,
                  selectedDate: selected,
                  todayDate: today,
                  windowDays: windowDays,
                  onSelectDate: (_) {},
                  onOpenSolarIndex: () {},
                  onOpenFullCalendar: () {},
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      );

      // Mobile C1..C4 board (390px)
      await captureWidgetPng(
        tester,
        size: const Size(390, 560),
        outPath: 'docs/v5/explorations/r4/calendar_mobile_4x_${brightness.name}.png',
        precache: [carinaImg, gaiaImg, m83Img],
        child: Container(
          color: p.canvasBg,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final entry in [
                ('C1 FILMSTRIP (MOBILE)', V5TemporalMode.c1TemporalFilmstrip),
                ('C2 TIME LENS (MOBILE)', V5TemporalMode.c2TimeLens),
                ('C3 VISUAL HISTORY (MOBILE)', V5TemporalMode.c3VisualHistory),
                ('C4 MINIMALISM (MOBILE)', V5TemporalMode.c4TemporalMinimalism),
              ]) ...[
                Text(
                  entry.$1,
                  style: TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: p.accent,
                  ),
                ),
                const SizedBox(height: 4),
                R4TemporalNavPrototype(
                  mode: entry.$2,
                  palette: p,
                  selectedDate: selected,
                  todayDate: today,
                  windowDays: windowDays,
                  onSelectDate: (_) {},
                  onOpenSolarIndex: () {},
                  onOpenFullCalendar: () {},
                  compact: true,
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      );

      // Flagship Solar Index V5 Desktop + Mobile renders
      await captureWidgetPng(
        tester,
        size: const Size(1280, 760),
        outPath: 'docs/v5/explorations/r4/solar_index_desktop_${brightness.name}.png',
        precache: [carinaImg, gaiaImg, m83Img],
        child: Container(
          color: p.voidBg,
          padding: const EdgeInsets.all(24),
          child: R4SolarIndexV5View(
            palette: p,
            initialDate: selected,
            todayDate: today,
            exploredIsoDates: catalog.keys.where((k) => catalog[k]!.isCached).toSet(),
            cachedCatalog: catalog,
            onCommitDate: (_) {},
          ),
        ),
      );

      await captureWidgetPng(
        tester,
        size: const Size(390, 780),
        outPath: 'docs/v5/explorations/r4/solar_index_mobile_${brightness.name}.png',
        precache: [carinaImg, gaiaImg, m83Img],
        child: Container(
          color: p.voidBg,
          padding: const EdgeInsets.all(14),
          child: R4SolarIndexV5View(
            palette: p,
            initialDate: selected,
            todayDate: today,
            exploredIsoDates: catalog.keys.where((k) => catalog[k]!.isCached).toSet(),
            cachedCatalog: catalog,
            onCommitDate: (_) {},
            compact: true,
          ),
        ),
      );
    }

    // Verify real interactive state change on Solar Index V5 (tapping solstice updates label)
    final pDark = V5ColorPalette.of(V5ChromaticTerritory.chromaticObservatory, Brightness.dark);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1280, 760);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: R4SolarIndexV5View(
            palette: pDark,
            initialDate: selected,
            todayDate: today,
            exploredIsoDates: const {'2026-12-08', '2026-06-21'},
            cachedCatalog: catalog,
            onCommitDate: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('June Solstice'));
    await tester.pump();
    expect(find.text('June 21, 2026'), findsOneWidget);
  });
}
