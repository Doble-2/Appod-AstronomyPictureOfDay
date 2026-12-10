import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';

Future<void> _loadAppFonts() async {
  Future<void> loadFamily(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final path in files) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await loadFamily('Geist', [
    'assets/fonts/Geist-Regular.ttf',
    'assets/fonts/Geist-Medium.ttf',
    'assets/fonts/Geist-SemiBold.ttf',
    'assets/fonts/Geist-Bold.ttf',
  ]);
  await loadFamily('Manrope', [
    'assets/fonts/Manrope-Regular.ttf',
    'assets/fonts/Manrope-Medium.ttf',
    'assets/fonts/Manrope-SemiBold.ttf',
    'assets/fonts/Manrope-Bold.ttf',
  ]);
  await loadFamily('SpaceGrotesk', [
    'assets/fonts/SpaceGrotesk_600SemiBold.ttf',
    'assets/fonts/SpaceGrotesk_700Bold.ttf',
  ]);
  await loadFamily('InstrumentSerif', [
    'assets/fonts/InstrumentSerif-Regular.ttf',
    'assets/fonts/InstrumentSerif-Italic.ttf',
  ]);
  await loadFamily('JetBrainsMono', [
    'assets/fonts/JetBrainsMono-Regular.ttf',
    'assets/fonts/JetBrainsMono-Medium.ttf',
  ]);
}

void main() {
  test('SolarTrajectory generates 360 bounded vertices and leap-year progress', () {
    final pts = SolarTrajectory.points;
    expect(pts.length, 360);
    for (final p in pts) {
      expect(p.dx, inInclusiveRange(5.0, 95.0));
      expect(p.dy, inInclusiveRange(5.0, 95.0));
    }
    expect(SolarTrajectory.fixedMarkerIndex, inInclusiveRange(0, 359));

    final ribbon = SolarTrajectory.buildRibbonPath(const Size(100, 100));
    expect(ribbon.getBounds().width, greaterThan(45.0));
    expect(ribbon.getBounds().height, greaterThan(65.0));

    final jan1 = SolarTrajectory.progressForDate(DateTime(2024, 1, 1));
    final leapDay = SolarTrajectory.progressForDate(DateTime(2024, 2, 29));
    final dec31Leap = SolarTrajectory.progressForDate(DateTime(2024, 12, 31));
    final dec31Common = SolarTrajectory.progressForDate(DateTime(2026, 12, 31));

    expect(jan1, 0.0);
    expect(leapDay, closeTo(59 / 366, 1e-6));
    expect(dec31Leap, closeTo(365 / 366, 1e-6));
    expect(dec31Common, closeTo(364 / 365, 1e-6));
  });

  testWidgets('BrandMark and BrandLockup render Museum Optical Specimen Sheet cleanly', (tester) async {
    await _loadAppFonts();
    final key = GlobalKey();
    const sizes = [16.0, 24.0, 32.0, 48.0, 64.0, 128.0];

    await tester.binding.setSurfaceSize(const Size(1280, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const paperBg = Color(0xFFF6F4EF);
    const paperInk = Color(0xFF171719);
    const paperMuted = Color(0xFF59585E);
    const paperRule = Color(0xFFDFDCD4);

    const obsBg = Color(0xFF0A0A0C);
    const obsMuted = Color(0xFFABA9AD);
    const obsRule = Color(0xFF242329);

    TextStyle specMono(Color color, [double size = 10.5]) => TextStyle(
          fontFamily: 'JetBrainsMono',
          fontSize: size,
          letterSpacing: 1.2,
          color: color,
        );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: obsBg,
          body: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: 1280,
              height: 960,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Upper archival paper bay: geometry, scale ladder & positive lockups
                  Expanded(
                    flex: 52,
                    child: Container(
                      color: paperBg,
                      padding: const EdgeInsets.fromLTRB(56, 36, 56, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('APPOD · IDENTITY SPECIMEN V4.2', style: specMono(paperMuted)),
                              Text('EOT + DECLINATION · TILT 18.0° · SPECTRAL SOLAR', style: specMono(paperMuted)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(height: 1, color: paperRule),
                          const SizedBox(height: 28),
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 01: Master Construction Grid
                                SizedBox(
                                  width: 300,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('01 / CONSTRUCTION & CLEAR SPACE', style: specMono(paperMuted)),
                                      const SizedBox(height: 20),
                                      Container(
                                        width: 240,
                                        height: 240,
                                        decoration: BoxDecoration(
                                          border: Border.all(color: paperRule),
                                        ),
                                        child: const CustomPaint(
                                          painter: _ConstructionGridPainter(paperRule),
                                          child: Center(
                                            child: BrandMark(variant: BrandVariant.core, size: 164),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        '0.25W CLEAR SPACE · DOT R=3.8 · GAP R=7.0',
                                        style: specMono(paperMuted, 9.5),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(width: 1, color: paperRule, margin: const EdgeInsets.symmetric(horizontal: 36)),
                                // 02: Positive Scale Ladder & Lockups
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('02 / POSITIVE OPTICAL SCALE LADDER', style: specMono(paperMuted)),
                                      const SizedBox(height: 28),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          for (final s in sizes) ...[
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                BrandMark(variant: BrandVariant.core, size: s),
                                                const SizedBox(height: 12),
                                                Text('${s.toInt()}PX', style: specMono(paperMuted, 9.5)),
                                              ],
                                            ),
                                            if (s != sizes.last) const SizedBox(width: 24),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 24),
                                      Container(height: 1, color: paperRule),
                                      const SizedBox(height: 22),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              BrandLockup(variant: BrandVariant.core, markSize: 30),
                                              SizedBox(height: 12),
                                              Text(
                                                'HORIZONTAL WORDMARK · SPACE GROTESK W600',
                                                style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 9.5, letterSpacing: 1.0, color: paperMuted),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(width: 56),
                                          const BrandLockup(
                                            variant: BrandVariant.core,
                                            layout: BrandLockupLayout.stacked,
                                            markSize: 40,
                                            showTagline: true,
                                            tagline: 'The universe, one day at a time.',
                                          ),
                                          const Spacer(),
                                          Container(
                                            width: 248,
                                            padding: const EdgeInsets.only(left: 24),
                                            decoration: const BoxDecoration(
                                              border: Border(left: BorderSide(color: paperRule)),
                                            ),
                                            child: const Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Observatory Archive',
                                                  style: TextStyle(fontFamily: 'InstrumentSerif', fontWeight: FontWeight.w400, fontSize: 30, height: 1.02, letterSpacing: -0.5, color: paperInk),
                                                ),
                                                SizedBox(height: 8),
                                                Text(
                                                  'Monumental serif display pairs with Spectral atmosphere & Solar amber (#97532C).',
                                                  style: TextStyle(fontFamily: 'Manrope', fontSize: 12.5, height: 1.48, color: paperMuted),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Lower Obsidian bay: negative scale ladder, inverse lockup, matte app icon & ratio rule
                  Expanded(
                    flex: 48,
                    child: Container(
                      color: obsBg,
                      padding: const EdgeInsets.fromLTRB(56, 32, 56, 36),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('03 / NEGATIVE PLATINUM LADDER · LOCKUPS · 90/10 RATIO', style: specMono(obsMuted)),
                          const SizedBox(height: 12),
                          Container(height: 1, color: obsRule),
                          const SizedBox(height: 28),
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 6,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          for (final s in sizes) ...[
                                            Column(
                                              children: [
                                                BrandMark(variant: BrandVariant.solar, size: s),
                                                const SizedBox(height: 12),
                                                Text('${s.toInt()}PX', style: specMono(obsMuted, 9.5)),
                                              ],
                                            ),
                                            if (s != sizes.last) const SizedBox(width: 24),
                                          ],
                                        ],
                                      ),
                                      const Spacer(),
                                      Container(height: 1, color: obsRule),
                                      const SizedBox(height: 20),
                                      Row(
                                        children: [
                                          const _SwatchChip(color: Color(0xFF0A0A0C), label: '#0A0A0C'),
                                          const SizedBox(width: 12),
                                          const _SwatchChip(color: Color(0xFFF3F1EE), label: '#F3F1EE'),
                                          const SizedBox(width: 12),
                                          const _SwatchChip(color: Color(0xFFE7A977), label: '#E7A977 DARK'),
                                          const SizedBox(width: 12),
                                          const _SwatchChip(color: Color(0xFF97532C), label: '#97532C LIGHT'),
                                          const Spacer(),
                                          Text('SPECTRAL SOLAR', style: specMono(obsMuted, 9.5)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(width: 1, color: obsRule, margin: const EdgeInsets.symmetric(horizontal: 36)),
                                const Expanded(
                                  flex: 4,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      BrandLockup(variant: BrandVariant.solar, markSize: 30),
                                      SizedBox(height: 12),
                                      Text(
                                        'INVERSE HORIZONTAL LOCKUP · SPECTRAL VOID',
                                        style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 9.5, letterSpacing: 1.0, color: obsMuted),
                                      ),
                                      SizedBox(height: 24),
                                      Divider(color: obsRule, height: 1),
                                      SizedBox(height: 36),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              AppIcon(size: 72, solar: true),
                                              SizedBox(height: 10),
                                              Text(
                                                'APP ICON · #0A0A0C',
                                                style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 9.5, letterSpacing: 1.0, color: obsMuted),
                                              ),
                                            ],
                                          ),
                                          SizedBox(width: 32),
                                          BrandLockup(
                                            variant: BrandVariant.inverse,
                                            layout: BrandLockupLayout.stacked,
                                            markSize: 40,
                                            showTagline: true,
                                            tagline: 'The universe, one day at a time.',
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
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
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BrandMark), findsWidgets);
    expect(find.byType(BrandLockup), findsNWidgets(4));
    expect(find.byType(AppIcon), findsOneWidget);

    if (const bool.fromEnvironment('EXPORT_RENDERS')) {
      await expectLater(
        find.byKey(key),
        matchesGoldenFile('../docs/rebrand/brand-optical-sheet.png'),
      );
    }
  });

  testWidgets('SolarTrajectoryIndicator respects reduced motion', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: SolarTrajectoryIndicator(
              size: 48,
              mode: SolarTrajectoryMode.loading,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(SolarTrajectoryIndicator), findsOneWidget);
  });
}

class _ConstructionGridPainter extends CustomPainter {
  final Color ruleColor;
  const _ConstructionGridPainter(this.ruleColor);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = ruleColor
      ..strokeWidth = 1;
    // Central crosshair + safe padding guide inset (38px ~= 240 - 164)/2
    canvas.drawLine(Offset(size.width / 2, 0), Offset(size.width / 2, size.height), p);
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), p);
    const pad = 38.0;
    canvas.drawRect(
      Rect.fromLTRB(pad, pad, size.width - pad, size.height - pad),
      p..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ConstructionGridPainter old) => old.ruleColor != ruleColor;
}

class _SwatchChip extends StatelessWidget {
  final Color color;
  final String label;
  const _SwatchChip({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: const Color(0xFF36353D)),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'JetBrainsMono',
            fontSize: 10.0,
            letterSpacing: 0.8,
            color: Color(0xFFABA9AD),
          ),
        ),
      ],
    );
  }
}
