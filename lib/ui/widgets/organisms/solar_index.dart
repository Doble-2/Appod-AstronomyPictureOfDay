import 'dart:math' show max, min;
import 'dart:ui' as ui show TextDirection;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:nasa_apod/data/apod_cache.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';
import 'package:nasa_apod/ui/theme/app_motion.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/utils/apod_dates.dart';

/// Opens the flagship interactive Solar Index explorer plotting the schematic
/// annual analemma trajectory, celestial declination arcs, full 1995–present
/// hairline year timeline, direction-aware curve scrubbing, and cached previews.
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
    barrierColor: Colors.black.withValues(alpha: 0.66),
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
  late final ScrollController _yearScrollController = ScrollController();
  late DateTime _selected;
  late double _progress;

  @override
  void initState() {
    super.initState();
    _selected = _clampArchive(widget.selectedDate);
    _progress = SolarTrajectory.progressForDate(_selected);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollToYear(_selected.year, animate: false);
    });
  }

  @override
  void dispose() {
    _yearScrollController.dispose();
    super.dispose();
  }

  void _scrollToYear(int year, {bool animate = true}) {
    if (!_yearScrollController.hasClients) return;
    final pos = _yearScrollController.position;
    final idx = (_today.year - year).clamp(0, _today.year - firstApodDate.year);
    const approxExtent = 60.0;
    final itemStart = idx * approxExtent;
    final itemEnd = itemStart + 56.0;
    if (itemStart >= pos.pixels && itemEnd <= pos.pixels + pos.viewportDimension) {
      return;
    }
    final target = (itemStart - pos.viewportDimension / 2 + 28.0)
        .clamp(pos.minScrollExtent, pos.maxScrollExtent);
    if (!animate || reduceMotion(context)) {
      _yearScrollController.jumpTo(target);
    } else {
      _yearScrollController.animateTo(
        target,
        duration: AppMotion.control,
        curve: AppMotion.orbitalCurve,
      );
    }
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
    _scrollToYear(next.year);
  }

  void _stepDays(int delta) {
    HapticFeedback.selectionClick();
    final prevYear = _selected.year;
    final next = _clampArchive(_selected.add(Duration(days: delta)));
    setState(() {
      _selected = next;
      _progress = SolarTrajectory.progressForDate(next);
    });
    if (next.year != prevYear) {
      _scrollToYear(next.year);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final isEs = locale == 'es';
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
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          foregroundColor: isActive ? tokens.onActionSubtle : tokens.text,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          ),
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return tokens.surfaceRaised.withValues(alpha: 0.90);
            }
            if (states.contains(WidgetState.hovered)) {
              return isActive
                  ? tokens.actionSubtle
                  : tokens.surfaceRaised.withValues(alpha: 0.65);
            }
            return isActive ? tokens.actionSubtle : Colors.transparent;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return BorderSide(color: tokens.focus, width: 1.5);
            }
            if (states.contains(WidgetState.hovered)) {
              return BorderSide(
                color: isActive ? tokens.accentLabel : tokens.hairlineHi,
              );
            }
            return BorderSide(
              color: isActive ? tokens.accentLabel : tokens.border,
            );
          }),
        ),
        child: Text(
          m.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.monoStyle(
            context,
            size: 11,
            weight: isActive ? FontWeight.w600 : FontWeight.w500,
            letterSpacing: 0.35,
            color: isActive ? tokens.onActionSubtle : tokens.text,
          ),
        ),
      );
    }

    final media = MediaQuery.of(context);
    final viewSize = media.size;
    final viewH = viewSize.height;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isWide = viewSize.width >= 680 && viewH >= 560;
    final compactHeight = viewH < 520;
    final canvasSize = isWide
        ? (viewH - 340).clamp(152.0, 300.0)
        : (viewH * 0.22).clamp(152.0, 196.0);
    final yearRailHeight = max(44.0, 26.0 * textScale);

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
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: SolarIndexCanvas(
            size: canvasSize,
            selectedDate: _selected,
            todayDate: _today,
            exploredDates: exploredDates,
          ),
        ),
      ),
    );

    final hasCachedImage = cachedDay != null && (cachedDay['url'] as String? ?? '').isNotEmpty;
    final cachedTitle = cachedDay != null ? (cachedDay['title'] as String? ?? '') : '';
    final previewBox = _SolarPreviewCard(
      iso: iso,
      title: cachedTitle.isNotEmpty
          ? cachedTitle
          : (isEs
              ? 'Observación disponible en el archivo'
              : 'Archival observation available'),
      imageUrl: hasCachedImage ? cachedDay['url'] as String : null,
      thumbnailUrl: hasCachedImage ? cachedDay['thumbnail_url'] as String? : null,
      isVideo: cachedDay?['media_type'] == 'video',
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).pop(_selected);
      },
    );

    final stats = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _StatRow(
          label: isEs ? 'FECHA SELECCIONADA' : 'SELECTED DATE',
          value: DateFormat.yMMMd(locale).format(_selected),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: isWide ? 7 : 5),
          child: Divider(color: tokens.border, height: 1),
        ),
        _StatRow(
          label: isEs ? 'DÍA DEL CICLO' : 'DAY OF YEAR',
          value: '$dayNumber / $daysInYear · $pct%',
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: isWide ? 7 : 5),
          child: Divider(color: tokens.border, height: 1),
        ),
        _StatRow(
          label: isEs ? 'EN CACHÉ LOCAL' : 'CACHED ARCHIVE',
          value: '${exploredDates.length} ${isEs ? 'días' : 'days'}',
        ),
        SizedBox(height: isWide ? 14 : 10),
        previewBox,
        SizedBox(height: isWide ? 14 : 10),
        Text(
          (isEs ? 'REFERENCIAS ESTACIONALES' : 'ORBITAL ANCHORS'),
          style: AppTheme.monoStyle(
            context,
            size: 10.5,
            color: tokens.textSubtle,
            letterSpacing: 1.15,
          ),
        ),
        SizedBox(height: isWide ? 8 : 6),
        Row(
          children: [
            Expanded(child: milestoneBtn(milestones[0])),
            const SizedBox(width: 8),
            Expanded(child: milestoneBtn(milestones[1])),
          ],
        ),
        SizedBox(height: isWide ? 8 : 6),
        Row(
          children: [
            Expanded(child: milestoneBtn(milestones[2])),
            const SizedBox(width: 8),
            Expanded(child: milestoneBtn(milestones[3])),
          ],
        ),
      ],
    );

    final headerBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEs
                        ? 'ÓRBITA SOLAR ANUAL · ARCHIVO'
                        : 'ANNUAL SOLAR ORBIT · ARCHIVE',
                    style: AppTheme.monoStyle(
                      context,
                      size: 10.5,
                      color: tokens.accentLabel,
                      weight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isEs ? 'Índice Solar' : 'Solar Index',
                    style: AppTheme.editorialDisplay(
                      context,
                      size: isWide ? 38 : 30,
                      height: 1.02,
                      color: tokens.text,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: i10n.close,
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ],
        ),
        SizedBox(height: isWide ? 6 : 4),
        Text(
          isEs
              ? 'Arrastra sobre el analema o elige un año (1995–${_today.year}). Los puntos iluminados marcan días guardados en caché local.'
              : 'Drag along the analemma or select any year (1995–${_today.year}). Highlighted nodes mark observations cached locally.',
          style: theme.textTheme.bodySmall?.copyWith(color: tokens.textMuted),
        ),
        SizedBox(height: isWide ? 10 : 8),
        // Hairline horizontal year timeline (1995–present) with Cobalt bottom rule
        Container(
          height: yearRailHeight,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: tokens.border),
              bottom: BorderSide(color: tokens.border),
            ),
          ),
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              stops: [0.0, 0.90, 1.0],
              colors: [Colors.white, Colors.white, Colors.transparent],
            ).createShader(bounds),
            blendMode: BlendMode.dstIn,
            child: ListView.separated(
              controller: _yearScrollController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 24),
              itemCount: allYears.length,
              separatorBuilder: (_, __) => const SizedBox(width: 4),
              itemBuilder: (_, idx) {
                final y = allYears[idx];
                return _YearTimelineTab(
                  year: y,
                  height: yearRailHeight,
                  selected: y == _selected.year,
                  onTap: () => _selectYear(y),
                );
              },
            ),
          ),
        ),
      ],
    );

    final ephemerisBody = isWide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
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
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: dark ? tokens.background : tokens.surfaceRaised,
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                    border: Border.all(color: tokens.border),
                  ),
                  child: diagram,
                ),
              ),
              const SizedBox(height: 12),
              stats,
            ],
          );

    final footerBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(color: tokens.border, height: 1),
        SizedBox(height: isWide ? 12 : 10),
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
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
                minimumSize: const Size(0, 44),
              ),
              icon: AppIconGlyph(AppGlyph.arrowRight, size: 15, color: tokens.onAction),
              label: Text('${i10n.openObservation} · ${DateFormat.MMMd(locale).format(_selected)}'),
            ),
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
        constraints: BoxConstraints(maxHeight: viewH * 0.90),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusSheet),
            ),
            border: Border.all(color: tokens.border),
          ),
          padding: EdgeInsets.fromLTRB(
            isWide ? 28 : 18,
            isWide ? 20 : 10,
            isWide ? 28 : 18,
            (isWide ? 16 : 12) + media.padding.bottom,
          ),
          child: compactHeight
              ? SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      headerBlock,
                      const SizedBox(height: 12),
                      ephemerisBody,
                      const SizedBox(height: 12),
                      footerBlock,
                    ],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    headerBlock,
                    SizedBox(height: isWide ? 14 : 10),
                    Flexible(
                      child: SingleChildScrollView(child: ephemerisBody),
                    ),
                    SizedBox(height: isWide ? 14 : 10),
                    footerBlock,
                  ],
                ),
        ),
      ),
    );
  }
}

class _SolarPreviewCard extends StatefulWidget {
  final String iso;
  final String title;
  final String? imageUrl;
  final String? thumbnailUrl;
  final bool isVideo;
  final VoidCallback onTap;

  const _SolarPreviewCard({
    required this.iso,
    required this.title,
    required this.imageUrl,
    required this.thumbnailUrl,
    required this.isVideo,
    required this.onTap,
  });

  @override
  State<_SolarPreviewCard> createState() => _SolarPreviewCardState();
}

class _SolarPreviewCardState extends State<_SolarPreviewCard> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final hasCachedImage = widget.imageUrl != null && widget.imageUrl!.isNotEmpty;

    return Semantics(
      button: true,
      label: '${widget.iso}. ${widget.title}',
      child: Material(
        color: tokens.surfaceRaised,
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
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          onHover: (v) {
            if (_hovered != v) setState(() => _hovered = v);
          },
          onFocusChange: (v) {
            if (_focused != v) setState(() => _focused = v);
          },
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 60,
                  decoration: BoxDecoration(
                    color: hasCachedImage ? const Color(0xFF050608) : tokens.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                    border: Border.all(color: tokens.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: hasCachedImage
                      ? ApodImage(
                          url: widget.imageUrl!,
                          thumbnailUrl: widget.thumbnailUrl,
                          isVideo: widget.isVideo,
                          fit: BoxFit.contain,
                          background: const Color(0xFF050608),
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
                        widget.iso,
                        style: AppTheme.monoStyle(
                          context,
                          size: 11,
                          color: tokens.accentLabel,
                          weight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(color: tokens.text),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _YearTimelineTab extends StatefulWidget {
  final int year;
  final double height;
  final bool selected;
  final VoidCallback onTap;

  const _YearTimelineTab({
    required this.year,
    required this.height,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_YearTimelineTab> createState() => _YearTimelineTabState();
}

class _YearTimelineTabState extends State<_YearTimelineTab> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final sel = widget.selected;
    return Semantics(
      button: true,
      selected: sel,
      label: '${widget.year}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          hoverColor: tokens.surfaceRaised.withValues(alpha: 0.45),
          onHover: (v) {
            if (_hovered != v) setState(() => _hovered = v);
          },
          onFocusChange: (v) {
            if (_focused != v) setState(() => _focused = v);
          },
          onTap: widget.onTap,
          child: Container(
            height: widget.height,
            constraints: const BoxConstraints(minWidth: 54),
            decoration: _focused
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                    border: Border.all(color: tokens.focus, width: 1.5),
                  )
                : null,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    '${widget.year}',
                    style: AppTheme.monoStyle(
                      context,
                      size: 12,
                      weight: sel ? FontWeight.w600 : FontWeight.w400,
                      letterSpacing: 0.6,
                      color: sel || _hovered ? tokens.text : tokens.textSubtle,
                    ),
                  ),
                ),
                Positioned(
                  left: 6,
                  right: 6,
                  bottom: 0,
                  height: 2,
                  child: AnimatedContainer(
                    duration: AppMotion.duration(context, AppMotion.micro),
                    curve: AppMotion.orbitalCurve,
                    color: sel
                        ? tokens.accentLabel
                        : _hovered
                            ? tokens.hairlineHi
                            : Colors.transparent,
                  ),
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
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.monoStyle(
              context,
              size: 10.5,
              color: tokens.textSubtle,
              letterSpacing: 1.0,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: AppTheme.monoStyle(
            context,
            size: 12,
            color: tokens.text,
            weight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}

/// Interactive canvas plotting the schematic annual Analemma path, concentric
/// celestial degree arcs (+23.4°, 0°, -23.4°), cardinal crosshair ticks,
/// equinox/solstice labels, and visible cached observations.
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

    final junPt = SolarTrajectory.pointAtProgress(
      SolarTrajectory.progressForDate(DateTime(selectedDate.year, 6, 21)),
      sq,
    );
    final decPt = SolarTrajectory.pointAtProgress(
      SolarTrajectory.progressForDate(DateTime(selectedDate.year, 12, 21)),
      sq,
    );

    // Subtle etched concentric celestial degree rings & declination arcs (0.08 ink alpha)
    final etchPaint = Paint()
      ..color = dotInk.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    for (final factor in const [0.22, 0.34, 0.45]) {
      canvas.drawCircle(crossScaled, s * factor, etchPaint);
    }

    // Subtle arched celestial declination lines at +23.4° (Jun) and -23.4° (Dec)
    final bow = s * 0.032;
    final northArc = Path()
      ..moveTo(8, junPt.dy + bow)
      ..quadraticBezierTo(crossScaled.dx, junPt.dy - bow, s - 8, junPt.dy + bow);
    canvas.drawPath(northArc, etchPaint);

    final southArc = Path()
      ..moveTo(8, decPt.dy - bow)
      ..quadraticBezierTo(crossScaled.dx, decPt.dy + bow, s - 8, decPt.dy - bow);
    canvas.drawPath(southArc, etchPaint);

    // Coordinate axes (Meridian + 0° Celestial Equator)
    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;
    canvas.drawLine(Offset(crossScaled.dx, 6), Offset(crossScaled.dx, s - 6), axisPaint);
    canvas.drawLine(Offset(6, crossScaled.dy), Offset(s - 6, crossScaled.dy), axisPaint);

    // Cardinal crosshair tick marks along meridian & equator (0.08 ink alpha)
    final tickPaint = Paint()
      ..color = dotInk.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;
    final step = s * 0.09;
    for (var d = step; d < s * 0.46; d += step) {
      const tickHalf = 3.0;
      if (crossScaled.dy - d > 8) {
        canvas.drawLine(
          Offset(crossScaled.dx - tickHalf, crossScaled.dy - d),
          Offset(crossScaled.dx + tickHalf, crossScaled.dy - d),
          tickPaint,
        );
      }
      if (crossScaled.dy + d < s - 8) {
        canvas.drawLine(
          Offset(crossScaled.dx - tickHalf, crossScaled.dy + d),
          Offset(crossScaled.dx + tickHalf, crossScaled.dy + d),
          tickPaint,
        );
      }
      if (crossScaled.dx - d > 8) {
        canvas.drawLine(
          Offset(crossScaled.dx - d, crossScaled.dy - tickHalf),
          Offset(crossScaled.dx - d, crossScaled.dy + tickHalf),
          tickPaint,
        );
      }
      if (crossScaled.dx + d < s - 8) {
        canvas.drawLine(
          Offset(crossScaled.dx + d, crossScaled.dy - tickHalf),
          Offset(crossScaled.dx + d, crossScaled.dy + tickHalf),
          tickPaint,
        );
      }
    }

    // Etched celestial declination labels (+23.4°, 0°, -23.4°) along left meridian edge
    if (s >= 150) {
      final degLabels = [
        ('+23.4°', junPt.dy),
        ('0°', crossScaled.dy),
        ('-23.4°', decPt.dy),
      ];
      for (final (txt, y) in degLabels) {
        final tp = TextPainter(
          text: TextSpan(
            text: txt,
            style: TextStyle(
              fontFamily: AppTheme.fontMono,
              fontSize: 8.5,
              fontWeight: FontWeight.w500,
              fontFeatures: AppTheme.tabular,
              color: mutedInk.withValues(alpha: 0.65),
            ),
          ),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            5.0,
            (y - tp.height - 2).clamp(3.0, s - tp.height - 3.0),
          ),
        );
      }
    }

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
              fontFamily: AppTheme.fontMono,
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              color: mutedInk,
            ),
          ),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        final Offset pos = switch (kind) {
          1 => Offset(pt.dx + 12, pt.dy - tp.height - 2),
          3 => Offset(pt.dx - tp.width / 2, pt.dy + 9),
          0 => Offset(pt.dx - tp.width - 10, pt.dy - tp.height - 5),
          _ => Offset(pt.dx + 10, pt.dy + 5),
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
