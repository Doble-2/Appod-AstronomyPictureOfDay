import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:nasa_apod/data/apod_cache.dart';
import 'package:nasa_apod/data/firebase.dart';
import 'package:nasa_apod/data/nasa.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/routes.dart';
import 'package:nasa_apod/ui/blocs/apod_bloc.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';
import 'package:nasa_apod/ui/pages/apod.dart' show ObservationViewer;
import 'package:nasa_apod/ui/responsive/responsive.dart';
import 'package:nasa_apod/ui/theme/app_motion.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/theme/spectral_atmosphere.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/ui/widgets/organisms/apod_calendar.dart';
import 'package:nasa_apod/ui/widgets/organisms/layout.dart';
import 'package:nasa_apod/ui/widgets/organisms/solar_index.dart';
import 'package:nasa_apod/utils/apod_dates.dart';
import 'package:nasa_apod/utils/image_proxy.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _scroll = ScrollController();
  final _random = Random();
  final _service = NetworkService();
  final _auth = AuthService();
  final _batches = <List<dynamic>>[];
  final _seen = <String>{};
  List<String> _favorites = [];
  bool _loadingArchive = false;
  bool _archiveFailed = false;
  bool _showingSaved = false;
  String? _savedDate;
  String? _activeHeroDate;
  late String _blocDate;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<ApodBloc>();
    _blocDate = bloc.state.date;
    if (bloc.state.apodData == null) bloc.add(RefreshData());
    _loadFavorites();
    _scroll.addListener(_loadIfNearEnd);
  }

  Future<void> _loadFavorites() async {
    try {
      final list = await _auth.getFavorites();
      if (mounted) setState(() => _favorites = List<String>.from(list));
    } catch (_) {
      // Non-blocking: favorite button degrades cleanly if auth/prefs is unavailable.
    }
  }

  Future<void> _toggleFavorite(String date) async {
    final i10n = AppLocalizations.of(context)!;
    final toast = Toaster.of(context);
    final navigator = Navigator.of(context);
    final wasFavorite = _favorites.contains(date);
    HapticFeedback.lightImpact();
    setState(() => wasFavorite ? _favorites.remove(date) : _favorites.add(date));
    try {
      if (wasFavorite) {
        await _auth.removeFavorite(date);
      } else {
        await _auth.addFavorite(date);
      }
    } catch (_) {
      if (mounted) {
        setState(() => wasFavorite ? _favorites.add(date) : _favorites.remove(date));
      }
      return;
    }
    if (!mounted) return;
    if (wasFavorite) {
      toast.show(
        i10n.favoriteRemoved,
        icon: Icons.heart_broken_rounded,
        tone: ToastTone.neutral,
        actionLabel: i10n.undo,
        onAction: () {
          if (mounted && !_favorites.contains(date)) _toggleFavorite(date);
        },
      );
    } else {
      toast.show(
        i10n.favoriteAdded,
        icon: Icons.favorite_rounded,
        actionLabel: i10n.view,
        onAction: () => navigator.pushNamedAndRemoveUntil(AppRoutes.favorites, (_) => false),
      );
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _loadIfNearEnd() {
    if (!_scroll.hasClients || !_scroll.position.hasContentDimensions) return;
    if (_scroll.position.extentAfter < 900) _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loadingArchive || _archiveFailed) return;
    setState(() => _loadingArchive = true);
    final monthDay = context.read<ApodBloc>().state.date.substring(5);
    var failed = false;
    List<dynamic> fresh = const [];
    for (var attempt = 0; attempt < 3 && fresh.isEmpty && !failed; attempt++) {
      final (start, end) = randomArchiveWindow(_random, DateTime.now());
      try {
        final days = await _service.getApodRange(start, end);
        fresh = days
            .where((day) =>
                day['url'] != null &&
                !_seen.contains(day['date']) &&
                !(day['date'] as String).endsWith(monthDay))
            .toList()
          ..shuffle(_random);
      } on Exception {
        failed = true;
      }
    }
    if (!mounted) return;
    setState(() {
      _loadingArchive = false;
      _archiveFailed = failed;
      if (fresh.isNotEmpty) {
        _seen.addAll(fresh.map((day) => day['date'] as String));
        _batches.add(fresh);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadIfNearEnd());
  }

  void _retryArchive() {
    setState(() => _archiveFailed = false);
    _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    return BlocConsumer<ApodBloc, ApodState>(
      listenWhen: (a, b) => a.status != b.status || a.date != b.date,
      listener: (context, state) {
        if (_blocDate != state.date || state.status == ApodStatus.loading) {
          _blocDate = state.date;
          _activeHeroDate = null;
        }
        if (state.status != ApodStatus.failed) {
          if ((_showingSaved || _savedDate != null) && state.date != _savedDate) {
            setState(() {
              _showingSaved = false;
              _savedDate = null;
            });
          }
          return;
        }
        if (state.date == todayIso()) {
          if (state.errorCode == 404) {
            if (_showingSaved || _savedDate != null) {
              setState(() {
                _showingSaved = false;
                _savedDate = null;
              });
            }
            final yesterday = shiftDay(state.date, -1);
            if (yesterday != null) context.read<ApodBloc>().add(ChangeDate(yesterday));
            return;
          }
          final saved = ApodCache.instance.latestDate;
          if (saved != null && saved != state.date) {
            setState(() {
              _savedDate = saved;
              _showingSaved = true;
            });
            context.read<ApodBloc>().add(ChangeDate(saved));
            return;
          }
        }
        if (_showingSaved || _savedDate != null) {
          setState(() {
            _showingSaved = false;
            _savedDate = null;
          });
        }
      },
      builder: (context, state) {
        final others = state.multipleApodData.where((a) => a['url'] != null);
        final current = state.apodData;
        final isDesktop = context.isDesktop;

        final hasFailed = state.status == ApodStatus.failed;
        final activeDate = _activeHeroDate ?? state.date;
        final top = <Widget>[
          Stack(
            children: [
              if (hasFailed)
                Padding(
                  padding: EdgeInsets.only(
                      top: MediaQuery.paddingOf(context).top + (isDesktop ? _desktopInset : 84)),
                  child: Column(
                    children: [
                      if (!isDesktop) _TemporalRuler(date: activeDate),
                      PageBody(
                        child: StateMessage(
                          icon: apodErrorIcon(state.errorCode),
                          title: apodErrorTitle(i10n, state.errorCode),
                          body: apodErrorText(i10n, state.errorCode),
                          actionLabel: i10n.retry,
                          onAction: () => context.read<ApodBloc>().add(RefreshData()),
                        ),
                      ),
                    ],
                  ),
                )
              else
                _EditorialHero(
                  key: ValueKey(state.date),
                  days: state.status == ApodStatus.loading
                      ? const []
                      : [if (current != null) current, ...others],
                  date: activeDate,
                  onActiveDateChanged: (date) => setState(() => _activeHeroDate = date),
                  favorites: _favorites,
                  onToggleFavorite: _toggleFavorite,
                  onReturnedFromDetail: _loadFavorites,
                ),
              Positioned(
                top: isDesktop ? MediaQuery.paddingOf(context).top + _mastheadHeight : 0,
                left: 0,
                right: 0,
                child: _EditorialHeader(date: activeDate),
              ),
            ],
          ),
          if (_showingSaved && !hasFailed)
            PageBody(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: tokens.border)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.cloud_off_rounded, size: 16, color: tokens.textMuted),
                      const SizedBox(width: 10),
                      Expanded(child: Text(i10n.showingSaved, style: theme.textTheme.bodySmall)),
                      TextButton(
                        onPressed: () => context.read<ApodBloc>().add(ChangeDate(todayIso())),
                        child: Text(i10n.retry),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          PageBody(
            child: Padding(
              padding: EdgeInsets.only(top: isDesktop ? 36 : 32),
              child: const _BirthdayInterlude(),
            ),
          ),
          if (!hasFailed) ...[
            SizedBox(height: isDesktop ? 48 : 34),
            _OnThisDay(key: ValueKey('otd-$activeDate'), date: activeDate),
            PageBody(
              child: EditorialSectionHeading(
                showTopRule: true,
                eyebrow: Localizations.localeOf(context).languageCode == 'es'
                    ? '03 / ARCHIVO HISTÓRICO'
                    : '03 / DEEP ARCHIVE',
                title: i10n.fromTheArchive,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ];

        final archiveCount = hasFailed ? 0 : _batches.length + 1;
        final footerNotice = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _GetAppNotice(),
            PageBody(
              child: Padding(
                padding: EdgeInsets.only(top: hasFailed ? 28 : 16, bottom: 8),
                child: Column(
                  crossAxisAlignment: isDesktop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                  children: [
                    Divider(color: tokens.border, height: 1),
                    const SizedBox(height: 14),
                    Text(
                      i10n.unofficialNotice,
                      textAlign: isDesktop ? TextAlign.left : TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );

        return NotificationListener<ScrollMetricsNotification>(
          onNotification: (_) {
            if (!hasFailed) _loadIfNearEnd();
            return false;
          },
          child: ListView.builder(
            controller: _scroll,
            padding: EdgeInsets.only(
              bottom: Layout.bottomInset(context),
            ),
            itemCount: top.length + archiveCount + 1,
            itemBuilder: (context, index) {
              if (index < top.length) return top[index];
              final tailIndex = index - top.length;
              if (tailIndex == archiveCount) return footerNotice;
              if (tailIndex < _batches.length) {
                return PageBody(
                  child: ApodMasonry<dynamic>(
                    items: _batches[tailIndex],
                    builder: (apod, shape) => ApodCard(
                      apod: apod as Map,
                      aspectRatio: shape,
                      onReturned: _loadFavorites,
                    ),
                  ),
                );
              }
              if (_archiveFailed) {
                return PageBody(
                  child: StateMessage(
                    icon: Icons.cloud_off_rounded,
                    title: i10n.genericError,
                    body: i10n.errorConnection,
                    actionLabel: i10n.retry,
                    onAction: _retryArchive,
                  ),
                );
              }
              if (_batches.isEmpty) {
                return PageBody(
                  child: ApodMasonry<int>(
                    items: List.generate(8, (i) => i),
                    builder: (_, shape) => AspectRatio(
                      aspectRatio: shape,
                      child: const Skeleton(),
                    ),
                  ),
                );
              }
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              );
            },
          ),
        );
      },
    );
  }
}

/// Opens Appod's calendar and moves Home to the chosen day.
Future<void> pickApodDay(BuildContext context, {bool byYear = false, String? initialDate}) async {
  final bloc = context.read<ApodBloc>();
  final i10n = AppLocalizations.of(context)!;
  final picked = await showApodCalendar(
    context,
    initial: DateTime.tryParse(initialDate ?? bloc.state.date) ?? DateTime.now(),
    startOnYears: byYear,
    title: byYear ? i10n.birthdayPickerHelp : null,
  );
  if (picked != null) {
    HapticFeedback.selectionClick();
    bloc.add(ChangeDate(DateFormat('yyyy-MM-dd').format(picked)));
  }
}

const _mastheadHeight = 60.0;
const _railHeight = 42.0;
const _desktopInset = _mastheadHeight + _railHeight;
const _bone = Color(0xFFF4F1EA);
const _darkroom = Color(0xFF050608);
const _stone = Color(0xFFC8C5BD);

int _dayOfYear(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day).difference(DateTime.utc(date.year)).inDays + 1;

class _EditorialHeader extends StatelessWidget {
  final String date;
  const _EditorialHeader({required this.date});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (context.isDesktop) {
      return ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.background.withValues(alpha: tokens.brightness == Brightness.dark ? 0.78 : 0.90),
              border: Border(bottom: BorderSide(color: tokens.border)),
            ),
            child: PageBody(maxWidth: 1400, child: _TemporalRuler(date: date)),
          ),
        ),
      );
    }

    final i10n = AppLocalizations.of(context)!;
    final solar = Localizations.localeOf(context).languageCode == 'es' ? 'Índice Solar' : 'Solar Index';
    Widget control(String label, AppGlyph glyph, VoidCallback onTap) => Semantics(
          label: label,
          button: true,
          excludeSemantics: true,
          onTap: onTap,
          child: IconButton(
            tooltip: label,
            onPressed: onTap,
            icon: AppIconGlyph(glyph, size: 19, color: _bone),
          ),
        );

    return Align(
      alignment: Alignment.topLeft,
      child: FractionallySizedBox(
        widthFactor: MediaQuery.sizeOf(context).height < 480 ? 0.5 : 1,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Theme(
            data: AppTheme.dark,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xE6050608), Color(0x88050608), Colors.transparent],
                  stops: [0, 0.56, 1],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 8, 24),
                  child: Row(
                    children: [
                      const Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: BrandLockup(markSize: 28, wordmarkSize: 23),
                        ),
                      ),
                      control(i10n.chooseDate, AppGlyph.calendarGrid,
                          () => pickApodDay(context, initialDate: date)),
                      control(solar, AppGlyph.solarOrbit,
                          () => _openSolarIndexFromHero(context, DateTime.parse(date))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TemporalRuler extends StatelessWidget {
  final String date;
  const _TemporalRuler({required this.date});

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final es = locale == 'es';
    final tokens = context.tokens;
    final selected = DateTime.parse(date);
    final desktop = context.isDesktop;
    final today = todayIso();
    final solar = es ? 'Índice Solar' : 'Solar Index';
    final historical = selected.year != DateTime.parse(today).year;
    final formatted = DateFormat(
      historical
          ? (es ? 'EEE, d MMM yyyy' : 'EEE, MMM d, yyyy')
          : (es ? 'EEE, d MMM' : 'EEE, MMM d'),
      locale,
    ).format(selected).replaceAll('.', '').toUpperCase();
    final focal = !historical || desktop
        ? "$formatted · ${es ? 'DÍA' : 'DAY'} ${_dayOfYear(selected)}"
        : formatted;

    void select(String? target) {
      if (target == null || target == date) return;
      HapticFeedback.selectionClick();
      context.read<ApodBloc>().add(ChangeDate(target));
    }

    void pick() => pickApodDay(context, initialDate: date);
    void openIndex() => _openSolarIndexFromHero(context, selected);

    Widget arrow(int offset) {
      final target = shiftDay(date, offset);
      return _DialIconBtn(
        glyph: offset < 0 ? AppGlyph.chevronLeft : AppGlyph.chevronRight,
        tooltip: offset < 0 ? i10n.previousDay : i10n.nextDay,
        onTap: target == null ? null : () => select(target),
      );
    }

    Widget neighbor(int offset) {
      final target = shiftDay(date, offset);
      return SizedBox(
        width: 40,
        child: target == null
            ? null
            : TextButton(
                onPressed: () => select(target),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                child: Text(
                  target.substring(8),
                  semanticsLabel: longDate(target, locale),
                  style: AppTheme.monoStyle(context, size: 11, letterSpacing: 0.3),
                ),
              ),
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth / max(1, MediaQuery.textScalerOf(context).scale(1));
      final count = width >= 940
          ? 5
          : width >= 680
              ? 3
              : width >= 510 && !desktop
                  ? 2
                  : 0;
      return GestureDetector(
        onHorizontalDragEnd: (details) {
          final speed = details.primaryVelocity ?? 0;
          if (speed.abs() >= 90) select(shiftDay(date, speed > 0 ? 1 : -1));
        },
        child: SizedBox(
          height: _railHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: desktop ? null : Border(bottom: BorderSide(color: tokens.border)),
            ),
            child: Row(
              children: [
                arrow(-1),
                Expanded(
                  child: CustomPaint(
                    painter: _VernierPainter(tokens.hairlineHi),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = -count; i < 0; i++) neighbor(i),
                        Flexible(
                          child: Semantics(
                            button: true,
                            label: '${i10n.chooseDate}. ${longDate(date, locale)}',
                            excludeSemantics: true,
                            onTap: pick,
                            child: InkWell(
                              onTap: pick,
                              borderRadius: BorderRadius.circular(2),
                              child: Stack(
                                alignment: Alignment.bottomCenter,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    child: Align(
                                      widthFactor: 1,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(focal,
                                            style: AppTheme.monoStyle(context,
                                                size: 11.5, color: tokens.text, letterSpacing: 0.65)),
                                      ),
                                    ),
                                  ),
                                  ColoredBox(
                                      color: tokens.accentLabel, child: const SizedBox(width: 2, height: 8)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        for (var i = 1; i <= count; i++) neighbor(i),
                      ],
                    ),
                  ),
                ),
                arrow(1),
                if (desktop) ...[
                  if (date != today)
                    Tooltip(
                      message: i10n.backToToday,
                      child: TextButton(
                        onPressed: () => select(today),
                        child: Text(i10n.today, maxLines: 1),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Semantics(
                    label: solar,
                    button: true,
                    excludeSemantics: true,
                    onTap: openIndex,
                    child: OutlinedButton(
                      onPressed: openIndex,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(36, 30),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIconGlyph(AppGlyph.solarOrbit, size: 15, color: tokens.accentLabel),
                          if (width >= 560) ...[
                            const SizedBox(width: 8),
                            Text(solar, style: const TextStyle(fontSize: 12)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _VernierPainter extends CustomPainter {
  final Color color;
  const _VernierPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final center = size.width / 2;
    for (var i = 1; i * 8 < center; i++) {
      final height = i % 5 == 0 ? 6.0 : 3.0;
      for (final x in [center - i * 8, center + i * 8]) {
        canvas.drawLine(Offset(x, size.height - height), Offset(x, size.height), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_VernierPainter old) => old.color != color;
}

class _DialIconBtn extends StatelessWidget {
  final AppGlyph glyph;
  final String tooltip;
  final VoidCallback? onTap;
  const _DialIconBtn({required this.glyph, required this.tooltip, this.onTap});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        style: IconButton.styleFrom(
          minimumSize: const Size(40, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
        ),
        icon: AppIconGlyph(
          glyph,
          size: 15,
          color: onTap == null ? context.tokens.textSubtle.withValues(alpha: 0.35) : context.tokens.text,
        ),
      );
}

class _BirthdayInterlude extends StatelessWidget {
  const _BirthdayInterlude();

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final es = Localizations.localeOf(context).languageCode == 'es';
    final wide = context.isDesktop && MediaQuery.textScalerOf(context).scale(1) < 1.4;
    final stamp = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrandMark(size: 24),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            "01 / ${es ? 'CÁPSULA DEL TIEMPO' : 'TIME CAPSULE'} · 1995—${DateTime.now().year}",
            style: AppTheme.monoStyle(context, size: 10, letterSpacing: 0.5),
          ),
        ),
      ],
    );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(i10n.birthdayTitle, style: AppTheme.editorialItalic(context, size: wide ? 42 : 34)),
        const SizedBox(height: 6),
        Text(i10n.birthdayBody, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
    final action = OutlinedButton.icon(
      onPressed: () => pickApodDay(context, byYear: true),
      iconAlignment: IconAlignment.end,
      icon: AppIconGlyph(AppGlyph.arrowRight, size: 15, color: tokens.text),
      label: Text(i10n.birthdayAction),
    );
    return Container(
      padding: EdgeInsets.symmetric(vertical: wide ? 32 : 24),
      decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: tokens.border))),
      child: wide
          ? Row(
              children: [
                Expanded(flex: 3, child: stamp),
                const SizedBox(width: 24),
                Expanded(flex: 7, child: copy),
                const SizedBox(width: 32),
                action,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stamp,
                const SizedBox(height: 16),
                copy,
                const SizedBox(height: 16),
                action,
              ],
            ),
    );
  }
}

/// Six distinct composition modes adapting Home's hero to natural media geometry.
enum HeroCompositionMode {
  panoramicImmersive,
  editorialSplit,
  portraitExhibition,
  scientificPlate,
  cinematicVideo,
  archivalDocument,
}

/// Classifies the optimal composition mode for an APOD day entry using media type,
/// available natural aspect ratio, chromatic profile, and diagram title cues.
HeroCompositionMode classifyHeroMode({
  required Map day,
  double? aspectRatio,
  bool isMonochrome = false,
}) {
  if (day['media_type'] == 'video') {
    return HeroCompositionMode.cinematicVideo;
  }
  final rawUrl = (day['url'] as String? ?? '').trim();
  if (rawUrl.isEmpty) {
    return HeroCompositionMode.archivalDocument;
  }
  final title = (day['title'] as String? ?? '').toLowerCase();
  if (isMonochrome ||
      title.contains('diagram') ||
      title.contains('chart') ||
      title.contains('spectrum') ||
      title.contains('analemma') ||
      title.contains('map of')) {
    return HeroCompositionMode.scientificPlate;
  }
  if (aspectRatio != null && aspectRatio >= 1.72) {
    return HeroCompositionMode.panoramicImmersive;
  }
  if (aspectRatio != null && aspectRatio <= 0.86) {
    return HeroCompositionMode.portraitExhibition;
  }
  return HeroCompositionMode.editorialSplit;
}

bool _isBrightDiagramPlate(HeroCompositionMode mode, SpectralPalette palette) =>
    mode == HeroCompositionMode.scientificPlate && palette.isBrightDiagram;

String _plateStamp(DateTime date, String locale) {
  final number = _dayOfYear(date).toString().padLeft(3, '0');
  final total = _dayOfYear(DateTime.utc(date.year, 12, 31));
  final es = locale == 'es';
  final label =
      DateFormat(es ? 'dd MMM yyyy' : 'MMM dd, yyyy', locale).format(date).replaceAll('.', '').toUpperCase();
  return "${es ? 'LÁMINA' : 'PLATE'} $number / $total · $label · APOD";
}

Future<void> _openSolarIndexFromHero(BuildContext context, DateTime selectedDate) async {
  final bloc = context.read<ApodBloc>();
  final picked = await showSolarIndex(context, selectedDate: selectedDate);
  if (picked != null) {
    HapticFeedback.selectionClick();
    bloc.add(ChangeDate(isoDate(picked)));
  }
}

class _EditorialHero extends StatefulWidget {
  final List<dynamic> days;
  final String date;
  final List<String> favorites;
  final ValueChanged<String> onActiveDateChanged;
  final ValueChanged<String> onToggleFavorite;
  final VoidCallback onReturnedFromDetail;

  const _EditorialHero({
    super.key,
    required this.days,
    required this.date,
    required this.favorites,
    required this.onActiveDateChanged,
    required this.onToggleFavorite,
    required this.onReturnedFromDetail,
  });

  @override
  State<_EditorialHero> createState() => _EditorialHeroState();
}

class _EditorialHeroState extends State<_EditorialHero> {
  late int _page = max(0, widget.days.indexWhere((day) => day['date'] == widget.date));
  late final _controller = PageController(initialPage: _page, keepPage: false);

  @override
  void initState() {
    super.initState();
    _syncAmbient();
  }

  @override
  void didUpdateWidget(_EditorialHero old) {
    super.didUpdateWidget(old);
    if (_page >= widget.days.length) _page = 0;
    if (old.days.length != widget.days.length || old.date != widget.date) {
      _syncAmbient();
    }
  }

  void _syncAmbient() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _page >= widget.days.length) return;
      setAmbientFrom(widget.days[_page] as Map);
      if (_page + 1 < widget.days.length) {
        precacheApod(context, widget.days[_page + 1] as Map);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openDetail(Map day) async {
    final date = day['date'] as String;
    precacheApod(context, day);
    await Navigator.of(context, rootNavigator: true).pushNamed(AppRoutes.day(date));
    if (mounted) {
      widget.onReturnedFromDetail();
      _syncAmbient();
    }
  }

  void _inspect(Map day) {
    final calm = reduceMotion(context);
    final plate = Map<String, dynamic>.from(day);
    if (day['media_type'] == 'video') {
      plate['url'] = _posterUrl(day);
      plate.remove('hdurl');
    }
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: _darkroom,
        transitionDuration: calm ? Duration.zero : const Duration(milliseconds: 220),
        reverseTransitionDuration: calm ? Duration.zero : const Duration(milliseconds: 180),
        pageBuilder: (_, __, ___) => ObservationViewer(apod: plate),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final desktop = context.isDesktop;
    final top = MediaQuery.paddingOf(context).top + _desktopInset;
    final stageHeight = (size.height - top).clamp(540.0, 790.0);
    final landscape = !desktop && size.height < 480;
    final posterHeight =
        context.isSm ? (size.height * 0.48).clamp(320.0, 460.0) : (size.height * 0.44).clamp(240.0, 376.0);
    final loading = widget.days.isEmpty;
    final media = loading
        ? const Skeleton(radius: 0)
        : ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              scrollbars: false,
              dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad},
            ),
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.days.length,
              onPageChanged: (page) {
                HapticFeedback.selectionClick();
                _page = page;
                widget.onActiveDateChanged(widget.days[page]['date'] as String);
              },
              itemBuilder: (context, index) {
                final day = widget.days[index] as Map;
                return AnimatedBuilder(
                  animation: Listenable.merge([spectralAtmosphere.aspectRatios, spectralAtmosphere.palette]),
                  builder: (context, _) {
                    final url = (day['url'] as String? ?? '').trim();
                    final resolvedUrl = url.isNotEmpty ? apodImageUrl(url) : '';
                    final thumbUrl = apodMediaThumbnailUrl(day);
                    final thumb240Url = apodMediaThumbnailUrl(day, width: 240);
                    final ratio = spectralAtmosphere.aspectRatioFor(resolvedUrl) ??
                        spectralAtmosphere.aspectRatioFor(thumbUrl);
                    final activeKey = spectralAtmosphere.activeKey;
                    final palette = spectralAtmosphere.paletteFor(resolvedUrl) ??
                        spectralAtmosphere.paletteFor(thumbUrl) ??
                        spectralAtmosphere.paletteFor(thumb240Url) ??
                        ((activeKey != null &&
                                (activeKey == resolvedUrl ||
                                    activeKey == thumbUrl ||
                                    activeKey == thumb240Url))
                            ? spectralAtmosphere.palette.value
                            : SpectralPalette.fallbackNeutral);
                    final mode = classifyHeroMode(
                      day: day,
                      aspectRatio: ratio,
                      isMonochrome: palette.isMonochrome,
                    );
                    final plate = _EditorialMediaPlate(
                      day: day,
                      mode: mode,
                      panorama: mode == HeroCompositionMode.panoramicImmersive && (ratio ?? 0) >= 2.20,
                      palette: palette,
                      onTap: () => _openDetail(day),
                    );
                    return desktop ? _desktop(plate, top, stageHeight) : plate;
                  },
                );
              },
            ),
          );
    if (desktop) {
      return SizedBox(height: top + stageHeight, child: media);
    }

    final day = loading ? null : widget.days[_page] as Map;
    final caption = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _TemporalRuler(date: widget.date),
        SizedBox(height: landscape ? 8 : 16),
        if (day == null)
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(height: 56),
              SizedBox(height: 12),
              SizedBox(width: 180, child: Skeleton(height: 16)),
              SizedBox(height: 16),
              SizedBox(width: 220, child: Skeleton(height: 44)),
            ],
          )
        else ...[
          InkWell(
            onTap: () => _openDetail(day),
            child: _PlateCopy(
              day: day,
              titleSize: landscape
                  ? 27
                  : context.isSm
                      ? 48
                      : size.width >= 360
                          ? 36
                          : 30,
              short: landscape,
            ),
          ),
          SizedBox(height: landscape ? 10 : 18),
          _actions(day),
        ],
      ],
    );
    if (landscape) {
      return Row(
        children: [
          Expanded(child: SizedBox(height: max(240, size.height - 56), child: media)),
          Expanded(
            child: SafeArea(
              bottom: false,
              left: false,
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: caption),
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: posterHeight, child: media),
        PageBody(child: caption),
      ],
    );
  }

  Widget _actions(Map day, {bool overlay = false}) {
    final i10n = AppLocalizations.of(context)!;
    final date = day['date'] as String;
    final isVideo = day['media_type'] == 'video';
    final canInspect = context.isDesktop && _posterUrl(day).isNotEmpty;
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: FilledButton(
            onPressed: () => _openDetail(day),
            style: FilledButton.styleFrom(
              foregroundColor: overlay ? _darkroom : context.tokens.onAction,
              backgroundColor: overlay ? _bone : context.tokens.action,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(i10n.openObservation, maxLines: 1),
                  ),
                ),
                const SizedBox(width: 10),
                AppIconGlyph(
                  isVideo ? AppGlyph.playFrame : AppGlyph.arrowRight,
                  size: 14,
                  color: overlay ? _darkroom : context.tokens.onAction,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        FavoriteToggle(
          saved: widget.favorites.contains(date),
          bordered: true,
          onToggle: () => widget.onToggleFavorite(date),
        ),
        if (canInspect) ...[
          const SizedBox(width: 8),
          IconButton(
            tooltip: i10n.viewFullScreen,
            onPressed: () => _inspect(day),
            style: IconButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
            ).copyWith(
              side: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.focused)) {
                  return BorderSide(
                    color: overlay ? AppTokens.dark.focus : context.tokens.focus,
                    width: 1.5,
                  );
                }
                return BorderSide(
                  color: overlay ? AppTokens.dark.controlBorder : context.tokens.controlBorder,
                );
              }),
            ),
            icon: const Icon(Icons.open_in_full_rounded, size: 18),
          ),
        ],
      ],
    );
    return overlay ? Theme(data: AppTheme.dark, child: actions) : actions;
  }

  Widget _desktop(_EditorialMediaPlate plate, double top, double stageHeight) {
    final width = context.screenWidth;
    final tokens = context.tokens;
    final day = plate.day;
    final mode = plate.mode;
    final diagram = _isBrightDiagramPlate(mode, plate.palette);
    final portrait = mode == HeroCompositionMode.portraitExhibition;
    if (portrait || diagram || mode == HeroCompositionMode.archivalDocument) {
      final left = diagram ? 44 : 48;
      final gutter = (width * 0.048).clamp(32.0, 96.0);
      return Padding(
        padding: EdgeInsets.only(top: top),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: left,
              child: ColoredBox(
                color: tokens.background,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: gutter),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: _PlateCopy(
                            day: day,
                            titleSize: 60,
                            folio: true,
                            watermark: portrait,
                          ),
                        ),
                        const SizedBox(height: 26),
                        _actions(day),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            VerticalDivider(width: 1, color: tokens.border),
            Expanded(flex: 100 - left, child: plate),
          ],
        ),
      );
    }

    final framed = !plate.panorama && tokens.brightness == Brightness.light;
    final titleSize = plate.panorama
        ? 52.0
        : width >= 1280
            ? 62.0
            : width >= 1024
                ? 50.0
                : 44.0;
    final footer = PageBody(
      maxWidth: 1400,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            flex: 64,
            child: InkWell(
              onTap: plate.onTap,
              child: _PlateCopy(day: day, titleSize: titleSize, overlay: !plate.panorama),
            ),
          ),
          Expanded(
            flex: 36,
            child: Align(
              alignment: Alignment.bottomRight,
              child: _actions(day, overlay: !plate.panorama),
            ),
          ),
        ],
      ),
    );
    if (plate.panorama) {
      return Padding(
        padding: EdgeInsets.only(top: top),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: plate),
            Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: footer),
          ],
        ),
      );
    }

    // The dark print extends under both translucent bars. The paper mat
    // starts at the lower edge of the ruler and stays inside the stage.
    final inset = framed ? 0.0 : top;
    final cinema = Stack(
      fit: StackFit.expand,
      children: [
        plate,
        Positioned.fill(
          top: inset,
          child: IgnorePointer(
            child: CustomPaint(
              painter: _RegistrationPainter(_bone.withValues(alpha: 0.22)),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x59050608), Color(0xE0050608), Color(0xF7050608)],
                        stops: [0, 0.12, 0.29, 1],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: stageHeight * 0.20, bottom: 40),
                child: footer,
              ),
            ],
          ),
        ),
      ],
    );
    if (!framed) return cinema;
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: ColoredBox(
        color: tokens.background,
        child: CustomPaint(
          foregroundPainter: _RegistrationPainter(tokens.hairlineHi, mat: true),
          child: Padding(padding: const EdgeInsets.all(20), child: cinema),
        ),
      ),
    );
  }
}

class _PlateCopy extends StatelessWidget {
  final Map day;
  final double titleSize;
  final bool overlay;
  final bool folio;
  final bool watermark;
  final bool short;

  const _PlateCopy({
    required this.day,
    required this.titleSize,
    this.overlay = false,
    this.folio = false,
    this.watermark = false,
    this.short = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final desktop = context.isDesktop;
    final date = DateTime.parse(day['date'] as String);
    final locale = Localizations.localeOf(context).languageCode;
    final credit = (day['copyright'] as String? ?? '').replaceAll('\n', ' ').trim();
    final excerpt = (day['explanation'] as String? ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    final scaled = MediaQuery.textScalerOf(context).scale(1) > 1.25;
    final muted = overlay ? _stone : tokens.textMuted;
    final creditLine = Text(
      '${AppLocalizations.of(context)!.imageCredit}: $credit',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTheme.monoStyle(context, size: 10.5, letterSpacing: 0.3, color: muted),
    );
    final copy = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (desktop) ...[
          Text(
            _plateStamp(date, locale),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.monoStyle(context,
                size: 11,
                letterSpacing: 0.85,
                color: overlay ? AppTokens.dark.accentLabel : tokens.accentLabel),
          ),
          SizedBox(height: folio ? 24 : 12),
        ],
        Text(
          (day['title'] ?? '') as String,
          maxLines: !scaled && (folio || (context.isXs && !short)) ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.editorialDisplay(context,
              size: titleSize, height: desktop ? 0.95 : 0.98, color: overlay ? _bone : tokens.text),
        ),
        if (credit.isNotEmpty && !overlay) ...[
          SizedBox(height: folio ? 18 : 9),
          creditLine,
        ],
        if (excerpt.isNotEmpty && (!desktop || overlay || folio)) ...[
          SizedBox(
              height: folio
                  ? 19
                  : short
                      ? 6
                      : 12),
          Text(
            excerpt,
            maxLines: short || (desktop && scaled)
                ? 1
                : folio
                    ? 3
                    : 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: desktop
                      ? 14.5
                      : short
                          ? 13
                          : 14,
                  height: 1.45,
                  color: muted,
                ),
          ),
        ],
        if (credit.isNotEmpty && overlay) ...[
          const SizedBox(height: 10),
          creditLine,
        ],
      ],
    );
    if (!watermark) return copy;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -110,
          left: -8,
          child: ExcludeSemantics(
            child: Text(
              _dayOfYear(date).toString().padLeft(3, '0'),
              textScaler: TextScaler.noScaling,
              style:
                  AppTheme.editorialDisplay(context, size: 176, color: tokens.text.withValues(alpha: 0.05)),
            ),
          ),
        ),
        copy,
      ],
    );
  }
}

// Supply the raw still to ApodImage so it resolves the proxy only once and
// the hero can place its own play control above the colophon.
String _posterUrl(Map day) {
  final url = (day['url'] as String? ?? '').trim();
  if (day['media_type'] != 'video') return url;
  if (url.contains('youtu.be/') || url.contains('youtube.com/')) return url;
  return day['thumbnail_url'] as String? ?? '';
}

class _EditorialMediaPlate extends StatefulWidget {
  final Map day;
  final HeroCompositionMode mode;
  final bool panorama;
  final SpectralPalette palette;
  final VoidCallback onTap;

  const _EditorialMediaPlate({
    required this.day,
    required this.mode,
    required this.panorama,
    required this.palette,
    required this.onTap,
  });

  @override
  State<_EditorialMediaPlate> createState() => _EditorialMediaPlateState();
}

class _EditorialMediaPlateState extends State<_EditorialMediaPlate> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final desktop = context.isDesktop;
    final dark = tokens.brightness == Brightness.dark;
    final calm = reduceMotion(context);
    final day = widget.day;
    final date = day['date'] as String;
    final isVideo = widget.mode == HeroCompositionMode.cinematicVideo;
    final archive = widget.mode == HeroCompositionMode.archivalDocument;
    final portrait = widget.mode == HeroCompositionMode.portraitExhibition;
    final diagram = _isBrightDiagramPlate(widget.mode, widget.palette);
    final matte = archive
        ? tokens.background
        : diagram
            ? (dark ? const Color(0xFFEDEAE2) : Colors.white)
            : _darkroom;
    final contain = diagram || widget.panorama || (desktop && portrait);
    final poster = _posterUrl(day);
    final i10n = AppLocalizations.of(context)!;
    final image = ApodImage(
      url: poster,
      fit: contain ? BoxFit.contain : BoxFit.cover,
      background: portrait
          ? Colors.transparent
          : diagram
              ? Colors.white
              : matte,
    );

    return Semantics(
      button: true,
      label: "${day['title'] ?? ''}. ${isVideo ? i10n.videoPlayHint : i10n.readMore}",
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Material(
        color: matte,
        clipBehavior: Clip.hardEdge,
        child: InkWell(
          onTap: widget.onTap,
          hoverColor: Colors.transparent,
          highlightColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          onHover: (value) => setState(() => _hovered = value),
          onHighlightChanged: (value) => setState(() => _pressed = value),
          onFocusChange: (value) => setState(() => _focused = value),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (archive)
                _ArchiveOrbit(date: DateTime.parse(date))
              else if (poster.isNotEmpty)
                Padding(
                  padding: EdgeInsets.all(diagram ? (desktop ? 40 : 20) : 0),
                  child: Hero(
                    tag: 'apod-$date',
                    flightShuttleBuilder: roundedFlight,
                    // Match the lightbox paper instead of the gallery's cool diagram filter.
                    child: diagram && dark
                        ? ColorFiltered(
                            colorFilter: ColorFilter.mode(matte, BlendMode.modulate),
                            child: Theme(data: AppTheme.light, child: image),
                          )
                        : image,
                  ),
                ),
              if (desktop && portrait)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 0.80,
                      colors: [Colors.transparent, widget.palette.primary.withValues(alpha: 0.20)],
                      stops: const [0.48, 1],
                    ),
                  ),
                ),
              if (desktop && contain)
                CustomPaint(
                  painter: _RegistrationPainter((diagram ? _darkroom : _bone).withValues(alpha: 0.22)),
                ),
              if (diagram && desktop)
                Positioned(
                  top: 17,
                  left: 40,
                  child: Text(
                    'FIG. ${_dayOfYear(DateTime.parse(date)).toString().padLeft(3, '0')}   /   APOD',
                    style: AppTheme.monoStyle(context, size: 10, color: AppTokens.light.textMuted),
                  ),
                ),
              if (isVideo)
                Align(
                  alignment: desktop ? const Alignment(0, -0.24) : Alignment.center,
                  child: Container(
                    width: 64,
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xDC050608),
                      borderRadius: BorderRadius.circular(2),
                      border: Border.all(color: _bone.withValues(alpha: 0.52)),
                    ),
                    child: const Center(child: AppIconGlyph(AppGlyph.playFrame, size: 22, color: _bone)),
                  ),
                ),
              if (!desktop && MediaQuery.sizeOf(context).height >= 480)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    heightFactor: 0.24,
                    widthFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [tokens.background.withValues(alpha: 0), tokens.background],
                        ),
                      ),
                    ),
                  ),
                ),
              IgnorePointer(
                child: AnimatedContainer(
                  duration: calm ? Duration.zero : AppMotion.micro,
                  curve: AppMotion.orbitalCurve,
                  color: diagram
                      ? _darkroom.withValues(
                          alpha: _pressed ? 0.08 : _hovered ? 0.035 : 0,
                        )
                      : _bone.withValues(
                          alpha: _pressed ? 0.10 : _hovered ? 0.045 : 0,
                        ),
                ),
              ),
              if (_focused)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: diagram ? AppTokens.light.focus : tokens.focus,
                      width: 2,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegistrationPainter extends CustomPainter {
  final Color color;
  final bool mat;
  const _RegistrationPainter(this.color, {this.mat = false});

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (final sx in [-1, 1]) {
      for (final sy in [-1, 1]) {
        final inset = mat ? 20.0 : 24.0;
        final center = Offset(sx < 0 ? inset : size.width - inset, sy < 0 ? inset : size.height - inset);
        final dx = Offset(sx * 1.0, 0);
        final dy = Offset(0, sy * 1.0);
        final start = mat ? 4.0 : -6.0;
        final end = mat ? 14.0 : 6.0;
        canvas.drawLine(center + dx * start, center + dx * end, ink);
        canvas.drawLine(center + dy * start, center + dy * end, ink);
      }
    }
  }

  @override
  bool shouldRepaint(_RegistrationPainter old) => old.color != color || old.mat != mat;
}

class _ArchiveOrbit extends StatelessWidget {
  final DateTime date;
  const _ArchiveOrbit({required this.date});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final edge = constraints.biggest.shortestSide;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [tokens.accentLabel.withValues(alpha: dark ? 0.16 : 0.06), tokens.background],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (final factor in [0.56, 0.76, 0.96, 1.16, 1.36])
                OverflowBox(
                  maxWidth: edge * factor,
                  maxHeight: edge * factor,
                  child: Container(
                    width: edge * factor,
                    height: edge * factor,
                    decoration:
                        BoxDecoration(shape: BoxShape.circle, border: Border.all(color: tokens.border)),
                  ),
                ),
              SolarTrajectoryIndicator(
                size: edge * 0.45,
                mode: SolarTrajectoryMode.daily,
                date: date,
                solarGradient: dark,
                trackColor: dark ? null : tokens.text,
                dotColor: tokens.accentLabel,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The same date in earlier years arranged on a chronological orbital rail.
class _OnThisDay extends StatefulWidget {
  final String date;
  const _OnThisDay({super.key, required this.date});

  @override
  State<_OnThisDay> createState() => _OnThisDayState();
}

class _OnThisDayState extends State<_OnThisDay> {
  static const _yearsBack = [1, 2, 3, 5, 10, 15, 20, 25];
  static const _cardWidth = 186.0;
  final _service = NetworkService();
  late final _rail = ScrollController()..addListener(_updateSteps);
  bool _canStepBack = false;
  bool _canStepForward = false;
  bool _anyLoaded = false;
  int _failures = 0;

  @override
  void dispose() {
    _rail.dispose();
    super.dispose();
  }

  void _updateSteps() {
    if (!_rail.hasClients || !_rail.position.hasContentDimensions) return;
    final back = _rail.position.extentBefore > 0;
    final forward = _rail.position.extentAfter > 0;
    if (back == _canStepBack && forward == _canStepForward) return;
    setState(() {
      _canStepBack = back;
      _canStepForward = forward;
    });
  }

  void _step(int direction) {
    if (!_rail.hasClients || !_rail.position.hasContentDimensions) return;
    final position = _rail.position;
    final target = (position.pixels + direction * (_cardWidth + _PastDayCard.gap))
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (reduceMotion(context)) {
      _rail.jumpTo(target);
    } else {
      _rail.animateTo(target, duration: AppMotion.layout, curve: AppMotion.orbitalCurve);
    }
  }

  Widget _stepControls() {
    final labels = MaterialLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _DialIconBtn(
          glyph: AppGlyph.chevronLeft,
          tooltip: labels.previousPageTooltip,
          onTap: _canStepBack ? () => _step(-1) : null,
        ),
        const SizedBox(width: 4),
        _DialIconBtn(
          glyph: AppGlyph.chevronRight,
          tooltip: labels.nextPageTooltip,
          onTap: _canStepForward ? () => _step(1) : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final isDesktop = context.isDesktop;
    final date = DateTime.parse(widget.date);
    final years = [
      for (final years in _yearsBack)
        if (isArchiveDay(DateFormat('yyyy-MM-dd').format(DateTime(date.year - years, date.month, date.day))))
          years,
    ];
    if (years.isEmpty || (!_anyLoaded && _failures >= 2)) return const SizedBox.shrink();
    final side = (MediaQuery.of(context).size.width - 1380).clamp(0.0, double.infinity) / 2 +
        (context.screenWidth < 360
            ? 16.0
            : context.screenWidth < 600
                ? 20.0
                : !isDesktop
                    ? 28.0
                    : context.screenWidth < 1200
                        ? 32.0
                        : 48.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageBody(
            child: EditorialSectionHeading(
              eyebrow: '02 / ${i10n.onThisDay.toUpperCase()}',
              title: i10n.onThisDay,
              trailing: isDesktop ? _stepControls() : null,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: _cardWidth * 1.14 + 48 + MediaQuery.textScalerOf(context).scale(68),
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (notification) {
                if (notification.depth == 0) _updateSteps();
                return false;
              },
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                  dragDevices: {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.trackpad,
                  },
                ),
                child: ListView.builder(
                  controller: _rail,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.fromLTRB(side, 0, max(0, side - _PastDayCard.gap), 10),
                  clipBehavior: Clip.none,
                  itemCount: years.length,
                  itemBuilder: (context, index) => _PastDayCard(
                    key: ValueKey(years[index]),
                    years: years[index],
                    date: DateFormat('yyyy-MM-dd')
                        .format(DateTime(date.year - years[index], date.month, date.day)),
                    width: _cardWidth,
                    isFirst: index == 0,
                    isLast: index == years.length - 1,
                    service: _service,
                    onLoaded: () {
                      if (!_anyLoaded && mounted) setState(() => _anyLoaded = true);
                    },
                    onFailed: () {
                      if (mounted) setState(() => _failures++);
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PastDayCard extends StatefulWidget {
  static const gap = 18.0;
  final int years;
  final String date;
  final double width;
  final bool isFirst;
  final bool isLast;
  final NetworkService service;
  final VoidCallback onLoaded;
  final VoidCallback onFailed;
  const _PastDayCard({
    super.key,
    required this.years,
    required this.date,
    required this.width,
    required this.isFirst,
    required this.isLast,
    required this.service,
    required this.onLoaded,
    required this.onFailed,
  });

  @override
  State<_PastDayCard> createState() => _PastDayCardState();
}

class _PastDayCardState extends State<_PastDayCard> with AutomaticKeepAliveClientMixin {
  late final Future<Map<String, dynamic>> _day = widget.service.getApod(widget.date);
  bool _failed = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _day.then((_) => widget.onLoaded(), onError: (Object _) {
      if (mounted) setState(() => _failed = true);
      widget.onFailed();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_failed) return const SizedBox.shrink();
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final parsed = DateTime.tryParse(widget.date);

    return SizedBox(
      width: widget.width + _PastDayCard.gap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chronological orbital tick rail
          SizedBox(
            height: 22,
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.isFirst ? tokens.accentLabel : Colors.transparent,
                    border: Border.all(
                      color: widget.isFirst ? tokens.accentLabel : tokens.hairlineHi,
                      width: 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  parsed != null ? '${parsed.year}' : '-${widget.years}Y',
                  style: AppTheme.monoStyle(
                    context,
                    size: 10,
                    color: widget.isFirst ? tokens.accentLabel : tokens.textMuted,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 1,
                    color: widget.isLast ? Colors.transparent : tokens.border,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: _PastDayCard.gap),
            child: FutureBuilder<Map<String, dynamic>>(
              future: _day,
              builder: (context, snapshot) {
                final day = snapshot.data;
                if (day == null) {
                  return const Align(
                    alignment: Alignment.topCenter,
                    child: AspectRatio(aspectRatio: 1 / 1.14, child: Skeleton()),
                  );
                }
                return Reveal(
                  child: ApodCard(
                    apod: day,
                    aspectRatio: 1 / 1.14,
                    eyebrow: i10n.yearsAgo(widget.years),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// On the web in an Android phone, a quiet offer of the app, once.
class _GetAppNotice extends StatefulWidget {
  const _GetAppNotice();

  @override
  State<_GetAppNotice> createState() => _GetAppNoticeState();
}

class _GetAppNoticeState extends State<_GetAppNotice> {
  static const _key = 'getAppNoticeDismissed';
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    SharedPreferences.getInstance().then((prefs) {
      if (mounted && prefs.getBool(_key) != true) setState(() => _visible = true);
    });
  }

  Future<void> _dismiss() async {
    setState(() => _visible = false);
    (await SharedPreferences.getInstance()).setBool(_key, true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final i10n = AppLocalizations.of(context)!;
    return PageBody(
      child: Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(
          children: [
            Expanded(child: Text(i10n.getAppTitle, style: Theme.of(context).textTheme.bodyMedium)),
            TextButton(
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.getApp),
              child: Text(i10n.getApp),
            ),
            IconButton(
              tooltip: i10n.close,
              onPressed: _dismiss,
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
