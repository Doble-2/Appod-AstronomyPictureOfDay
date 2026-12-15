import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';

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
  await load('InstrumentSerif', [
    'assets/fonts/InstrumentSerif-Regular.ttf',
    'assets/fonts/InstrumentSerif-Italic.ttf',
  ]);
  const iconFont = '/Users/doble/development/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  if (File(iconFont).existsSync()) {
    await load('MaterialIcons', [iconFont]);
  }
}

class _PocPalette {
  final Brightness brightness;
  final Color bg;
  final Color surface;
  final Color surfaceRaised;
  final Color text;
  final Color textMuted;
  final Color border;
  final Color controlBorder;
  final Color action;
  final Color onAction;
  final Color actionSubtle;
  final Color onActionSubtle;

  const _PocPalette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surfaceRaised,
    required this.text,
    required this.textMuted,
    required this.border,
    required this.controlBorder,
    required this.action,
    required this.onAction,
    required this.actionSubtle,
    required this.onActionSubtle,
  });

  static const dark = _PocPalette(
    brightness: Brightness.dark,
    bg: Color(0xFF0B0B0F),
    surface: Color(0xFF16161B),
    surfaceRaised: Color(0xFF222128),
    text: Color(0xFFF2E9E2),
    textMuted: Color(0xFFBDB5B3),
    border: Color(0xFF35333C),
    controlBorder: Color(0xFF77717D),
    action: Color(0xFFE7A977),
    onAction: Color(0xFF24160F),
    actionSubtle: Color(0xFF38252A),
    onActionSubtle: Color(0xFFF2C6A2),
  );

  static const light = _PocPalette(
    brightness: Brightness.light,
    bg: Color(0xFFF6F3EC),
    surface: Color(0xFFFFFCF7),
    surfaceRaised: Color(0xFFEDE8DF),
    text: Color(0xFF1B191B),
    textMuted: Color(0xFF655D59),
    border: Color(0xFFDDD5CA),
    controlBorder: Color(0xFF887D74),
    action: Color(0xFF6B2342),
    onAction: Color(0xFFFFFFFF),
    actionSubtle: Color(0xFFEFDEE4),
    onActionSubtle: Color(0xFF5B1835),
  );
}

class _PocImages {
  final ImageProvider carina;
  final ImageProvider m83;
  final ImageProvider gaiaVideo;

  _PocImages()
      : carina = MemoryImage(File('/tmp/appod_poc_media/carina_panoramic.jpg').readAsBytesSync()),
        m83 = MemoryImage(File('/tmp/appod_poc_media/m83_vertical.jpg').readAsBytesSync()),
        gaiaVideo = MemoryImage(File('/tmp/appod_poc_media/gaia_video_thumb.jpg').readAsBytesSync());
}

/// Direction A: "Observatorio"
/// - Panoramic photography dominant, editorial left margin, precision chronology.
class _ObservatorioPoc extends StatelessWidget {
  final _PocPalette p;
  final _PocImages imgs;
  final bool desktop;

  const _ObservatorioPoc({required this.p, required this.imgs, required this.desktop});

  @override
  Widget build(BuildContext context) {
    final brandVariant = p.brightness == Brightness.dark ? BrandVariant.solar : BrandVariant.core;
    return Theme(
      data: ThemeData(brightness: p.brightness, fontFamily: 'Manrope'),
      child: Container(
        color: p.bg,
        child: desktop ? _buildDesktop(brandVariant) : _buildMobile(brandVariant),
      ),
    );
  }

  Widget _buildDesktop(BrandVariant brandVariant) {
    return Stack(
      children: [
        if (p.brightness == Brightness.dark)
          Positioned(
            top: -120,
            right: -80,
            width: 780,
            height: 520,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [const Color(0xFFE7A977).withValues(alpha: 0.11), Colors.transparent],
                  ),
                ),
              ),
            ),
          ),
        Column(
          children: [
            // Precision observatory masthead
            Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 48),
              decoration: BoxDecoration(
                color: p.bg.withValues(alpha: 0.9),
                border: Border(bottom: BorderSide(color: p.border)),
              ),
              child: Row(
                children: [
                  BrandLockup(variant: brandVariant, markSize: 24, color: p.text),
                  const SizedBox(width: 24),
                  Container(width: 1, height: 18, color: p.border),
                  const SizedBox(width: 24),
                  Text(
                    'ASTRONOMY PICTURE OF THE DAY · ARCHIVE SINCE 1995',
                    style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w600, color: p.textMuted),
                  ),
                  const Spacer(),
                  _navTab('Today', true),
                  const SizedBox(width: 24),
                  _navTab('Favorites', false),
                  const SizedBox(width: 24),
                  _navTab('Settings', false),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(48, 28, 48, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Precision horizontal temporal dial
                    _precisionDateDial(),
                    const SizedBox(height: 24),
                    // Two-zone observatory stage: Editorial Monograph Margin + Dominant Panoramic Plate
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: 356,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'DEC 08, 2026  ·  YESTERDAY',
                                  style: TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w600,
                                    color: p.action,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Carina Nebula Complex from Roman Space Telescope',
                                  style: TextStyle(
                                    fontFamily: 'InstrumentSerif',
                                    fontSize: 44,
                                    height: 1.04,
                                    letterSpacing: -0.5,
                                    color: p.text,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'NASA, STScI, Caltech/IPAC · Processing: J. DePasquale, A. Pagan, R. Hurt, D. Fadda, M. Rizzo',
                                  style: TextStyle(fontSize: 13, height: 1.45, color: p.textMuted),
                                ),
                                const SizedBox(height: 20),
                                Container(height: 1, color: p.border),
                                const SizedBox(height: 16),
                                Text(
                                  'An infrared mosaic revealing dust pillars and star-forming ridges across the Carina Nebula.',
                                  style: TextStyle(fontSize: 14, height: 1.55, color: p.text.withValues(alpha: 0.88)),
                                ),
                                const Spacer(),
                                Row(
                                  children: [
                                    Container(
                                      height: 44,
                                      padding: const EdgeInsets.symmetric(horizontal: 20),
                                      decoration: BoxDecoration(
                                        color: p.action,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text('Open observation', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: p.onAction)),
                                          const SizedBox(width: 8),
                                          Icon(Icons.arrow_forward_rounded, size: 16, color: p.onAction),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      height: 44,
                                      width: 44,
                                      decoration: BoxDecoration(
                                        color: p.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: p.controlBorder.withValues(alpha: 0.6)),
                                      ),
                                      child: Icon(Icons.favorite_border_rounded, size: 20, color: p.text),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                // Compact neighboring media plates (Video with thumbnail + Vertical)
                                Row(
                                  children: [
                                    Expanded(child: _miniPlate(imgs.gaiaVideo, 'DEC 09 · VIDEO', 'Gaia Exoplanets', isVideo: true)),
                                    const SizedBox(width: 10),
                                    Expanded(child: _miniPlate(imgs.m83, 'ON THIS DAY · 1999', 'M83 Pinwheel', isVideo: false)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 36),
                          // Unencumbered dominant panoramic photograph
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image(image: imgs.carina, fit: BoxFit.cover),
                                  Positioned(
                                    top: 16,
                                    right: 16,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0B0B0F).withValues(alpha: 0.72),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.open_in_full_rounded, size: 14, color: Color(0xFFF2E9E2)),
                                          SizedBox(width: 6),
                                          Text('Full resolution', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFFF2E9E2))),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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
      ],
    );
  }

  Widget _buildMobile(BrandVariant brandVariant) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BrandLockup(variant: brandVariant, markSize: 22, color: p.text),
                  const Spacer(),
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today_rounded, size: 13, color: p.action),
                        const SizedBox(width: 6),
                        Text('Dec 2026', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Precision temporal ruler strip
              SizedBox(
                height: 52,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 7,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    const labels = [('Today', '9'), ('Yest', '8'), ('Mon', '7'), ('Sun', '6'), ('Sat', '5'), ('Fri', '4'), ('Thu', '3')];
                    final sel = i == 1;
                    return Container(
                      width: 52,
                      decoration: BoxDecoration(
                        color: sel ? p.actionSubtle : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: sel ? p.action : p.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(labels[i].$1, style: TextStyle(fontSize: 10, color: sel ? p.onActionSubtle : p.textMuted)),
                          Text(labels[i].$2, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sel ? p.onActionSubtle : p.text, fontFeatures: const [FontFeature.tabularFigures()])),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              // Adaptive dominant photograph — zero text crushing the image center
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 1.28,
                  child: Image(image: imgs.carina, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'DEC 08, 2026  ·  IMAGE OF THE DAY',
                style: TextStyle(fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w600, color: p.action),
              ),
              const SizedBox(height: 6),
              Text(
                'Carina Nebula Complex from Roman Space Telescope',
                style: TextStyle(fontFamily: 'InstrumentSerif', fontSize: 31, height: 1.06, color: p.text),
              ),
              const SizedBox(height: 6),
              Text(
                'NASA, STScI, Caltech/IPAC · Processing: J. DePasquale et al.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: p.textMuted),
              ),
              const SizedBox(height: 16),
              // Secondary strip: Real video thumbnail + vertical archive card
              Row(
                children: [
                  Expanded(child: _miniPlate(imgs.gaiaVideo, 'DEC 09 · VIDEO', 'Gaia Exoplanets', isVideo: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _miniPlate(imgs.m83, '1999 · VERTICAL', 'M83 Pinwheel', isVideo: false)),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 20,
          child: _mobileDock(),
        ),
      ],
    );
  }

  Widget _navTab(String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: active ? p.action : Colors.transparent, width: 2)),
      ),
      child: Text(label, style: TextStyle(fontSize: 14, fontWeight: active ? FontWeight.w600 : FontWeight.w500, color: active ? p.text : p.textMuted)),
    );
  }

  Widget _precisionDateDial() {
    const days = [
      ('Today', '09'), ('Yest', '08'), ('Mon', '07'), ('Sun', '06'),
      ('Sat', '05'), ('Fri', '04'), ('Thu', '03'), ('Wed', '02'),
      ('Tue', '01'), ('Mon', '30'), ('Sun', '29'), ('Sat', '28'),
    ];
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: days.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: i == 1 ? p.actionSubtle : p.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: i == 1 ? p.action : p.border),
                ),
                child: Row(
                  children: [
                    Text(days[i].$1, style: TextStyle(fontSize: 11, color: i == 1 ? p.onActionSubtle : p.textMuted)),
                    const SizedBox(width: 6),
                    Text(days[i].$2, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: i == 1 ? p.onActionSubtle : p.text, fontFeatures: const [FontFeature.tabularFigures()])),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.controlBorder.withValues(alpha: 0.6)),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_month_rounded, size: 16, color: p.action),
                const SizedBox(width: 8),
                Text('Calendar', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniPlate(ImageProvider img, String meta, String title, {required bool isVideo}) {
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(11)),
            child: SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image(image: img, fit: BoxFit.cover),
                  if (isVideo) const Center(child: Icon(Icons.play_circle_filled_rounded, color: Colors.white, size: 22)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9.5, letterSpacing: 0.6, fontWeight: FontWeight.w600, color: p.action)),
                  const SizedBox(height: 2),
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileDock() {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Expanded(child: _dockItem(Icons.nights_stay_rounded, 'Today', true)),
          Expanded(child: _dockItem(Icons.favorite_border_rounded, 'Favorites', false)),
          Expanded(child: _dockItem(Icons.settings_outlined, 'Settings', false)),
        ],
      ),
    );
  }

  Widget _dockItem(IconData icon, String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: active ? p.actionSubtle : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: active ? p.onActionSubtle : p.textMuted),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: active ? p.onActionSubtle : p.textMuted)),
        ],
      ),
    );
  }
}

/// Direction B: "Atlas"
/// - Asymmetric magazine spread, rhythmic multi-scale plates, vertical folio rail.
class _AtlasPoc extends StatelessWidget {
  final _PocPalette p;
  final _PocImages imgs;
  final bool desktop;

  const _AtlasPoc({required this.p, required this.imgs, required this.desktop});

  @override
  Widget build(BuildContext context) {
    final brandVariant = p.brightness == Brightness.dark ? BrandVariant.solar : BrandVariant.core;
    return Theme(
      data: ThemeData(brightness: p.brightness, fontFamily: 'Manrope'),
      child: Container(
        color: p.bg,
        child: desktop ? _buildDesktop(brandVariant) : _buildMobile(brandVariant),
      ),
    );
  }

  Widget _buildDesktop(BrandVariant brandVariant) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(48, 20, 48, 14),
          child: Row(
            children: [
              BrandLockup(variant: brandVariant, markSize: 22, color: p.text),
              const Spacer(),
              Text('ISSUE 2026 · VOL 31', style: TextStyle(fontSize: 11, letterSpacing: 1.8, fontWeight: FontWeight.w600, color: p.textMuted)),
              const Spacer(),
              Text('Today   ·   Favorites   ·   Settings', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: p.text)),
            ],
          ),
        ),
        Container(height: 1, margin: const EdgeInsets.symmetric(horizontal: 48), color: p.border),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(48, 28, 48, 32),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Wide Asymmetric Hero Plate + Sub-folio caption
                Expanded(
                  flex: 7,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image(image: imgs.carina, fit: BoxFit.cover),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Text('PLATE I  —  CARINA NEBULA', style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w600, color: p.action)),
                          const Spacer(),
                          Text('NASA, STScI, Caltech/IPAC', style: TextStyle(fontSize: 12, color: p.textMuted)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 40),
                // Offset Editorial Folio Column with secondary vertical + video plates
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      Text('08 DECEMBER 2026', style: TextStyle(fontSize: 12, letterSpacing: 1.5, fontWeight: FontWeight.w600, color: p.textMuted)),
                      const SizedBox(height: 12),
                      Text(
                        'Carina Nebula Complex from Roman Space Telescope',
                        style: TextStyle(fontFamily: 'InstrumentSerif', fontSize: 52, height: 0.98, color: p.text),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                            decoration: BoxDecoration(color: p.action, borderRadius: BorderRadius.circular(999)),
                            child: Text('Read Essay', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.onAction)),
                          ),
                          const SizedBox(width: 12),
                          Text('Browse 30-year calendar →', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text)),
                        ],
                      ),
                      const Spacer(),
                      Text('RECENT PLATES', style: TextStyle(fontSize: 11, letterSpacing: 1.3, fontWeight: FontWeight.w600, color: p.textMuted)),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 220,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _atlasSubPlate(imgs.gaiaVideo, 'DEC 09 · VIDEO', 'Gaia Exoplanets', isVideo: true),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              flex: 5,
                              child: _atlasSubPlate(imgs.m83, 'DEC 06 · 1999', 'Southern Pinwheel', isVideo: false),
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
    );
  }

  Widget _buildMobile(BrandVariant brandVariant) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BrandLockup(variant: brandVariant, markSize: 20, color: p.text),
                  const Spacer(),
                  Text('DEC 08, 2026', style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w600, color: p.textMuted)),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Carina Nebula Complex',
                style: TextStyle(fontFamily: 'InstrumentSerif', fontSize: 38, height: 1.0, color: p.text),
              ),
              const SizedBox(height: 6),
              Text(
                'Roman Space Telescope · NASA, STScI',
                style: TextStyle(fontSize: 12.5, color: p.textMuted),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(aspectRatio: 1.15, child: Image(image: imgs.carina, fit: BoxFit.cover)),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 170,
                child: Row(
                  children: [
                    Expanded(flex: 6, child: _atlasSubPlate(imgs.gaiaVideo, 'DEC 09 · VIDEO', 'Gaia Transits', isVideo: true)),
                    const SizedBox(width: 10),
                    Expanded(flex: 5, child: _atlasSubPlate(imgs.m83, '1999 · M83', 'Pinwheel', isVideo: false)),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 20,
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: p.surface.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Today', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.action)),
                Text('Favorites', style: TextStyle(fontSize: 13, color: p.textMuted)),
                Text('Settings', style: TextStyle(fontSize: 13, color: p.textMuted)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _atlasSubPlate(ImageProvider img, String meta, String title, {required bool isVideo}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image(image: img, fit: BoxFit.cover),
                if (isVideo) const Center(child: Icon(Icons.play_circle_filled_rounded, color: Colors.white, size: 28)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(meta, maxLines: 1, style: TextStyle(fontSize: 10, letterSpacing: 0.8, fontWeight: FontWeight.w600, color: p.action)),
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text)),
      ],
    );
  }
}

void main() {
  if (!const bool.fromEnvironment('EXPORT_RENDERS')) {
    test('art direction PoC skips unless EXPORT_RENDERS=true', () {});
    return;
  }

  testWidgets('render Direction A (Observatorio) and Direction B (Atlas) at 1440x900 and 390x844', (tester) async {
    await _loadFonts();
    final imgs = _PocImages();
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final cases = <({String name, Size size, Brightness brightness, Widget Function() build})>[
      (name: 'dir-a-observatorio-desktop-dark', size: const Size(1440, 900), brightness: Brightness.dark, build: () => _ObservatorioPoc(p: _PocPalette.dark, imgs: imgs, desktop: true)),
      (name: 'dir-a-observatorio-desktop-light', size: const Size(1440, 900), brightness: Brightness.light, build: () => _ObservatorioPoc(p: _PocPalette.light, imgs: imgs, desktop: true)),
      (name: 'dir-a-observatorio-mobile-dark', size: const Size(390, 844), brightness: Brightness.dark, build: () => _ObservatorioPoc(p: _PocPalette.dark, imgs: imgs, desktop: false)),
      (name: 'dir-a-observatorio-mobile-light', size: const Size(390, 844), brightness: Brightness.light, build: () => _ObservatorioPoc(p: _PocPalette.light, imgs: imgs, desktop: false)),
      (name: 'dir-b-atlas-desktop-dark', size: const Size(1440, 900), brightness: Brightness.dark, build: () => _AtlasPoc(p: _PocPalette.dark, imgs: imgs, desktop: true)),
      (name: 'dir-b-atlas-desktop-light', size: const Size(1440, 900), brightness: Brightness.light, build: () => _AtlasPoc(p: _PocPalette.light, imgs: imgs, desktop: true)),
      (name: 'dir-b-atlas-mobile-dark', size: const Size(390, 844), brightness: Brightness.dark, build: () => _AtlasPoc(p: _PocPalette.dark, imgs: imgs, desktop: false)),
      (name: 'dir-b-atlas-mobile-light', size: const Size(390, 844), brightness: Brightness.light, build: () => _AtlasPoc(p: _PocPalette.light, imgs: imgs, desktop: false)),
    ];

    for (final c in cases) {
      final key = GlobalKey();
      await tester.binding.setSurfaceSize(c.size);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(brightness: c.brightness, fontFamily: 'Manrope'),
          home: Scaffold(
            body: RepaintBoundary(
              key: key,
              child: SizedBox(width: c.size.width, height: c.size.height, child: c.build()),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        await precacheImage(imgs.carina, key.currentContext!);
        await precacheImage(imgs.m83, key.currentContext!);
        await precacheImage(imgs.gaiaVideo, key.currentContext!);
      });
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(key),
        matchesGoldenFile('../docs/rebrand/art-direction/${c.name}.png'),
      );
    }
  });
}
