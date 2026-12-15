import 'dart:async' show unawaited;
import 'dart:math' show max;
import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/routes.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/responsive/responsive.dart';
import 'package:nasa_apod/ui/theme/app_motion.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/theme/spectral_atmosphere.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/utils/apod_dates.dart';
import 'package:nasa_apod/utils/image_proxy.dart';
import 'package:shimmer/shimmer.dart';

/// Page column: consistent width and adaptive gutters across all surfaces.
class PageBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const PageBody({super.key, required this.child, this.maxWidth = 1380});

  @override
  Widget build(BuildContext context) {
    final width = context.screenWidth;
    final horizontal = width < 360
        ? 16.0
        : width < 600
            ? 20.0
            : width < 905
                ? 28.0
                : width < 1200
                    ? 32.0
                    : 48.0;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontal),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Matte archival surface with crisp hairline boundary and zero fake bevel gloss.
class ObservatorySurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? color;
  final Color? borderColor;

  const ObservatorySurface({
    super.key,
    required this.child,
    this.padding,
    this.radius = AppTheme.radius,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bg = color ?? tokens.surface;
    final border = borderColor ?? tokens.border;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border),
      ),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );
  }
}

/// Editorial section heading with optional top architectural rule, quiet neutral
/// mono eyebrow, and sculptural same-ink hybrid headline.
class EditorialSectionHeading extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final String? accentWord;
  final Widget? trailing;
  final bool showTopRule;

  const EditorialSectionHeading({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.accentWord,
    this.trailing,
    this.showTopRule = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final width = context.screenWidth;
    final headlineSize = context.isDesktop
        ? (width >= AppBreakpoints.lg ? 44.0 : 38.0)
        : (width < 360 ? 30.0 : 34.0);
    final baseHeadline = AppTheme.editorialDisplay(
      context,
      size: headlineSize,
      height: 1.02,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showTopRule) ...[
          Divider(color: tokens.border, height: 1),
          const SizedBox(height: 18),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (eyebrow != null && eyebrow!.isNotEmpty) ...[
                    Text(
                      eyebrow!.toUpperCase(),
                      style: AppTheme.monoStyle(
                        context,
                        size: 11.0,
                        color: tokens.accentLabel,
                        letterSpacing: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text.rich(
                    AppTheme.hybridHeadlineSpan(
                      context,
                      text: title,
                      baseStyle: baseHeadline,
                      accentWord: accentWord,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(subtitle!, style: theme.textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              trailing!,
            ],
          ],
        ),
      ],
    );
  }
}

/// Minimal sharp-cornered telemetry label (near-achromatic, zero bubbly pill framing).
class StatusBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final AppGlyph? glyph;
  final bool highContrastOnDark;

  const StatusBadge({
    super.key,
    required this.label,
    this.icon,
    this.glyph,
    this.highContrastOnDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bg = highContrastOnDark
        ? const Color(0xD9050608)
        : tokens.surfaceRaised;
    final fg = highContrastOnDark ? const Color(0xFFF4F1EA) : tokens.textMuted;
    final border = highContrastOnDark
        ? Colors.white.withValues(alpha: 0.14)
        : tokens.border;
    final iconColor = highContrastOnDark ? const Color(0xFFF4F1EA) : tokens.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusMark),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (glyph != null) ...[
            AppIconGlyph(glyph!, size: 11, color: iconColor, strokeWidth: 1.65),
            const SizedBox(width: 5),
          ] else if (icon != null) ...[
            Icon(icon, size: 12, color: iconColor),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontUI,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              fontFeatures: AppTheme.tabular,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Architectural bookmark toggle (`44x44` hit target, Cobalt saved state).
class FavoriteToggle extends StatefulWidget {
  final bool saved;
  final bool busy;
  final VoidCallback onToggle;
  final bool compact;
  final bool bordered;
  final String? tooltip;

  const FavoriteToggle({
    super.key,
    required this.saved,
    required this.onToggle,
    this.busy = false,
    this.compact = false,
    this.bordered = false,
    this.tooltip,
  });

  @override
  State<FavoriteToggle> createState() => _FavoriteToggleState();
}

class _FavoriteToggleState extends State<FavoriteToggle> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  void didUpdateWidget(FavoriteToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.busy && !oldWidget.busy && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final calm = reduceMotion(context);
    final saved = widget.saved;
    final label = widget.tooltip ?? (saved ? i10n.removeFromFavorites : i10n.addToFavorites);
    final bgColor = _hovered
        ? (saved
            ? tokens.actionSubtle
            : tokens.surfaceRaised.withValues(alpha: 0.75))
        : (saved
            ? tokens.actionSubtle.withValues(alpha: 0.72)
            : Colors.transparent);
    return Semantics(
      button: true,
      toggled: saved,
      label: label,
      child: Tooltip(
        message: label,
        child: AnimatedScale(
          scale: _pressed && !calm ? 0.92 : 1.0,
          duration: AppMotion.micro,
          curve: AppMotion.orbitalCurve,
          child: AnimatedContainer(
            duration: calm ? Duration.zero : AppMotion.micro,
            curve: AppMotion.orbitalCurve,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusControl),
              border: widget.bordered || saved
                  ? Border.all(
                      color: saved
                          ? tokens.accentLabel.withValues(alpha: 0.65)
                          : _hovered
                              ? tokens.hairlineHi
                              : tokens.controlBorder,
                      width: 1,
                    )
                  : null,
            ),
            foregroundDecoration: _focused
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                    border: Border.all(color: tokens.focus, width: 1.5),
                  )
                : null,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusControl),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                hoverColor: Colors.transparent,
                focusColor: Colors.transparent,
                onHover: (v) => setState(() => _hovered = v),
                onHighlightChanged: (v) => setState(() => _pressed = v),
                onFocusChange: (v) => setState(() => _focused = v),
                onTap: widget.busy
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        widget.onToggle();
                      },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: widget.compact ? 8 : 10),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: calm ? Duration.zero : AppMotion.control,
                        switchInCurve: AppMotion.orbitalCurve,
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: AppIconGlyph(
                          saved ? AppGlyph.bookmarkPlateFilled : AppGlyph.bookmarkPlate,
                          key: ValueKey(saved),
                          size: 17,
                          color: saved
                              ? tokens.accentLabel
                              : _hovered
                                  ? tokens.text
                                  : tokens.textMuted,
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
    );
  }
}

/// Option item for [MachinedSegmentedControl].
class MachinedSegment<T> {
  final T value;
  final String label;
  final AppGlyph? glyph;
  const MachinedSegment({required this.value, required this.label, this.glyph});
}

/// Crisp architectural segmented selector with Cobalt meridian underline tick.
class MachinedSegmentedControl<T> extends StatelessWidget {
  final List<MachinedSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onSelected;

  const MachinedSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    final calm = reduceMotion(context);
    return Container(
      decoration: BoxDecoration(
        color: dark ? tokens.surface : tokens.surfaceRaised,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: tokens.controlBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(max(0.0, AppTheme.radiusControl - 1)),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < segments.length; i++) ...[
                if (i > 0) Container(width: 1, color: tokens.controlBorder),
                Expanded(
                  child: _SegmentButton<T>(
                    segment: segments[i],
                    isSelected: segments[i].value == selected,
                    calm: calm,
                    onTap: () {
                      if (segments[i].value != selected) {
                        onSelected(segments[i].value);
                      }
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentButton<T> extends StatefulWidget {
  final MachinedSegment<T> segment;
  final bool isSelected;
  final bool calm;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.segment,
    required this.isSelected,
    required this.calm,
    required this.onTap,
  });

  @override
  State<_SegmentButton<T>> createState() => _SegmentButtonState<T>();
}

class _SegmentButtonState<T> extends State<_SegmentButton<T>> {
  bool _hovered = false;
  bool _focused = false;

  void _handleTap() {
    if (!widget.isSelected) {
      HapticFeedback.selectionClick();
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    final isSelected = widget.isSelected;
    final calm = widget.calm;
    final segment = widget.segment;

    return Semantics(
      button: true,
      selected: isSelected,
      label: segment.label,
      excludeSemantics: true,
      onTap: _handleTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          onHover: (v) => setState(() => _hovered = v),
          onFocusChange: (v) => setState(() => _focused = v),
          onTap: _handleTap,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedContainer(
                duration: calm ? Duration.zero : AppMotion.micro,
                curve: AppMotion.orbitalCurve,
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (dark ? tokens.surfaceRaised : tokens.surface)
                      : _hovered
                          ? (dark
                              ? tokens.surfaceRaised.withValues(alpha: 0.48)
                              : tokens.surface.withValues(alpha: 0.55))
                          : Colors.transparent,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (segment.glyph != null) ...[
                      AppIconGlyph(
                        segment.glyph!,
                        size: 14,
                        color: isSelected
                            ? tokens.text
                            : _hovered
                                ? tokens.text.withValues(alpha: 0.92)
                                : tokens.text.withValues(alpha: 0.74),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        segment.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontUI,
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected
                              ? tokens.text
                              : _hovered
                                  ? tokens.text.withValues(alpha: 0.95)
                                  : tokens.text.withValues(alpha: 0.76),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 2,
                child: AnimatedContainer(
                  duration: calm ? Duration.zero : AppMotion.micro,
                  curve: AppMotion.orbitalCurve,
                  color: isSelected ? tokens.accentLabel : Colors.transparent,
                ),
              ),
              if (_focused)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: tokens.focus, width: 1.5),
                      ),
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

/// A picture or video thumbnail from the archive. Records decoded natural
/// proportions into [spectralAtmosphere] once per URL so adaptive hero and
/// curatorial gallery surfaces respect true image proportions.
class ApodImage extends StatefulWidget {
  @visibleForTesting
  static ImageProvider Function(String url)? debugImageProvider;

  static ImageProvider? overrideProviderFor(String url) => debugImageProvider?.call(url);

  final String url;
  final String? thumbnailUrl;
  final bool isVideo;
  final BoxFit fit;
  final Color? background;
  final bool thumbnail;

  const ApodImage({
    super.key,
    required this.url,
    this.thumbnailUrl,
    this.isVideo = false,
    this.fit = BoxFit.cover,
    this.background,
    this.thumbnail = false,
  });

  @override
  State<ApodImage> createState() => _ApodImageState();
}

class _ApodImageState extends State<ApodImage> {
  ImageStream? _ratioStream;
  ImageStreamListener? _ratioListener;
  String? _listenedKey;

  String? _resolveUrl() => apodMediaThumbnailUrl(
        {
          'url': widget.url,
          if (widget.thumbnailUrl != null && widget.thumbnailUrl!.isNotEmpty)
            'thumbnail_url': widget.thumbnailUrl,
          'media_type': widget.isVideo ? 'video' : 'image',
        },
        width: widget.thumbnail ? 640 : null,
      );

  void _detachRatioListener() {
    if (_ratioStream != null && _ratioListener != null) {
      _ratioStream!.removeListener(_ratioListener!);
    }
    _ratioStream = null;
    _ratioListener = null;
  }

  void _ensureRatioProbe() {
    final resolved = _resolveUrl();
    if (resolved == null || resolved.isEmpty) {
      _detachRatioListener();
      _listenedKey = null;
      return;
    }
    final rawKey = widget.url.isNotEmpty ? apodImageUrl(widget.url) : '';
    final missingRaw = rawKey.isNotEmpty && spectralAtmosphere.aspectRatioFor(rawKey) == null;
    final missingResolved = spectralAtmosphere.aspectRatioFor(resolved) == null;
    if (!missingRaw && !missingResolved) return;
    if (_listenedKey == resolved) return;

    _detachRatioListener();
    _listenedKey = resolved;
    final provider = ApodImage.overrideProviderFor(resolved) ?? CachedNetworkImageProvider(resolved);
    final stream = provider.resolve(createLocalImageConfiguration(context));
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, synchronousCall) {
        final w = info.image.width.toDouble();
        final h = info.image.height.toDouble();
        void record() {
          if (rawKey.isNotEmpty) {
            spectralAtmosphere.recordAspectRatio(rawKey, w, h);
          }
          spectralAtmosphere.recordAspectRatio(resolved, w, h);
          if (!widget.isVideo) {
            spectralAtmosphere.probeBrightDiagramFor(resolved, info.image);
            if (rawKey.isNotEmpty) {
              spectralAtmosphere.probeBrightDiagramFor(rawKey, info.image);
            }
          }
        }

        if (synchronousCall) {
          WidgetsBinding.instance.addPostFrameCallback((_) => record());
        } else {
          record();
        }
        if (_ratioListener == listener) {
          _detachRatioListener();
        }
      },
      onError: (_, __) {
        if (_ratioListener == listener) {
          _detachRatioListener();
        }
      },
    );
    _ratioStream = stream;
    _ratioListener = listener;
    stream.addListener(listener);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ensureRatioProbe();
  }

  @override
  void didUpdateWidget(ApodImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.thumbnailUrl != widget.thumbnailUrl ||
        oldWidget.isVideo != widget.isVideo ||
        oldWidget.thumbnail != widget.thumbnail) {
      _listenedKey = null;
      _ensureRatioProbe();
    }
  }

  @override
  void dispose() {
    _detachRatioListener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final resolved = _resolveUrl();
    final hasImage = resolved != null && resolved.isNotEmpty;
    final placeholderColor = widget.background ?? tokens.surface;
    final darkPlate = placeholderColor.computeLuminance() < 0.2;
    final errorIconColor = darkPlate ? const Color(0xFFB5B2AA) : tokens.textMuted;
    final missingVideoBackdrop = darkPlate ? const Color(0xFF151923) : tokens.surfaceRaised;
    final testProvider =
        hasImage ? ApodImage.overrideProviderFor(resolved) : null;
    final rawKey = widget.url.isNotEmpty ? apodImageUrl(widget.url) : '';

    return ValueListenableBuilder<Map<String, double>>(
      valueListenable: spectralAtmosphere.aspectRatios,
      builder: (context, _, __) {
        final perUrlBright =
            spectralAtmosphere.isBrightDiagramFor(resolved) ||
            spectralAtmosphere.isBrightDiagramFor(rawKey);
        final activeKey = spectralAtmosphere.activeKey;
        final matchesActive = activeKey != null &&
            (activeKey == resolved || activeKey == rawKey);
        final globalBright = widget.fit == BoxFit.contain &&
            (matchesActive || activeKey == null) &&
            spectralAtmosphere.palette.value.isBrightDiagram;
        final brightDiagram =
            !widget.isVideo &&
            tokens.brightness == Brightness.dark &&
            (perUrlBright || globalBright);

        Widget wrapBrightSafe(Widget child) => brightDiagram
            ? ColorFiltered(
                colorFilter: const ColorFilter.mode(Color(0xFFE6E9F0), BlendMode.modulate),
                child: child,
              )
            : child;

        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: brightDiagram ? const Color(0xFFE6E9F0) : placeholderColor),
            if (!hasImage && widget.isVideo)
              ColoredBox(color: missingVideoBackdrop),
            if (testProvider != null)
              wrapBrightSafe(
                Image(
                  image: testProvider,
                  fit: widget.fit,
                  width: double.infinity,
                  height: double.infinity,
                ),
              )
            else if (hasImage)
              wrapBrightSafe(
                CachedNetworkImage(
                  imageUrl: resolved,
                  fit: widget.fit,
                  width: double.infinity,
                  height: double.infinity,
                  memCacheWidth: widget.thumbnail ? 640 : null,
                  fadeInDuration: reduceMotion(context) ? Duration.zero : AppMotion.control,
                  fadeOutDuration: Duration.zero,
                  placeholder: (_, __) => const Skeleton(radius: 0),
                  errorWidget: (context, _, __) => Center(
                    child: Icon(Icons.broken_image_outlined, color: errorIconColor),
                  ),
                ),
              ),
            if (widget.isVideo)
              Center(
                child: Container(
                  width: widget.thumbnail ? 42 : 54,
                  height: widget.thumbnail ? 32 : 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                    color: const Color(0xCC050608),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                  ),
                  child: Center(
                    child: AppIconGlyph(
                      AppGlyph.playFrame,
                      color: const Color(0xFFF4F1EA),
                      size: widget.thumbnail ? 15 : 19,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Whether the reader asked for less motion in their system settings.
bool reduceMotion(BuildContext context) => MediaQuery.of(context).disableAnimations;

/// The picture currently in focus. It subtly tints the deep spectral backdrop.
final ambientPicture = ValueNotifier<String?>(null);

/// Sets the ambient picture and extracts its non-blocking Spectral palette and
/// natural aspect ratio; clears cleanly when no thumbnail exists.
void setAmbientFrom(Map? apod) {
  final isVideo = apod?['media_type'] == 'video';
  final resolved = apodMediaThumbnailUrl(apod, width: 240);
  if (resolved == null || resolved.isEmpty) {
    ambientPicture.value = null;
    spectralAtmosphere.clearActive();
    return;
  }
  ambientPicture.value = resolved;
  final fullThumb = apodMediaThumbnailUrl(apod) ?? resolved;
  final cacheKey = (apod?['url'] as String?)?.isNotEmpty == true
      ? apodImageUrl(apod!['url'] as String)
      : fullThumb;
  final ImageProvider provider = ApodImage.debugImageProvider != null
      ? ApodImage.debugImageProvider!(fullThumb)
      : CachedNetworkImageProvider(resolved);
  unawaited(
    spectralAtmosphere.analyzeProvider(
      cacheKey,
      provider,
      isVideo: isVideo,
    ),
  );
}

/// Dynamic Spectral Atmosphere canvas: warm-stone paper in light mode and
/// observatory void in dark mode, illuminated subtly by reflected light from the
/// active astronomical observation.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (tokens.brightness == Brightness.light) {
      return const SpectralAtmosphereBackdrop();
    }
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const SpectralAtmosphereBackdrop(),
          ValueListenableBuilder<String?>(
            valueListenable: ambientPicture,
            builder: (context, url, _) => AnimatedSwitcher(
              duration: AppMotion.duration(context, AppMotion.atmosphere),
              child: url == null
                  ? const SizedBox.expand()
                  : Opacity(
                      key: ValueKey(url),
                      opacity: 0.12,
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 84, sigmaY: 84, tileMode: TileMode.clamp),
                        child: ApodImage.debugImageProvider != null
                            ? Image(
                                image: ApodImage.debugImageProvider!(url),
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              )
                            : CachedNetworkImage(
                                imageUrl: url,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                                errorWidget: (_, __, ___) => const SizedBox.expand(),
                              ),
                      ),
                    ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  tokens.background.withValues(alpha: 0.56),
                  tokens.background.withValues(alpha: 0.88),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Darkens the lower edge of overlay photography when white text sits over it.
const photoScrim = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  stops: [0.45, 0.72, 1],
  colors: [Colors.transparent, Color(0xA6050608), Color(0xE0050608)],
);

/// The same for a large frame when metadata sits over the edge.
const heroScrim = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  stops: [0.62, 0.84, 1],
  colors: [Colors.transparent, Color(0x99050608), Color(0xDF050608)],
);

/// Starts downloading a day's full picture so it is ready when opened.
void precacheApod(BuildContext context, Map? apod) {
  final resolved = apodMediaThumbnailUrl(apod);
  if (resolved == null || resolved.isEmpty || apod?['media_type'] == 'video') return;
  final provider = ApodImage.debugImageProvider != null
      ? ApodImage.debugImageProvider!(resolved)
      : CachedNetworkImageProvider(resolved);
  precacheImage(provider, context).ignore();
}

/// Fades and rises slightly into place, staggered by [index].
class Reveal extends StatelessWidget {
  final int index;
  final Widget child;
  const Reveal({super.key, required this.child, this.index = 0});

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    const base = 340;
    final delay = 36 * index.clamp(0, 8);
    final total = base + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(offset: Offset(0, (1 - value) * 10), child: child),
      ),
    );
  }
}

/// Keeps a photograph's sharp frame radius while transitioning to detail.
Widget roundedFlight(
  BuildContext flightContext,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext from,
  BuildContext to,
) {
  final hero = (direction == HeroFlightDirection.push ? from : to).widget as Hero;
  return AnimatedBuilder(
    animation: animation,
    builder: (context, child) => ClipRRect(
      borderRadius: BorderRadius.circular((1 - animation.value) * AppTheme.radius),
      child: child,
    ),
    child: hero.child,
  );
}

enum GlassEdge { none, top, bottom }

/// Subtle frosted surface for floating bars and sheets.
class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final GlassEdge bordered;
  const Glass({super.key, required this.child, this.radius = AppTheme.radius, this.bordered = GlassEdge.none});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final line = BorderSide(color: tokens.border);
    final bg = tokens.brightness == Brightness.dark
        ? tokens.background.withValues(alpha: 0.92)
        : tokens.background.withValues(alpha: 0.94);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius > 0 && bordered == GlassEdge.none
                ? BorderRadius.circular(radius)
                : null,
            border: bordered == GlassEdge.none
                ? Border.all(color: tokens.border)
                : Border(
                    top: bordered == GlassEdge.top ? line : BorderSide.none,
                    bottom: bordered == GlassEdge.bottom ? line : BorderSide.none,
                  ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Crisp matte icon button for navigation over darkroom or stage canvases.
class GlassIconButton extends StatelessWidget {
  final IconData? icon;
  final AppGlyph? glyph;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;
  const GlassIconButton({
    super.key,
    this.icon,
    this.glyph,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? const Color(0xFFF4F1EA);
    final child = glyph != null
        ? AppIconGlyph(glyph!, key: ValueKey(glyph), color: resolvedColor, size: 18)
        : Icon(icon ?? Icons.close_rounded, key: ValueKey(icon), color: resolvedColor, size: 20);
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xD9050608),
        foregroundColor: resolvedColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        ),
        minimumSize: const Size(44, 44),
      ).copyWith(
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return Colors.white.withValues(alpha: 0.22);
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.focused)) {
            return Colors.white.withValues(alpha: 0.14);
          }
          return Colors.transparent;
        }),
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return const BorderSide(color: Color(0xFF8AA8FF), width: 2);
          }
          if (states.contains(WidgetState.hovered)) {
            return BorderSide(color: Colors.white.withValues(alpha: 0.34));
          }
          return BorderSide(color: Colors.white.withValues(alpha: 0.18));
        }),
      ),
      icon: AnimatedSwitcher(
        duration: reduceMotion(context) ? Duration.zero : AppTheme.motionNormal,
        switchInCurve: Curves.easeOutBack,
        transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
        child: child,
      ),
    );
  }
}

/// Animated placeholder while data or media loads; stops shimmer under reduced motion.
class Skeleton extends StatelessWidget {
  final double? height;
  final double radius;
  const Skeleton({super.key, this.height, this.radius = AppTheme.radius});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final box = Container(
      height: height,
      decoration: BoxDecoration(
        color: tokens.surfaceRaised,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    if (reduceMotion(context)) return box;
    return Shimmer.fromColors(
      baseColor: tokens.surfaceRaised,
      highlightColor: tokens.border,
      child: box,
    );
  }
}

/// Sharp museum archival card: unobstructed plate above, quiet metadata below.
class ApodCard extends StatefulWidget {
  final Map apod;
  final double aspectRatio;
  final String? eyebrow;
  final VoidCallback? onRemove;
  final VoidCallback? onReturned;
  const ApodCard({
    super.key,
    required this.apod,
    this.aspectRatio = 4 / 5,
    this.eyebrow,
    this.onRemove,
    this.onReturned,
  });

  @override
  State<ApodCard> createState() => _ApodCardState();
}

class _ApodCardState extends State<ApodCard> {
  bool _hover = false;
  bool _pressed = false;
  bool _focused = false;
  bool _removeHovered = false;
  bool _removeFocused = false;

  Future<void> _openDay(String date) async {
    precacheApod(context, widget.apod);
    await Navigator.of(context, rootNavigator: true).pushNamed(AppRoutes.day(date));
    widget.onReturned?.call();
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final calm = reduceMotion(context);
    final apod = widget.apod;
    final date = (apod['date'] ?? '') as String;
    final title = (apod['title'] ?? '') as String;
    final isVideo = apod['media_type'] == 'video';
    final dateLabel = widget.eyebrow ?? shortDate(date, Localizations.localeOf(context).languageCode);
    final semanticsLabel = [
      if (title.isNotEmpty) title,
      if (dateLabel.isNotEmpty) dateLabel,
      if (isVideo) i10n.videoPlayHint,
    ].join('. ');

    return AnimatedScale(
      scale: _pressed && !calm ? 0.985 : 1,
      duration: AppTheme.motionFast,
      curve: Curves.easeOut,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: widget.aspectRatio,
            child: AnimatedContainer(
              duration: calm ? Duration.zero : AppMotion.micro,
              curve: AppMotion.orbitalCurve,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radius),
                border: Border.all(
                  color: _hover ? tokens.hairlineHi : tokens.border,
                  width: 1,
                ),
              ),
              foregroundDecoration: _focused
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                      border: Border.all(color: tokens.focus, width: 2),
                    )
                  : null,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(max(0.0, AppTheme.radius - 1)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Semantics(
                      button: true,
                      label: semanticsLabel,
                      excludeSemantics: true,
                      onTap: () => _openDay(date),
                      child: Material(
                        color: const Color(0xFF050608),
                        child: InkWell(
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          splashFactory: NoSplash.splashFactory,
                          onHover: (value) => setState(() => _hover = value),
                          onHighlightChanged: (value) => setState(() => _pressed = value),
                          onFocusChange: (value) => setState(() => _focused = value),
                          onTap: () => _openDay(date),
                          child: AnimatedScale(
                            scale: _hover && !calm ? 1.025 : 1,
                            duration: calm ? Duration.zero : const Duration(milliseconds: 320),
                            curve: AppMotion.orbitalCurve,
                            child: Hero(
                              tag: 'apod-$date',
                              flightShuttleBuilder: roundedFlight,
                              child: ApodImage(
                                url: (apod['url'] ?? '') as String,
                                thumbnailUrl: apod['thumbnail_url'] as String?,
                                isVideo: isVideo,
                                fit: isVideo ? BoxFit.contain : BoxFit.cover,
                                background: const Color(0xFF050608),
                                thumbnail: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (widget.onRemove != null)
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Tooltip(
                          message: i10n.removeFromFavorites,
                          child: Semantics(
                            button: true,
                            label: i10n.removeFromFavorites,
                            excludeSemantics: true,
                            onTap: widget.onRemove,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                                hoverColor: Colors.transparent,
                                focusColor: Colors.transparent,
                                splashFactory: NoSplash.splashFactory,
                                onHover: (v) => setState(() => _removeHovered = v),
                                onFocusChange: (v) => setState(() => _removeFocused = v),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  widget.onRemove?.call();
                                },
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                    child: AnimatedContainer(
                                      width: 30,
                                      height: 30,
                                      duration: calm ? Duration.zero : AppMotion.micro,
                                      curve: AppMotion.orbitalCurve,
                                      decoration: BoxDecoration(
                                        color: _removeHovered
                                            ? const Color(0xF0151923)
                                            : const Color(0xD8050608),
                                        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                                        border: Border.all(
                                          color: _removeFocused
                                              ? tokens.focus
                                              : _removeHovered
                                                  ? const Color(0x88F4F1EA)
                                                  : const Color(0x38F4F1EA),
                                          width: _removeFocused ? 1.5 : 1,
                                        ),
                                      ),
                                      child: const Center(
                                        child: AppIconGlyph(
                                          AppGlyph.bookmarkPlateFilled,
                                          size: 13,
                                          color: Color(0xFFF4F1EA),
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
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Semantics(
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radiusMark),
              onTap: () => _openDay(date),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${dateLabel.toUpperCase()}${isVideo ? ' · VIDEO' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.monoStyle(
                        context,
                        size: 10.5,
                        color: tokens.textMuted,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontUI,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        height: 1.28,
                        letterSpacing: -0.1,
                        color: tokens.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hairline editorial section (zero boxed container card around settings blocks).
class SectionGroup extends StatelessWidget {
  final String title;
  final Widget child;
  const SectionGroup({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: tokens.border, height: 1),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontFamily: AppTheme.fontUI,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: child),
        ],
      ),
    );
  }
}

/// Editorial masonry wall with adaptive columns (2 mobile, 3 tablet, 4 desktop).
class ApodMasonry<T> extends StatelessWidget {
  final List<T> items;
  final Widget Function(T item, double aspectRatio) builder;
  const ApodMasonry({super.key, required this.items, required this.builder});

  static const _shapes = [0.82, 1.08, 1.15, 0.76, 0.94, 1.02];

  static List<List<(int, double)>> _layout(int length, int count, double gap) {
    final columns = List.generate(count, (_) => <(int, double)>[]);
    final heights = List.filled(count, 0.0);
    for (var i = 0; i < length; i++) {
      final shape = _shapes[i % _shapes.length];
      var shortest = 0;
      for (var c = 1; c < count; c++) {
        if (heights[c] < heights[shortest] - 0.01) shortest = c;
      }
      columns[shortest].add((i, shape));
      heights[shortest] += 1 / shape + gap;
    }
    final tallest = heights.reduce(max);
    for (var c = 0; c < count; c++) {
      if (columns[c].isEmpty) continue;
      final (index, shape) = columns[c].last;
      columns[c].last = (index, 1 / (1 / shape + tallest - heights[c]));
    }
    return columns;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final count = constraints.maxWidth >= 1040
          ? 4
          : constraints.maxWidth >= 620
              ? 3
              : 2;
      const gap = 20.0;
      final slots = _layout(
        items.length,
        count,
        gap / ((constraints.maxWidth - gap * (count - 1)) / count),
      );
      final columns = [
        for (final column in slots)
          [
            for (final (index, shape) in column)
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Reveal(index: index, child: builder(items[index], shape)),
              ),
          ],
      ];
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var c = 0; c < count; c++) ...[
            if (c > 0) const SizedBox(width: gap),
            Expanded(child: Column(children: columns[c])),
          ],
        ],
      );
    });
  }
}

/// Quiet, unboxed empty and error states with clear next action.
class StateMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool useBrandMark;

  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
    this.useBrandMark = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.tokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              useBrandMark
                  ? BrandMark(
                      variant: tokens.brightness == Brightness.dark
                          ? BrandVariant.solar
                          : BrandVariant.core,
                      size: 36,
                      decorative: true,
                    )
                  : Icon(icon, size: 28, color: tokens.textMuted),
              const SizedBox(height: 18),
              Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
              if (body != null) ...[
                const SizedBox(height: 8),
                Text(body!, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
              ],
              if (onAction != null) ...[
                const SizedBox(height: 24),
                FilledButton(onPressed: onAction, child: Text(actionLabel ?? '')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// False while this screen is still sliding in.
bool routeSettled(BuildContext context) => ModalRoute.of(context)?.animation?.isCompleted ?? true;

/// A day without a picture is empty, not broken.
bool isMissingDay(int? code) => code == 400 || code == 404;
String apodErrorTitle(AppLocalizations i10n, int? code) => isMissingDay(code) ? i10n.noPictureTitle : i10n.genericError;
IconData apodErrorIcon(int? code) => isMissingDay(code) ? Icons.image_not_supported_outlined : Icons.cloud_off_rounded;

/// Friendly localized NASA failure message.
String apodErrorText(AppLocalizations i10n, int? code) => switch (code) {
      400 => i10n.errorBadDate,
      401 || 403 => i10n.errorKey,
      404 => i10n.errorNotFound,
      429 => i10n.errorRateLimit,
      500 || 502 || 503 => i10n.errorNasa,
      504 => i10n.errorTimeout,
      _ => i10n.errorConnection,
    };

enum ToastTone { success, neutral, error }

/// Short confirmations as a sharp matte notification bar above the nav.
class Toaster {
  final ScaffoldMessengerState _messenger;
  final bool _desktop;
  Toaster.of(BuildContext context)
      : _messenger = ScaffoldMessenger.of(context),
        _desktop = context.isDesktop;

  void show(
    String message, {
    IconData icon = Icons.check_rounded,
    ToastTone tone = ToastTone.success,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          padding: EdgeInsets.zero,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(16, 0, 16, _desktop ? 24 : 74),
          duration: Duration(milliseconds: actionLabel == null ? 2600 : 4500),
          content: Center(
            child: _Toast(
              message: message,
              icon: icon,
              tone: tone,
              actionLabel: actionLabel,
              onAction: onAction,
              messenger: _messenger,
            ),
          ),
        ),
      );
  }
}

class _Toast extends StatelessWidget {
  final String message;
  final IconData icon;
  final ToastTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final ScaffoldMessengerState messenger;
  const _Toast({
    required this.message,
    required this.icon,
    required this.tone,
    required this.messenger,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    final accent = switch (tone) {
      ToastTone.success => tokens.accentLabel,
      ToastTone.neutral => tokens.textMuted,
      ToastTone.error => tokens.danger,
    };
    final bar = Container(
      constraints: const BoxConstraints(maxWidth: 440, minHeight: 48),
      padding: EdgeInsets.fromLTRB(14, 8, actionLabel == null ? 16 : 8, 8),
      decoration: BoxDecoration(
        color: tokens.surfaceRaised,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: tokens.hairlineHi),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.42 : 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: accent),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.text,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: () {
                messenger.hideCurrentSnackBar();
                onAction?.call();
              },
              child: Text(actionLabel!, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ],
      ),
    );
    if (reduceMotion(context)) return bar;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 200),
      curve: const Cubic(0.23, 1, 0.32, 1),
      builder: (context, t, child) => Transform.translate(
        offset: Offset(0, 6 * (1 - t)),
        child: Opacity(opacity: t, child: child),
      ),
      child: bar,
    );
  }
}
