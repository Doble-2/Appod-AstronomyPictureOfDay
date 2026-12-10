import 'dart:math' show min;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nasa_apod/app_router.dart';
import 'package:nasa_apod/data/firebase.dart';
import 'package:nasa_apod/data/nasa.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/routes.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';
import 'package:nasa_apod/ui/responsive/responsive.dart';
import 'package:nasa_apod/ui/theme/app_motion.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/theme/spectral_atmosphere.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/ui/widgets/molecules/download_apod.dart';
import 'package:nasa_apod/ui/widgets/molecules/share_composition.dart';
import 'package:nasa_apod/ui/widgets/molecules/translate_description.dart';
import 'package:nasa_apod/ui/widgets/organisms/solar_index.dart';
import 'package:nasa_apod/utils/apod_dates.dart';
import 'package:nasa_apod/utils/image_proxy.dart';
import 'package:url_launcher/url_launcher.dart' as ul;
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

/// Museum monograph detail screen: full-bleed darkroom plate beside a quiet,
/// architectural reading panel. Swiping left moves chronologically backward.
class ApodView extends StatefulWidget {
  final String? date; // yyyy-MM-dd
  const ApodView({super.key, this.date});

  @override
  State<ApodView> createState() => _ApodViewState();
}

class _ApodViewState extends State<ApodView> {
  final _today = DateTime.parse(todayIso());
  final _service = NetworkService();
  final _focus = FocusNode();
  final String? _ambientBefore = ambientPicture.value;
  late final int _dayCount = _today.difference(firstApodDate).inDays + 1;
  late final PageController _pages = PageController(initialPage: _indexOf(widget.date ?? todayIso()));
  List<String> _favorites = [];

  int _indexOf(String date) => _today.difference(DateTime.parse(date)).inDays.clamp(0, _dayCount - 1);
  String _dateAt(int index) => isoDate(DateTime(_today.year, _today.month, _today.day - index));

  @override
  void initState() {
    super.initState();
    AuthService().getFavorites().then((favorites) {
      if (mounted) setState(() => _favorites = List<String>.from(favorites));
    });
  }

  @override
  void dispose() {
    final before = _ambientBefore;
    WidgetsBinding.instance.addPostFrameCallback((_) => ambientPicture.value = before);
    _pages.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _toggleFavorite(String date) async {
    final i10n = AppLocalizations.of(context)!;
    final toast = Toaster.of(context);
    final navigator = Navigator.of(context);
    final wasFavorite = _favorites.contains(date);
    HapticFeedback.lightImpact();
    setState(() => wasFavorite ? _favorites.remove(date) : _favorites.add(date));
    if (wasFavorite) {
      await AuthService().removeFavorite(date);
    } else {
      await AuthService().addFavorite(date);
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

  void _back() {
    final navigator = Navigator.of(context);
    navigator.canPop() ? navigator.pop() : navigator.pushReplacementNamed(AppRoutes.home);
  }

  void _openDay(String? date) {
    if (date == null) return;
    final target = _indexOf(date);
    if (reduceMotion(context)) {
      _pages.jumpToPage(target);
    } else {
      _pages.animateToPage(target, duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic);
    }
  }

  void _onPageChanged(int index) {
    HapticFeedback.selectionClick();
    AppRouterDelegate.maybeOf(context)?.replaceCurrentPath(context, AppRoutes.day(_dateAt(index)));
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final date = _dateAt(_pages.page?.round() ?? 0);
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _openDay(shiftDay(date, -1));
    } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _openDay(shiftDay(date, 1));
    } else if (event.logicalKey == LogicalKeyboardKey.escape) {
      _back();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final padding = MediaQuery.of(context).padding;
    final isDesktop = context.isDesktop;
    final tokens = context.tokens;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: tokens.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Scaffold(
          backgroundColor: tokens.background,
          body: Stack(
            children: [
              Positioned.fill(
                child: PageView.builder(
                  controller: _pages,
                  allowImplicitScrolling: true,
                  itemCount: _dayCount,
                  onPageChanged: _onPageChanged,
                  itemBuilder: (context, index) {
                    final date = _dateAt(index);
                    return _DayPage(
                      key: ValueKey(date),
                      date: date,
                      service: _service,
                      isFavorite: _favorites.contains(date),
                      onToggleFavorite: () => _toggleFavorite(date),
                      onOpenDay: _openDay,
                      isCurrent: () => _pages.hasClients && _pages.page?.round() == index,
                    );
                  },
                ),
              ),
              Positioned(
                top: padding.top + (isDesktop ? 14 : 12),
                left: isDesktop ? 22 : 12,
                child: isDesktop
                    ? Semantics(
                        button: true,
                        label: MaterialLocalizations.of(context).backButtonTooltip,
                        excludeSemantics: true,
                        onTap: _back,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                          hoverColor: const Color(0x1EFFFFFF),
                          onTap: _back,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 44),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const AppIconGlyph(AppGlyph.arrowLeft, size: 15, color: Color(0xFFD5DCF0)),
                                  const SizedBox(width: 8),
                                  Text(
                                    i10n.today,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontUI,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFFD5DCF0),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    : GlassIconButton(
                        glyph: AppGlyph.arrowLeft,
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        onPressed: _back,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayPage extends StatefulWidget {
  final String date;
  final NetworkService service;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final ValueChanged<String?> onOpenDay;
  final bool Function() isCurrent;
  const _DayPage({
    super.key,
    required this.date,
    required this.service,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onOpenDay,
    required this.isCurrent,
  });

  @override
  State<_DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<_DayPage> {
  late Future<Map<String, dynamic>> _day = widget.service.getApod(widget.date);
  String? _translated;
  bool _translating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _day.then((day) {
      if (mounted && widget.isCurrent()) setAmbientFrom(day);
    }, onError: (Object _) {});
  }

  @override
  void didUpdateWidget(_DayPage old) {
    super.didUpdateWidget(old);
    _day.then((day) {
      if (mounted && widget.isCurrent()) setAmbientFrom(day);
    }, onError: (Object _) {});
  }

  Future<void> _translate(String explanation, AppLocalizations i10n) async {
    final toast = Toaster.of(context);
    setState(() => _translating = true);
    final translated = await translateDescription(context, explanation, i10n);
    if (!mounted) return;
    setState(() {
      _translating = false;
      if (translated != null) _translated = translated;
    });
    if (translated == null) {
      toast.show(i10n.genericError, icon: Icons.error_outline_rounded, tone: ToastTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final isDesktop = context.isDesktop;
    return FutureBuilder<Map<String, dynamic>>(
      future: _day,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          final code = error is NasaApiException ? error.statusCode : null;
          return StateMessage(
            icon: apodErrorIcon(code),
            title: apodErrorTitle(i10n, code),
            body: apodErrorText(i10n, code),
            actionLabel: i10n.retry,
            onAction: () => setState(() => _day = widget.service.getApod(widget.date)),
          );
        }
        final apod = snapshot.data;
        if (apod == null) return _Loading(wide: isDesktop);
        return isDesktop ? _wide(apod, i10n) : _phone(apod, i10n);
      },
    );
  }

  Widget _phone(Map<String, dynamic> apod, AppLocalizations i10n) {
    final tokens = context.tokens;
    final size = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).padding;
    final previous = shiftDay(widget.date, -1);
    final next = shiftDay(widget.date, 1);
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: size.height * 0.56,
          child: _Stage(
            apod: apod,
            date: widget.date,
            fit: BoxFit.cover,
            radius: 0,
            onOpenViewer: () => _openFullPlate(
              context,
              apod,
              onPreviousDay: previous != null ? () => widget.onOpenDay(previous) : null,
              onNextDay: next != null ? () => widget.onOpenDay(next) : null,
            ),
          ),
        ),
        DraggableScrollableSheet(
          initialChildSize: 0.52,
          minChildSize: 0.44,
          maxChildSize: 0.94,
          snap: true,
          builder: (context, controller) => ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.radiusSheet)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.background,
                border: Border(top: BorderSide(color: tokens.border)),
              ),
              child: ListView(
                controller: controller,
                padding: EdgeInsets.fromLTRB(20, 10, 20, padding.bottom + 24),
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 3,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: tokens.hairlineHi,
                        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(child: _dateLabel(context)),
                      _inlineTools(apod, i10n),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._story(apod, i10n, titleSize: 30, includeDate: false, includeFullPlateAction: true),
                  const SizedBox(height: 24),
                  _folioNav(apod, i10n),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _wide(Map<String, dynamic> apod, AppLocalizations i10n) {
    final padding = MediaQuery.of(context).padding;
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    final stageBg = dark ? const Color(0xCC06070B) : const Color(0xFF07090E);
    final previous = shiftDay(widget.date, -1);
    final next = shiftDay(widget.date, 1);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Uninterrupted spectral darkroom stage beside calm paper/obsidian monograph
        Expanded(
          child: Stack(
            children: [
              const Positioned.fill(child: SpectralAtmosphereBackdrop()),
              Positioned.fill(
                child: ColoredBox(
                  color: stageBg,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(32, padding.top + 64, 32, padding.bottom + 32),
                    child: _Stage(
                      apod: apod,
                      date: widget.date,
                      fit: BoxFit.contain,
                      radius: 0,
                      backdrop: Colors.transparent,
                      onOpenViewer: () => _openFullPlate(
                        context,
                        apod,
                        onPreviousDay: previous != null ? () => widget.onOpenDay(previous) : null,
                        onNextDay: next != null ? () => widget.onOpenDay(next) : null,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(width: 1, color: tokens.border),
        // Right solid editorial monograph column (zero card wrapper)
        SizedBox(
          width: 472,
          child: ColoredBox(
            color: tokens.background,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(36, padding.top + 14, 24, 14),
                  child: Row(
                    children: [
                      Expanded(child: _dateLabel(context)),
                      _inlineTools(apod, i10n),
                    ],
                  ),
                ),
                Divider(color: tokens.border, height: 1),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(36, 32, 36, 32),
                    children: _story(apod, i10n, titleSize: 40, includeDate: false, includeFullPlateAction: true),
                  ),
                ),
                Divider(color: tokens.border, height: 1),
                Padding(
                  padding: EdgeInsets.only(bottom: padding.bottom),
                  child: _folioNav(apod, i10n),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _dateLabel(BuildContext context) {
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).languageCode;
    final parsed = DateTime.tryParse(widget.date) ?? DateTime.now();
    final startOfYear = DateTime(parsed.year, 1, 1);
    final dayNum = parsed.difference(startOfYear).inDays + 1;
    final isEs = locale == 'es';
    final stamp = '${isEs ? 'Día' : 'Day'} ${dayNum.toString().padLeft(3, '0')}';
    return Semantics(
      button: true,
      label: isEs ? 'Abrir Índice Solar' : 'Open Solar Index',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        onTap: () async {
          final picked = await showSolarIndex(context, selectedDate: parsed);
          if (picked != null && mounted) {
            widget.onOpenDay(isoDate(picked));
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SolarTrajectoryIndicator(
                size: 16,
                mode: SolarTrajectoryMode.daily,
                date: parsed,
                solarGradient: dark,
                trackColor: dark ? null : tokens.text.withValues(alpha: 0.88),
                dotColor: tokens.accentLabel,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$stamp · ${longDate(widget.date, locale)}',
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
            ],
          ),
        ),
      ),
    );
  }

  /// Quiet architectural utility icons (zero redundant fullscreen button).
  Widget _inlineTools(Map<String, dynamic> apod, AppLocalizations i10n) {
    final tokens = context.tokens;
    final isFavorite = widget.isFavorite;
    final isImage = apod['media_type'] == 'image';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: isFavorite ? i10n.removeFromFavorites : i10n.addToFavorites,
          onPressed: widget.onToggleFavorite,
          icon: AnimatedSwitcher(
            duration: reduceMotion(context) ? Duration.zero : AppMotion.control,
            switchInCurve: AppMotion.orbitalCurve,
            transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
            child: AppIconGlyph(
              isFavorite ? AppGlyph.bookmarkPlateFilled : AppGlyph.bookmarkPlate,
              key: ValueKey(isFavorite),
              size: 17,
              color: isFavorite ? tokens.accentLabel : tokens.text,
            ),
          ),
        ),
        IconButton(
          tooltip: i10n.share,
          onPressed: () => _share(apod),
          icon: AppIconGlyph(AppGlyph.shareUp, size: 17, color: tokens.text),
        ),
        if (isImage)
          IconButton(
            tooltip: i10n.downloadApod,
            onPressed: () => _download(apod),
            icon: AppIconGlyph(AppGlyph.downloadTray, size: 17, color: tokens.text),
          ),
      ],
    );
  }

  /// Split editorial bottom folio navigation (`< Previous day | Next day >`).
  Widget _folioNav(Map<String, dynamic> apod, AppLocalizations i10n) {
    final tokens = context.tokens;
    final locale = Localizations.localeOf(context).languageCode;
    final previous = shiftDay(widget.date, -1);
    final next = shiftDay(widget.date, 1);

    Widget slot({
      required String label,
      String? dateHint,
      required IconData icon,
      required bool leadingIcon,
      required VoidCallback? onTap,
    }) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: leadingIcon ? MainAxisAlignment.start : MainAxisAlignment.end,
              children: [
                if (leadingIcon) ...[
                  Icon(icon, size: 18, color: onTap == null ? tokens.textMuted.withValues(alpha: 0.3) : tokens.text),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: leadingIcon ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontUI,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: onTap == null ? tokens.textMuted.withValues(alpha: 0.3) : tokens.text,
                        ),
                      ),
                      if (dateHint != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          dateHint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.fontUI,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            fontFeatures: AppTheme.tabular,
                            color: tokens.textSubtle,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!leadingIcon) ...[
                  const SizedBox(width: 10),
                  Icon(icon, size: 18, color: onTap == null ? tokens.textMuted.withValues(alpha: 0.3) : tokens.text),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 64,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          slot(
            label: i10n.previousDay,
            dateHint: previous != null ? shortDate(previous, locale) : null,
            icon: Icons.chevron_left_rounded,
            leadingIcon: true,
            onTap: previous != null ? () => widget.onOpenDay(previous) : null,
          ),
          Container(width: 1, color: tokens.border),
          slot(
            label: i10n.nextDay,
            dateHint: next != null ? shortDate(next, locale) : null,
            icon: Icons.chevron_right_rounded,
            leadingIcon: false,
            onTap: next != null ? () => widget.onOpenDay(next) : null,
          ),
        ],
      ),
    );
  }

  void _share(Map<String, dynamic> apod) => showShareCompositionSheet(
        context,
        title: (apod['title'] ?? '') as String,
        date: widget.date,
        imageUrl: (apod['url'] ?? '') as String,
        thumbnailUrl: apod['thumbnail_url'] as String?,
        isVideo: apod['media_type'] != 'image',
        credit: apod['copyright'] as String?,
      );
  void _download(Map<String, dynamic> apod) => saveNetworkImage(
        context,
        (apod['url'] ?? '') as String,
        (apod['title'] ?? '') as String,
      );

  List<Widget> _story(
    Map<String, dynamic> apod,
    AppLocalizations i10n, {
    required double titleSize,
    bool includeDate = true,
    bool includeFullPlateAction = true,
  }) {
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final locale = Localizations.localeOf(context).languageCode;
    final credit = (apod['copyright'] as String?)?.replaceAll('\n', ' ').trim() ?? '';
    final explanation = (apod['explanation'] ?? '') as String;
    final text = _translated ?? explanation;
    return [
      if (includeDate) ...[
        _dateLabel(context),
        const SizedBox(height: 12),
      ],
      Text(
        (apod['title'] ?? '') as String,
        style: AppTheme.editorialDisplay(
          context,
          size: titleSize,
          height: 1.06,
          color: tokens.text,
        ),
      ),
      const SizedBox(height: 16),
      if (credit.isNotEmpty) ...[
        Text(
          '${i10n.imageCredit}: $credit',
          style: theme.textTheme.bodySmall?.copyWith(color: tokens.textMuted, height: 1.45),
        ),
        const SizedBox(height: 20),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: Container(width: 44, height: 1, color: tokens.hairlineHi),
      ),
      const SizedBox(height: 20),
      if (context.isDesktop)
        SelectableText(text, style: theme.textTheme.bodyLarge?.copyWith(height: 1.66))
      else
        Text(text, style: theme.textTheme.bodyLarge?.copyWith(height: 1.66)),
      if (locale != 'en' && _translated == null) ...[
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _translating ? null : () => _translate(explanation, i10n),
            icon: _translating
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.translate_rounded, size: 18),
            label: Text(_translating ? i10n.translating : i10n.translate),
          ),
        ),
      ],
      if (includeFullPlateAction && apod['media_type'] == 'image') ...[
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: () {
              final previous = shiftDay(widget.date, -1);
              final next = shiftDay(widget.date, 1);
              _openFullPlate(
                context,
                apod,
                onPreviousDay: previous != null ? () => widget.onOpenDay(previous) : null,
                onNextDay: next != null ? () => widget.onOpenDay(next) : null,
              );
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(i10n.viewFullScreen),
                const SizedBox(width: 8),
                AppIconGlyph(AppGlyph.reticle, size: 14, color: tokens.text),
              ],
            ),
          ),
        ),
      ],
    ];
  }
}

void _openFullPlate(
  BuildContext context,
  Map<String, dynamic> apod, {
  VoidCallback? onPreviousDay,
  VoidCallback? onNextDay,
}) {
  if (!routeSettled(context)) return;
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: const Color(0xFF090B10),
      pageBuilder: (context, _, __) => ObservationViewer(
        apod: apod,
        onPreviousDay: onPreviousDay,
        onNextDay: onNextDay,
      ),
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

/// The shape of the page while it loads.
class _Loading extends StatelessWidget {
  final bool wide;
  const _Loading({required this.wide});

  static const _story = SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(36, 42, 36, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 120, child: Skeleton(height: 12)),
        SizedBox(height: 18),
        Skeleton(height: 44),
        SizedBox(height: 24),
        Skeleton(height: 12),
        SizedBox(height: 10),
        Skeleton(height: 12),
        SizedBox(height: 10),
        SizedBox(width: 200, child: Skeleton(height: 12)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (wide) {
      return const Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Expanded(child: Skeleton(radius: 0)), SizedBox(width: 480, child: _story)],
      );
    }
    return const Column(children: [Expanded(flex: 3, child: Skeleton(radius: 0)), Expanded(flex: 2, child: _story)]);
  }
}

/// The photograph. Tapping it opens [ObservationViewer].
class _Stage extends StatelessWidget {
  final Map<String, dynamic> apod;
  final String date;
  final BoxFit fit;
  final double radius;
  final Color backdrop;
  final VoidCallback? onOpenViewer;
  const _Stage({
    required this.apod,
    required this.date,
    required this.fit,
    required this.radius,
    this.backdrop = Colors.black,
    this.onOpenViewer,
  });

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final Widget child;
    if (apod['media_type'] != 'image') {
      child = ColoredBox(
        color: const Color(0xFF040507),
        child: Center(
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: _ApodVideo(
              url: apod['url'] as String,
              thumbnailUrl: apod['thumbnail_url'] as String?,
            ),
          ),
        ),
      );
    } else {
      child = ColoredBox(
        color: backdrop,
        child: Semantics(
          button: true,
          label: i10n.viewFullScreen,
          child: InkWell(
            onTap: onOpenViewer ?? () => _openFullPlate(context, apod),
            mouseCursor: SystemMouseCursors.zoomIn,
            child: Hero(
              tag: 'apod-$date',
              flightShuttleBuilder: roundedFlight,
              child: ApodImage(
                url: apod['url'] as String,
                fit: fit,
                background: backdrop,
              ),
            ),
          ),
        ),
      );
    }
    if (radius <= 0) return child;
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }
}

/// Deep darkroom [ObservationViewer]: pinch/scroll/double-tap zoom (1x..8x),
/// true pixel `1:1` vs `Fit`, progressive `HD` toggle, day stepping, tap-to-hide
/// HUD, and keyboard navigation (`Esc`, `←/→`, `+/-`, `0/F`, `1`, `H`).
class ObservationViewer extends StatefulWidget {
  final Map<String, dynamic> apod;
  final VoidCallback? onPreviousDay;
  final VoidCallback? onNextDay;
  final bool initialShowHud;

  const ObservationViewer({
    super.key,
    required this.apod,
    this.onPreviousDay,
    this.onNextDay,
    this.initialShowHud = true,
  });

  @override
  State<ObservationViewer> createState() => _ObservationViewerState();
}

class _ObservationViewerState extends State<ObservationViewer>
    with SingleTickerProviderStateMixin {
  static const _doubleTapZoom = 2.5;
  final _transform = TransformationController();
  late final _zoom = AnimationController(
    vsync: this,
    duration: AppMotion.control,
  );
  Animation<Matrix4>? _zoomAnimation;
  Offset _lastTap = Offset.zero;
  double _dragDown = 0;
  bool _zoomed = false;
  late bool _showHud = widget.initialShowHud;
  bool _useHd = false;
  Size? _decodedPixelSize;
  ImageStream? _sizeStream;
  ImageStreamListener? _sizeListener;
  String? _probedUrl;

  String get _screenUrl => apodImageUrl((widget.apod['url'] ?? '') as String);
  String? get _rawHd => widget.apod['hdurl'] as String?;
  bool get _hasHd =>
      _rawHd != null && _rawHd!.isNotEmpty && _rawHd != widget.apod['url'];
  String get _activeUrl =>
      _useHd && _hasHd ? proxiedImageUrl(_rawHd!) : _screenUrl;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() {
      if (_zoomAnimation != null) _transform.value = _zoomAnimation!.value;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _probeImageSize();
  }

  @override
  void didUpdateWidget(ObservationViewer old) {
    super.didUpdateWidget(old);
    if (old.apod['url'] != widget.apod['url'] || _probedUrl != _activeUrl) {
      _probeImageSize();
    }
  }

  void _detachSizeListener() {
    if (_sizeStream != null && _sizeListener != null) {
      _sizeStream!.removeListener(_sizeListener!);
    }
    _sizeStream = null;
    _sizeListener = null;
  }

  void _probeImageSize() {
    final url = _activeUrl;
    if (url.isEmpty || _probedUrl == url) return;
    _probedUrl = url;
    _detachSizeListener();
    final ImageProvider<Object> fallbackProvider = _useHd && _hasHd
        ? NetworkImage(url)
        : CachedNetworkImageProvider(url);
    final ImageProvider<Object> provider =
        ApodImage.overrideProviderFor(url) ?? fallbackProvider;
    final stream = provider.resolve(createLocalImageConfiguration(context));
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, syncCall) {
        final sz = Size(info.image.width.toDouble(), info.image.height.toDouble());
        void apply() {
          if (mounted) setState(() => _decodedPixelSize = sz);
        }
        if (syncCall) {
          WidgetsBinding.instance.addPostFrameCallback((_) => apply());
        } else {
          apply();
        }
        if (_sizeListener == listener) _detachSizeListener();
      },
      onError: (_, __) {
        if (_sizeListener == listener) _detachSizeListener();
      },
    );
    _sizeStream = stream;
    _sizeListener = listener;
    stream.addListener(listener);
  }

  @override
  void dispose() {
    _detachSizeListener();
    _zoom.dispose();
    _transform.dispose();
    super.dispose();
  }

  double _oneToOneScale(Size viewport, double dpr) {
    final img = _decodedPixelSize;
    if (img == null ||
        img.width <= 0 ||
        img.height <= 0 ||
        viewport.width <= 0 ||
        viewport.height <= 0) {
      return 2.5;
    }
    final containedScale = min(viewport.width / img.width, viewport.height / img.height);
    if (containedScale <= 0) return 2.5;
    return (1.0 / (dpr * containedScale)).clamp(1.0, 8.0);
  }

  void _animateToMatrix(Matrix4 target, {required bool isZoomed}) {
    if (reduceMotion(context)) {
      _zoom.stop();
      _transform.value = target;
    } else {
      _zoomAnimation = Matrix4Tween(begin: _transform.value, end: target).animate(
        CurvedAnimation(parent: _zoom, curve: AppMotion.orbitalCurve),
      );
      _zoom.forward(from: 0);
    }
    setState(() => _zoomed = isZoomed);
  }

  void _zoomToScaleCentered(double targetScale, Size viewport) {
    final clamped = targetScale.clamp(1.0, 8.0);
    if (clamped <= 1.01) {
      _animateToMatrix(Matrix4.identity(), isZoomed: false);
      return;
    }
    final cx = viewport.width / 2;
    final cy = viewport.height / 2;
    final target = Matrix4.identity()
      ..translateByDouble(cx * (1 - clamped), cy * (1 - clamped), 0, 1)
      ..scaleByDouble(clamped, clamped, clamped, 1);
    _animateToMatrix(target, isZoomed: true);
  }

  void _toggleDoubleTapZoom() {
    final target = _zoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
          ..translateByDouble(
            _lastTap.dx * (1 - _doubleTapZoom),
            _lastTap.dy * (1 - _doubleTapZoom),
            0,
            1,
          )
          ..scaleByDouble(_doubleTapZoom, _doubleTapZoom, _doubleTapZoom, 1));
    _animateToMatrix(target, isZoomed: !_zoomed);
  }

  void _toggleHd() {
    if (!_hasHd) return;
    HapticFeedback.selectionClick();
    setState(() {
      _useHd = !_useHd;
      _probedUrl = null;
    });
    _probeImageSize();
  }

  KeyEventResult _onKey(KeyEvent event, Size viewport, double dpr) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
    } else if (key == LogicalKeyboardKey.arrowLeft && widget.onPreviousDay != null) {
      widget.onPreviousDay!();
    } else if (key == LogicalKeyboardKey.arrowRight && widget.onNextDay != null) {
      widget.onNextDay!();
    } else if (key == LogicalKeyboardKey.keyF ||
        key == LogicalKeyboardKey.digit0 ||
        key == LogicalKeyboardKey.numpad0) {
      _zoomToScaleCentered(1.0, viewport);
    } else if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      _zoomToScaleCentered(_oneToOneScale(viewport, dpr), viewport);
    } else if (key == LogicalKeyboardKey.keyH && _hasHd) {
      _toggleHd();
    } else if (key == LogicalKeyboardKey.equal || key == LogicalKeyboardKey.numpadAdd) {
      _zoomToScaleCentered(_transform.value.getMaxScaleOnAxis() * 1.4, viewport);
    } else if (key == LogicalKeyboardKey.minus || key == LogicalKeyboardKey.numpadSubtract) {
      _zoomToScaleCentered(_transform.value.getMaxScaleOnAxis() / 1.4, viewport);
    } else if (key == LogicalKeyboardKey.space) {
      setState(() => _showHud = !_showHud);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final apod = widget.apod;
    final date = (apod['date'] ?? '') as String;
    final title = (apod['title'] ?? '') as String;
    final credit = (apod['copyright'] as String?)?.replaceAll('\n', ' ').trim() ?? '';
    final isEs = Localizations.localeOf(context).languageCode == 'es';
    final media = MediaQuery.of(context);
    final viewport = media.size;
    final dpr = media.devicePixelRatio;
    final oneScale = _oneToOneScale(viewport, dpr);
    final currentScale = _transform.value.getMaxScaleOnAxis();
    final isOneToOne = (currentScale - oneScale).abs() < 0.15 && oneScale > 1.05;

    final overridePhoto = ApodImage.overrideProviderFor(_activeUrl);
    final photo = Stack(
      fit: StackFit.expand,
      children: [
        if (overridePhoto != null)
          Image(image: overridePhoto, fit: BoxFit.contain)
        else if (_screenUrl.isEmpty)
          const Center(
            child: Icon(
              Icons.image_not_supported_outlined,
              color: Color(0xFFABA9AD),
              size: 32,
            ),
          )
        else if (_useHd && _hasHd)
          Image.network(
            _activeUrl,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progress) => progress == null
                ? child
                : const Center(
                    child: CircularProgressIndicator(color: Color(0xFF82A0FF)),
                  ),
            errorBuilder: (_, __, ___) => Center(
              child: Text(i10n.imageLoadError, style: const TextStyle(color: Color(0xFFF3F5FA))),
            ),
          )
        else
          CachedNetworkImage(
            imageUrl: _screenUrl,
            fit: BoxFit.contain,
            fadeInDuration: Duration.zero,
            progressIndicatorBuilder: (context, _, __) => const Center(
              child: CircularProgressIndicator(color: Color(0xFF82A0FF)),
            ),
            errorWidget: (context, _, __) => Center(
              child: Text(i10n.imageLoadError, style: const TextStyle(color: Color(0xFFF3F5FA))),
            ),
          ),
      ],
    );

    final palette = spectralAtmosphere.palette.value;
    const chalk = Color(0xFFF3F5FA);
    const cobalt = Color(0xFF82A0FF);
    const obsidianBg = Color(0xFF090B10);

    Widget hudPill({
      required String label,
      required bool active,
      required VoidCallback onTap,
    }) {
      return Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: active ? const Color(0xFF1A223A) : const Color(0xD9131722),
              borderRadius: BorderRadius.circular(AppTheme.radiusControl),
              border: Border.all(
                color: active ? cobalt.withValues(alpha: 0.78) : const Color(0x3699B2FF),
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTheme.fontUI,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                fontFeatures: AppTheme.tabular,
                color: active ? cobalt : chalk,
              ),
            ),
          ),
        ),
      );
    }

    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) => _onKey(event, viewport, dpr),
      child: Scaffold(
        backgroundColor: obsidianBg,
        body: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.0, -0.2),
                    radius: 1.15,
                    colors: [
                      palette.primary.withValues(alpha: 0.14),
                      obsidianBg,
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onVerticalDragUpdate: _zoomed
                    ? null
                    : (details) => setState(
                        () => _dragDown = (_dragDown + details.delta.dy).clamp(0, 600)),
                onVerticalDragEnd: _zoomed
                    ? null
                    : (details) {
                        if (_dragDown > 120 || (details.primaryVelocity ?? 0) > 700) {
                          Navigator.of(context).pop();
                        } else {
                          setState(() => _dragDown = 0);
                        }
                      },
                child: AnimatedContainer(
                  duration: _dragDown == 0
                      ? (reduceMotion(context) ? Duration.zero : AppMotion.control)
                      : Duration.zero,
                  transform: Matrix4.translationValues(0, _dragDown, 0),
                  child: InteractiveViewer(
                    transformationController: _transform,
                    minScale: 1.0,
                    maxScale: 8.0,
                    panEnabled: _zoomed,
                    onInteractionEnd: (_) {
                      final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
                      if (zoomed != _zoomed || isOneToOne) {
                        setState(() => _zoomed = zoomed);
                      }
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _showHud = !_showHud),
                      onDoubleTapDown: (details) => _lastTap = details.localPosition,
                      onDoubleTap: _toggleDoubleTapZoom,
                      child: SizedBox.expand(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            24,
                            media.padding.top + 64,
                            24,
                            media.padding.bottom + 64,
                          ),
                          child: photo,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Top Observation HUD
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: AnimatedOpacity(
                  opacity: _showHud ? 1.0 : 0.0,
                  duration: reduceMotion(context) ? Duration.zero : AppMotion.control,
                  curve: AppMotion.orbitalCurve,
                  child: IgnorePointer(
                    ignoring: !_showHud,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 520),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xD9090B10),
                                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                                    border: Border.all(color: const Color(0x2899B2FF)),
                                  ),
                                  child: Text(
                                    '${date.isNotEmpty ? '$date · ' : ''}$title',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppTheme.fontUI,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: AppTheme.tabular,
                                      color: chalk,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          hudPill(
                            label: isEs ? 'AJUSTAR' : 'FIT',
                            active: !_zoomed,
                            onTap: () => _zoomToScaleCentered(1.0, viewport),
                          ),
                          const SizedBox(width: 6),
                          hudPill(
                            label: '1:1',
                            active: _zoomed && isOneToOne,
                            onTap: () => _zoomToScaleCentered(oneScale, viewport),
                          ),
                          if (_hasHd) ...[
                            const SizedBox(width: 6),
                            hudPill(
                              label: 'HD',
                              active: _useHd,
                              onTap: _toggleHd,
                            ),
                          ],
                          const SizedBox(width: 8),
                          GlassIconButton(
                            icon: Icons.close_rounded,
                            tooltip: i10n.close,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Bottom Attribution & Previous/Next HUD
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: AnimatedOpacity(
                  opacity: _showHud ? 1.0 : 0.0,
                  duration: reduceMotion(context) ? Duration.zero : AppMotion.control,
                  curve: AppMotion.orbitalCurve,
                  child: IgnorePointer(
                    ignoring: !_showHud,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: credit.isEmpty
                                ? const SizedBox.shrink()
                                : Align(
                                    alignment: Alignment.centerLeft,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 680),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xD9090B10),
                                          borderRadius: BorderRadius.circular(
                                            AppTheme.radiusControl,
                                          ),
                                          border: Border.all(
                                            color: const Color(0x2899B2FF),
                                          ),
                                        ),
                                        child: Text(
                                          '${i10n.imageCredit}: $credit',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: AppTheme.fontUI,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: chalk,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                          if (widget.onPreviousDay != null || widget.onNextDay != null) ...[
                            const SizedBox(width: 12),
                            if (widget.onPreviousDay != null)
                              GlassIconButton(
                                icon: Icons.chevron_left_rounded,
                                tooltip: i10n.previousDay,
                                onPressed: widget.onPreviousDay!,
                              ),
                            if (widget.onPreviousDay != null && widget.onNextDay != null)
                              const SizedBox(width: 8),
                            if (widget.onNextDay != null)
                              GlassIconButton(
                                icon: Icons.chevron_right_rounded,
                                tooltip: i10n.nextDay,
                                onPressed: widget.onNextDay!,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApodVideo extends StatefulWidget {
  final String url;
  final String? thumbnailUrl;
  const _ApodVideo({required this.url, this.thumbnailUrl});

  @override
  State<_ApodVideo> createState() => _ApodVideoState();
}

class _ApodVideoState extends State<_ApodVideo> {
  late final String _url = widget.url;
  YoutubePlayerController? _ytController;

  String? _extractYouTubeId(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    if (uri.host.contains('youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }
    if (uri.host.contains('youtube.com')) {
      final v = uri.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
      final idx = uri.pathSegments.indexOf('embed');
      if (idx != -1 && uri.pathSegments.length > idx + 1) {
        return uri.pathSegments[idx + 1];
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final ytId = _extractYouTubeId(_url);
    if (ytId != null) {
      _ytController = YoutubePlayerController.fromVideoId(
        videoId: ytId,
        params: const YoutubePlayerParams(showFullscreenButton: true, showControls: true),
      );
    }
  }

  @override
  void dispose() {
    _ytController?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ytController != null) {
      return YoutubePlayer(controller: _ytController!);
    }
    final thumb = widget.thumbnailUrl;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF090B10)),
        if (thumb != null && thumb.isNotEmpty)
          Builder(
            builder: (_) {
              final url = proxiedImageUrl(thumb);
              final overrideThumb = ApodImage.overrideProviderFor(url);
              if (overrideThumb != null) {
                return Image(image: overrideThumb, fit: BoxFit.cover);
              }
              return CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              );
            },
          ),
        const DecoratedBox(decoration: BoxDecoration(color: Color(0x66090B10))),
        Center(
          child: FilledButton.icon(
            onPressed: () async {
              final uri = Uri.tryParse(_url);
              if (uri != null) {
                await ul.launchUrl(uri, mode: ul.LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(AppLocalizations.of(context)!.openVideo),
          ),
        ),
      ],
    );
  }
}
