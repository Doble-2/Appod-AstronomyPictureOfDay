import 'dart:math';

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
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';
import 'package:nasa_apod/ui/responsive/responsive.dart';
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

  @override
  void initState() {
    super.initState();
    final bloc = context.read<ApodBloc>();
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
        final top = <Widget>[
          PageBody(child: _EditorialHeader(date: state.date)),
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
          SizedBox(height: isDesktop ? 24 : 8),
          if (hasFailed)
            PageBody(
              child: StateMessage(
                icon: apodErrorIcon(state.errorCode),
                title: apodErrorTitle(i10n, state.errorCode),
                body: apodErrorText(i10n, state.errorCode),
                actionLabel: i10n.retry,
                onAction: () => context.read<ApodBloc>().add(RefreshData()),
              ),
            )
          else
            _EditorialHero(
              key: ValueKey(state.date),
              days: state.status == ApodStatus.loading
                  ? const []
                  : [if (current != null) current, ...others],
              date: state.date,
              favorites: _favorites,
              onToggleFavorite: _toggleFavorite,
              onReturnedFromDetail: _loadFavorites,
            ),
          PageBody(
            child: Padding(
              padding: EdgeInsets.only(top: isDesktop ? 36 : 32),
              child: const _BirthdayInterlude(),
            ),
          ),
          if (!hasFailed) ...[
            SizedBox(height: isDesktop ? 48 : 34),
            _OnThisDay(key: ValueKey('otd-${state.date}'), date: state.date),
            PageBody(
              child: EditorialSectionHeading(
                showTopRule: true,
                eyebrow: i10n.archiveSubtitle,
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
                  crossAxisAlignment:
                      isDesktop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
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
              top: Layout.topInset(context),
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
Future<void> pickApodDay(BuildContext context, {bool byYear = false}) async {
  final bloc = context.read<ApodBloc>();
  final i10n = AppLocalizations.of(context)!;
  final picked = await showApodCalendar(
    context,
    initial: DateTime.tryParse(bloc.state.date) ?? DateTime.now(),
    startOnYears: byYear,
    title: byYear ? i10n.birthdayPickerHelp : null,
  );
  if (picked != null) {
    HapticFeedback.selectionClick();
    bloc.add(ChangeDate(DateFormat('yyyy-MM-dd').format(picked)));
  }
}

/// Spectral Contemporary masthead (mobile) + Time Lens temporal navigation.
class _EditorialHeader extends StatelessWidget {
  final String date;
  const _EditorialHeader({required this.date});

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final isDesktop = context.isDesktop;
    final parsed = DateTime.tryParse(date) ?? DateTime.now();
    final dayNumber = parsed.difference(DateTime(parsed.year, 1, 1)).inDays + 1;
    final isEs = Localizations.localeOf(context).languageCode == 'es';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isDesktop) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AppodLogo(size: 20),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: i10n.chooseDate,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  onTap: () => pickApodDay(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Text(
                      isEs ? 'Día $dayNumber' : 'Day $dayNumber',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontUI,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFeatures: AppTheme.tabular,
                        color: tokens.textSubtle,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        _TemporalRuler(date: date),
      ],
    );
  }
}

/// V5 Time Lens: centered focal optical date selector with valid historical neighbor
/// shortcuts, horizontal swipe navigation, ghost Today link, and Orbital Solar Index trigger.
class _TemporalRuler extends StatefulWidget {
  final String date;
  const _TemporalRuler({required this.date});

  @override
  State<_TemporalRuler> createState() => _TemporalRulerState();
}

class _TemporalRulerState extends State<_TemporalRuler> {
  void _stepDay(int delta) {
    final next = shiftDay(widget.date, delta);
    if (next == null) return;
    HapticFeedback.selectionClick();
    context.read<ApodBloc>().add(ChangeDate(next));
  }

  void _selectDateString(String target) {
    if (target == widget.date) return;
    HapticFeedback.selectionClick();
    context.read<ApodBloc>().add(ChangeDate(target));
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).languageCode;
    final isEs = locale == 'es';
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;

    final todayStr = todayIso();
    final selected = DateTime.tryParse(widget.date) ?? DateTime.parse(todayStr);
    final dayNumber = selected.difference(DateTime(selected.year, 1, 1)).inDays + 1;
    final isToday = widget.date == todayStr;
    final prevDay = shiftDay(widget.date, -1);
    final nextDay = shiftDay(widget.date, 1);

    final pastOffsets = [4, 3, 2, 1];
    final futureOffsets = <int>[
      for (var d = 1; d <= 4; d++)
        if (shiftDay(widget.date, d) != null) d,
    ];

    Widget neighborLink(int delta) {
      final iso = shiftDay(widget.date, delta);
      if (iso == null) return const SizedBox.shrink();
      final d = DateTime.parse(iso);
      final label = iso == todayStr ? i10n.today : '${d.day}';
      return InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        onTap: () => _selectDateString(iso),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontUI,
              fontSize: 12.5,
              fontWeight: iso == todayStr ? FontWeight.w600 : FontWeight.w500,
              fontFeatures: AppTheme.tabular,
              color: tokens.textSubtle,
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final boxW = constraints.maxWidth.isFinite ? constraints.maxWidth : context.screenWidth;
        final effectiveW = boxW / textScale.clamp(1.0, 2.5);
        final wideLens = effectiveW >= 820;
        final compact = effectiveW < 420;
        final todayInFutureNeighbors = wideLens &&
            futureOffsets.any((d) => shiftDay(widget.date, d) == todayStr);
        final showBackToToday = !isToday && effectiveW >= 540 && !todayInFutureNeighbors;
        final showSolarText = effectiveW >= 325;

        final focalText = toBeginningOfSentenceCase(
          DateFormat(compact ? 'EEE, MMM d' : 'EEEE, MMM d', locale)
              .format(selected)
              .replaceAll('.', ''),
        );

        return GestureDetector(
          onHorizontalDragEnd: (details) {
            final vx = details.primaryVelocity ?? 0;
            if (vx.abs() < 90) return;
            _stepDay(vx > 0 ? 1 : -1);
          },
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14, vertical: 7),
            decoration: BoxDecoration(
              color: tokens.surface.withValues(alpha: dark ? 0.72 : 0.88),
              borderRadius: BorderRadius.circular(AppTheme.radiusControl),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                _DialIconBtn(
                  glyph: AppGlyph.chevronLeft,
                  tooltip: i10n.previousDay,
                  onTap: prevDay == null ? null : () => _stepDay(-1),
                ),
                if (wideLens) ...[
                  const SizedBox(width: 8),
                  for (final d in pastOffsets) neighborLink(-d),
                ],
                Expanded(
                  child: Semantics(
                    button: true,
                    label: '$focalText. ${i10n.chooseDate}',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                      onTap: () => pickApodDay(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    focalText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontUI,
                                      fontSize: compact ? 13 : 14,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.2,
                                      color: tokens.text,
                                    ),
                                  ),
                                ),
                                if (!compact) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    isEs ? 'Día $dayNumber' : 'Day $dayNumber',
                                    style: TextStyle(
                                      fontFamily: AppTheme.fontUI,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: AppTheme.tabular,
                                      color: tokens.textSubtle,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 22,
                              height: 2,
                              decoration: BoxDecoration(
                                color: tokens.accentLabel,
                                borderRadius: BorderRadius.circular(1),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (wideLens) ...[
                  for (final d in futureOffsets) neighborLink(d),
                  const SizedBox(width: 8),
                ],
                _DialIconBtn(
                  glyph: AppGlyph.chevronRight,
                  tooltip: i10n.nextDay,
                  onTap: nextDay == null ? null : () => _stepDay(1),
                ),
                if (showBackToToday) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                    onTap: () => _selectDateString(todayStr),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      child: Text(
                        i10n.backToToday,
                        style: TextStyle(
                          fontFamily: AppTheme.fontUI,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                Tooltip(
                  message: isEs ? 'Índice Solar' : 'Solar Index',
                  child: Semantics(
                    button: true,
                    label: isEs ? 'Índice Solar' : 'Solar Index',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                      onTap: () => _openSolarIndexFromHero(context, selected),
                      child: Container(
                        height: 38,
                        padding: EdgeInsets.symmetric(
                          horizontal: showSolarText ? (compact ? 10 : 12) : 10,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surfaceRaised.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: tokens.border),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIconGlyph(
                              AppGlyph.solarOrbit,
                              size: 14,
                              color: tokens.accentLabel,
                            ),
                            if (showSolarText) ...[
                              const SizedBox(width: 6),
                              Text(
                                compact
                                    ? (isEs ? 'Órbita' : 'Orbit')
                                    : (isEs ? 'Índice Solar' : 'Solar Index'),
                                style: TextStyle(
                                  fontFamily: AppTheme.fontUI,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: tokens.text,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DialIconBtn extends StatelessWidget {
  final AppGlyph glyph;
  final String tooltip;
  final VoidCallback? onTap;
  const _DialIconBtn({required this.glyph, required this.tooltip, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        minimumSize: const Size(38, 38),
        padding: EdgeInsets.zero,
        backgroundColor: tokens.surfaceRaised.withValues(alpha: 0.55),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(7),
          side: BorderSide(color: tokens.border),
        ),
      ),
      icon: AppIconGlyph(
        glyph,
        size: 14,
        color: onTap == null ? tokens.textSubtle.withValues(alpha: 0.35) : tokens.text,
      ),
    );
  }
}

/// Clean contemporary archive discovery band (zero promo card or cursive serif).
class _BirthdayInterlude extends StatelessWidget {
  const _BirthdayInterlude();

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final isDesktop = context.isDesktop;

    final copyBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconGlyph(AppGlyph.solarOrbit, size: 15, color: tokens.accentLabel),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '${Localizations.localeOf(context).languageCode == 'es' ? 'Archivo APOD' : 'APOD Archive'} · 1995–${DateTime.now().year}',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontUI,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  fontFeatures: AppTheme.tabular,
                  color: tokens.accentLabel,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          i10n.birthdayTitle,
          style: AppTheme.editorialDisplay(
            context,
            size: isDesktop ? 26 : 22,
            height: 1.12,
            color: tokens.text,
          ),
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Text(i10n.birthdayBody, style: theme.textTheme.bodyMedium),
        ),
      ],
    );

    final action = OutlinedButton.icon(
      onPressed: () => pickApodDay(context, byYear: true),
      icon: AppIconGlyph(AppGlyph.exploreLens, size: 14, color: tokens.text),
      label: Text(i10n.birthdayAction),
    );

    return Container(
      padding: EdgeInsets.all(isDesktop ? 22 : 18),
      decoration: BoxDecoration(
        color: tokens.surface.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.border),
      ),
      child: isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: copyBlock),
                const SizedBox(width: 32),
                action,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                copyBlock,
                const SizedBox(height: 14),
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

String _solarDayStamp(DateTime date, [String locale = 'en']) {
  final startOfYear = DateTime(date.year, 1, 1);
  final dayNum = date.difference(startOfYear).inDays + 1;
  final totalDays = DateTime(date.year + 1, 1, 1).difference(startOfYear).inDays;
  final prefix = locale == 'es' ? 'Día' : 'Day';
  return '$prefix ${dayNum.toString().padLeft(3, '0')} / $totalDays';
}

Future<void> _openSolarIndexFromHero(BuildContext context, DateTime selectedDate) async {
  final bloc = context.read<ApodBloc>();
  final picked = await showSolarIndex(context, selectedDate: selectedDate);
  if (picked != null) {
    HapticFeedback.selectionClick();
    bloc.add(ChangeDate(isoDate(picked)));
  }
}

/// Adaptive 6-mode Spectral Exhibition Hero on desktop; refined editorial sweep on mobile.
class _EditorialHero extends StatefulWidget {
  final List<dynamic> days;
  final String date;
  final List<String> favorites;
  final ValueChanged<String> onToggleFavorite;
  final VoidCallback onReturnedFromDetail;

  const _EditorialHero({
    super.key,
    required this.days,
    required this.date,
    required this.favorites,
    required this.onToggleFavorite,
    required this.onReturnedFromDetail,
  });

  @override
  State<_EditorialHero> createState() => _EditorialHeroState();
}

class _EditorialHeroState extends State<_EditorialHero> {
  PageController? _controller;
  int _page = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= PageController(initialPage: _page);
    _syncAmbient();
  }

  @override
  void didUpdateWidget(_EditorialHero old) {
    super.didUpdateWidget(old);
    if (old.days != widget.days && _page >= widget.days.length) {
      _page = 0;
    }
    _syncAmbient();
  }

  void _syncAmbient() {
    if (_page < widget.days.length) {
      final day = widget.days[_page] as Map;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setAmbientFrom(day);
        if (mounted && _page + 1 < widget.days.length) {
          precacheApod(context, widget.days[_page + 1] as Map);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _openDetail(Map day) async {
    final date = day['date'] as String;
    precacheApod(context, day);
    await Navigator.of(context, rootNavigator: true).pushNamed(AppRoutes.day(date));
    widget.onReturnedFromDetail();
  }

  (HeroCompositionMode, double?, SpectralPalette) _resolveTelemetry(Map day) {
    final rawUrl = (day['url'] as String? ?? '').trim();
    final rawKey = rawUrl.isNotEmpty ? apodImageUrl(rawUrl) : '';
    final thumbKey = apodMediaThumbnailUrl(day);
    final naturalRatio = spectralAtmosphere.aspectRatioFor(rawKey) ??
        spectralAtmosphere.aspectRatioFor(thumbKey);
    final palette = spectralAtmosphere.palette.value;
    final isMono = day['media_type'] != 'video' && palette.isMonochrome;
    final mode = classifyHeroMode(
      day: day,
      aspectRatio: naturalRatio,
      isMonochrome: isMono,
    );
    return (mode, naturalRatio, palette);
  }

  String _heroEyebrow(
    Map day,
    HeroCompositionMode mode,
    DateTime parsed,
    AppLocalizations i10n,
    String locale, {
    bool isMono = false,
  }) {
    final date = day['date'] as String;
    final isToday = date == todayIso();
    final isEs = locale == 'es';
    final modeTag = switch (mode) {
      HeroCompositionMode.cinematicVideo => isEs ? 'Vídeo' : 'Video stream',
      HeroCompositionMode.scientificPlate => isMono
          ? (isEs ? 'Placa monocroma' : 'Monochrome plate')
          : (isEs ? 'Placa científica' : 'Scientific plate'),
      HeroCompositionMode.portraitExhibition => isEs ? 'Retrato' : 'Portrait plate',
      HeroCompositionMode.archivalDocument => isEs ? 'Monografía de archivo' : 'Archival monograph',
      HeroCompositionMode.panoramicImmersive || HeroCompositionMode.editorialSplit =>
        isToday ? i10n.apodToday : '',
    };
    final base = '${_solarDayStamp(parsed, locale)} · APOD · ${shortDate(date, locale)}';
    return modeTag.isEmpty ? base : '$base · $modeTag';
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isDesktop;
    final size = MediaQuery.of(context).size;
    final desktopHeight = (size.height * 0.62).clamp(470.0, 560.0);

    if (widget.days.isEmpty) {
      return isDesktop
          ? PageBody(
              child: SizedBox(
                height: desktopHeight,
                child: const Row(
                  children: [
                    Expanded(
                      flex: 38,
                      child: Padding(
                        padding: EdgeInsets.only(right: 40),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(width: 160, child: Skeleton(height: 12)),
                            SizedBox(height: 20),
                            Skeleton(height: 132),
                            SizedBox(height: 20),
                            Skeleton(height: 54),
                            SizedBox(height: 24),
                            SizedBox(width: 180, child: Skeleton(height: 44)),
                          ],
                        ),
                      ),
                    ),
                    Expanded(flex: 62, child: Skeleton(radius: AppTheme.radiusHero)),
                  ],
                ),
              ),
            )
          : const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(aspectRatio: 16 / 11, child: Skeleton(radius: 0)),
                SizedBox(height: 16),
                PageBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 140, child: Skeleton(height: 12)),
                      SizedBox(height: 12),
                      Skeleton(height: 60),
                    ],
                  ),
                ),
              ],
            );
    }

    return AnimatedBuilder(
      animation: Listenable.merge([spectralAtmosphere.aspectRatios, spectralAtmosphere.palette]),
      builder: (context, _) => isDesktop ? _buildDesktop(desktopHeight) : _buildMobile(),
    );
  }

  Widget _buildColophon(
    BuildContext context, {
    required Map day,
    required HeroCompositionMode mode,
    required String eyebrow,
    required DateTime parsed,
    required double titleSize,
    bool compactFooter = false,
  }) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final date = day['date'] as String;
    final title = (day['title'] ?? '') as String;
    final credit = (day['copyright'] as String?)?.replaceAll('\n', ' ').trim() ?? '';
    final explanation = (day['explanation'] ?? '') as String;
    final isVideo = day['media_type'] == 'video';
    final isFavorite = widget.favorites.contains(date);
    final solarLabel = Localizations.localeOf(context).languageCode == 'es'
        ? 'Abrir Índice Solar'
        : 'Open Solar Index';

    final eyebrowTrigger = Semantics(
      button: true,
      label: solarLabel,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        onTap: () => _openSolarIndexFromHero(context, parsed),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            eyebrow,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.fontUI,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              fontFeatures: AppTheme.tabular,
              color: tokens.accentLabel,
            ),
          ),
        ),
      ),
    );

    final ctaRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: FilledButton(
            onPressed: () => _openDetail(day),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    i10n.openObservation,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                AppIconGlyph(
                  isVideo ? AppGlyph.playFrame : AppGlyph.arrowRight,
                  size: 14,
                  color: tokens.onAction,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        FavoriteToggle(
          saved: isFavorite,
          bordered: true,
          onToggle: () => widget.onToggleFavorite(date),
        ),
      ],
    );

    if (compactFooter) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                eyebrowTrigger,
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.editorialDisplay(
                    context,
                    size: titleSize,
                    height: 1.06,
                    color: tokens.text,
                  ),
                ),
                if (credit.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${i10n.imageCredit}: $credit',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: tokens.textMuted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 40),
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (explanation.isNotEmpty)
                  Text(
                    explanation,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.text.withValues(alpha: 0.86),
                      height: 1.62,
                    ),
                  ),
                const SizedBox(height: 20),
                ctaRow,
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        eyebrowTrigger,
        const SizedBox(height: 16),
        Text(
          title,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.editorialDisplay(
            context,
            size: title.length > 52 ? titleSize - 6 : titleSize,
            height: 1.06,
            color: tokens.text,
          ),
        ),
        const SizedBox(height: 16),
        Container(width: 44, height: 1, color: tokens.hairlineHi),
        const SizedBox(height: 14),
        if (credit.isNotEmpty) ...[
          Text(
            '${i10n.imageCredit}: $credit',
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (explanation.isNotEmpty)
          Text(
            explanation,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.text.withValues(alpha: 0.86),
              height: 1.60,
            ),
          ),
        const SizedBox(height: 24),
        ctaRow,
      ],
    );
  }

  Widget _buildDesktopStage({
    required HeroCompositionMode mode,
    required double? naturalRatio,
    required SpectralPalette palette,
  }) {
    final stageChild = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        scrollbars: false,
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
        },
      ),
      child: PageView.builder(
        controller: _controller,
        itemCount: widget.days.length,
        onPageChanged: (page) {
          HapticFeedback.selectionClick();
          setState(() => _page = page);
          _syncAmbient();
        },
        itemBuilder: (context, index) {
          final item = widget.days[index] as Map;
          final (itemMode, itemRatio, itemPalette) = _resolveTelemetry(item);
          return Center(
            child: _EditorialMediaPlate(
              day: item,
              mode: itemMode,
              naturalRatio: itemRatio ?? naturalRatio,
              palette: itemPalette,
              radius: AppTheme.radiusHero,
              bordered: true,
              onTap: () => _openDetail(item),
            ),
          );
        },
      ),
    );
    return stageChild;
  }

  Widget _buildDesktop(double height) {
    final i10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final day = widget.days[_page] as Map;
    final parsed = DateTime.tryParse(day['date'] as String) ?? DateTime.now();
    final (mode, naturalRatio, palette) = _resolveTelemetry(day);
    final eyebrow = _heroEyebrow(
      day,
      mode,
      parsed,
      i10n,
      locale,
      isMono: day['media_type'] != 'video' && palette.isMonochrome,
    );

    if (mode == HeroCompositionMode.panoramicImmersive && (naturalRatio ?? 0) >= 2.20) {
      return PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 460),
              child: AspectRatio(
                aspectRatio: (naturalRatio ?? 2.35).clamp(2.20, 2.85),
                child: _buildDesktopStage(
                  mode: mode,
                  naturalRatio: naturalRatio,
                  palette: palette,
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildColophon(
              context,
              day: day,
              mode: mode,
              eyebrow: eyebrow,
              parsed: parsed,
              titleSize: 44,
              compactFooter: true,
            ),
          ],
        ),
      );
    }

    final (leftFlex, rightFlex) = switch (mode) {
      HeroCompositionMode.panoramicImmersive => (37, 63),
      HeroCompositionMode.portraitExhibition => (50, 50),
      HeroCompositionMode.cinematicVideo || HeroCompositionMode.scientificPlate => (40, 60),
      HeroCompositionMode.editorialSplit || HeroCompositionMode.archivalDocument => (42, 58),
    };

    final stageHeight = mode == HeroCompositionMode.portraitExhibition
        ? max(height, 560.0)
        : height;

    return PageBody(
      child: SizedBox(
        height: stageHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: leftFlex,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.only(right: 40),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: _buildColophon(
                      context,
                      day: day,
                      mode: mode,
                      eyebrow: eyebrow,
                      parsed: parsed,
                      titleSize: mode == HeroCompositionMode.portraitExhibition ? 50 : 46,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: rightFlex,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 560),
                  child: _buildDesktopStage(
                    mode: mode,
                    naturalRatio: naturalRatio,
                    palette: palette,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobile() {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final locale = Localizations.localeOf(context).languageCode;
    final narrow = context.screenWidth < 360;
    final day = widget.days[_page] as Map;
    final date = day['date'] as String;
    final parsed = DateTime.tryParse(date) ?? DateTime.now();
    final title = (day['title'] ?? '') as String;
    final credit = (day['copyright'] as String?)?.replaceAll('\n', ' ').trim() ?? '';
    final explanation = (day['explanation'] ?? '') as String;
    final isVideo = day['media_type'] == 'video';
    final isFavorite = widget.favorites.contains(date);
    final (mode, naturalRatio, palette) = _resolveTelemetry(day);
    final dateMeta = _heroEyebrow(
      day,
      mode,
      parsed,
      i10n,
      locale,
      isMono: !isVideo && palette.isMonochrome,
    );
    final plateAspect = switch (mode) {
      HeroCompositionMode.cinematicVideo => 16 / 9,
      HeroCompositionMode.archivalDocument => 16 / 10,
      HeroCompositionMode.portraitExhibition => 1.0,
      _ => (naturalRatio ?? 1.45).clamp(0.95, 1.85),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Edge-to-edge photographic sweep without box framing or bottom scrim
        AspectRatio(
          aspectRatio: plateAspect,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              scrollbars: false,
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
              },
            ),
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.days.length,
              onPageChanged: (page) {
                HapticFeedback.selectionClick();
                setState(() => _page = page);
                _syncAmbient();
              },
              itemBuilder: (context, index) {
                final item = widget.days[index] as Map;
                final (itemMode, itemRatio, itemPalette) = _resolveTelemetry(item);
                return _EditorialMediaPlate(
                  day: item,
                  mode: itemMode,
                  naturalRatio: itemRatio ?? naturalRatio,
                  palette: itemPalette,
                  radius: 0,
                  bordered: false,
                  onTap: () => _openDetail(item),
                );
              },
            ),
          ),
        ),
        Container(height: 1, color: tokens.border),
        const SizedBox(height: 16),
        PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: true,
                label: locale == 'es' ? 'Abrir Índice Solar' : 'Open Solar Index',
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  onTap: () => _openSolarIndexFromHero(context, parsed),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      dateMeta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontUI,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        fontFeatures: AppTheme.tabular,
                        color: tokens.accentLabel,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Semantics(
                button: true,
                label: '$title. ${i10n.openObservation}',
                excludeSemantics: true,
                onTap: () => _openDetail(day),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  onTap: () => _openDetail(day),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.editorialDisplay(
                          context,
                          size: narrow ? 28 : 34,
                          height: 1.08,
                          color: tokens.text,
                        ),
                      ),
                      if (credit.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${i10n.imageCredit}: $credit',
                          style: theme.textTheme.bodySmall?.copyWith(color: tokens.textMuted),
                        ),
                      ],
                      if (explanation.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          explanation,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: narrow ? 13.0 : 14.0,
                            color: tokens.text.withValues(alpha: 0.86),
                            height: 1.50,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Single bookmark action beside CTA (zero duplicate icons)
              Row(
                children: [
                  Flexible(
                    child: FilledButton(
                      onPressed: () => _openDetail(day),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              i10n.openObservation,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppIconGlyph(
                            isVideo ? AppGlyph.playFrame : AppGlyph.arrowRight,
                            size: 14,
                            color: tokens.onAction,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FavoriteToggle(
                    saved: isFavorite,
                    bordered: true,
                    onToggle: () => widget.onToggleFavorite(date),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EditorialMediaPlate extends StatelessWidget {
  final Map day;
  final HeroCompositionMode mode;
  final double? naturalRatio;
  final SpectralPalette palette;
  final double radius;
  final bool bordered;
  final VoidCallback onTap;

  const _EditorialMediaPlate({
    required this.day,
    required this.mode,
    required this.naturalRatio,
    required this.palette,
    required this.radius,
    required this.bordered,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    final date = day['date'] as String;
    final parsed = DateTime.tryParse(date) ?? DateTime.now();
    final title = (day['title'] ?? '') as String;
    final isVideo = mode == HeroCompositionMode.cinematicVideo;
    final isArchival = mode == HeroCompositionMode.archivalDocument;
    final isScientific = mode == HeroCompositionMode.scientificPlate;
    final isPortrait = mode == HeroCompositionMode.portraitExhibition;

    if (isArchival) {
      final archival = Container(
        decoration: BoxDecoration(
          color: tokens.surfaceRaised,
          borderRadius: BorderRadius.circular(bordered ? radius : 0),
          border: bordered ? Border.all(color: tokens.hairlineHi) : null,
        ),
        padding: const EdgeInsets.all(28),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SolarTrajectoryIndicator(
                size: bordered ? 84 : 56,
                mode: SolarTrajectoryMode.daily,
                date: parsed,
                solarGradient: dark,
                trackColor: dark ? null : tokens.text,
                dotColor: tokens.accentLabel,
              ),
              const SizedBox(height: 16),
              Text(
                _solarDayStamp(parsed, Localizations.localeOf(context).languageCode),
                style: TextStyle(
                  fontFamily: AppTheme.fontUI,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  fontFeatures: AppTheme.tabular,
                  color: tokens.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
      return Semantics(
        button: true,
        label: '$title. ${i10n.readMore}',
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(onTap: onTap, child: archival),
      );
    }

    final BoxFit plateFit;
    final Color plateBg;
    if (isVideo) {
      plateFit = BoxFit.contain;
      plateBg = const Color(0xFF07090E);
    } else if (isScientific || palette.isBrightDiagram) {
      plateFit = BoxFit.contain;
      plateBg = dark ? const Color(0xFFE6E9F0) : tokens.surface;
    } else if (!bordered && isPortrait) {
      plateFit = BoxFit.contain;
      plateBg = const Color(0xFF07090E);
    } else if (bordered) {
      // Uncropped preservation inside dark museum archival matte
      plateFit = BoxFit.contain;
      plateBg = const Color(0xFF07090E);
    } else {
      plateFit = BoxFit.cover;
      plateBg = const Color(0xFF07090E);
    }

    final heroImage = Hero(
      tag: 'apod-$date',
      flightShuttleBuilder: roundedFlight,
      child: ApodImage(
        url: (day['url'] ?? '') as String,
        thumbnailUrl: day['thumbnail_url'] as String?,
        isVideo: isVideo,
        fit: plateFit,
        background: plateBg,
      ),
    );

    final Widget mountedPlate = heroImage;

    final innerContent = ClipRRect(
      borderRadius: BorderRadius.circular(bordered ? max(0.0, radius - 1) : 0),
      child: Semantics(
        button: true,
        label: '$title. ${i10n.readMore}',
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: plateBg,
          child: InkWell(
            onTap: onTap,
            mouseCursor: SystemMouseCursors.click,
            child: mountedPlate,
          ),
        ),
      ),
    );

    if (!bordered) return innerContent;

    final double hugRatio = switch (mode) {
      HeroCompositionMode.cinematicVideo => (naturalRatio ?? 16 / 9).clamp(1.5, 2.2),
      HeroCompositionMode.portraitExhibition => (naturalRatio ?? 0.78).clamp(0.56, 0.90),
      HeroCompositionMode.panoramicImmersive => (naturalRatio ?? 1.90).clamp(1.70, 2.35),
      HeroCompositionMode.scientificPlate => (naturalRatio ?? 1.40).clamp(0.75, 1.85),
      _ => (naturalRatio ?? 1.45).clamp(0.95, 1.85),
    };

    return AspectRatio(
      aspectRatio: hugRatio,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: isScientific ? tokens.hairlineHi : tokens.border,
          ),
          boxShadow: dark
              ? [
                  BoxShadow(
                    color: palette.primary.withValues(alpha: 0.16),
                    blurRadius: 42,
                    spreadRadius: 0,
                    offset: Offset.zero,
                  ),
                ]
              : null,
        ),
        child: innerContent,
      ),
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
  final _service = NetworkService();
  bool _anyLoaded = false;
  int _failures = 0;

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final isDesktop = context.isDesktop;
    final date = DateTime.parse(widget.date);
    final years = [
      for (final years in _yearsBack)
        if (isArchiveDay(DateFormat('yyyy-MM-dd').format(DateTime(date.year - years, date.month, date.day)))) years,
    ];
    if (years.isEmpty || (!_anyLoaded && _failures >= 2)) return const SizedBox.shrink();
    const cardWidth = 186.0;
    final side = (MediaQuery.of(context).size.width - 1380).clamp(0.0, double.infinity) / 2 +
        (isDesktop ? 48.0 : 18.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageBody(
            child: EditorialSectionHeading(
              showTopRule: true,
              eyebrow: '1995 — ${DateTime.now().year}',
              title: i10n.onThisDay,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: cardWidth * 1.14 + 102,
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
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.fromLTRB(side, 0, side - 16, 10),
                clipBehavior: Clip.none,
                itemCount: years.length,
                itemBuilder: (context, index) => _PastDayCard(
                  key: ValueKey(years[index]),
                  years: years[index],
                  date: DateFormat('yyyy-MM-dd').format(DateTime(date.year - years[index], date.month, date.day)),
                  width: cardWidth,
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
        ],
      ),
    );
  }
}

class _PastDayCard extends StatefulWidget {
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
      width: widget.width + 18,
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
            padding: const EdgeInsets.only(right: 18),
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
