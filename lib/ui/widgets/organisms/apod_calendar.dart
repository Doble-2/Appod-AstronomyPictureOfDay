import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:nasa_apod/data/apod_cache.dart';
import 'package:nasa_apod/data/nasa.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';
import 'package:nasa_apod/ui/theme/app_motion.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/ui/widgets/organisms/solar_index.dart';
import 'package:nasa_apod/utils/apod_dates.dart';
import 'package:nasa_apod/utils/image_proxy.dart';

/// Appod's photographic contact-sheet almanac: every day displays its plate,
/// so the archive reads like a darkroom contact sheet, and the chosen day is
/// previewed before the reader commits to it. Resolves to the chosen day, or null.
Future<DateTime?> showApodCalendar(
  BuildContext context, {
  required DateTime initial,
  bool startOnYears = false,
  String? title,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.62),
    constraints: const BoxConstraints(maxWidth: 492),
    builder: (_) => _CalendarSheet(
      initial: initial,
      startOnYears: startOnYears,
      title: title,
    ),
  );
}

enum _Mode { days, years, months }

final _isoFormat = DateFormat('yyyy-MM-dd');
const _ease = Cubic(0.23, 1, 0.32, 1);

class _CalendarSheet extends StatefulWidget {
  final DateTime initial;
  final bool startOnYears;
  final String? title;
  const _CalendarSheet({
    required this.initial,
    required this.startOnYears,
    this.title,
  });

  @override
  State<_CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<_CalendarSheet> {
  // Months already fetched, kept while the app runs: 'yyyy-MM' -> date -> day.
  static final _months = <String, Map<String, Map<String, dynamic>>>{};
  static final _loading = <String>{};
  final _service = NetworkService();
  final _random = Random();

  late final DateTime _first = DateTime(firstApodDate.year, firstApodDate.month);
  late final DateTime _today = DateTime.parse(todayIso());
  late final int _monthCount = _monthIndex(_today) + 1;
  late DateTime _selected;
  late int _page;
  late PageController _pages;
  late _Mode _mode;
  ScrollController? _yearController;
  int _year = 2000;

  int _monthIndex(DateTime d) => (d.year - _first.year) * 12 + d.month - _first.month;
  DateTime _monthAt(int i) => DateTime(_first.year, _first.month + i);
  String _monthKey(DateTime m) => DateFormat('yyyy-MM').format(m);
  bool _inArchive(DateTime d) => !d.isBefore(firstApodDate) && !d.isAfter(_today);

  DateTime _clamp(DateTime d) =>
      d.isBefore(firstApodDate) ? firstApodDate : (d.isAfter(_today) ? _today : d);

  @override
  void initState() {
    super.initState();
    _selected = _clamp(DateTime(widget.initial.year, widget.initial.month, widget.initial.day));
    _page = _monthIndex(_selected);
    _pages = PageController(initialPage: _page);
    _mode = widget.startOnYears ? _Mode.years : _Mode.days;
    _year = _selected.year;
    _load(_page);
  }

  @override
  void dispose() {
    _pages.dispose();
    _yearController?.dispose();
    super.dispose();
  }

  /// Fetches this month and its neighbors, so a swipe lands on pictures.
  Future<void> _load(int index) async {
    for (final i in [index, index - 1, index + 1]) {
      if (i < 0 || i >= _monthCount) continue;
      final month = _monthAt(i);
      final key = _monthKey(month);
      if (_months.containsKey(key) || _loading.contains(key)) continue;
      _loading.add(key);
      final last = DateTime(month.year, month.month + 1, 0);
      try {
        final days = await _service.getApodRange(month, last.isAfter(_today) ? _today : last);
        _months[key] = {
          for (final day in days)
            if (day is Map && day['date'] is String)
              day['date'] as String: Map<String, dynamic>.from(day),
        };
      } on Exception {
        // Without pictures the calendar still works; the numbers stay plain.
      } finally {
        _loading.remove(key);
      }
      if (mounted) setState(() {});
    }
  }

  Map<String, dynamic>? _dayData(DateTime d) {
    final iso = _isoFormat.format(d);
    return _months[_monthKey(d)]?[iso] ?? ApodCache.instance.get(iso);
  }

  void _goTo(DateTime day) {
    final target = _clamp(day);
    HapticFeedback.selectionClick();
    final page = _monthIndex(target);
    setState(() {
      _selected = target;
      _mode = _Mode.days;
    });
    _showPage(page);
  }

  void _showPage(int page) {
    if (!_pages.hasClients) {
      _pages.dispose();
      _pages = PageController(initialPage: page);
      setState(() => _page = page);
      _load(page);
      return;
    }
    if (reduceMotion(context) || (page - _page).abs() > 2) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(page, duration: const Duration(milliseconds: 320), curve: _ease);
    }
  }

  void _setMode(_Mode mode) {
    HapticFeedback.selectionClick();
    if (mode == _Mode.years && _yearController != null && !_yearController!.hasClients) {
      _yearController!.dispose();
      _yearController = null;
    }
    if (mode == _Mode.days && _mode != _Mode.days) {
      // The month grid was off screen; rebuild it on the current month.
      _pages.dispose();
      _pages = PageController(initialPage: _page);
    }
    setState(() => _mode = mode);
  }

  void _pickYear(int year) {
    HapticFeedback.selectionClick();
    setState(() {
      _year = year;
      _mode = _Mode.months;
    });
  }

  void _pickMonth(int month) {
    final days = DateTime(_year, month + 1, 0).day;
    final day = _clamp(DateTime(_year, month, min(_selected.day, days)));
    _page = _monthIndex(day);
    _selected = day;
    _load(_page);
    _setMode(_Mode.days);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final media = MediaQuery.of(context);
    final isWide = media.size.width >= 600;
    final calm = reduceMotion(context);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusSheet),
        ),
        border: Border.all(color: tokens.border),
      ),
      padding: EdgeInsets.fromLTRB(18, isWide ? 16 : 10, 18, 16 + media.padding.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isWide) ...[
              Center(
                child: Container(
                  width: 36,
                  height: 3,
                  decoration: BoxDecoration(
                    color: tokens.hairlineHi,
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            _header(context, isWide: isWide),
            const SizedBox(height: 12),
            Divider(color: tokens.border, height: 1),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, box) {
                const gap = 5.0;
                final cell = (box.maxWidth - 6 * gap) / 7;
                final height = 24 + 6 * cell + 5 * gap;
                return SizedBox(
                  height: height,
                  child: AnimatedSwitcher(
                    duration: calm ? Duration.zero : const Duration(milliseconds: 220),
                    switchInCurve: _ease,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.97, end: 1.0).animate(animation),
                        child: child,
                      ),
                    ),
                    child: switch (_mode) {
                      _Mode.days => KeyedSubtree(
                          key: const ValueKey('days'),
                          child: _daysView(context, cell, gap),
                        ),
                      _Mode.years => KeyedSubtree(
                          key: const ValueKey('years'),
                          child: _yearsView(context, height),
                        ),
                      _Mode.months => KeyedSubtree(
                          key: ValueKey('months-$_year'),
                          child: _monthsView(context),
                        ),
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            Divider(color: tokens.border, height: 1),
            const SizedBox(height: 14),
            _footer(context),
          ],
        ),
      ),
    );
  }

  Future<void> _openSolarIndex() async {
    final picked = await showSolarIndex(context, selectedDate: _selected);
    if (picked != null && mounted) _goTo(picked);
  }

  Widget _header(BuildContext context, {required bool isWide}) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final locale = Localizations.localeOf(context).languageCode;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final month = _monthAt(_page);
    final label = switch (_mode) {
      _Mode.days => toBeginningOfSentenceCase(DateFormat.MMMM(locale).format(month)),
      _Mode.years => i10n.chooseYear,
      _Mode.months => '$_year',
    };
    final isEs = locale == 'es';
    final solarIndexText = isEs ? 'Índice Solar' : 'Solar Index';
    void toggleMode() => _setMode(_mode == _Mode.days ? _Mode.years : _Mode.days);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SolarTrajectoryIndicator(
              size: 16,
              mode: SolarTrajectoryMode.daily,
              date: _selected,
              solarGradient: false,
              trackColor: tokens.textMuted,
              dotColor: tokens.accentLabel,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                (widget.title ?? i10n.chooseDate).toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.monoStyle(
                  context,
                  size: 10.5,
                  color: tokens.textMuted,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            Semantics(
              button: true,
              label: solarIndexText,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                onTap: () {
                  HapticFeedback.selectionClick();
                  _openSolarIndex();
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Center(
                      widthFactor: 1,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIconGlyph(AppGlyph.solarOrbit, size: 13, color: tokens.accentLabel),
                          const SizedBox(width: 5),
                          Text(
                            solarIndexText.toUpperCase(),
                            style: AppTheme.monoStyle(
                              context,
                              size: 10.5,
                              color: tokens.accentLabel,
                              letterSpacing: 0.75,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 2),
            IconButton(
              tooltip: i10n.close,
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, size: 20),
              style: IconButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    button: true,
                    label: _mode == _Mode.days
                        ? '$label ${month.year}. ${i10n.chooseYear}'
                        : label,
                    excludeSemantics: true,
                    onTap: toggleMode,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                      onTap: toggleMode,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text.rich(
                                TextSpan(children: [
                                  TextSpan(text: label),
                                  if (_mode == _Mode.days)
                                    TextSpan(
                                      text: ' ${month.year}',
                                      style: TextStyle(color: tokens.textMuted),
                                    ),
                                ]),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.editorialDisplay(
                                  context,
                                  size: isWide ? 36 : 32,
                                  color: tokens.text,
                                  height: 1.04,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            AnimatedRotation(
                              turns: _mode == _Mode.days ? 0 : 0.5,
                              duration: reduceMotion(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 220),
                              curve: _ease,
                              child: Icon(Icons.expand_more_rounded, color: tokens.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_mode == _Mode.days) ...[
                _RoundButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: i10n.previousMonth,
                  onTap: _page > 0 ? () => _showPage(_page - 1) : null,
                ),
                const SizedBox(width: 6),
                _RoundButton(
                  icon: Icons.chevron_right_rounded,
                  tooltip: i10n.nextMonth,
                  onTap: _page < _monthCount - 1 ? () => _showPage(_page + 1) : null,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Shortcuts keep a stable row height so the sheet never jumps.
        SizedBox(
          height: max(44.0, 28.0 * textScale),
          child: _mode != _Mode.days
              ? null
              : ListView(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  children: [
                    _QuickChip(
                      icon: Icons.today_rounded,
                      label: i10n.today,
                      onTap: () => _goTo(_today),
                    ),
                    _QuickChip(
                      icon: Icons.history_rounded,
                      label: i10n.oneYearAgo,
                      onTap: () => _goTo(
                        DateTime(_today.year - 1, _today.month, _today.day),
                      ),
                    ),
                    _QuickChip(
                      icon: Icons.casino_outlined,
                      label: i10n.randomDay,
                      onTap: () => _goTo(
                        firstApodDate.add(
                          Duration(
                            days: _random.nextInt(
                              _today.difference(firstApodDate).inDays + 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _daysView(BuildContext context, double cell, double gap) {
    final tokens = context.tokens;
    final material = MaterialLocalizations.of(context);
    final firstWeekday = material.firstDayOfWeekIndex; // 0 = Sunday
    final names = [
      for (var i = 0; i < 7; i++) material.narrowWeekdays[(firstWeekday + i) % 7],
    ];
    return Column(
      children: [
        SizedBox(
          height: 24,
          child: Row(
            children: [
              for (final name in names)
                Expanded(
                  child: Center(
                    child: Text(
                      name.toUpperCase(),
                      style: AppTheme.monoStyle(
                        context,
                        size: 10,
                        color: tokens.textSubtle,
                        weight: FontWeight.w600,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pages,
            itemCount: _monthCount,
            onPageChanged: (i) {
              HapticFeedback.selectionClick();
              setState(() => _page = i);
              _load(i);
            },
            itemBuilder: (context, i) => _monthGrid(context, _monthAt(i), cell, gap, firstWeekday),
          ),
        ),
      ],
    );
  }

  Widget _monthGrid(
    BuildContext context,
    DateTime month,
    double cell,
    double gap,
    int firstWeekday,
  ) {
    final offset = (month.weekday % 7 - firstWeekday + 7) % 7;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final locale = Localizations.localeOf(context).languageCode;
    final todayStr = _isoFormat.format(_today);
    final selectedStr = _isoFormat.format(_selected);
    return Column(
      children: [
        for (var row = 0; row < 6; row++) ...[
          if (row > 0) SizedBox(height: gap),
          SizedBox(
            height: cell,
            child: Row(
              children: [
                for (var col = 0; col < 7; col++) ...[
                  if (col > 0) SizedBox(width: gap),
                  SizedBox(
                    width: cell,
                    child: () {
                      final n = row * 7 + col - offset + 1;
                      if (n < 1 || n > days) return const SizedBox.shrink();
                      final date = DateTime(month.year, month.month, n);
                      final iso = _isoFormat.format(date);
                      return _DayCell(
                        day: n,
                        label: longDate(iso, locale),
                        data: _dayData(date),
                        enabled: _inArchive(date),
                        selected: iso == selectedStr,
                        today: iso == todayStr,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selected = date);
                        },
                      );
                    }(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _yearsView(BuildContext context, double height) {
    final years = [for (var y = firstApodDate.year; y <= _today.year; y++) y];
    const rowHeight = 52.0;
    final index = years.indexOf(_year);
    _yearController ??= ScrollController(
      initialScrollOffset: max(0, (index ~/ 4) * rowHeight - height / 2 + rowHeight),
    );
    return GridView.builder(
      controller: _yearController,
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisExtent: rowHeight - 8,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: years.length,
      itemBuilder: (context, i) => _PickChip(
        label: '${years[i]}',
        selected: years[i] == _selected.year,
        onTap: () => _pickYear(years[i]),
      ),
    );
  }

  Widget _monthsView(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return GridView.builder(
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisExtent: 56,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: 12,
      itemBuilder: (context, i) {
        final month = DateTime(_year, i + 1);
        final enabled =
            !DateTime(_year, i + 2, 0).isBefore(firstApodDate) && !month.isAfter(_today);
        return _PickChip(
          label: toBeginningOfSentenceCase(DateFormat.MMMM(locale).format(month)),
          selected: _year == _selected.year && i + 1 == _selected.month,
          onTap: enabled ? () => _pickMonth(i + 1) : null,
        );
      },
    );
  }

  Widget _footer(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    final calm = reduceMotion(context);
    final data = _dayData(_selected);
    final thumb = _thumbUrl(data, 200);
    final isVideo = data?['media_type'] == 'video';
    final isLoading = data == null && _loading.contains(_monthKey(_selected));

    final preview = Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            border: Border.all(color: tokens.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (thumb == null)
                ColoredBox(
                  color: scheme.onSurface.withValues(alpha: 0.06),
                  child: Icon(
                    isVideo ? Icons.play_circle_outline_rounded : Icons.image_outlined,
                    color: scheme.onSurfaceVariant,
                  ),
                )
              else ...[
                _calendarThumb(
                  thumb,
                  width: 200,
                  fadeIn: calm ? Duration.zero : const Duration(milliseconds: 200),
                ),
                if (isVideo)
                  const Center(
                    child: Icon(
                      Icons.play_circle_outline_rounded,
                      color: Colors.white,
                      size: 22,
                      shadows: [Shadow(blurRadius: 8)],
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                shortDate(_isoFormat.format(_selected), locale).toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.monoStyle(
                  context,
                  size: 11,
                  color: tokens.accentLabel,
                  weight: FontWeight.w600,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 3),
              AnimatedSwitcher(
                duration: calm ? Duration.zero : const Duration(milliseconds: 180),
                layoutBuilder: (currentChild, previousChildren) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previousChildren, if (currentChild != null) currentChild],
                ),
                child: isLoading
                    ? const SizedBox(
                        key: ValueKey('loading-title'),
                        width: 140,
                        child: Skeleton(height: 14, radius: AppTheme.radiusMark),
                      )
                    : Text(
                        '${data?['title'] ?? ''}',
                        key: ValueKey(data?['title']),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );

    final button = FilledButton(
      onPressed: () {
        HapticFeedback.lightImpact();
        Navigator.of(context).pop(_selected);
      },
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        ),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
      ),
      child: Text(i10n.seeThisDay, style: const TextStyle(fontWeight: FontWeight.w600)),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final stackFooter =
            box.maxWidth < 340 || MediaQuery.textScalerOf(context).scale(1) > 1.15;
        if (stackFooter) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [preview, const SizedBox(height: 12), button],
          );
        }
        return Row(
          children: [Expanded(child: preview), const SizedBox(width: 12), button],
        );
      },
    );
  }
}

String? _thumbUrl(Map<String, dynamic>? data, int width) =>
    apodMediaThumbnailUrl(data, width: width);

class _DayCell extends StatefulWidget {
  final int day;
  final String label;
  final Map<String, dynamic>? data;
  final bool enabled;
  final bool selected;
  final bool today;
  final VoidCallback onTap;
  const _DayCell({
    required this.day,
    required this.label,
    required this.data,
    required this.enabled,
    required this.selected,
    required this.today,
    required this.onTap,
  });

  @override
  State<_DayCell> createState() => _DayCellState();
}

class _DayCellState extends State<_DayCell> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tokens = context.tokens;
    final calm = reduceMotion(context);
    final enabled = widget.enabled;
    final selected = widget.selected;
    final today = widget.today;
    final hovered = enabled && _hovered;
    final thumb = enabled ? _thumbUrl(widget.data, 160) : null;
    final isVideo = enabled && widget.data?['media_type'] == 'video';

    final number = Text(
      '${widget.day}',
      style: TextStyle(
        fontFamily: AppTheme.fontMono,
        fontSize: 12.5,
        fontWeight: selected || today ? FontWeight.w700 : FontWeight.w500,
        fontFeatures: AppTheme.tabular,
        color: thumb != null
            ? const Color(0xFFF4F1EA)
            : (enabled ? tokens.text : tokens.text.withValues(alpha: 0.22)),
        shadows: thumb != null
            ? const [Shadow(color: Color(0xE6050608), blurRadius: 6)]
            : null,
      ),
    );

    return Semantics(
      button: enabled,
      selected: selected,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      onTap: enabled ? widget.onTap : null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        onShowHoverHighlight: (isHovered) {
          if (_hovered != isHovered) setState(() => _hovered = isHovered);
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (enabled) widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTap: enabled ? widget.onTap : null,
          child: AnimatedContainer(
            duration: calm ? Duration.zero : const Duration(milliseconds: 180),
            curve: _ease,
            padding: EdgeInsets.all(_focused ? 2.0 : (selected ? 2.0 : 0.0)),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radiusControl),
              border: _focused
                  ? Border.all(color: tokens.focus, width: 2)
                  : selected
                      ? Border.all(color: tokens.action, width: 2)
                      : today
                          ? Border.all(
                              color: tokens.accentLabel.withValues(alpha: 0.85),
                              width: 1.2,
                            )
                          : hovered
                              ? Border.all(color: tokens.hairlineHi, width: 1.2)
                              : Border.all(
                                  color: enabled ? tokens.border : Colors.transparent,
                                  width: 0.75,
                                ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                _focused || selected ? 0.0 : AppTheme.radiusMark,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: enabled
                        ? scheme.onSurface.withValues(alpha: hovered ? 0.09 : 0.04)
                        : Colors.transparent,
                  ),
                  if (thumb != null) ...[
                    AnimatedScale(
                      scale: hovered && !calm ? 1.04 : 1.0,
                      duration: calm ? Duration.zero : AppMotion.micro,
                      curve: AppMotion.orbitalCurve,
                      child: _calendarThumb(
                        thumb,
                        width: 160,
                        fadeIn: calm ? Duration.zero : const Duration(milliseconds: 250),
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.5, 1.0],
                          colors: [
                            Color(0x66050608),
                            Color(0x94050608),
                            Color(0xA6050608),
                          ],
                        ),
                      ),
                    ),
                  ],
                  Center(child: number),
                  if (isVideo)
                    Positioned(
                      right: 3,
                      bottom: 3,
                      child: Icon(
                        Icons.play_circle_filled_rounded,
                        size: 11,
                        color: thumb != null
                            ? Colors.white.withValues(alpha: 0.92)
                            : scheme.onSurfaceVariant,
                        shadows: thumb != null ? const [Shadow(blurRadius: 4)] : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _calendarThumb(String url, {required int width, required Duration fadeIn}) {
  final override = ApodImage.overrideProviderFor(url);
  if (override != null) {
    return Image(image: override, fit: BoxFit.cover);
  }
  return CachedNetworkImage(
    imageUrl: url,
    fit: BoxFit.cover,
    memCacheWidth: width,
    fadeInDuration: fadeIn,
    errorWidget: (_, __, ___) => const SizedBox.shrink(),
  );
}

class _RoundButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  const _RoundButton({required this.icon, required this.tooltip, this.onTap});

  @override
  State<_RoundButton> createState() => _RoundButtonState();
}

class _RoundButtonState extends State<_RoundButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final enabled = widget.onTap != null;
    final activate = !enabled
        ? null
        : () {
            HapticFeedback.selectionClick();
            widget.onTap!();
          };
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.tooltip,
      excludeSemantics: true,
      onTap: activate,
      child: Material(
        color: _hovered && enabled ? tokens.surfaceRaised : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          side: BorderSide(
            color: _focused
                ? tokens.focus
                : _hovered && enabled
                    ? tokens.hairlineHi
                    : tokens.border,
            width: _focused ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          hoverColor: Colors.transparent,
          onHover: enabled
              ? (v) {
                  if (_hovered != v) setState(() => _hovered = v);
                }
              : null,
          onFocusChange: enabled
              ? (v) {
                  if (_focused != v) setState(() => _focused = v);
                }
              : null,
          onTap: activate,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              widget.icon,
              color: !enabled ? tokens.textMuted.withValues(alpha: 0.3) : tokens.text,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickChip({required this.icon, required this.label, required this.onTap});

  @override
  State<_QuickChip> createState() => _QuickChipState();
}

class _QuickChipState extends State<_QuickChip> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: _hovered ? tokens.surfaceRaised : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          side: BorderSide(
            color: _focused
                ? tokens.focus
                : _hovered
                    ? tokens.hairlineHi
                    : tokens.border,
            width: _focused ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          hoverColor: Colors.transparent,
          onHover: (v) {
            if (_hovered != v) setState(() => _hovered = v);
          },
          onFocusChange: (v) {
            if (_focused != v) setState(() => _focused = v);
          },
          onTap: widget.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.icon,
                    size: 14,
                    color: _hovered ? tokens.text : tokens.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tokens.text,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PickChip extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const _PickChip({required this.label, required this.selected, this.onTap});

  @override
  State<_PickChip> createState() => _PickChipState();
}

class _PickChipState extends State<_PickChip> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final enabled = widget.onTap != null;
    final selected = widget.selected;
    return Material(
      color: selected
          ? tokens.actionSubtle
          : _hovered && enabled
              ? tokens.surfaceRaised
              : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        side: BorderSide(
          color: _focused
              ? tokens.focus
              : selected
                  ? tokens.accentLabel
                  : (_hovered && enabled ? tokens.hairlineHi : tokens.border),
          width: _focused ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        hoverColor: Colors.transparent,
        onHover: enabled
            ? (v) {
                if (_hovered != v) setState(() => _hovered = v);
              }
            : null,
        onFocusChange: enabled
            ? (v) {
                if (_focused != v) setState(() => _focused = v);
              }
            : null,
        onTap: widget.onTap,
        child: Center(
          child: Text(
            widget.label,
            style: AppTheme.monoStyle(
              context,
              size: 12.5,
              weight: selected ? FontWeight.w600 : FontWeight.w500,
              letterSpacing: 0.4,
              color: selected
                  ? tokens.onActionSubtle
                  : (enabled ? tokens.text : tokens.textMuted.withValues(alpha: 0.35)),
            ),
          ),
        ),
      ),
    );
  }
}
