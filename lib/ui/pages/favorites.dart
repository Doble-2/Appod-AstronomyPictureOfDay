import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nasa_apod/data/firebase.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/routes.dart';
import 'package:nasa_apod/ui/blocs/apod_bloc.dart';
import 'package:nasa_apod/ui/theme/app_motion.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/theme/spectral_atmosphere.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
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
        '${isEs ? 'Colección' : 'Collection'} · ${totalShown.toString().padLeft(2, '0')}';

    Widget filterTab(_CollectionFilter value, String label) {
      final selected = _filter == value;
      return Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          onTap: () => setState(() => _filter = value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTheme.fontUI,
                    fontSize: 13,
                    color: selected ? tokens.text : tokens.textMuted,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: reduceMotion(context) ? Duration.zero : AppMotion.micro,
                curve: AppMotion.orbitalCurve,
                height: 2,
                width: selected ? 26 : 0,
                color: selected ? tokens.accentLabel : Colors.transparent,
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              countText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTheme.fontUI,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                fontFeatures: AppTheme.tabular,
                color: tokens.accentLabel,
                letterSpacing: 0.05,
              ),
            ),
          ),
          if (showFilters) ...[
            filterTab(_CollectionFilter.all, isEs ? 'Todo' : 'All'),
            filterTab(_CollectionFilter.plates, isEs ? 'Placas' : 'Plates'),
            filterTab(_CollectionFilter.videos, isEs ? 'Vídeos' : 'Videos'),
          ],
        ],
      ),
    );
  }

  Widget _buildCuratedGallery(BuildContext context, List<dynamic> items) {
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

    const fallbackCadence = [1.35, 0.88, 1.25, 1.0, 1.45, 0.85];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildCollectionToolbar(
          context,
          totalShown: filtered.length,
          plateCount: plateCount,
          videoCount: videoCount,
        ),
        const SizedBox(height: 24),
        ValueListenableBuilder<Map<String, double>>(
          valueListenable: spectralAtmosphere.aspectRatios,
          builder: (context, _, __) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 1080
                    ? min(3, filtered.length)
                    : constraints.maxWidth >= 520
                        ? min(2, filtered.length)
                        : 1;
                const gap = 24.0;
                final colHeights = List<double>.filled(cols, 0.0);
                final slots = List.generate(cols, (_) => <(int, double)>[], growable: false);

                for (var i = 0; i < filtered.length; i++) {
                  final apod = filtered[i] as Map;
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
                  final ratio = known ?? fallbackCadence[i % fallbackCadence.length];

                  var shortest = 0;
                  for (var c = 1; c < cols; c++) {
                    if (colHeights[c] < colHeights[shortest]) shortest = c;
                  }
                  slots[shortest].add((i, ratio));
                  colHeights[shortest] += 1 / ratio + 0.32;
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var c = 0; c < cols; c++) ...[
                      if (c > 0) const SizedBox(width: gap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (index, ratio) in slots[c])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 28),
                                child: Reveal(
                                  index: index,
                                  child: ApodCard(
                                    apod: filtered[index] as Map,
                                    aspectRatio: ratio,
                                    onRemove: () =>
                                        _remove((filtered[index] as Map)['date'] as String),
                                    onReturned: _reload,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          EditorialSectionHeading(
            eyebrow: i10n.brandTagline,
            title: i10n.favorites,
            subtitle: i10n.favoritesSubtitle,
          ),
          if (!_isLoggedIn) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    i10n.favoritesLocalHint,
                    style: theme.textTheme.bodySmall?.copyWith(color: tokens.textSubtle),
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
                  style: TextButton.styleFrom(
                    foregroundColor: tokens.accentLabel,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    minimumSize: const Size(44, 36),
                  ),
                  child: Text(
                    i10n.login,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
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
