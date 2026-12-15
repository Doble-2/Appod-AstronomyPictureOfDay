import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/data/apod_cache.dart';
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
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts() async {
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
  const iconFont = '/Users/doble/development/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  if (File(iconFont).existsSync()) {
    await load('MaterialIcons', [iconFont]);
  }
}

class _RealMediaRepo implements ApodRepositoryImpl {
  static final _days = <String, Map<String, dynamic>>{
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
    '2026-12-08': {
      'date': '2026-12-08',
      'title': 'Carina Nebula Complex from Roman Space Telescope',
      'media_type': 'image',
      'url': 'https://local.test/carina_panoramic.jpg?w=1280&fit=clip',
      'copyright': 'NASA, STScI, Caltech/IPAC; Processing: J. DePasquale, A. Pagan, R. Hurt, D. Fadda, M. Rizzo',
      'explanation':
          'An infrared mosaic revealing towering cosmic dust pillars, glowing ionized gas cavities, and newly born stars sculpted inside the Carina Nebula.',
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
  };

  @override
  Future<Map<String, dynamic>?> getApod(String date) async =>
      _days[date] ?? _days['2026-12-08']!;

  @override
  Future<List> getMultipleApod(String date, {int count = 6}) async =>
      [_days['2026-12-09']!, _days['2026-12-07']!];

  @override
  Future<List> getFavoritesApod() async => [
        _days['2026-12-08']!,
        _days['2026-12-09']!,
        _days['2026-12-07']!,
      ];
}

void main() {
  if (!const bool.fromEnvironment('EXPORT_RENDERS')) {
    test('render suite skips unless EXPORT_RENDERS=true', () {});
    return;
  }

  late MemoryImage carina;
  late MemoryImage gaia;
  late MemoryImage m83;
  var fontsLoaded = false;

  Future<void> renderOne(
    WidgetTester tester, {
    required String filename,
    required Size size,
    required ThemeMode mode,
    required Widget Function() buildChild,
    String initialDate = '2026-12-08',
  }) async {
    if (!fontsLoaded) {
      await _loadFonts();
      carina = MemoryImage(Uint8List.fromList(File('/tmp/appod_poc_media/carina_panoramic.jpg').readAsBytesSync()));
      gaia = MemoryImage(Uint8List.fromList(File('/tmp/appod_poc_media/gaia_video_thumb.jpg').readAsBytesSync()));
      m83 = MemoryImage(Uint8List.fromList(File('/tmp/appod_poc_media/m83_vertical.jpg').readAsBytesSync()));
      fontsLoaded = true;
    }

    SharedPreferences.setMockInitialValues({
      'localFavorites': ['2026-12-08', '2026-12-09', '2026-12-07'],
    });
    ApodImage.debugImageProvider = (url) {
      if (url.contains('gaia')) return gaia;
      if (url.contains('m83')) return m83;
      return carina;
    };
    ApodCache.instance.clearForTest();
    await ApodCache.instance.ensureLoaded();
    for (final d in ['2026-12-09', '2026-12-08', '2026-12-07']) {
      final item = await _RealMediaRepo().getApod(d);
      if (item != null) ApodCache.instance.put(d, item);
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
    final repo = _RealMediaRepo();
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
      await precacheImage(carina, key.currentContext!);
      await precacheImage(gaia, key.currentContext!);
      await precacheImage(m83, key.currentContext!);
      await Future<void>.delayed(const Duration(milliseconds: 60));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('../docs/rebrand/before-after/$filename.png'),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('render after-desktop-today-dark', (t) => renderOne(t, filename: 'after-desktop-today-dark', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('render after-desktop-today-light', (t) => renderOne(t, filename: 'after-desktop-today-light', size: const Size(1440, 900), mode: ThemeMode.light, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('render after-desktop-today-video-dark', (t) => renderOne(t, filename: 'after-desktop-today-video-dark', size: const Size(1440, 900), mode: ThemeMode.dark, initialDate: '2026-12-09', buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('render after-mobile-today-dark', (t) => renderOne(t, filename: 'after-mobile-today-dark', size: const Size(390, 844), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('render after-mobile-today-light', (t) => renderOne(t, filename: 'after-mobile-today-light', size: const Size(390, 844), mode: ThemeMode.light, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('render after-mobile-narrow-dark', (t) => renderOne(t, filename: 'after-mobile-narrow-dark', size: const Size(320, 740), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 0)));
  testWidgets('render after-desktop-favorites-dark', (t) => renderOne(t, filename: 'after-desktop-favorites-dark', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 1)));
  testWidgets('render after-desktop-settings-dark', (t) => renderOne(t, filename: 'after-desktop-settings-dark', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => const MainScreen(initialIndex: 2)));
  testWidgets('render after-desktop-login-dark', (t) => renderOne(t, filename: 'after-desktop-login-dark', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => const LoginScreen()));
  testWidgets('render after-desktop-detail-dark', (t) => renderOne(t, filename: 'after-desktop-detail-dark', size: const Size(1440, 900), mode: ThemeMode.dark, buildChild: () => const ApodView(date: '2026-12-08')));
}
