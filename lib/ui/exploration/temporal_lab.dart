import 'dart:math' as math;
import 'dart:ui' as ui show TextDirection;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';
import 'package:nasa_apod/ui/exploration/typography_lab.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';
import 'package:nasa_apod/utils/apod_dates.dart';

enum V5TemporalMode {
  c1TemporalFilmstrip,
  c2TimeLens,
  c3VisualHistory,
  c4TemporalMinimalism,
}

/// Metadata entry for temporal navigation prototypes distinguishing cached/verified
/// observations from uncached dates without speculative data.
class TemporalDayItem {
  final DateTime date;
  final String? title;
  final ImageProvider? thumbnail;
  final bool isVideo;
  final bool isCached;

  const TemporalDayItem({
    required this.date,
    this.title,
    this.thumbnail,
    this.isVideo = false,
    this.isCached = false,
  });

  String get iso => DateFormat('yyyy-MM-dd').format(date);
}

/// Interactive exploration suite comparing temporal navigation patterns (`C1..C4`).
class R4TemporalNavPrototype extends StatelessWidget {
  final V5TemporalMode mode;
  final V5ColorPalette palette;
  final DateTime selectedDate;
  final DateTime todayDate;
  final List<TemporalDayItem> windowDays;
  final ValueChanged<DateTime> onSelectDate;
  final VoidCallback onOpenSolarIndex;
  final VoidCallback onOpenFullCalendar;
  final bool compact;

  const R4TemporalNavPrototype({
    super.key,
    required this.mode,
    required this.palette,
    required this.selectedDate,
    required this.todayDate,
    required this.windowDays,
    required this.onSelectDate,
    required this.onOpenSolarIndex,
    required this.onOpenFullCalendar,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return switch (mode) {
      V5TemporalMode.c1TemporalFilmstrip => _buildC1Filmstrip(),
      V5TemporalMode.c2TimeLens => _buildC2TimeLens(),
      V5TemporalMode.c3VisualHistory => _buildC3VisualHistory(),
      V5TemporalMode.c4TemporalMinimalism => _buildC4Minimalism(),
    };
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Chronological older -> newer sequence ending at todayDate (matches left '<' older / right '>' newer).
  Widget _buildC1Filmstrip() {
    final p = palette;
    final chronological = [...windowDays]
      ..sort((a, b) => a.date.compareTo(b.date));
    final items = compact
        ? chronological.reversed.take(5).toList().reversed.toList()
        : chronological;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 14, vertical: 7),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          _stepBtn(
            p,
            isPrev: true,
            onTap: () => onSelectDate(selectedDate.subtract(const Duration(days: 1))),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Row(
              children: [
                for (final item in items) Expanded(child: _filmstripCell(p, item)),
              ],
            ),
          ),
          const SizedBox(width: 4),
          _stepBtn(
            p,
            isPrev: false,
            enabled: !selectedDate.add(const Duration(days: 1)).isAfter(todayDate),
            onTap: () {
              final next = selectedDate.add(const Duration(days: 1));
              if (!next.isAfter(todayDate)) onSelectDate(next);
            },
          ),
          const SizedBox(width: 8),
          _solarIndexButton(p, label: compact ? 'Orbit' : 'Solar Index'),
        ],
      ),
    );
  }

  Widget _filmstripCell(V5ColorPalette p, TemporalDayItem item) {
    final sel = _isSameDay(item.date, selectedDate);
    final isToday = _isSameDay(item.date, todayDate);
    return GestureDetector(
      onTap: () => onSelectDate(item.date),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 8, vertical: 5),
        decoration: BoxDecoration(
          color: sel ? p.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isToday ? 'Today' : DateFormat('MMM').format(item.date),
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFamily: 'Geist',
                fontSize: 10,
                fontWeight: isToday ? FontWeight.w600 : FontWeight.w500,
                color: sel ? p.ink : p.inkSubtle,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${item.date.day}',
              style: TextStyle(
                fontFamily: 'Geist',
                fontSize: 13.5,
                fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: sel ? p.ink : p.inkMuted,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: sel ? 14 : 4,
              height: 2,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: sel
                    ? p.accent
                    : (item.isCached ? p.inkSubtle : Colors.transparent),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// C2. TIME LENS V2 — Optical date viewfinder with valid historical neighbor days
  /// (strictly <= todayDate), orbital Solar Index launcher, and text-only Today return link.
  Widget _buildC2TimeLens() {
    final p = palette;
    final canNext = !selectedDate.add(const Duration(days: 1)).isAfter(todayDate);
    final isToday = _isSameDay(selectedDate, todayDate);
    final dayOfYear = selectedDate.difference(DateTime(selectedDate.year, 1, 1)).inDays + 1;

    final pastOffsets = [4, 3, 2, 1];
    final futureOffsets = <int>[
      for (var d = 1; d <= 4; d++)
        if (!selectedDate.add(Duration(days: d)).isAfter(todayDate)) d,
    ];

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final vx = details.primaryVelocity ?? 0;
        if (vx.abs() < 80) return;
        final next = vx > 0
            ? selectedDate.add(const Duration(days: 1))
            : selectedDate.subtract(const Duration(days: 1));
        if (!next.isAfter(todayDate) && !next.isBefore(firstApodDate)) {
          onSelectDate(next);
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14, vertical: 8),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            _stepBtn(
              p,
              isPrev: true,
              onTap: () => onSelectDate(selectedDate.subtract(const Duration(days: 1))),
            ),
            if (!compact) ...[
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final delta in pastOffsets)
                    _validDayLink(p, selectedDate.subtract(Duration(days: delta))),
                ],
              ),
            ],
            Expanded(
              child: GestureDetector(
                onTap: onOpenFullCalendar,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          DateFormat(compact ? 'EEE, MMM d' : 'EEEE, MMM d').format(selectedDate),
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: compact ? 13.5 : 14.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.25,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Day $dayOfYear',
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: p.inkSubtle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Crisp single hairline indicator aligned to the focal lens center
                    Container(
                      width: 24,
                      height: 2,
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!compact) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final delta in futureOffsets)
                    _validDayLink(p, selectedDate.add(Duration(days: delta))),
                ],
              ),
              const SizedBox(width: 10),
            ],
            _stepBtn(
              p,
              isPrev: false,
              enabled: canNext,
              onTap: canNext
                  ? () => onSelectDate(selectedDate.add(const Duration(days: 1)))
                  : null,
            ),
            if (!isToday && !compact) ...[
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => onSelectDate(todayDate),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Text(
                    'Return to today',
                    style: TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: p.inkMuted,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(width: 8),
            _solarIndexButton(p, label: compact ? 'Orbit' : 'Solar Index'),
          ],
        ),
      ),
    );
  }

  Widget _validDayLink(V5ColorPalette p, DateTime d) {
    if (d.isBefore(firstApodDate) || d.isAfter(todayDate)) return const SizedBox.shrink();
    final isToday = _isSameDay(d, todayDate);
    return GestureDetector(
      onTap: () => onSelectDate(d),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        child: Text(
          isToday ? 'Today' : '${d.day}',
          style: TextStyle(
            fontFamily: 'Geist',
            fontSize: 12.5,
            fontWeight: isToday ? FontWeight.w600 : FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: p.inkSubtle,
          ),
        ),
      ),
    );
  }

  Widget _buildC3VisualHistory() {
    final p = palette;
    final visible = compact ? windowDays.take(4).toList() : windowDays.take(7).toList();
    return Container(
      padding: EdgeInsets.all(compact ? 8 : 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                for (final item in visible) ...[
                  Expanded(child: _historyThumb(p, item)),
                  if (item != visible.last) SizedBox(width: compact ? 6 : 8),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          _solarIndexButton(p, label: compact ? 'All' : 'Calendar'),
        ],
      ),
    );
  }

  Widget _historyThumb(V5ColorPalette p, TemporalDayItem item) {
    final sel = _isSameDay(item.date, selectedDate);
    return GestureDetector(
      onTap: () => onSelectDate(item.date),
      child: Container(
        height: compact ? 52 : 56,
        decoration: BoxDecoration(
          color: const Color(0xFF0A0D14),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: sel ? p.accent : p.border, width: sel ? 1.6 : 1.0),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (item.thumbnail != null)
              Opacity(
                opacity: sel ? 1.0 : 0.78,
                child: Image(image: item.thumbnail!, fit: BoxFit.cover),
              )
            else
              Center(
                child: Text(
                  DateFormat('d').format(item.date),
                  style: const TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 13,
                    color: Colors.white54,
                  ),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withValues(alpha: 0.72)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 6,
              right: 6,
              bottom: 5,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('d MMM').format(item.date),
                    style: const TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (item.isVideo)
                    const V5Glyph(V5GlyphKind.play, size: 10, color: Colors.white),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildC4Minimalism() {
    final p = palette;
    final isToday = _isSameDay(selectedDate, todayDate);
    final canNext = !selectedDate.add(const Duration(days: 1)).isAfter(todayDate);

    return Row(
      children: [
        _stepBtn(
          p,
          isPrev: true,
          onTap: () => onSelectDate(selectedDate.subtract(const Duration(days: 1))),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onOpenFullCalendar,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Text(
              DateFormat(compact ? 'MMM d, yyyy' : 'MMMM d, yyyy').format(selectedDate),
              style: TextStyle(
                fontFamily: 'Geist',
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _stepBtn(
          p,
          isPrev: false,
          enabled: canNext,
          onTap: canNext ? () => onSelectDate(selectedDate.add(const Duration(days: 1))) : null,
        ),
        const Spacer(),
        if (!isToday) ...[
          GestureDetector(
            onTap: () => onSelectDate(todayDate),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10, vertical: 8),
              child: Text(
                compact ? 'Today' : 'Return to today',
                style: TextStyle(
                  fontFamily: 'Geist',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: p.inkMuted,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
        _solarIndexButton(p, label: compact ? 'Orbit' : 'Solar Index'),
      ],
    );
  }

  Widget _stepBtn(
    V5ColorPalette p, {
    required bool isPrev,
    bool enabled = true,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.35,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.border),
          ),
          child: Center(
            child: Transform.rotate(
              angle: isPrev ? 0 : math.pi,
              child: V5Glyph(V5GlyphKind.chevronLeft, size: 15, color: p.ink),
            ),
          ),
        ),
      ),
    );
  }

  Widget _solarIndexButton(V5ColorPalette p, {required String label}) {
    return GestureDetector(
      onTap: onOpenSolarIndex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.borderStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            V5Glyph(V5GlyphKind.solarOrbit, size: 15, color: p.accent),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Geist',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: p.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Direction-aware solver resolving intersection ambiguity on the figure-8
/// Analemma curve (§11): combines spatial proximity with normalized temporal
/// progression distance so scrubbing through the crossing maintains branch continuity.
double solveAnalemmaDragProgress(
  Offset localPointer,
  Size canvasSize,
  double currentProgress,
) {
  final pts = SolarTrajectory.points;
  final n = pts.length;
  var bestIndex = 0;
  var bestScore = double.infinity;

  final diag = math.max(1.0, canvasSize.longestSide);
  final sx = canvasSize.width / SolarTrajectory.boxSize;
  final sy = canvasSize.height / SolarTrajectory.boxSize;

  for (var i = 0; i < n; i++) {
    final p = Offset(pts[i].dx * sx, pts[i].dy * sy);
    final spatialNorm = (p - localPointer).distance / diag;
    final candProgress = i / n;
    final rawDiff = (candProgress - currentProgress).abs();
    final circularDiff = math.min(rawDiff, 1.0 - rawDiff);

    final continuityPenalty = circularDiff > 0.24 ? circularDiff * 0.65 : circularDiff * 0.14;
    final score = spatialNorm + continuityPenalty;
    if (score < bestScore) {
      bestScore = score;
      bestIndex = i;
    }
  }
  return bestIndex / n;
}

/// Flagship V5 Solar Index V2 (R6 Refined):
/// - Matte coordinate plane with Declination / Equation-of-Time hairlines (zero hard-clipped gradients)
/// - Full `1995..today` interactive scrollable year rail
/// - Seasonal Equinox/Solstice anchors plotted directly on the Analemma curve
/// - Bright visible nodes for verified cached observations along the orbit
/// - Polarity-safe uncropped `16:10` observation preview & unified `"Open observation"` CTA
class R4SolarIndexV5View extends StatefulWidget {
  final V5ColorPalette palette;
  final DateTime initialDate;
  final DateTime todayDate;
  final Set<String> exploredIsoDates;
  final Map<String, TemporalDayItem> cachedCatalog;
  final ValueChanged<DateTime> onCommitDate;
  final bool compact;

  const R4SolarIndexV5View({
    super.key,
    required this.palette,
    required this.initialDate,
    required this.todayDate,
    required this.exploredIsoDates,
    required this.cachedCatalog,
    required this.onCommitDate,
    this.compact = false,
  });

  @override
  State<R4SolarIndexV5View> createState() => _R4SolarIndexV5ViewState();
}

class _R4SolarIndexV5ViewState extends State<R4SolarIndexV5View> {
  late DateTime _selected;
  late double _progress;

  @override
  void initState() {
    super.initState();
    _selected = _clampArchive(widget.initialDate);
    _progress = SolarTrajectory.progressForDate(_selected);
  }

  DateTime _clampArchive(DateTime d) {
    if (d.isBefore(firstApodDate)) return firstApodDate;
    if (d.isAfter(widget.todayDate)) return widget.todayDate;
    return d;
  }

  int _daysInYear(int year) =>
      DateTime(year + 1, 1, 1).difference(DateTime(year, 1, 1)).inDays;

  void _setProgress(double nextProgress) {
    final totalDays = _daysInYear(_selected.year);
    final idx = (nextProgress.clamp(0.0, 0.999999) * totalDays).round().clamp(0, totalDays - 1);
    final candidate = _clampArchive(DateTime(_selected.year, 1, 1).add(Duration(days: idx)));
    setState(() {
      _selected = candidate;
      _progress = SolarTrajectory.progressForDate(candidate);
    });
  }

  void _stepYear(int year) {
    final clampedYear = year.clamp(firstApodDate.year, widget.todayDate.year);
    final maxDay = DateTime(clampedYear, _selected.month + 1, 0).day;
    final candidate = _clampArchive(
      DateTime(clampedYear, _selected.month, math.min(_selected.day, maxDay)),
    );
    setState(() {
      _selected = candidate;
      _progress = SolarTrajectory.progressForDate(candidate);
    });
  }

  void _stepDays(int delta) {
    final next = _clampArchive(_selected.add(Duration(days: delta)));
    setState(() {
      _selected = next;
      _progress = SolarTrajectory.progressForDate(next);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final iso = DateFormat('yyyy-MM-dd').format(_selected);
    final preview = widget.cachedCatalog[iso];
    final dayOfYear = _selected.difference(DateTime(_selected.year, 1, 1)).inDays + 1;
    final totalDays = _daysInYear(_selected.year);
    final exploredInYear = widget.exploredIsoDates
        .where((d) => d.startsWith('${_selected.year}-'))
        .length;

    final canvasWidget = _buildInteractiveAnalemmaCanvas(p, exploredInYear);
    final inspectorWidget = _buildInspectorPanel(
      p,
      iso: iso,
      preview: preview,
      dayOfYear: dayOfYear,
      totalDays: totalDays,
    );

    return Focus(
      autofocus: false,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent) {
          final shift = HardwareKeyboard.instance.isShiftPressed;
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            _stepDays(shift ? -7 : -1);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            _stepDays(shift ? 7 : 1);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Container(
        decoration: BoxDecoration(
          color: p.canvasBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        padding: EdgeInsets.all(widget.compact ? 16 : 26),
        child: widget.compact
            ? SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeaderRow(p),
                    const SizedBox(height: 12),
                    SizedBox(height: 230, child: canvasWidget),
                    const SizedBox(height: 12),
                    inspectorWidget,
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeaderRow(p),
                  const SizedBox(height: 18),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 7, child: canvasWidget),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: inspectorWidget),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildHeaderRow(V5ColorPalette p) {
    final allYears = [
      for (var y = widget.todayDate.year; y >= firstApodDate.year; y--) y,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SOLAR INDEX · SCHEMATIC ANNUAL ORBIT',
                    style: TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.7,
                      color: p.accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Explore the archive by orbital season',
                    style: TextStyle(
                      fontFamily: 'Geist',
                      fontSize: widget.compact ? 18 : 22,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.5,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Complete scrollable 1995..today year selector strip (no arbitrary gap years)
        SizedBox(
          height: 32,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: allYears.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final y = allYears[idx];
              final sel = y == _selected.year;
              return GestureDetector(
                onTap: () => _stepYear(y),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? p.accentSoft : p.surface,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: sel ? p.borderStrong : p.border),
                  ),
                  child: Text(
                    '$y',
                    style: TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 12,
                      fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: sel ? p.ink : p.inkSubtle,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInteractiveAnalemmaCanvas(V5ColorPalette p, int exploredInYear) {
    final exploredProgress = <double>[];
    for (final iso in widget.exploredIsoDates) {
      final parsed = DateTime.tryParse(iso);
      if (parsed != null && parsed.year == _selected.year) {
        exploredProgress.add(SolarTrajectory.progressForDate(parsed));
      }
    }

    final seasonAnchors = <(String, double)>[
      ('Jun Solstice', SolarTrajectory.progressForDate(DateTime(_selected.year, 6, 21))),
      ('Sep Equinox', SolarTrajectory.progressForDate(DateTime(_selected.year, 9, 22))),
      ('Dec Solstice', SolarTrajectory.progressForDate(DateTime(_selected.year, 12, 21))),
      ('Mar Equinox', SolarTrajectory.progressForDate(DateTime(_selected.year, 3, 20))),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanUpdate: (details) => _setProgress(
              solveAnalemmaDragProgress(details.localPosition, canvasSize, _progress),
            ),
            onTapDown: (details) => _setProgress(
              solveAnalemmaDragProgress(details.localPosition, canvasSize, _progress),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _R4AnalemmaCanvasPainter(
                    palette: p,
                    progress: _progress,
                    exploredProgress: exploredProgress,
                    seasonAnchors: seasonAnchors,
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 12,
                  right: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          widget.compact
                              ? 'Drag orbit'
                              : 'Drag along curve · Schematic Declination & Equation of Time model',
                          style: TextStyle(
                            fontFamily: 'Geist',
                            fontSize: 11.5,
                            color: p.inkSubtle,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.compact
                            ? '$exploredInYear cached'
                            : '$exploredInYear cached plates in ${_selected.year}',
                        style: TextStyle(
                          fontFamily: 'Geist',
                          fontSize: 11.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: p.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInspectorPanel(
    V5ColorPalette p, {
    required String iso,
    required TemporalDayItem? preview,
    required int dayOfYear,
    required int totalDays,
  }) {
    final isDark = p.brightness == Brightness.dark;
    final pctYear = ((dayOfYear / totalDays) * 100).round();
    final anchors = [
      ('March Equinox', DateTime(_selected.year, 3, 20)),
      ('June Solstice', DateTime(_selected.year, 6, 21)),
      ('September Equinox', DateTime(_selected.year, 9, 22)),
      ('December Solstice', DateTime(_selected.year, 12, 21)),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                DateFormat('MMMM d, yyyy').format(_selected),
                style: TextStyle(
                  fontFamily: 'Geist',
                  fontSize: widget.compact ? 19 : 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                  color: p.ink,
                ),
              ),
              Text(
                'Day $dayOfYear / $totalDays · $pctYear% of year',
                style: TextStyle(
                  fontFamily: 'Geist',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: p.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Polarity-honest preview container with uncropped plate framing
          Container(
            decoration: BoxDecoration(
              color: p.elevated,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: SizedBox(
                    height: 148,
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: Container(
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF07090F) : const Color(0xFF0A0D14),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: preview?.thumbnail != null
                            ? Image(image: preview!.thumbnail!, fit: BoxFit.contain)
                            : Center(
                                child: Text(
                                  'Archival observation · $iso',
                                  style: const TextStyle(
                                    fontFamily: 'Geist',
                                    fontSize: 12,
                                    color: Colors.white60,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  iso,
                  style: TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 11.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: p.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  preview?.title ?? 'Open APOD observation for $iso',
                  style: TextStyle(
                    fontFamily: 'Geist',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: p.ink,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'ORBITAL ANCHORS',
            style: TextStyle(
              fontFamily: 'Geist',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: p.inkSubtle,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (label, date) in anchors)
                GestureDetector(
                  onTap: () {
                    final clamped = _clampArchive(date);
                    setState(() {
                      _selected = clamped;
                      _progress = SolarTrajectory.progressForDate(clamped);
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: p.elevated,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Geist',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: p.inkMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (!widget.compact) const Spacer(),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => widget.onCommitDate(_selected),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: isDark ? p.ink : p.accent,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Open observation · ${DateFormat('MMM d').format(_selected)}',
                    style: TextStyle(
                      fontFamily: 'Geist',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? p.canvasBg : p.accentInk,
                    ),
                  ),
                  const SizedBox(width: 8),
                  V5Glyph(
                    V5GlyphKind.arrowRight,
                    size: 16,
                    color: isDark ? p.canvasBg : p.accentInk,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _R4AnalemmaCanvasPainter extends CustomPainter {
  final V5ColorPalette palette;
  final double progress;
  final List<double> exploredProgress;
  final List<(String, double)> seasonAnchors;

  const _R4AnalemmaCanvasPainter({
    required this.palette,
    required this.progress,
    required this.exploredProgress,
    required this.seasonAnchors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final squareSide = math.min(size.width, size.height) * 0.84;
    final box = Size.square(squareSide);
    final dx = (size.width - squareSide) * 0.5;
    final dy = (size.height - squareSide) * 0.44;

    canvas.save();
    canvas.translate(dx, dy);

    // Subtle scientific coordinate hairlines (Declination equator + Meridian)
    final gridPaint = Paint()
      ..color = palette.border
      ..strokeWidth = 1.0;
    final cx = SolarTrajectory.crossingCenter.dx * box.width / 100.0;
    final eqY = box.height * 0.50;
    canvas.drawLine(Offset(cx, 8), Offset(cx, box.height - 8), gridPaint);
    canvas.drawLine(Offset(14, eqY), Offset(box.width - 14, eqY), gridPaint);

    // Orbital figure-8 curve
    final trackPath = SolarTrajectory.buildPath(box);
    canvas.drawPath(
      trackPath,
      Paint()
        ..color = palette.inkSubtle.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Season equinox/solstice anchor nodes + labels on curve
    for (final (label, pFrac) in seasonAnchors) {
      final pt = SolarTrajectory.pointAtProgress(pFrac, box);
      canvas.drawCircle(
        pt,
        3.2,
        Paint()..color = palette.inkMuted.withValues(alpha: 0.55),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: 'Geist',
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: palette.inkSubtle,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      final alignRight = pt.dx >= cx;
      tp.paint(
        canvas,
        Offset(alignRight ? pt.dx + 8 : pt.dx - tp.width - 8, pt.dy - tp.height / 2),
      );
    }

    // Verified cached observations visibly plotted along curve
    for (final ep in exploredProgress) {
      final pt = SolarTrajectory.pointAtProgress(ep, box);
      canvas.drawCircle(pt, 6.8, Paint()..color = palette.accent.withValues(alpha: 0.25));
      canvas.drawCircle(pt, 3.6, Paint()..color = palette.ink);
    }

    // Active solar position + outer ring
    final activePt = SolarTrajectory.pointAtProgress(progress, box);
    canvas.drawCircle(activePt, 16, Paint()..color = palette.accent.withValues(alpha: 0.22));
    canvas.drawCircle(activePt, 7.6, Paint()..color = palette.surface);
    canvas.drawCircle(activePt, 5.4, Paint()..color = palette.accent);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _R4AnalemmaCanvasPainter old) =>
      old.progress != progress || old.palette != palette;
}
