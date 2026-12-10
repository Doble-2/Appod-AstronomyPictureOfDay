import 'dart:io';

import 'package:flutter/material.dart';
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
import 'package:nasa_apod/ui/main_screen.dart';
import 'package:nasa_apod/ui/pages/apod.dart';
import 'package:nasa_apod/ui/pages/login.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/spectral_atmosphere.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/ui/widgets/molecules/share_composition.dart';
import 'package:nasa_apod/ui/widgets/organisms/solar_index.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadAllFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final p in paths) {
      final bytes = File(p).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('Manrope', [
    'assets/fonts/Manrope-Regular.ttf',
    'assets/fonts/Manrope-Medium.ttf',
    'assets/fonts/Manrope-SemiBold.ttf',
    'assets/fonts/Manrope-Bold.ttf',
  ]);
  await load('SpaceGrotesk', [
    'assets/fonts/SpaceGrotesk_600SemiBold.ttf',
    'assets/fonts/SpaceGrotesk_700Bold.ttf',
  ]);
  await load('InstrumentSerif', [
    'assets/fonts/InstrumentSerif-Regular.ttf',
    'assets/fonts/InstrumentSerif-Italic.ttf',
  ]);
  await load('JetBrainsMono', [
    'assets/fonts/JetBrainsMono-Regular.ttf',
    'assets/fonts/JetBrainsMono-Medium.ttf',
  ]);
  const iconFont =
      '/Users/doble/development/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  if (File(iconFont).existsSync()) {
    await load('MaterialIcons', [iconFont]);
  }
}

class _MatrixRepo implements ApodRepositoryImpl {
  static final days = <String, Map<String, dynamic>>{
    '2026-12-08': {
      'date': '2026-12-08',
      'title': 'Carina Nebula Complex from Roman Space Telescope',
      'media_type': 'image',
      'url': 'https://local.test/carina_panoramic.jpg?w=1280&fit=clip',
      'hdurl': 'https://local.test/carina_panoramic.jpg',
      'copyright':
          'NASA, STScI, Caltech/IPAC; Processing: J. DePasquale, A. Pagan, R. Hurt, D. Fadda, M. Rizzo',
      'explanation':
          'An infrared mosaic revealing towering cosmic dust pillars, glowing ionized gas cavities, and newly born stars sculpted inside the Carina Nebula.',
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
      'url': 'https://local.test/spectral_diagram.png?w=1280&fit=clip',
      'copyright': 'Appod Archival Calibration Plate',
      'explanation':
          'Schematic luminosity-temperature distribution mapping main sequence stars, giants, and orbital solar inclination harmonics across archival observations.',
    },
    '2026-12-05': {
      'date': '2026-12-05',
      'title': 'Mare Imbrium Monochrome Lunar Terminator Survey',
      'media_type': 'image',
      'url': 'https://local.test/lunar_mono.png?w=1280&fit=clip',
      'copyright': 'Lunar Reconnaissance Survey',
      'explanation':
          'Oblique sunlight along the lunar terminator throws crater walls and mountain ridges into razor relief across the dark basalt plain of Mare Imbrium.',
    },
    '2026-12-04': {
      'date': '2026-12-04',
      'title':
          'Deep Wide-Field Emission Filament Complex Across the Northern Cygnus Rift and Veil Supernova Remnant Arcs',
      'media_type': 'image',
      'url': 'https://local.test/historic_1995.png?w=1280&fit=clip',
      'copyright':
          'A. Observatory Collective, Dr. M. Vance, Prof. L. Navarro, Southern Hemisphere Survey Team, Deep Sky Optical Calibration Project (2026)',
      'explanation':
          'Extended narrowband exposures trace gossamer shockfronts ionized thousands of years ago as stellar winds swept outward into the surrounding interstellar medium, sculpting intricate filaments of hydrogen and doubly ionized oxygen across three degrees of the northern Milky Way.',
    },
  };

  final bool failRequests;
  _MatrixRepo({this.failRequests = false});

  @override
  Future<Map<String, dynamic>?> getApod(String date) async {
    if (failRequests) throw const NasaApiException();
    return days[date] ?? days['2026-12-08']!;
  }

  @override
  Future<List> getMultipleApod(String date, {int count = 6}) async =>
      failRequests ? const [] : [days['2026-12-09']!, days['2026-12-07']!];

  @override
  Future<List> getFavoritesApod() async => [
        days['2026-12-08']!,
        days['2026-12-07']!,
        days['2026-12-09']!,
        days['2026-12-06']!,
        days['2026-12-05']!,
      ];
}

void main() {
  if (!const bool.fromEnvironment('EXPORT_RENDERS')) {
    test('v4 render matrix skips unless EXPORT_RENDERS=true', () {});
    return;
  }

  late MemoryImage carina;
  late MemoryImage gaia;
  late MemoryImage m83;
  late MemoryImage lunarMono;
  late MemoryImage diagram;
  late MemoryImage historic;
  var loaded = false;

  Future<void> capture(
    WidgetTester tester, {
    required String name,
    required Size size,
    required ThemeMode mode,
    required Widget Function() buildChild,
    String initialDate = '2026-12-08',
    bool failRepo = false,
    bool openSolarSheet = false,
  }) async {
    if (!loaded) {
      await _loadAllFonts();
      carina = MemoryImage(
        Uint8List.fromList(File('/tmp/appod_poc_media/carina_panoramic.jpg').readAsBytesSync()),
      );
      gaia = MemoryImage(
        Uint8List.fromList(File('/tmp/appod_poc_media/gaia_video_thumb.jpg').readAsBytesSync()),
      );
      m83 = MemoryImage(
        Uint8List.fromList(File('/tmp/appod_poc_media/m83_vertical.jpg').readAsBytesSync()),
      );
      lunarMono = MemoryImage(
        Uint8List.fromList(File('/tmp/appod_v4_media/lunar_mono.png').readAsBytesSync()),
      );
      diagram = MemoryImage(
        Uint8List.fromList(File('/tmp/appod_v4_media/spectral_diagram.png').readAsBytesSync()),
      );
      historic = MemoryImage(
        Uint8List.fromList(File('/tmp/appod_v4_media/historic_1995.png').readAsBytesSync()),
      );
      loaded = true;
    }

    SharedPreferences.setMockInitialValues({
      'localFavorites': ['2026-12-08', '2026-12-07', '2026-12-09', '2026-12-06', '2026-12-05'],
    });
    ApodImage.debugImageProvider = (url) {
      if (url.contains('gaia')) return gaia;
      if (url.contains('m83')) return m83;
      if (url.contains('lunar_mono')) return lunarMono;
      if (url.contains('spectral_diagram')) return diagram;
      if (url.contains('historic_1995')) return historic;
      return carina;
    };
    ApodCache.instance.clearForTest();
    await ApodCache.instance.ensureLoaded();
    for (final entry in _MatrixRepo.days.entries) {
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
    final repo = _MatrixRepo(failRequests: failRepo);
    final bloc = ApodBloc(repo);
    addTearDown(bloc.close);
    bloc.add(ChangeDate(initialDate));
    final key = GlobalKey();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          BlocProvider<ApodBloc>.value(value: bloc),
          ChangeNotifierProvider(create: (_) => ThemeProvider(initial: mode)),
          ChangeNotifierProvider(create: (_) => LocaleProvider(initial: const Locale('en'))),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: widget!,
          ),
          home: RepaintBoundary(key: key, child: buildChild()),
        ),
      ),
    );

    await tester.pump();
    await tester.runAsync(() async {
      final ctx = key.currentContext!;
      await precacheImage(carina, ctx);
      await precacheImage(gaia, ctx);
      await precacheImage(m83, ctx);
      await precacheImage(lunarMono, ctx);
      await precacheImage(diagram, ctx);
      await precacheImage(historic, ctx);
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));

    if (openSolarSheet) {
      await tester.tap(find.text('Open Solar'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../docs/v4/matrix/$name.png'),
      );
    } else {
      await expectLater(
        find.byKey(key),
        matchesGoldenFile('../docs/v4/matrix/$name.png'),
      );
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 600));
  }

  // Breakpoint coverage (Carina panoramic 1.98:1)
  testWidgets('matrix today-320-dark', (t) => capture(t, name: 'today-320-dark', size: const Size(320, 740), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix today-390-dark', (t) => capture(t, name: 'today-390-dark', size: const Size(390, 844), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix today-390-light', (t) => capture(t, name: 'today-390-light', size: const Size(390, 844), mode: ThemeMode.light, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix today-768-dark', (t) => capture(t, name: 'today-768-dark', size: const Size(768, 1024), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix today-1024-dark', (t) => capture(t, name: 'today-1024-dark', size: const Size(1024, 768), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix today-1440-dark', (t) => capture(t, name: 'today-1440-dark', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix today-1440-light', (t) => capture(t, name: 'today-1440-light', size: const Size(1440, 900), mode: ThemeMode.light, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix today-1920-dark', (t) => capture(t, name: 'today-1920-dark', size: const Size(1920, 1080), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 0)));

  // Content diversity & adaptive hero modes (1440x900)
  testWidgets('matrix hero-portrait-m83-dark', (t) => capture(t, name: 'hero-portrait-m83-dark', size: const Size(1440, 900), mode: ThemeMode.dark, initialDate: '2026-12-07', buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix hero-video-gaia-dark', (t) => capture(t, name: 'hero-video-gaia-dark', size: const Size(1440, 900), mode: ThemeMode.dark, initialDate: '2026-12-09', buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix hero-diagram-dark', (t) => capture(t, name: 'hero-diagram-dark', size: const Size(1440, 900), mode: ThemeMode.dark, initialDate: '2026-12-06', buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix hero-diagram-light', (t) => capture(t, name: 'hero-diagram-light', size: const Size(1440, 900), mode: ThemeMode.light, initialDate: '2026-12-06', buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix hero-mono-lunar-dark', (t) => capture(t, name: 'hero-mono-lunar-dark', size: const Size(1440, 900), mode: ThemeMode.dark, initialDate: '2026-12-05', buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix hero-long-text-dark', (t) => capture(t, name: 'hero-long-text-dark', size: const Size(1440, 900), mode: ThemeMode.dark, initialDate: '2026-12-04', buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('matrix today-error-dark', (t) => capture(t, name: 'today-error-dark', size: const Size(1440, 900), mode: ThemeMode.dark, failRepo: true, buildChild: () => const MainScreen(initialIndex: 0)));

  // Signature V4 screens & overlays
  testWidgets('matrix detail-reading-dark', (t) => capture(t, name: 'detail-reading-dark', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => const ApodView(date: '2026-12-08')));
  testWidgets('matrix detail-reading-light', (t) => capture(t, name: 'detail-reading-light', size: const Size(1440, 900), mode: ThemeMode.light, buildChild: () => const ApodView(date: '2026-12-08')));
  testWidgets('matrix detail-observation-viewer', (t) => capture(t, name: 'detail-observation-viewer', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => ObservationViewer(apod: _MatrixRepo.days['2026-12-08']!, onPreviousDay: () {}, onNextDay: () {})));
  testWidgets('matrix solar-index-dark', (t) => capture(t, name: 'solar-index-dark', size: const Size(1440, 900), mode: ThemeMode.dark, openSolarSheet: true, buildChild: () => Stack(children: [const MainScreen(initialIndex: 0), Builder(builder: (c) => Positioned(top: 16, right: 16, child: TextButton(onPressed: () => showSolarIndex(c, selectedDate: DateTime(2026, 6, 21), onOpenCalendar: () {}), child: const Text('Open Solar'))))])));
  testWidgets('matrix solar-index-light', (t) => capture(t, name: 'solar-index-light', size: const Size(1440, 900), mode: ThemeMode.light, openSolarSheet: true, buildChild: () => Stack(children: [const MainScreen(initialIndex: 0), Builder(builder: (c) => Positioned(top: 16, right: 16, child: TextButton(onPressed: () => showSolarIndex(c, selectedDate: DateTime(2026, 6, 21), onOpenCalendar: () {}), child: const Text('Open Solar'))))])));
  testWidgets('matrix favorites-collection-dark', (t) => capture(t, name: 'favorites-collection-dark', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 1)));
  testWidgets('matrix favorites-collection-light', (t) => capture(t, name: 'favorites-collection-light', size: const Size(1440, 900), mode: ThemeMode.light, buildChild: () => const MainScreen(initialIndex: 1)));
  testWidgets('matrix login-atmospheric-dark', (t) => capture(t, name: 'login-atmospheric-dark', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => const LoginScreen()));
  testWidgets('matrix settings-dark', (t) => capture(t, name: 'settings-dark', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 2)));
  testWidgets('matrix share-composition-card', (t) => capture(t, name: 'share-composition-card', size: const Size(600, 760), mode: ThemeMode.dark, buildChild: () => Scaffold(body: Padding(padding: const EdgeInsets.all(24), child: Center(child: ShareComposition(title: _MatrixRepo.days['2026-12-08']!['title'] as String, date: '2026-12-08', imageUrl: _MatrixRepo.days['2026-12-08']!['url'] as String, credit: _MatrixRepo.days['2026-12-08']!['copyright'] as String))))));
}
