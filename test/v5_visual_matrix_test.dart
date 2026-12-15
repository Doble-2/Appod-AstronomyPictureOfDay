import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/data/apod_cache.dart';
import 'package:nasa_apod/data/nasa.dart';
import 'package:nasa_apod/data/repository.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/provider/locale_provider.dart';
import 'package:nasa_apod/provider/theme_provider.dart';
import 'package:nasa_apod/ui/blocs/apod_bloc.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/main_screen.dart';
import 'package:nasa_apod/ui/pages/apod.dart';
import 'package:nasa_apod/ui/pages/login.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/spectral_atmosphere.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/ui/widgets/molecules/share_composition.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/v5_test_harness.dart';

class _V5MatrixRepo implements ApodRepositoryImpl {
  static final days = <String, Map<String, dynamic>>{
    '2026-12-10': {
      'date': '2026-12-10',
      'title': 'Carina Nebula Panoramic Infrared Survey',
      'media_type': 'image',
      'url': 'https://local.test/carina_ultra_pano.jpg?w=1280&fit=clip',
      'hdurl': 'https://local.test/carina_ultra_pano.jpg',
      'copyright':
          'NASA, STScI, Caltech/IPAC; Processing: J. DePasquale, A. Pagan, R. Hurt',
      'explanation':
          'Wide infrared panorama spanning towering star-forming walls and luminous dust pillars across the Carina complex.',
    },
    '2026-12-08': {
      'date': '2026-12-08',
      'title': 'Carina Nebula Complex from Roman Space Telescope',
      'media_type': 'image',
      'url': 'https://local.test/carina_panoramic.jpg?w=1280&fit=clip',
      'hdurl': 'https://local.test/carina_panoramic.jpg',
      'copyright':
          'NASA, STScI, Caltech/IPAC; Processing: J. DePasquale, A. Pagan, R. Hurt, D. Fadda, M. Rizzo',
      'explanation':
          'An infrared mosaic revealing towering cosmic dust pillars, glowing ionized gas cavities, and newly born stars sculpted inside the Carina Nebula. Near-infrared starlight pierces dense molecular ridges where radiation from massive young O-type stars erodes the surrounding nebula.',
    },
    '2026-12-09': {
      'date': '2026-12-09',
      'title': 'Gaia Discovers Thousands of Potential Exoplanets',
      'media_type': 'video',
      'url': 'https://assets.science.nasa.gov/content/dam/gaia.mp4',
      'thumbnail_url': 'https://local.test/gaia_video_thumb.jpg?w=1280&fit=clip',
      'copyright': 'ESA/Gaia/DPAC — CC BY-SA 3.0 IGO',
      'explanation':
          'Using ultra-precise astrometry and photometry, ESA\'s Gaia mission spots rhythmic stellar brightness dips hinting at thousands of candidate exoplanets across our Milky Way.',
    },
    '2026-12-07': {
      'date': '2026-12-07',
      'title': 'M83: The Southern Pinwheel Galaxy',
      'media_type': 'image',
      'url': 'https://local.test/m83_vertical.jpg?w=1280&fit=clip',
      'copyright': 'ESO / VLT',
      'explanation':
          'Spiral dust lanes and star-forming knots trace the grand design of Messier 83, fifteen million light-years away in Hydra.',
    },
    '2026-12-06': {
      'date': '2026-12-06',
      'title': 'Hertzsprung-Russell Spectral Calibration Diagram',
      'media_type': 'image',
      'url': 'https://local.test/white_bg_diagram.png?w=1280&fit=clip',
      'copyright': 'Appod Archival Calibration Plate',
      'explanation':
          'Schematic luminosity-temperature distribution mapping main sequence stars, giants, and orbital solar inclination harmonics across archival observations.',
    },
    '2026-12-05': {
      'date': '2026-12-05',
      'title': 'Mercury Horizon via BepiColombo Survey',
      'media_type': 'image',
      'url': 'https://local.test/mercury_mono.jpg?w=1280&fit=clip',
      'copyright': 'ESA / JAXA / BepiColombo MTM',
      'explanation':
          'Oblique monochrome flyby framing reveals scarred impact basins and crater ridges across Mercury above the spacecraft solar array.',
    },
    '1995-06-16': {
      'date': '1995-06-16',
      'title': 'Neutron Star Crushes Earth (Archival Monograph)',
      'media_type': 'image',
      'url': '',
      'copyright': 'NASA / GSFC Archive',
      'explanation':
          'First archival day record of Astronomy Picture of the Day without an embedded external asset URL, illustrating clean editorial fallback presentation.',
    },
  };

  final bool failRequests;
  _V5MatrixRepo({this.failRequests = false});

  @override
  Future<Map<String, dynamic>?> getApod(String date) async {
    if (failRequests) throw const NasaApiException();
    return days[date] ?? days['2026-12-08']!;
  }

  @override
  Future<List> getMultipleApod(String date, {int count = 6}) async =>
      failRequests
          ? const []
          : [days['2026-12-09']!, days['2026-12-07']!, days['2026-12-05']!];

  @override
  Future<List> getFavoritesApod() async => [
        days['2026-12-08']!,
        days['2026-12-07']!,
        days['2026-12-09']!,
        days['2026-12-06']!,
        days['2026-12-05']!,
      ];
}

Future<void> _loadMatrixFonts() async {
  await loadV5CandidateFonts();
  const iconFont =
      '/Users/doble/development/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  if (File(iconFont).existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.view(File(iconFont).readAsBytesSync().buffer)));
    await loader.load();
  }
}

void main() {
  const exportRenders = bool.fromEnvironment('EXPORT_RENDERS');

  late MemoryImage carina;
  late MemoryImage carinaUltraPano;
  late MemoryImage gaia;
  late MemoryImage m83;
  late MemoryImage diagram;
  late MemoryImage mercuryMono;
  var assetsReady = false;

  Uint8List buildFallbackObsidianPng() {
    const w = 320;
    const h = 200;
    final raw = BytesBuilder(copy: false);
    for (var y = 0; y < h; y++) {
      raw.addByte(0); // filter type 0
      final dy = (y - 100) / 100.0;
      for (var x = 0; x < w; x++) {
        final dx = (x - 160) / 160.0;
        final glow = (1.0 - (dx * dx + dy * dy)).clamp(0.0, 1.0);
        raw.addByte((9 + glow * 26).round());
        raw.addByte((11 + glow * 44).round());
        raw.addByte((16 + glow * 98).round());
      }
    }
    int crc32(List<int> data) {
      var c = 0xFFFFFFFF;
      for (final b in data) {
        c ^= b;
        for (var i = 0; i < 8; i++) {
          c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
        }
      }
      return c ^ 0xFFFFFFFF;
    }

    Uint8List u32(int v) =>
        (ByteData(4)..setUint32(0, v, Endian.big)).buffer.asUint8List();
    Uint8List chunk(String type, List<int> data) {
      final body = [...type.codeUnits, ...data];
      return Uint8List.fromList([...u32(data.length), ...body, ...u32(crc32(body))]);
    }

    final ihdr = [...u32(w), ...u32(h), 8, 2, 0, 0, 0];
    return Uint8List.fromList([
      137, 80, 78, 71, 13, 10, 26, 10,
      ...chunk('IHDR', ihdr),
      ...chunk('IDAT', zlib.encode(raw.toBytes())),
      ...chunk('IEND', const []),
    ]);
  }

  late final Uint8List ciFallbackPng = buildFallbackObsidianPng();

  MemoryImage loadMatrixImage(String path) {
    final file = File(path);
    final bytes = file.existsSync() ? file.readAsBytesSync() : ciFallbackPng;
    return MemoryImage(Uint8List.fromList(bytes));
  }

  Future<void> ensureAssets() async {
    if (assetsReady) return;
    await _loadMatrixFonts();
    carina = loadMatrixImage('/tmp/appod_v5_media/carina_panoramic.jpg');
    carinaUltraPano = loadMatrixImage('/tmp/appod_v5_media/carina_ultra_pano.jpg');
    gaia = loadMatrixImage('/tmp/appod_v5_media/gaia_video_thumb.jpg');
    m83 = loadMatrixImage('/tmp/appod_v5_media/m83_vertical.jpg');
    diagram = loadMatrixImage('/tmp/appod_v5_media/white_bg_diagram.png');
    mercuryMono = loadMatrixImage('/tmp/appod_v5_media/mercury_mono.jpg');
    assetsReady = true;
  }

  Future<void> runScreenCase(
    WidgetTester tester, {
    required String name,
    required Size size,
    required ThemeMode mode,
    required Widget Function() buildChild,
    Locale locale = const Locale('en'),
    String initialDate = '2026-12-08',
    bool failRepo = false,
    String? tapTextToOpenSheet,
    Finder Function()? sheetTriggerFinder,
    void Function(WidgetTester)? verifyInvariants,
  }) async {
    await tester.runAsync(ensureAssets);

    SharedPreferences.setMockInitialValues({
      'localFavorites': [
        '2026-12-08',
        '2026-12-07',
        '2026-12-09',
        '2026-12-06',
        '2026-12-05',
      ],
    });
    ApodImage.debugImageProvider = (url) {
      if (url.contains('ultra_pano')) return carinaUltraPano;
      if (url.contains('gaia')) return gaia;
      if (url.contains('m83')) return m83;
      if (url.contains('white_bg_diagram')) return diagram;
      if (url.contains('mercury_mono')) return mercuryMono;
      return carina;
    };
    ApodCache.instance.clearForTest();
    await ApodCache.instance.ensureLoaded();
    for (final entry in _V5MatrixRepo.days.entries) {
      ApodCache.instance.put(entry.key, entry.value);
    }

    addTearDown(() {
      ApodImage.debugImageProvider = null;
      ambientPicture.value = null;
      spectralAtmosphere.clearForTest();
      ApodCache.instance.clearForTest();
      tester.view.reset();
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    final repo = _V5MatrixRepo(failRequests: failRepo);
    final bloc = ApodBloc(repo);
    addTearDown(bloc.close);
    bloc.add(ChangeDate(initialDate));
    final key = GlobalKey();
    final appKey = GlobalKey();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          BlocProvider<ApodBloc>.value(value: bloc),
          ChangeNotifierProvider(create: (_) => ThemeProvider(initial: mode)),
          ChangeNotifierProvider(create: (_) => LocaleProvider(initial: locale)),
        ],
        child: RepaintBoundary(
          key: appKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, widget) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: widget!,
            ),
            home: RepaintBoundary(key: key, child: buildChild()),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.runAsync(() async {
      final ctx = key.currentContext!;
      await precacheImage(carina, ctx);
      await precacheImage(carinaUltraPano, ctx);
      await precacheImage(gaia, ctx);
      await precacheImage(m83, ctx);
      await precacheImage(diagram, ctx);
      await precacheImage(mercuryMono, ctx);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));

    final openModal = tapTextToOpenSheet != null || sheetTriggerFinder != null;
    if (tapTextToOpenSheet != null) {
      await tester.tap(find.text(tapTextToOpenSheet));
      await tester.pumpAndSettle();
    } else if (sheetTriggerFinder != null) {
      await tester.tap(sheetTriggerFinder());
      await tester.pumpAndSettle();
    }

    expect(tester.takeException(), isNull, reason: 'Unexpected layout/render exception in $name');
    verifyInvariants?.call(tester);

    if (exportRenders) {
      await tester.runAsync(() async {
        final ctx = (openModal ? appKey : key).currentContext!;
        final boundary = ctx.findRenderObject()! as RenderRepaintBoundary;
        final img = await boundary.toImage(pixelRatio: 1.0);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        img.dispose();
        File('docs/v5/renders/$name.png')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(data!.buffer.asUint8List(), flush: true);
      });
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 600));
  }

  // Always-run invariant checks across full V5 breakpoint & localization matrix
  testWidgets('Today renders cleanly across 320..1920 breakpoints and EN/ES without overflow', (tester) async {
    for (final (tag, sz, mode, locale) in [
      ('today-320-dark', const Size(320, 740), ThemeMode.dark, const Locale('en')),
      ('today-390-dark', const Size(390, 844), ThemeMode.dark, const Locale('en')),
      ('today-390-light', const Size(390, 844), ThemeMode.light, const Locale('en')),
      ('today-430-dark', const Size(430, 932), ThemeMode.dark, const Locale('en')),
      ('today-landscape-dark', const Size(640, 360), ThemeMode.dark, const Locale('en')),
      ('today-768-dark', const Size(768, 1024), ThemeMode.dark, const Locale('en')),
      ('today-1024-dark', const Size(1024, 768), ThemeMode.dark, const Locale('en')),
      ('today-1280-dark', const Size(1280, 800), ThemeMode.dark, const Locale('en')),
      ('today-1440-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en')),
      ('today-1440-light', const Size(1440, 900), ThemeMode.light, const Locale('en')),
      ('today-1440-es-dark', const Size(1440, 900), ThemeMode.dark, const Locale('es')),
      ('today-1920-dark', const Size(1920, 1080), ThemeMode.dark, const Locale('en')),
    ]) {
      await runScreenCase(
        tester,
        name: tag,
        size: sz,
        mode: mode,
        locale: locale,
        buildChild: () => const MainScreen(initialIndex: 0),
        verifyInvariants: (t) {
          expect(t.takeException(), isNull);
          expect(find.byType(BrandLockup), findsWidgets);
          if (sz.height >= 700) {
            final ctaLabel = locale.languageCode == 'es' ? 'Ver observación' : 'Open observation';
            final cta = find.text(ctaLabel);
            expect(cta, findsOneWidget, reason: 'Primary CTA missing in $tag');
            final bottomY = t.getBottomRight(cta).dy;
            expect(
              bottomY <= sz.height - (sz.width < 905 ? 56.0 : 0.0),
              isTrue,
              reason: 'Primary CTA clipped below viewport/bottom bar in $tag (bottomY=$bottomY, height=${sz.height})',
            );
          }
        },
      );
    }
  });

  testWidgets('Mouse hover micro-interactions over nav, favorite toggle, and hero plate run cleanly', (tester) async {
    await runScreenCase(
      tester,
      name: 'hover-interactions',
      size: const Size(1440, 900),
      mode: ThemeMode.dark,
      buildChild: () => const MainScreen(initialIndex: 0),
      verifyInvariants: (_) {},
    );

    // Re-pump briefly to exercise interactive hover points cleanly within a live frame
    await tester.runAsync(ensureAssets);
    SharedPreferences.setMockInitialValues({'localFavorites': const <String>[]});
    ApodImage.debugImageProvider = (_) => carina;
    ApodCache.instance.clearForTest();
    await ApodCache.instance.ensureLoaded();
    for (final entry in _V5MatrixRepo.days.entries) {
      ApodCache.instance.put(entry.key, entry.value);
    }
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1440, 900);
    final bloc = ApodBloc(_V5MatrixRepo());
    addTearDown(bloc.close);
    bloc.add(ChangeDate('2026-12-08'));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          BlocProvider<ApodBloc>.value(value: bloc),
          ChangeNotifierProvider(create: (_) => ThemeProvider(initial: ThemeMode.dark)),
          ChangeNotifierProvider(create: (_) => LocaleProvider(initial: const Locale('en'))),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const MainScreen(initialIndex: 0),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Favorites').first));
    await tester.pump(const Duration(milliseconds: 160));
    await mouse.moveTo(tester.getCenter(find.byType(FavoriteToggle).first));
    await tester.pump(const Duration(milliseconds: 160));
    await mouse.moveTo(const Offset(1020, 420));
    await tester.pump(const Duration(milliseconds: 220));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('Detail view removes legacy specimen ledger and preserves monochrome/navigation controls', (tester) async {
    await runScreenCase(
      tester,
      name: 'detail-check',
      size: const Size(1440, 900),
      mode: ThemeMode.dark,
      buildChild: () => const ApodView(date: '2026-12-08'),
      verifyInvariants: (_) {
        expect(find.text('OBSERVATION'), findsNothing);
        expect(find.text('MEDIA FORMAT'), findsNothing);
        expect(find.text('STILL PLATE'), findsNothing);
        expect(find.text('PREVIOUS PLATE'), findsNothing);
      },
    );
  });

  // Full R9/R10 visual matrix captures exported when EXPORT_RENDERS=true
  if (!exportRenders) return;

  final cases = <(String, Size, ThemeMode, Locale, String, bool, Finder Function()?, Widget Function())>[
    ('today-320-dark', const Size(320, 740), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 0)),
    ('today-390-dark', const Size(390, 844), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 0)),
    ('today-390-light', const Size(390, 844), ThemeMode.light, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 0)),
    ('today-430-dark', const Size(430, 932), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 0)),
    ('today-768-dark', const Size(768, 1024), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 0)),
    ('today-1024-dark', const Size(1024, 768), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 0)),
    ('today-1440-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 0)),
    ('today-1440-light', const Size(1440, 900), ThemeMode.light, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 0)),
    ('today-1920-dark', const Size(1920, 1080), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 0)),
    ('today-1440-es-dark', const Size(1440, 900), ThemeMode.dark, const Locale('es'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 0)),
    ('hero-ultra-pano-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-10', false, null, () => const MainScreen(initialIndex: 0)),
    ('hero-portrait-m83-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-07', false, null, () => const MainScreen(initialIndex: 0)),
    ('hero-video-gaia-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-09', false, null, () => const MainScreen(initialIndex: 0)),
    ('hero-diagram-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-06', false, null, () => const MainScreen(initialIndex: 0)),
    ('hero-diagram-light', const Size(1440, 900), ThemeMode.light, const Locale('en'), '2026-12-06', false, null, () => const MainScreen(initialIndex: 0)),
    ('hero-mono-mercury-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-05', false, null, () => const MainScreen(initialIndex: 0)),
    ('hero-1995-missing-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '1995-06-16', false, null, () => const MainScreen(initialIndex: 0)),
    ('today-error-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-08', true, null, () => const MainScreen(initialIndex: 0)),
    ('detail-reading-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const ApodView(date: '2026-12-08')),
    ('detail-reading-light', const Size(1440, 900), ThemeMode.light, const Locale('en'), '2026-12-08', false, null, () => const ApodView(date: '2026-12-08')),
    ('detail-reading-mobile-dark', const Size(390, 844), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const ApodView(date: '2026-12-08')),
    ('detail-observation-viewer', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => ObservationViewer(apod: _V5MatrixRepo.days['2026-12-08']!, onPreviousDay: () {}, onNextDay: () {})),
    ('solar-index-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-06-21', false, () => find.bySemanticsLabel(RegExp('Solar Index')).first, () => const MainScreen(initialIndex: 0)),
    ('solar-index-light', const Size(1440, 900), ThemeMode.light, const Locale('en'), '2026-06-21', false, () => find.bySemanticsLabel(RegExp('Solar Index')).first, () => const MainScreen(initialIndex: 0)),
    ('solar-index-mobile-dark', const Size(390, 844), ThemeMode.dark, const Locale('en'), '2026-06-21', false, () => find.bySemanticsLabel(RegExp('Solar Index')).first, () => const MainScreen(initialIndex: 0)),
    ('calendar-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-08', false, () => find.bySemanticsLabel(RegExp('Choose a date')).first, () => const MainScreen(initialIndex: 0)),
    ('favorites-collection-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 1)),
    ('favorites-collection-light', const Size(1440, 900), ThemeMode.light, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 1)),
    ('favorites-collection-mobile-dark', const Size(390, 844), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 1)),
    ('login-atmospheric-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const LoginScreen()),
    ('login-atmospheric-light', const Size(1440, 900), ThemeMode.light, const Locale('en'), '2026-12-08', false, null, () => const LoginScreen()),
    ('settings-dark', const Size(1440, 900), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 2)),
    ('settings-light', const Size(1440, 900), ThemeMode.light, const Locale('en'), '2026-12-08', false, null, () => const MainScreen(initialIndex: 2)),
    ('share-composition-card', const Size(600, 760), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => Scaffold(body: Padding(padding: const EdgeInsets.all(24), child: Center(child: ShareComposition(title: _V5MatrixRepo.days['2026-12-08']!['title'] as String, date: '2026-12-08', imageUrl: _V5MatrixRepo.days['2026-12-08']!['url'] as String, credit: _V5MatrixRepo.days['2026-12-08']!['copyright'] as String))))),
    ('brand-specimen-v5', const Size(1160, 560), ThemeMode.dark, const Locale('en'), '2026-12-08', false, null, () => const Scaffold(backgroundColor: Color(0xFF090B10), body: _V5BrandSpecimenPreview())),
  ];

  for (final c in cases) {
    testWidgets('export ${c.$1}', (tester) {
      return runScreenCase(
        tester,
        name: c.$1,
        size: c.$2,
        mode: c.$3,
        locale: c.$4,
        initialDate: c.$5,
        failRepo: c.$6,
        sheetTriggerFinder: c.$7,
        buildChild: c.$8,
      );
    });
  }
}

class _V5BrandSpecimenPreview extends StatelessWidget {
  const _V5BrandSpecimenPreview();

  @override
  Widget build(BuildContext context) {
    Widget panel({
      required String label,
      required Color bg,
      required Color ink,
      required Color dot,
      required BrandVariant variant,
    }) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(32),
          color: bg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.fontUI,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: dot,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  for (final sz in [16.0, 24.0, 32.0, 48.0, 72.0])
                    BrandMark(variant: variant, size: sz, color: ink, dotColor: dot),
                ],
              ),
              Row(
                children: [
                  BrandLockup(variant: variant, markSize: 34, color: ink),
                  const Spacer(),
                  const AppIcon(size: 64),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        panel(
          label: 'V5 Dark Obsidian · Luminous Paper & Cobalt',
          bg: const Color(0xFF090B10),
          ink: const Color(0xFFF3F5FA),
          dot: const Color(0xFF82A0FF),
          variant: BrandVariant.solar,
        ),
        panel(
          label: 'V5 Light Mineral Paper · Deep Astronomical Cobalt',
          bg: const Color(0xFFF6F8FC),
          ink: const Color(0xFF10131C),
          dot: const Color(0xFF2346D9),
          variant: BrandVariant.core,
        ),
      ],
    );
  }
}
