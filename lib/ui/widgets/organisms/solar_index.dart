import 'dart:math' show max, min;
import 'dart:ui' as ui show TextDirection;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:nasa_apod/data/apod_cache.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/utils/apod_dates.dart';

/// Opens the flagship interactive Solar Index explorer plotting the schematic
/// annual analemma trajectory, cardinal seasonal horizons, full 1995–present
/// year selector, direction-aware curve scrubbing, and real cached plate previews.
Future<DateTime?> showSolarIndex(
  BuildContext context, {
  required DateTime selectedDate,
  VoidCallback? onOpenCalendar,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.62),
    constraints: const BoxConstraints(maxWidth: 940),
    builder: (_) => _SolarIndexSheet(
      selectedDate: selectedDate,
      onOpenCalendar: onOpenCalendar,
    ),
  );
}

class _SolarIndexSheet extends StatefulWidget {
  final DateTime selectedDate;
  final VoidCallback? onOpenCalendar;

  const _SolarIndexSheet({
    required this.selectedDate,
    this.onOpenCalendar,
  });

  @override
  State<_SolarIndexSheet> createState() => _SolarIndexSheetState();
}

class _SolarIndexSheetState extends State<_SolarIndexSheet> {
  late final DateTime _today = DateTime.parse(todayIso());
  late DateTime _selected;
  late double _progress;

  @override
  void initState() {
    super.initState();
    _selected = _clampArchive(widget.selectedDate);
    _progress = SolarTrajectory.progressForDate(_selected);
  }

  DateTime _clampArchive(DateTime d) {
    final clean = DateTime(d.year, d.month, d.day);
    if (clean.isBefore(firstApodDate)) return firstApodDate;
    if (clean.isAfter(_today)) return _today;
    return clean;
  }

  int _daysInYear(int year) =>
      DateTime(year + 1, 1, 1).difference(DateTime(year, 1, 1)).inDays;

  void _updateFromProgress(double p) {
    final totalDays = _daysInYear(_selected.year);
    final idx = (p.clamp(0.0, 0.999999) * totalDays).round().clamp(0, totalDays - 1);
    final next = _clampArchive(DateTime(_selected.year, 1, 1).add(Duration(days: idx)));
    setState(() {
      _selected = next;
      _progress = SolarTrajectory.progressForDate(next);
    });
  }

  void _selectYear(int year) {
    HapticFeedback.selectionClick();
    final clampedYear = year.clamp(firstApodDate.year, _today.year);
    final maxDay = DateTime(clampedYear, _selected.month + 1, 0).day;
    final next = _clampArchive(
      DateTime(clampedYear, _selected.month, min(_selected.day, maxDay)),
    );
    setState(() {
      _selected = next;
      _progress = SolarTrajectory.progressForDate(next);
    });
  }

  void _stepDays(int delta) {
    HapticFeedback.selectionClick();
    final next = _clampArchive(_selected.add(Duration(days: delta)));
    setState(() {
      _selected = next;
      _progress = SolarTrajectory.progressForDate(next);
    });
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final isEs = Localizations.localeOf(context).languageCode == 'es';
    final locale = Localizations.localeOf(context).languageCode;
    final dark = tokens.brightness == Brightness.dark;

    final startOfYear = DateTime(_selected.year, 1, 1);
    final daysInYear = _daysInYear(_selected.year);
    final dayNumber = _selected.difference(startOfYear).inDays + 1;
    final pct = (_progress * 100).round();

    final exploredDates = ApodCache.instance.cachedDates;
    final iso = DateFormat('yyyy-MM-dd').format(_selected);
    final cachedDay = ApodCache.instance.get(iso);
    final allYears = [for (var y = _today.year; y >= firstApodDate.year; y--) y];

    final milestones = <({String label, DateTime date})>[
      (label: isEs ? 'Equinoccio Mar' : 'Mar Equinox', date: _clampArchive(DateTime(_selected.year, 3, 20))),
      (label: isEs ? 'Solsticio Jun' : 'Jun Solstice', date: _clampArchive(DateTime(_selected.year, 6, 21))),
      (label: isEs ? 'Equinoccio Sep' : 'Sep Equinox', date: _clampArchive(DateTime(_selected.year, 9, 22))),
      (label: isEs ? 'Solsticio Dic' : 'Dec Solstice', date: _clampArchive(DateTime(_selected.year, 12, 21))),
    ];

    Widget milestoneBtn(({String label, DateTime date}) m) {
      final isActive = _selected.year == m.date.year &&
          _selected.month == m.date.month &&
          _selected.day == m.date.day;
      return OutlinedButton(
        onPressed: () {
          HapticFeedback.selectionClick();
          Navigator.of(context).pop(m.date);
        },
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          backgroundColor: isActive ? tokens.actionSubtle : Colors.transparent,
          foregroundColor: isActive ? tokens.onActionSubtle : tokens.text,
          side: BorderSide(
            color: isActive ? tokens.accentLabel : tokens.border,
          ),
        ),
        child: Text(
          m.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: AppTheme.fontUI,
            fontSize: 12,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      );
    }

    final isWide = MediaQuery.of(context).size.width >= 680;
    final canvasSize = isWide ? 320.0 : 212.0;

    final diagram = LayoutBuilder(
      builder: (context, _) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _updateFromProgress(
          SolarTrajectory.solveDragProgress(
            d.localPosition,
            Size.square(canvasSize),
            _progress,
          ),
        ),
        onPanUpdate: (d) => _updateFromProgress(
          SolarTrajectory.solveDragProgress(
            d.localPosition,
            Size.square(canvasSize),
            _progress,
          ),
        ),
        child: SolarIndexCanvas(
          size: canvasSize,
          selectedDate: _selected,
          todayDate: _today,
          exploredDates: exploredDates,
        ),
      ),
    );

    final hasCachedImage = cachedDay != null && (cachedDay['url'] as String? ?? '').isNotEmpty;
    final previewBox = Container(
      decoration: BoxDecoration(
        color: tokens.surfaceRaised,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: tokens.border),
      ),
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 64,
            decoration: BoxDecoration(
              color: hasCachedImage ? const Color(0xFF07090E) : tokens.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusHero),
              border: hasCachedImage ? null : Border.all(color: tokens.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasCachedImage
                ? ApodImage(
                    url: cachedDay['url'] as String,
                    thumbnailUrl: cachedDay['thumbnail_url'] as String?,
                    isVideo: cachedDay['media_type'] == 'video',
                    fit: BoxFit.contain,
                    background: const Color(0xFF07090E),
                    thumbnail: true,
                  )
                : Center(
                    child: AppIconGlyph(
                      AppGlyph.solarOrbit,
                      size: 18,
                      color: tokens.textSubtle,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  iso,
                  style: TextStyle(
                    fontFamily: AppTheme.fontUI,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    fontFeatures: AppTheme.tabular,
                    color: tokens.accentLabel,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  cachedDay != null && (cachedDay['title'] as String? ?? '').isNotEmpty
                      ? cachedDay['title'] as String
                      : (isEs ? 'Abrir observación de $iso' : 'Open APOD observation for $iso'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(color: tokens.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final stats = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _StatRow(
          label: isEs ? 'Fecha seleccionada' : 'Selected date',
          value: DateFormat.yMMMd(locale).format(_selected),
        ),
        const SizedBox(height: 8),
        _StatRow(
          label: isEs ? 'Día del ciclo' : 'Day of year',
          value: '$dayNumber / $daysInYear · $pct%',
        ),
        const SizedBox(height: 8),
        _StatRow(
          label: isEs ? 'En caché local' : 'Cached archive',
          value: '${exploredDates.length} ${isEs ? 'días' : 'days'}',
        ),
        const SizedBox(height: 12),
        previewBox,
        const SizedBox(height: 14),
        Text(
          isEs ? 'Referencias estacionales' : 'Orbital anchors',
          style: TextStyle(
            fontFamily: AppTheme.fontUI,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: tokens.textSubtle,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: milestoneBtn(milestones[0])),
            const SizedBox(width: 8),
            Expanded(child: milestoneBtn(milestones[1])),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: milestoneBtn(milestones[2])),
            const SizedBox(width: 8),
            Expanded(child: milestoneBtn(milestones[3])),
          ],
        ),
      ],
    );

    return Focus(
      autofocus: true,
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
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.radiusSheet)),
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(top: BorderSide(color: tokens.border)),
            ),
            padding: EdgeInsets.fromLTRB(
              isWide ? 28 : 18,
              12,
              isWide ? 28 : 18,
              16 + MediaQuery.of(context).padding.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEs
                                ? 'Órbita solar anual · Archivo'
                                : 'Annual Solar Orbit · Archive',
                            style: TextStyle(
                              fontFamily: AppTheme.fontUI,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: tokens.accentLabel,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isEs ? 'Índice Solar' : 'Solar Index',
                            style: theme.textTheme.headlineMedium,
                          ),
                        ],
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(8, -8),
                      child: IconButton(
                        tooltip: i10n.close,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  isEs
                      ? 'Arrastra sobre el analema o elige un año (1995–${_today.year}). Los puntos iluminados marcan días guardados en caché local.'
                      : 'Drag along the analemma or select any year (1995–${_today.year}). Highlighted nodes mark observations cached locally.',
                  style: theme.textTheme.bodySmall?.copyWith(color: tokens.textMuted),
                ),
                const SizedBox(height: 12),
                // Complete 1995–today year rail with soft right-edge fade
                SizedBox(
                  height: 32,
                  child: ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      stops: [0.0, 0.90, 1.0],
                      colors: [Colors.white, Colors.white, Colors.transparent],
                    ).createShader(bounds),
                    blendMode: BlendMode.dstIn,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(right: 20),
                      itemCount: allYears.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (_, idx) {
                        final y = allYears[idx];
                        final sel = y == _selected.year;
                        return GestureDetector(
                          onTap: () => _selectYear(y),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: sel ? tokens.actionSubtle : tokens.background,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: sel ? tokens.accentLabel : tokens.border,
                              ),
                            ),
                            child: Text(
                              '$y',
                              style: TextStyle(
                                fontFamily: AppTheme.fontUI,
                                fontSize: 12,
                                fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                                fontFeatures: AppTheme.tabular,
                                color: sel ? tokens.text : tokens.textSubtle,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: SingleChildScrollView(
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: dark ? tokens.background : tokens.surfaceRaised,
                                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                                  border: Border.all(color: tokens.border),
                                ),
                                child: diagram,
                              ),
                              const SizedBox(width: 24),
                              Expanded(child: stats),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: dark ? tokens.background : tokens.surfaceRaised,
                                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                                    border: Border.all(color: tokens.border),
                                  ),
                                  child: diagram,
                                ),
                              ),
                              const SizedBox(height: 14),
                              stats,
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                Divider(color: tokens.border, height: 1),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    if (widget.onOpenCalendar != null)
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onOpenCalendar!();
                        },
                        icon: AppIconGlyph(AppGlyph.calendarGrid, size: 15, color: tokens.accentLabel),
                        label: Text(i10n.chooseDate),
                      )
                    else
                      const SizedBox.shrink(),
                    FilledButton.icon(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).pop(_selected);
                      },
                      icon: AppIconGlyph(AppGlyph.arrowRight, size: 15, color: tokens.onAction),
                      label: Text('${i10n.openObservation} · ${DateFormat.MMMd(locale).format(_selected)}'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  const _StatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTheme.monoStyle(context, size: 10.5, color: tokens.textSubtle)),
        Text(value, style: AppTheme.monoStyle(context, size: 12, color: tokens.text, weight: FontWeight.w600)),
      ],
    );
  }
}

/// Interactive canvas plotting the schematic annual Analemma path, Declination
/// & Meridian axes, equinox/solstice labels, and visible cached observations.
class SolarIndexCanvas extends StatelessWidget {
  final double size;
  final DateTime selectedDate;
  final DateTime todayDate;
  final List<String> exploredDates;

  const SolarIndexCanvas({
    super.key,
    required this.size,
    required this.selectedDate,
    required this.todayDate,
    required this.exploredDates,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    return Semantics(
      image: true,
      label: 'Solar Index schematic annual analemma trajectory',
      child: CustomPaint(
        size: Size.square(size),
        painter: _SolarIndexPainter(
          selectedDate: selectedDate,
          todayDate: todayDate,
          exploredDates: exploredDates,
          trackColor: dark
              ? tokens.textSubtle.withValues(alpha: 0.65)
              : tokens.text.withValues(alpha: 0.52),
          axisColor: tokens.border,
          solarColor: tokens.accentLabel,
          dotInk: tokens.text,
          mutedInk: tokens.textSubtle,
        ),
      ),
    );
  }
}

class _SolarIndexPainter extends CustomPainter {
  final DateTime selectedDate;
  final DateTime todayDate;
  final List<String> exploredDates;
  final Color trackColor;
  final Color axisColor;
  final Color solarColor;
  final Color dotInk;
  final Color mutedInk;

  const _SolarIndexPainter({
    required this.selectedDate,
    required this.todayDate,
    required this.exploredDates,
    required this.trackColor,
    required this.axisColor,
    required this.solarColor,
    required this.dotInk,
    required this.mutedInk,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = min(size.width, size.height);
    final sq = Size.square(s);
    final cross = SolarTrajectory.crossingCenter;
    final crossScaled = Offset(
      cross.dx * s / SolarTrajectory.boxSize,
      s * 0.50,
    );

    // Coordinate axes (Meridian + Celestial Equator)
    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;
    canvas.drawLine(Offset(crossScaled.dx, 6), Offset(crossScaled.dx, s - 6), axisPaint);
    canvas.drawLine(Offset(6, crossScaled.dy), Offset(s - 6, crossScaled.dy), axisPaint);

    // Full annual analemma trace
    final path = SolarTrajectory.buildPath(sq);
    canvas.drawPath(
      path,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.6, s * 0.01),
    );

    final selPt = SolarTrajectory.pointAtProgress(SolarTrajectory.progressForDate(selectedDate), sq);
    final todayPt = SolarTrajectory.pointAtProgress(SolarTrajectory.progressForDate(todayDate), sq);
    final minCacheSpacing = max(6.0, s * 0.028);
    final minSelClearance = max(11.0, s * 0.052);

    // Real cached/explored days along the cycle (avoid colliding with selected or today dot)
    final placedCachePts = <Offset>[];
    for (final iso in exploredDates.take(160)) {
      final d = DateTime.tryParse(iso);
      if (d == null) continue;
      final pt = SolarTrajectory.pointAtProgress(SolarTrajectory.progressForDate(d), sq);
      if ((pt - selPt).distance < minSelClearance) continue;
      if ((pt - todayPt).distance < minSelClearance) continue;
      if (placedCachePts.any((prev) => (prev - pt).distance < minCacheSpacing)) continue;
      placedCachePts.add(pt);
      canvas.drawCircle(pt, max(4.2, s * 0.02), Paint()..color = solarColor.withValues(alpha: 0.25));
      canvas.drawCircle(pt, max(2.2, s * 0.011), Paint()..color = dotInk);
    }

    // Equinox & solstice reference markers + non-colliding seasonal labels
    final refDates = [
      (DateTime(selectedDate.year, 3, 20), 'Mar Eq', 0),
      (DateTime(selectedDate.year, 6, 21), 'Jun Sol', 1),
      (DateTime(selectedDate.year, 9, 22), 'Sep Eq', 2),
      (DateTime(selectedDate.year, 12, 21), 'Dec Sol', 3),
    ];
    for (final (dt, lbl, kind) in refDates) {
      final pt = SolarTrajectory.pointAtProgress(SolarTrajectory.progressForDate(dt), sq);
      if ((pt - selPt).distance >= minSelClearance &&
          (pt - todayPt).distance >= minSelClearance) {
        canvas.drawCircle(
          pt,
          max(2.6, s * 0.013),
          Paint()..color = mutedInk.withValues(alpha: 0.8),
        );
      }
      if (s >= 200) {
        final tp = TextPainter(
          text: TextSpan(
            text: lbl,
            style: TextStyle(
              fontFamily: AppTheme.fontUI,
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: mutedInk,
            ),
          ),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        final Offset pos = switch (kind) {
          1 => Offset(pt.dx + 12, pt.dy - tp.height - 2), // Jun Sol: upper right off halo & curve
          3 => Offset(pt.dx - tp.width / 2, pt.dy + 9), // Dec Sol: cleanly below bottom curve
          0 => Offset(pt.dx - tp.width - 10, pt.dy - tp.height - 5), // Mar Eq: left & above equator
          _ => Offset(pt.dx + 10, pt.dy + 5), // Sep Eq: right & below equator
        };
        tp.paint(
          canvas,
          Offset(
            pos.dx.clamp(4.0, s - tp.width - 4.0),
            pos.dy.clamp(4.0, s - tp.height - 4.0),
          ),
        );
      }
    }

    // Subtle today ring when distinct from selected date
    if ((todayPt - selPt).distance >= minSelClearance) {
      canvas.drawCircle(
        todayPt,
        max(4.4, s * 0.022),
        Paint()
          ..color = dotInk.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25,
      );
    }

    // Selected Solar Coordinate point + outer halo
    canvas.drawCircle(
      selPt,
      max(10.0, s * 0.05),
      Paint()..color = solarColor.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      selPt,
      max(4.8, s * 0.025),
      Paint()..color = solarColor,
    );
  }

  @override
  bool shouldRepaint(_SolarIndexPainter old) =>
      old.selectedDate != selectedDate ||
      old.todayDate != todayDate ||
      old.exploredDates.length != exploredDates.length ||
      old.solarColor != solarColor;
}
