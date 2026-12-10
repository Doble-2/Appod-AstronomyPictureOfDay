import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/data/apod_cache.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/ui/pages/apod.dart';
import 'package:nasa_apod/ui/pages/home.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/spectral_atmosphere.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/ui/widgets/molecules/share_composition.dart';
import 'package:nasa_apod/ui/widgets/organisms/solar_index.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() {
    ApodImage.debugImageProvider = null;
    ambientPicture.value = null;
    spectralAtmosphere.clearForTest();
    ApodCache.instance.clearForTest();
  });

  group('SpectralAtmosphereController', () {
    test('extractFromRgba extracts vivid chromatic palette and clamps luminance', () {
      const w = 12;
      const h = 12;
      final bytes = ByteData(w * h * 4);
      for (var i = 0; i < w * h; i++) {
        final off = i * 4;
        bytes.setUint8(off, 42);
        bytes.setUint8(off + 1, 108);
        bytes.setUint8(off + 2, 224);
        bytes.setUint8(off + 3, 255);
      }
      final palette = SpectralAtmosphereController.extractFromRgba(bytes, w, h);
      expect(palette.isFallback, isFalse);
      expect(palette.primary.b, greaterThan(palette.primary.r));
    });

    test('extractFromRgba returns monochrome fallback for grayscale images', () {
      const w = 12;
      const h = 12;
      final bytes = ByteData(w * h * 4);
      for (var i = 0; i < w * h; i++) {
        final off = i * 4;
        final v = 30 + (i % 180);
        bytes.setUint8(off, v);
        bytes.setUint8(off + 1, v);
        bytes.setUint8(off + 2, v);
        bytes.setUint8(off + 3, 255);
      }
      final palette = SpectralAtmosphereController.extractFromRgba(bytes, w, h);
      expect(palette, SpectralPalette.fallbackMonochrome);
      expect(palette.isFallback, isTrue);
    });

    test('analyzeProvider returns video fallback immediately without decoding', () async {
      final controller = SpectralAtmosphereController();
      final palette = await controller.analyzeProvider(
        'video-key',
        const NetworkImage('https://example.com/thumb.jpg'),
        isVideo: true,
      );
      expect(palette, SpectralPalette.fallbackVideo);
      expect(controller.palette.value, SpectralPalette.fallbackVideo);
    });

    test('recordAspectRatio clamps extremes and deduplicates identical values', () {
      final controller = SpectralAtmosphereController();
      var notifications = 0;
      controller.aspectRatios.addListener(() => notifications++);

      controller.recordAspectRatio('ultra', 5000, 500);
      expect(controller.aspectRatioFor('ultra'), 3.2);
      controller.recordAspectRatio('ultra', 5000, 500);
      expect(notifications, 1);

      controller.recordAspectRatio('tall', 100, 1000);
      expect(controller.aspectRatioFor('tall'), 0.45);
      expect(notifications, 2);
    });
  });

  group('classifyHeroMode', () {
    test('selects all six composition modes deterministically', () {
      expect(
        classifyHeroMode(day: {'media_type': 'video', 'url': 'https://x.com/v.mp4'}),
        HeroCompositionMode.cinematicVideo,
      );
      expect(
        classifyHeroMode(day: {'media_type': 'image', 'url': ''}),
        HeroCompositionMode.archivalDocument,
      );
      expect(
        classifyHeroMode(
          day: {'media_type': 'image', 'url': 'https://x.com/m.jpg', 'title': 'Moon'},
          aspectRatio: 1.33,
          isMonochrome: true,
        ),
        HeroCompositionMode.scientificPlate,
      );
      expect(
        classifyHeroMode(
          day: {'media_type': 'image', 'url': 'https://x.com/d.jpg', 'title': 'H-R Diagram of Stars'},
          aspectRatio: 1.4,
        ),
        HeroCompositionMode.scientificPlate,
      );
      expect(
        classifyHeroMode(
          day: {'media_type': 'image', 'url': 'https://x.com/c.jpg', 'title': 'Carina Mosaic'},
          aspectRatio: 1.98,
        ),
        HeroCompositionMode.panoramicImmersive,
      );
      expect(
        classifyHeroMode(
          day: {'media_type': 'image', 'url': 'https://x.com/p.jpg', 'title': 'M83 Galaxy'},
          aspectRatio: 0.72,
        ),
        HeroCompositionMode.portraitExhibition,
      );
      expect(
        classifyHeroMode(
          day: {'media_type': 'image', 'url': 'https://x.com/n.jpg', 'title': 'Orion Nebula'},
          aspectRatio: 1.35,
        ),
        HeroCompositionMode.editorialSplit,
      );
    });
  });

  testWidgets('SolarIndex reflects real ApodCache count and returns picked seasonal date', (tester) async {
    SharedPreferences.setMockInitialValues({});
    ApodCache.instance.clearForTest();
    await ApodCache.instance.ensureLoaded();
    ApodCache.instance.put('2026-06-01', {'date': '2026-06-01', 'title': 'One'});
    ApodCache.instance.put('2026-06-02', {'date': '2026-06-02', 'title': 'Two'});

    DateTime? returned;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                returned = await showSolarIndex(
                  context,
                  selectedDate: DateTime(2026, 6, 15),
                );
              },
              child: const Text('Open Index'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Index'));
    await tester.pumpAndSettle();

    expect(find.text('Solar Index'), findsOneWidget);
    expect(find.text('2 days'), findsOneWidget);
    await tester.tap(find.text('Mar Equinox'));
    await tester.pumpAndSettle();
    expect(returned, DateTime(2026, 3, 20));
  });

  testWidgets('ShareComposition renders plate attribution and unofficial notice', (tester) async {
    const transparentPng = <int>[
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
      0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
      0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x60, 0x00, 0x00, 0x00,
      0x02, 0x00, 0x01, 0xE2, 0x21, 0xBC, 0x33, 0x00, 0x00, 0x00, 0x00, 0x49,
      0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
    ];
    final img = MemoryImage(Uint8List.fromList(transparentPng));
    ApodImage.debugImageProvider = (_) => img;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Center(
              child: ShareComposition(
                title: 'Carina Nebula Complex',
                date: '2026-12-08',
                imageUrl: 'https://example.com/carina.jpg',
                credit: 'NASA, STScI',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Carina Nebula Complex'), findsOneWidget);
    expect(find.textContaining('NASA, STScI'), findsOneWidget);
    expect(find.text('UNOFFICIAL APP · NOT AFFILIATED WITH NASA'), findsOneWidget);
  });

  testWidgets('ObservationViewer toggles Fit, 1:1, HD, HUD visibility and closes on Escape', (tester) async {
    const tinyPng = <int>[
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
      0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
      0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x60, 0x00, 0x00, 0x00,
      0x02, 0x00, 0x01, 0xE2, 0x21, 0xBC, 0x33, 0x00, 0x00, 0x00, 0x00, 0x49,
      0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
    ];
    final img = MemoryImage(Uint8List.fromList(tinyPng));
    ApodImage.debugImageProvider = (_) => img;

    var prevCalled = 0;
    var nextCalled = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ObservationViewer(
          apod: const {
            'date': '2026-12-08',
            'title': 'Carina Plate',
            'media_type': 'image',
            'url': 'https://example.com/screen.jpg',
            'hdurl': 'https://example.com/full.jpg',
            'copyright': 'NASA / Roman',
          },
          onPreviousDay: () => prevCalled++,
          onNextDay: () => nextCalled++,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('FIT'), findsOneWidget);
    expect(find.text('1:1'), findsOneWidget);
    expect(find.text('HD'), findsOneWidget);

    await tester.tap(find.text('HD'));
    await tester.pump();

    // Tapping empty viewer area hides HUD via AnimatedOpacity(0) once kDoubleTapTimeout elapses
    await tester.tapAt(const Offset(400, 300));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    final opacityWidgets = tester.widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity));
    expect(opacityWidgets.every((w) => w.opacity == 0.0), isTrue);

    // Tap again restores HUD after kDoubleTapTimeout
    await tester.tapAt(const Offset(400, 300));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(tester.widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity)).every((w) => w.opacity == 1.0), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(prevCalled, 1);
    expect(nextCalled, 1);

    await tester.tap(find.text('1:1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FIT'));
    await tester.pumpAndSettle();
  });

  testWidgets('ObservationViewer closes cleanly on Escape key', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ObservationViewer(
                    apod: {
                      'date': '2026-12-08',
                      'title': 'Escape Check',
                      'media_type': 'image',
                      'url': '',
                    },
                  ),
                ),
              ),
              child: const Text('Launch Viewer'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Launch Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(ObservationViewer), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(ObservationViewer), findsNothing);
  });
}
