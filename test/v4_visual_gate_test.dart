import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/theme/spectral_atmosphere.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';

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
}

enum _GateVariant { immersive, editorial, spectral }

void main() {
  if (!const bool.fromEnvironment('EXPORT_RENDERS')) {
    test('v4 visual gate skips unless EXPORT_RENDERS=true', () {});
    return;
  }

  late MemoryImage carina;
  late SpectralPalette carinaPalette;
  var initialized = false;

  const title = 'Carina Nebula Complex from Roman Space Telescope';
  const credit = 'Credit: NASA, STScI, Caltech/IPAC; Processing: J. DePasquale, A. Pagan, R. Hurt, D. Fadda, M. Rizzo';
  const explanation =
      'An infrared mosaic revealing towering cosmic dust pillars, glowing ionized gas cavities, and newly born stars sculpted inside the Carina Nebula.';

  Future<void> renderGate(
    WidgetTester tester, {
    required String filename,
    required Size size,
    required ThemeMode mode,
    required _GateVariant variant,
  }) async {
    if (!initialized) {
      await _loadFonts();
      carina = MemoryImage(
        Uint8List.fromList(File('/tmp/appod_poc_media/carina_panoramic.jpg').readAsBytesSync()),
      );
      initialized = true;
    }

    addTearDown(() {
      spectralAtmosphere.clearForTest();
      tester.view.reset();
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    final key = GlobalKey();
    final isMobile = size.width < 700;

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: RepaintBoundary(
          key: key,
          child: _GateCanvas(
            variant: variant,
            isMobile: isMobile,
            image: carina,
            title: title,
            credit: credit,
            explanation: explanation,
          ),
        ),
      ),
    );

    await tester.runAsync(() async {
      await precacheImage(carina, key.currentContext!);
      carinaPalette = await spectralAtmosphere.analyzeProvider('carina-gate', carina);
    });
    spectralAtmosphere.palette.value = carinaPalette;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await expectLater(
      find.byKey(key),
      matchesGoldenFile('../docs/v4/gate/$filename.png'),
    );
  }

  for (final v in _GateVariant.values) {
    final tag = switch (v) {
      _GateVariant.immersive => 'a-immersive',
      _GateVariant.editorial => 'b-editorial',
      _GateVariant.spectral => 'c-spectral',
    };
    testWidgets('gate $tag dark desktop', (t) => renderGate(t, filename: 'v4-gate-$tag-dark', size: const Size(1440, 900), mode: ThemeMode.dark, variant: v));
    testWidgets('gate $tag light desktop', (t) => renderGate(t, filename: 'v4-gate-$tag-light', size: const Size(1440, 900), mode: ThemeMode.light, variant: v));
    testWidgets('gate $tag dark mobile', (t) => renderGate(t, filename: 'v4-gate-$tag-mobile', size: const Size(390, 844), mode: ThemeMode.dark, variant: v));
  }
}

class _GateCanvas extends StatelessWidget {
  final _GateVariant variant;
  final bool isMobile;
  final ImageProvider image;
  final String title;
  final String credit;
  final String explanation;

  const _GateCanvas({
    required this.variant,
    required this.isMobile,
    required this.image,
    required this.title,
    required this.credit,
    required this.explanation,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: tokens.background,
      body: Stack(
        children: [
          const Positioned.fill(child: SpectralAtmosphereBackdrop()),
          Positioned.fill(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeaderBar(isMobile: isMobile),
                _TemporalSampleStrip(isMobile: isMobile),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 0 : 48,
                      vertical: isMobile ? 0 : 20,
                    ),
                    child: switch (variant) {
                      _GateVariant.immersive => _buildImmersive(context, dark),
                      _GateVariant.editorial => _buildEditorial(context, dark),
                      _GateVariant.spectral => _buildSpectral(context, dark),
                    },
                  ),
                ),
                if (isMobile) const _MobileFlushNav(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A. Immersive Observatory
  Widget _buildImmersive(BuildContext context, bool dark) {
    final tokens = context.tokens;
    final padX = isMobile ? 20.0 : 0.0;
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 360,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image(image: image, fit: BoxFit.cover),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.42, 0.80, 1.0],
                      colors: [
                        Colors.transparent,
                        tokens.background.withValues(alpha: 0.72),
                        tokens.background,
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DEC 8, 2026 · PLATE 342', style: AppTheme.monoStyle(context, size: 10, color: tokens.action)),
                      const SizedBox(height: 6),
                      Text(title, style: AppTheme.editorialDisplay(context, size: 36, height: 1.0)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(padX, 10, padX, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(credit, maxLines: 2, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 10),
                Text(explanation, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: tokens.text.withValues(alpha: 0.88))),
                const SizedBox(height: 18),
                const _GateCtaRow(filled: true),
              ],
            ),
          ),
        ],
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1344),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 7,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: const Color(0xFF0A0A0C),
                      padding: EdgeInsets.all(dark ? 0 : 12),
                      child: Image(image: image, fit: BoxFit.cover),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.46, 0.78, 1.0],
                          colors: [
                            Colors.transparent,
                            const Color(0xFF0A0A0C).withValues(alpha: 0.72),
                            const Color(0xFF0A0A0C).withValues(alpha: 0.94),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 36,
                      right: 120,
                      bottom: 28,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'APOD · DECEMBER 8, 2026 · INFRARED MOSAIC',
                            style: AppTheme.monoStyle(context, size: 10.5, color: const Color(0xFFE7A977)),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            title,
                            style: AppTheme.editorialDisplay(
                              context,
                              size: 56,
                              height: 0.98,
                              color: const Color(0xFFF3F1EE),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(explanation, style: Theme.of(context).textTheme.bodyLarge),
                      const SizedBox(height: 6),
                      Text(credit, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 40),
                _SolarCoordPill(dark: dark),
                const SizedBox(width: 24),
                const _GateCtaRow(filled: true),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// B. Editorial Exhibition
  Widget _buildEditorial(BuildContext context, bool dark) {
    final tokens = context.tokens;
    if (isMobile) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('DEC 8, 2026 · FOLIO 342', style: AppTheme.monoStyle(context, size: 10, color: tokens.textMuted)),
                AppIconGlyph(AppGlyph.bookmarkPlateFilled, size: 16, color: tokens.action),
              ],
            ),
            const SizedBox(height: 8),
            Text(title, style: AppTheme.editorialDisplay(context, size: 36, height: 1.0)),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusHero),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Image(image: image, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 14),
            Text(explanation, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: tokens.text)),
            const SizedBox(height: 8),
            Text(credit, maxLines: 2, style: Theme.of(context).textTheme.bodySmall),
            const Spacer(),
            const _GateCtaRow(filled: true),
            const SizedBox(height: 8),
          ],
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1344),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('OBSERVATION MONOGRAPH · DECEMBER 8, 2026', style: AppTheme.monoStyle(context, size: 10.5, color: tokens.accentLabel)),
                      const SizedBox(height: 6),
                      Text(title, style: AppTheme.editorialDisplay(context, size: 60, height: 0.98)),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                _SolarCoordPill(dark: dark),
              ],
            ),
            const SizedBox(height: 18),
            Divider(color: tokens.border, height: 1),
            const SizedBox(height: 22),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 8,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0A0C),
                        borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                        border: Border.all(color: tokens.border),
                      ),
                      padding: EdgeInsets.all(dark ? 0 : 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                        child: Image(image: image, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  Container(width: 1, color: tokens.border, margin: const EdgeInsets.symmetric(horizontal: 32)),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('CURATORIAL NOTE', style: AppTheme.monoStyle(context, size: 10, color: tokens.textMuted)),
                        const SizedBox(height: 12),
                        Text(explanation, style: Theme.of(context).textTheme.bodyLarge),
                        const SizedBox(height: 18),
                        Container(width: 40, height: 1, color: tokens.hairlineHi),
                        const SizedBox(height: 14),
                        Text(credit, style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 28),
                        const _GateCtaRow(filled: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// C. Spectral Experience (Turrell reflected light + Analemma meridian column)
  Widget _buildSpectral(BuildContext context, bool dark) {
    final tokens = context.tokens;
    final active = spectralAtmosphere.palette.value;
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1.24,
            child: Container(
              color: const Color(0xFF0A0A0C),
              padding: EdgeInsets.all(dark ? 0 : 8),
              child: Image(image: image, fit: BoxFit.cover),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SolarTrajectoryIndicator(
                        size: 20,
                        mode: SolarTrajectoryMode.daily,
                        date: DateTime(2026, 12, 8),
                        solarGradient: false,
                        trackColor: tokens.textMuted,
                        dotColor: tokens.action,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text('DEC 8, 2026 · SOLAR DAY 342', style: AppTheme.monoStyle(context, size: 10))),
                      AppIconGlyph(AppGlyph.bookmarkPlateFilled, size: 16, color: tokens.action),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(title, style: AppTheme.editorialDisplay(context, size: 34, height: 1.02)),
                  const SizedBox(height: 8),
                  Text(credit, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 10),
                  Text(explanation, maxLines: 3, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: tokens.text.withValues(alpha: 0.86))),
                  const Spacer(),
                  const _GateCtaRow(filled: true),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1344),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 452,
              child: Padding(
                padding: const EdgeInsets.only(right: 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        SolarTrajectoryIndicator(
                          size: 26,
                          mode: SolarTrajectoryMode.daily,
                          date: DateTime(2026, 12, 8),
                          solarGradient: dark,
                          trackColor: tokens.textMuted,
                          dotColor: tokens.action,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('APOD · DECEMBER 8, 2026', style: AppTheme.monoStyle(context, size: 10.5, color: tokens.accentLabel)),
                              const SizedBox(height: 2),
                              Text('SOLAR TRAJECTORY · DAY 342 / 365', style: AppTheme.monoStyle(context, size: 9.5, color: tokens.textSubtle)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      title,
                      style: AppTheme.editorialDisplay(context, size: 54, height: 1.0),
                    ),
                    const SizedBox(height: 20),
                    Container(width: 48, height: 1, color: tokens.action.withValues(alpha: 0.6)),
                    const SizedBox(height: 16),
                    Text(credit, style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 12),
                    Text(
                      explanation,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 28),
                    const _GateCtaRow(filled: true),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                  color: const Color(0xFF0A0A0C),
                  border: Border.all(color: tokens.border),
                  boxShadow: [
                    BoxShadow(
                      color: active.primary.withValues(alpha: dark ? 0.34 : 0.14),
                      blurRadius: 68,
                      spreadRadius: -12,
                    ),
                  ],
                ),
                padding: EdgeInsets.all(dark ? 0 : 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                  child: Image(image: image, fit: BoxFit.cover),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  final bool isMobile;
  const _HeaderBar({required this.isMobile});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      height: isMobile ? 54 : 64,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 48),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Row(
        children: [
          BrandLockup(
            variant: tokens.brightness == Brightness.dark ? BrandVariant.solar : BrandVariant.core,
            markSize: isMobile ? 20 : 22,
          ),
          if (!isMobile) ...[
            const SizedBox(width: 20),
            Container(width: 1, height: 16, color: tokens.border),
            const SizedBox(width: 20),
            Text('ASTRONOMY PICTURE OF THE DAY · ARCHIVE SINCE 1995', style: AppTheme.monoStyle(context, size: 10.5)),
            const Spacer(),
            Text('Today', style: TextStyle(fontFamily: AppTheme.fontUI, fontSize: 13.5, fontWeight: FontWeight.w600, color: tokens.text)),
            const SizedBox(width: 24),
            Text('Favorites', style: TextStyle(fontFamily: AppTheme.fontUI, fontSize: 13.5, color: tokens.textMuted)),
            const SizedBox(width: 24),
            Text('Settings', style: TextStyle(fontFamily: AppTheme.fontUI, fontSize: 13.5, color: tokens.textMuted)),
          ] else ...[
            const Spacer(),
            AppIconGlyph(AppGlyph.calendarGrid, size: 14, color: tokens.textMuted),
            const SizedBox(width: 6),
            Text('DEC 2026', style: AppTheme.monoStyle(context, size: 10.5, color: tokens.text)),
          ],
        ],
      ),
    );
  }
}

class _TemporalSampleStrip extends StatelessWidget {
  final bool isMobile;
  const _TemporalSampleStrip({required this.isMobile});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final items = isMobile
        ? const [('THU', '10'), ('WED', '9'), ('TUE', '8'), ('MON', '7'), ('SUN', '6'), ('SAT', '5')]
        : const [
            ('THU', '10'), ('WED', '9'), ('TUE', '8'), ('MON', '7'),
            ('SUN', '6'), ('SAT', '5'), ('FRI', '4'), ('THU', '3'),
            ('WED', '2'), ('TUE', '1'), ('MON', '30'), ('SUN', '29'),
          ];
    return Container(
      height: 44,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 48),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Row(
        children: [
          for (final (day, num) in items) ...[
            Container(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 14),
              decoration: BoxDecoration(
                border: day == 'TUE' && num == '8'
                    ? Border(bottom: BorderSide(color: tokens.action, width: 2))
                    : null,
              ),
              child: Center(
                child: isMobile
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(day, style: AppTheme.monoStyle(context, size: 9, color: num == '8' ? tokens.text : tokens.textMuted)),
                          Text(num, style: AppTheme.monoStyle(context, size: 12, color: num == '8' ? tokens.text : tokens.textMuted, weight: num == '8' ? FontWeight.w600 : FontWeight.w400)),
                        ],
                      )
                    : Row(
                        children: [
                          Text(day, style: AppTheme.monoStyle(context, size: 9.5, color: num == '8' ? tokens.text : tokens.textMuted)),
                          const SizedBox(width: 6),
                          Text(num, style: AppTheme.monoStyle(context, size: 12.5, color: num == '8' ? tokens.text : tokens.textMuted, weight: num == '8' ? FontWeight.w600 : FontWeight.w400)),
                        ],
                      ),
              ),
            ),
          ],
          if (!isMobile) ...[
            const Spacer(),
            SolarTrajectoryIndicator(
              size: 16,
              mode: SolarTrajectoryMode.daily,
              date: DateTime(2026, 12, 8),
              solarGradient: false,
              trackColor: tokens.textMuted,
              dotColor: tokens.action,
            ),
            const SizedBox(width: 8),
            Text('Solar Index', style: TextStyle(fontFamily: AppTheme.fontUI, fontSize: 12.5, color: tokens.text)),
            const SizedBox(width: 20),
            AppIconGlyph(AppGlyph.calendarGrid, size: 14, color: tokens.textMuted),
            const SizedBox(width: 6),
            Text('Other date', style: TextStyle(fontFamily: AppTheme.fontUI, fontSize: 12.5, color: tokens.text)),
          ],
        ],
      ),
    );
  }
}

class _SolarCoordPill extends StatelessWidget {
  final bool dark;
  const _SolarCoordPill({required this.dark});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SolarTrajectoryIndicator(
          size: 28,
          mode: SolarTrajectoryMode.daily,
          date: DateTime(2026, 12, 8),
          solarGradient: dark,
          trackColor: tokens.textMuted,
          dotColor: tokens.action,
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('SOLAR INDEX', style: AppTheme.monoStyle(context, size: 9, color: tokens.textMuted)),
            Text('DAY 342 / 365', style: AppTheme.monoStyle(context, size: 10.5, color: tokens.text)),
          ],
        ),
      ],
    );
  }
}

class _GateCtaRow extends StatelessWidget {
  final bool filled;
  const _GateCtaRow({required this.filled});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FilledButton(
          onPressed: () {},
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Open observation'),
              const SizedBox(width: 8),
              AppIconGlyph(AppGlyph.arrowRight, size: 14, color: tokens.background),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            border: Border.all(color: tokens.action.withValues(alpha: 0.55)),
          ),
          child: Center(
            child: AppIconGlyph(AppGlyph.bookmarkPlateFilled, size: 16, color: tokens.action),
          ),
        ),
      ],
    );
  }
}

class _MobileFlushNav extends StatelessWidget {
  const _MobileFlushNav();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: tokens.background.withValues(alpha: 0.96),
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(top: 0, width: 24, height: 2, child: ColoredBox(color: tokens.action)),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppIconGlyph(AppGlyph.solarMeridian, size: 18, color: tokens.text),
                    const SizedBox(height: 3),
                    Text('Today', style: TextStyle(fontFamily: AppTheme.fontUI, fontSize: 10.5, fontWeight: FontWeight.w600, color: tokens.text)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIconGlyph(AppGlyph.bookmarkPlate, size: 18, color: tokens.textMuted),
                const SizedBox(height: 3),
                Text('Favorites', style: TextStyle(fontFamily: AppTheme.fontUI, fontSize: 10.5, color: tokens.textMuted)),
              ],
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AppIconGlyph(AppGlyph.orbitalRings, size: 18, color: tokens.textMuted),
                const SizedBox(height: 3),
                Text('Settings', style: TextStyle(fontFamily: AppTheme.fontUI, fontSize: 10.5, color: tokens.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
