import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nasa_apod/data/firebase.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/routes.dart';
import 'package:nasa_apod/ui/blocs/apod_bloc.dart';
import 'package:nasa_apod/ui/theme/app_motion.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/theme/spectral_atmosphere.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/utils/apod_dates.dart';
import 'package:nasa_apod/utils/image_proxy.dart';

enum _CollectionFilter { all, plates, videos }

class FavoritesView extends StatefulWidget {
  final AuthService authService;
  const FavoritesView({super.key, required this.authService});

  @override
  State<FavoritesView> createState() => _FavoritesViewState();
}

class _FavoritesViewState extends State<FavoritesView> {
  bool _isLoggedIn = false;
  _CollectionFilter _filter = _CollectionFilter.all;

  @override
  void initState() {
    super.initState();
    widget.authService.isLoggedIn().then((value) {
      if (mounted) setState(() => _isLoggedIn = value);
    });
    _reload();
  }

  void _reload() => context.read<ApodBloc>().add(FetchFavoriteApod());

  Future<void> _openDay(Map apod) async {
    final date = (apod['date'] ?? '') as String;
    if (date.isEmpty) return;
    precacheApod(context, apod);
    await Navigator.of(context, rootNavigator: true).pushNamed(AppRoutes.day(date));
    if (mounted) _reload();
  }

  Future<void> _remove(String date) async {
    final i10n = AppLocalizations.of(context)!;
    final toast = Toaster.of(context);
    await widget.authService.removeFavorite(date);
    if (!mounted) return;
    _reload();
    toast.show(
      i10n.favoriteRemoved,
      icon: Icons.heart_broken_rounded,
      tone: ToastTone.neutral,
      actionLabel: i10n.undo,
      onAction: () async {
        await widget.authService.addFavorite(date);
        if (mounted) _reload();
      },
    );
  }

  Widget _buildSyncBanner(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: tokens.border),
          bottom: BorderSide(color: tokens.border),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: tokens.accentLabel,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              i10n.favoritesLocalHint,
              style: theme.textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
            style: TextButton.styleFrom(
              foregroundColor: tokens.accentLabel,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(44, 44),
            ),
            child: Text(
              i10n.login,
              style: AppTheme.monoStyle(
                context,
                size: 11.5,
                color: tokens.accentLabel,
                weight: FontWeight.w600,
                letterSpacing: 0.9,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionToolbar(
    BuildContext context, {
    required int totalShown,
    required int plateCount,
    required int videoCount,
  }) {
    final tokens = context.tokens;
    final isEs = Localizations.localeOf(context).languageCode == 'es';
    final showFilters = plateCount > 0 && videoCount > 0;
    final countText =
        '${isEs ? 'COLECCIÓN' : 'COLLECTION'} · ${totalShown.toString().padLeft(2, '0')}';

    final countStyle = AppTheme.monoStyle(
      context,
      size: 11,
      color: tokens.accentLabel,
      weight: FontWeight.w600,
      letterSpacing: 1.25,
    );
    final filterLabels = [
      isEs ? 'Todo' : 'All',
      isEs ? 'Placas' : 'Plates',
      isEs ? 'Vídeos' : 'Videos',
    ];
    final filters = [
      _CollectionFilterTab(
        label: filterLabels[0],
        selected: _filter == _CollectionFilter.all,
        onTap: () => setState(() => _filter = _CollectionFilter.all),
      ),
      _CollectionFilterTab(
        label: filterLabels[1],
        selected: _filter == _CollectionFilter.plates,
        onTap: () => setState(() => _filter = _CollectionFilter.plates),
      ),
      _CollectionFilterTab(
        label: filterLabels[2],
        selected: _filter == _CollectionFilter.videos,
        onTap: () => setState(() => _filter = _CollectionFilter.videos),
      ),
    ];

    double measureWidth(String text, TextStyle style, TextScaler scaler) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      return painter.width;
    }

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scaler = MediaQuery.textScalerOf(context);
          const tabStyle = TextStyle(
            fontFamily: AppTheme.fontUI,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          );
          final countWidth = measureWidth(countText, countStyle, scaler);
          final tabsWidth = showFilters
              ? filterLabels.fold<double>(
                  0,
                  (sum, label) => sum + measureWidth(label, tabStyle, scaler) + 26,
                )
              : 0.0;
          final stacked =
              showFilters && (countWidth + tabsWidth + 16 > constraints.maxWidth);

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  countText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: countStyle,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  runSpacing: 2,
                  children: filters,
                ),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    countText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: countStyle,
                  ),
                ),
              ),
              if (showFilters) ...filters,
            ],
          );
        },
      ),
    );
  }

  Widget _buildMasonryArchive(BuildContext context, List<dynamic> gridItems) {
    return ApodMasonry<dynamic>(
      items: gridItems,
      builder: (item, shape) {
        final apod = item as Map;
        final isVideo = apod['media_type'] == 'video';
        final rawUrl = (apod['url'] ?? '') as String;
        final thumbKey = apodMediaThumbnailUrl(apod, width: 640);
        final known = isVideo
            ? 16 / 9
            : (spectralAtmosphere.aspectRatioFor(
                      rawUrl.isNotEmpty ? apodImageUrl(rawUrl) : '',
                    ) ??
                    spectralAtmosphere.aspectRatioFor(thumbKey))
                ?.clamp(0.68, 1.85);
        return ApodCard(
          apod: apod,
          aspectRatio: known ?? shape,
          onRemove: () => _remove(apod['date'] as String),
          onReturned: _reload,
        );
      },
    );
  }

  Widget _buildCuratedGallery(BuildContext context, List<dynamic> items) {
    final tokens = context.tokens;
    final desktop = MediaQuery.of(context).size.width >= 905;
    final plateCount = items.where((item) => (item as Map)['media_type'] != 'video').length;
    final videoCount = items.length - plateCount;
    final effectiveFilter =
        (plateCount == 0 || videoCount == 0) ? _CollectionFilter.all : _filter;
    final filtered = switch (effectiveFilter) {
      _CollectionFilter.all => items,
      _CollectionFilter.plates =>
        items.where((item) => (item as Map)['media_type'] != 'video').toList(),
      _CollectionFilter.videos =>
        items.where((item) => (item as Map)['media_type'] == 'video').toList(),
    };
    final showFeaturedSpread = desktop && filtered.length >= 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildCollectionToolbar(
          context,
          totalShown: filtered.length,
          plateCount: plateCount,
          videoCount: videoCount,
        ),
        const SizedBox(height: 28),
        AnimatedSwitcher(
          duration: AppMotion.duration(context, AppMotion.control),
          switchInCurve: AppMotion.orbitalCurve,
          switchOutCurve: Curves.easeOut,
          child: KeyedSubtree(
            key: ValueKey('${effectiveFilter.name}-$showFeaturedSpread'),
            child: ValueListenableBuilder<Map<String, double>>(
              valueListenable: spectralAtmosphere.aspectRatios,
              builder: (context, _, __) {
                if (!showFeaturedSpread) {
                  return _buildMasonryArchive(context, filtered);
                }
                final lead = filtered.first as Map;
                final rest = filtered.sublist(1);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Reveal(
                      index: 0,
                      child: _FeaturedFavoriteSpread(
                        apod: lead,
                        onOpen: () => _openDay(lead),
                        onRemove: () => _remove(lead['date'] as String),
                      ),
                    ),
                    const SizedBox(height: 36),
                    Divider(color: tokens.border, height: 1),
                    const SizedBox(height: 32),
                    _buildMasonryArchive(context, rest),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final desktop = MediaQuery.of(context).size.width >= 905;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Theme(
            data: theme.copyWith(
              textTheme: theme.textTheme.copyWith(
                headlineMedium: AppTheme.editorialDisplay(
                  context,
                  size: desktop ? 52 : 36,
                  height: 0.98,
                ),
              ),
            ),
            child: EditorialSectionHeading(
              eyebrow: i10n.brandTagline,
              title: i10n.favorites,
              subtitle: i10n.favoritesSubtitle,
            ),
          ),
          if (!_isLoggedIn) ...[
            const SizedBox(height: 18),
            _buildSyncBanner(context),
          ],
          const SizedBox(height: 24),
          BlocBuilder<ApodBloc, ApodState>(
            buildWhen: (a, b) =>
                a.favoriteApodStatus != b.favoriteApodStatus ||
                a.favoriteApodData != b.favoriteApodData,
            builder: (context, state) => switch (state.favoriteApodStatus) {
              ApodStatus.loading => ApodMasonry<int>(
                  items: List.generate(6, (i) => i),
                  builder: (_, shape) => AspectRatio(
                    aspectRatio: shape,
                    child: const Skeleton(),
                  ),
                ),
              ApodStatus.failed => StateMessage(
                  icon: Icons.cloud_off_rounded,
                  title: i10n.favoritesError,
                  body: apodErrorText(i10n, state.errorCode),
                  actionLabel: i10n.retry,
                  onAction: _reload,
                ),
              ApodStatus.success when state.favoriteApodData.isEmpty => StateMessage(
                  icon: Icons.favorite_border_rounded,
                  useBrandMark: true,
                  title: i10n.noFavoritesYet,
                  actionLabel: i10n.backToToday,
                  onAction: () => Navigator.of(context).pushReplacementNamed(AppRoutes.home),
                ),
              ApodStatus.success => _buildCuratedGallery(context, state.favoriteApodData),
            },
          ),
        ],
      ),
    );
  }
}

class _FeaturedFavoriteSpread extends StatefulWidget {
  final Map apod;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  const _FeaturedFavoriteSpread({
    required this.apod,
    required this.onOpen,
    required this.onRemove,
  });

  @override
  State<_FeaturedFavoriteSpread> createState() => _FeaturedFavoriteSpreadState();
}

class _FeaturedFavoriteSpreadState extends State<_FeaturedFavoriteSpread> {
  bool _hovered = false;
  bool _focused = false;
  bool _removeHovered = false;
  bool _removeFocused = false;

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final calm = reduceMotion(context);
    final locale = Localizations.localeOf(context).languageCode;
    final isEs = locale == 'es';

    final apod = widget.apod;
    final date = (apod['date'] ?? '') as String;
    final title = (apod['title'] ?? '') as String;
    final explanation = ((apod['explanation'] ?? '') as String).trim();
    final isVideo = apod['media_type'] == 'video';
    final rawUrl = (apod['url'] ?? '') as String;
    final thumbKey = apodMediaThumbnailUrl(apod, width: 640);
    final known = isVideo
        ? 16 / 9
        : (spectralAtmosphere.aspectRatioFor(
                  rawUrl.isNotEmpty ? apodImageUrl(rawUrl) : '',
                ) ??
                spectralAtmosphere.aspectRatioFor(thumbKey))
            ?.clamp(1.22, 1.78);
    final aspectRatio = known ?? (16 / 10);

    final formattedDate = shortDate(date, locale).toUpperCase();
    final plateStamp =
        '${isEs ? 'PLACA 01' : 'PLATE 01'} · $formattedDate${isVideo ? ' · VIDEO' : ''}';
    final semanticsLabel = [
      if (title.isNotEmpty) title,
      if (formattedDate.isNotEmpty) formattedDate,
      if (isVideo) i10n.videoPlayHint,
    ].join('. ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 6,
          child: AspectRatio(
            aspectRatio: aspectRatio,
            child: AnimatedContainer(
              duration: calm ? Duration.zero : AppMotion.micro,
              curve: AppMotion.orbitalCurve,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                border: Border.all(
                  color: _focused
                      ? tokens.focus
                      : _hovered
                          ? tokens.hairlineHi
                          : tokens.border,
                  width: _focused ? 2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(max(0.0, AppTheme.radiusControl - 1)),
                child: Semantics(
                  button: true,
                  label: semanticsLabel,
                  excludeSemantics: true,
                  onTap: widget.onOpen,
                  child: Material(
                    color: const Color(0xFF07090E),
                    child: InkWell(
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      splashFactory: NoSplash.splashFactory,
                      onHover: (v) {
                        if (_hovered != v) setState(() => _hovered = v);
                      },
                      onFocusChange: (v) {
                        if (_focused != v) setState(() => _focused = v);
                      },
                      onTap: widget.onOpen,
                      child: AnimatedScale(
                        scale: _hovered && !calm ? 1.018 : 1.0,
                        duration: const Duration(milliseconds: 340),
                        curve: AppMotion.orbitalCurve,
                        child: Hero(
                          tag: 'apod-$date',
                          flightShuttleBuilder: roundedFlight,
                          child: ApodImage(
                            url: rawUrl,
                            thumbnailUrl: apod['thumbnail_url'] as String?,
                            isVideo: isVideo,
                            fit: isVideo ? BoxFit.contain : BoxFit.cover,
                            background: const Color(0xFF07090E),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 36),
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      plateStamp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.monoStyle(
                        context,
                        size: 11,
                        color: tokens.accentLabel,
                        weight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: i10n.removeFromFavorites,
                    child: Semantics(
                      button: true,
                      label: i10n.removeFromFavorites,
                      excludeSemantics: true,
                      onTap: widget.onRemove,
                      child: AnimatedContainer(
                        duration: calm ? Duration.zero : AppMotion.micro,
                        curve: AppMotion.orbitalCurve,
                        decoration: BoxDecoration(
                          color: _removeHovered ? tokens.surfaceRaised : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                          border: Border.all(
                            color: _removeFocused
                                ? tokens.focus
                                : _removeHovered
                                    ? tokens.hairlineHi
                                    : tokens.border,
                            width: _removeFocused ? 1.5 : 1,
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                            hoverColor: Colors.transparent,
                            focusColor: Colors.transparent,
                            onHover: (v) {
                              if (_removeHovered != v) setState(() => _removeHovered = v);
                            },
                            onFocusChange: (v) {
                              if (_removeFocused != v) setState(() => _removeFocused = v);
                            },
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onRemove();
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                              child: Center(
                                child: AppIconGlyph(
                                  AppGlyph.bookmarkPlateFilled,
                                  size: 15,
                                  color: tokens.accentLabel,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Semantics(
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  hoverColor: Colors.transparent,
                  onHover: (v) {
                    if (_hovered != v) setState(() => _hovered = v);
                  },
                  onTap: widget.onOpen,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.editorialDisplay(
                          context,
                          size: 38,
                          height: 1.04,
                          color: tokens.text,
                        ),
                      ),
                      if (explanation.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Container(
                          width: 32,
                          height: 1,
                          color: tokens.hairlineHi,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          explanation,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tokens.textMuted,
                            height: 1.62,
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            i10n.openObservation.toUpperCase(),
                            style: AppTheme.monoStyle(
                              context,
                              size: 11,
                              color: _hovered ? tokens.accentLabel : tokens.text,
                              weight: FontWeight.w600,
                              letterSpacing: 1.15,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppIconGlyph(
                            AppGlyph.arrowRight,
                            size: 13,
                            color: _hovered ? tokens.accentLabel : tokens.text,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CollectionFilterTab extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CollectionFilterTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_CollectionFilterTab> createState() => _CollectionFilterTabState();
}

class _CollectionFilterTabState extends State<_CollectionFilterTab> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final selected = widget.selected;
    return Semantics(
      button: true,
      selected: selected,
      label: widget.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        hoverColor: Colors.transparent,
        onHover: (v) {
          if (_hovered != v) setState(() => _hovered = v);
        },
        onFocusChange: (v) {
          if (_focused != v) setState(() => _focused = v);
        },
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          decoration: _focused
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  border: Border.all(color: tokens.focus, width: 1.5),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontFamily: AppTheme.fontUI,
                    fontSize: 13,
                    color: selected || _hovered ? tokens.text : tokens.textMuted,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: AppMotion.duration(context, AppMotion.micro),
                curve: AppMotion.orbitalCurve,
                height: 2,
                width: selected ? 28 : (_hovered ? 14 : 0),
                color: selected
                    ? tokens.accentLabel
                    : _hovered
                        ? tokens.hairlineHi
                        : Colors.transparent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
