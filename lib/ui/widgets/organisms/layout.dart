import 'dart:async' show unawaited;
import 'dart:collection' show Queue;
import 'dart:math' show max, min;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/responsive/responsive.dart';
import 'package:nasa_apod/ui/theme/app_motion.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';

/// App shell: Editorial masthead on desktop, flush architectural bottom bar on mobile.
class Layout extends StatefulWidget {
  final Widget child;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// False when the page builds its own scrollable list lazily.
  final bool scrollable;

  /// Optional override when the user taps the already-active navigation item.
  /// When omitted, [Layout] smoothly scrolls the active page back to top.
  final VoidCallback? onRetapCurrentTab;

  const Layout({
    super.key,
    required this.child,
    required this.currentIndex,
    required this.onTap,
    this.scrollable = true,
    this.onRetapCurrentTab,
  });

  static const _headerHeight = 60.0;

  /// Space a page must leave clear at the top and bottom.
  static double topInset(BuildContext context) =>
      MediaQuery.of(context).padding.top + (context.isDesktop ? _headerHeight + 16 : 12);
  static double bottomInset(BuildContext context) =>
      MediaQuery.of(context).padding.bottom + (context.isDesktop ? 56 : 80);

  @override
  State<Layout> createState() => _LayoutState();
}

class _LayoutState extends State<Layout> {
  ScrollController? _scrollController;
  final GlobalKey _bodyKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.scrollable) {
      _scrollController = ScrollController();
    }
  }

  @override
  void didUpdateWidget(Layout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scrollable && _scrollController == null) {
      _scrollController = ScrollController();
    } else if (!widget.scrollable && _scrollController != null) {
      _scrollController!.dispose();
      _scrollController = null;
    }
  }

  @override
  void dispose() {
    _scrollController?.dispose();
    super.dispose();
  }

  void _scrollPositionToTop(BuildContext context, ScrollPosition position) {
    if (!position.hasPixels || position.pixels <= 0) return;
    if (reduceMotion(context)) {
      position.jumpTo(0.0);
    } else {
      unawaited(
        position.animateTo(
          0.0,
          duration: AppMotion.layout,
          curve: AppMotion.orbitalCurve,
        ),
      );
    }
  }

  ScrollableState? _findVerticalScrollable(BuildContext root) {
    final queue = Queue<Element>();
    root.visitChildElements(queue.add);
    while (queue.isNotEmpty) {
      final element = queue.removeFirst();
      if (element is StatefulElement) {
        final state = element.state;
        if (state is ScrollableState &&
            state.position.axis == Axis.vertical &&
            state.position.hasPixels) {
          return state;
        }
      }
      element.visitChildElements(queue.add);
    }
    return null;
  }

  void _scrollToTop(BuildContext context) {
    if (widget.scrollable &&
        _scrollController != null &&
        _scrollController!.hasClients) {
      for (final position in _scrollController!.positions) {
        if (position.axis == Axis.vertical) {
          _scrollPositionToTop(context, position);
        }
      }
      return;
    }

    final primary = PrimaryScrollController.maybeOf(context);
    if (primary != null && primary.hasClients) {
      for (final position in primary.positions) {
        if (position.axis == Axis.vertical) {
          _scrollPositionToTop(context, position);
        }
      }
      return;
    }

    final bodyContext = _bodyKey.currentContext;
    if (bodyContext != null) {
      final scrollable = _findVerticalScrollable(bodyContext);
      if (scrollable != null) {
        _scrollPositionToTop(context, scrollable.position);
      }
    }
  }

  void _handleNavTap(int i) {
    if (i == widget.currentIndex) {
      if (widget.onRetapCurrentTab != null) {
        widget.onRetapCurrentTab!();
      } else {
        _scrollToTop(context);
      }
      return;
    }
    widget.onTap(i);
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final isDesktop = context.isDesktop;
    final tokens = context.tokens;

    final items = <_NavItem>[
      _NavItem(i10n.today, AppGlyph.solarMeridian),
      _NavItem(i10n.favorites, AppGlyph.bookmarkPlate),
      _NavItem(i10n.settings, AppGlyph.orbitalRings),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: tokens.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: AppBackground()),
            Positioned.fill(
              child: widget.scrollable
                  ? SingleChildScrollView(
                      controller: _scrollController,
                      padding: EdgeInsets.only(
                        top: Layout.topInset(context),
                        bottom: Layout.bottomInset(context),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isDesktop)
                            const PageBody(
                              child: Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: AppodLogo(),
                                  ),
                                ),
                              ),
                            ),
                          widget.child,
                        ],
                      ),
                    )
                  : KeyedSubtree(key: _bodyKey, child: widget.child),
            ),
            if (isDesktop)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _EditorialMasthead(
                  items: items,
                  currentIndex: widget.currentIndex,
                  onTap: _handleNavTap,
                  todayLabel: i10n.today,
                ),
              )
            else
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _FlushMobileBar(
                  items: items,
                  currentIndex: widget.currentIndex,
                  onTap: _handleNavTap,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Header lockup with independently sized symbol and wordmark.
class AppodLogo extends StatelessWidget {
  const AppodLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final desktop = context.isDesktop;
    return BrandLockup(
      markSize: desktop ? 34 : 30,
      wordmarkSize: desktop ? 23 : 21,
      spacing: 6,
      color: context.tokens.text,
    );
  }
}

class _NavItem {
  final String label;
  final AppGlyph glyph;
  const _NavItem(this.label, this.glyph);
}

/// Desktop frosted-glass architectural masthead (`60px` height).
class _EditorialMasthead extends StatelessWidget {
  final List<_NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final String todayLabel;

  const _EditorialMasthead({
    required this.items,
    required this.currentIndex,
    required this.onTap,
    required this.todayLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dark = tokens.brightness == Brightness.dark;
    final padding = MediaQuery.of(context).padding;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.background.withValues(alpha: dark ? 0.76 : 0.92),
            border: Border(bottom: BorderSide(color: tokens.border)),
          ),
          padding: EdgeInsets.only(top: padding.top),
          child: SizedBox(
            height: Layout._headerHeight,
            child: PageBody(
              child: SizedBox(
                height: Layout._headerHeight,
                child: Row(
                  children: [
                    currentIndex == 0
                        ? const AppodLogo()
                        : Semantics(
                            button: true,
                            label: todayLabel,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                              onTap: () => onTap(0),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                child: AppodLogo(),
                              ),
                            ),
                          ),
                    if (context.screenWidth >= 1024) ...[
                      const SizedBox(width: 18),
                      Container(width: 1, height: 16, color: tokens.border),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Text(
                          'APOD ARCHIVE · 1995—2026',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.monoStyle(
                            context,
                            size: 10.5,
                            color: tokens.textMuted,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ] else
                      const Spacer(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Padding(
                            padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                            child: _TopNavLink(
                              ordinal: '0${i + 1}',
                              label: items[i].label,
                              selected: i == currentIndex,
                              onTap: () => onTap(i),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Architectural desktop nav link with JetBrainsMono ordinal prefix and Cobalt laser underline.
class _TopNavLink extends StatefulWidget {
  final String ordinal;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TopNavLink({
    required this.ordinal,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_TopNavLink> createState() => _TopNavLinkState();
}

class _TopNavLinkState extends State<_TopNavLink> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final calm = reduceMotion(context);
    final selected = widget.selected;
    final color = selected || _hovered ? tokens.text : tokens.textMuted;

    return Semantics(
      button: true,
      selected: selected,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          onHover: (v) => setState(() => _hovered = v),
          onFocusChange: (v) => setState(() => _focused = v),
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minWidth: 48),
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: calm ? Duration.zero : AppMotion.micro,
                  curve: AppMotion.orbitalCurve,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: !selected && _hovered
                        ? tokens.surfaceRaised.withValues(alpha: 0.50)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  ),
                  foregroundDecoration: _focused
                      ? BoxDecoration(
                          border: Border.all(color: tokens.focus, width: 1.5),
                          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                        )
                      : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        widget.ordinal,
                        style: AppTheme.monoStyle(
                          context,
                          size: 10.0,
                          weight: FontWeight.w500,
                          letterSpacing: 0.6,
                          color: tokens.textMuted,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.label,
                        style: TextStyle(
                          fontFamily: AppTheme.fontUI,
                          fontSize: 13.5,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                          letterSpacing: 0.05,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 0,
                  height: 2,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final maxWidth = constraints.maxWidth;
                      final tickWidth = selected
                          ? maxWidth
                          : _hovered
                              ? min(18.0, maxWidth)
                              : 0.0;
                      final tickColor = selected
                          ? tokens.accentLabel
                          : _hovered
                              ? tokens.accentLabel.withValues(alpha: 0.42)
                              : Colors.transparent;
                      return Center(
                        child: AnimatedContainer(
                          duration: calm ? Duration.zero : AppMotion.micro,
                          curve: AppMotion.orbitalCurve,
                          width: tickWidth,
                          height: 2,
                          color: tickColor,
                        ),
                      );
                    },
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

/// Full-width architectural mobile bottom navigation bar (`54px` height, top-edge Cobalt meridian needle).
class _FlushMobileBar extends StatelessWidget {
  final List<_NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _FlushMobileBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.2);
    final barHeight = max(54.0, 34.0 + 13.0 * textScale);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.background.withValues(alpha: 0.94),
            border: Border(
              top: BorderSide(color: tokens.border),
            ),
          ),
          padding: EdgeInsets.only(bottom: bottomPadding),
          child: SizedBox(
            height: barHeight,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: _FlushTabItem(
                          item: items[i],
                          selected: i == currentIndex,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onTap(i);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlushTabItem extends StatefulWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;
  const _FlushTabItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_FlushTabItem> createState() => _FlushTabItemState();
}

class _FlushTabItemState extends State<_FlushTabItem> {
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final calm = reduceMotion(context);
    final selected = widget.selected;
    final fgColor = selected
        ? tokens.text
        : _hovered
            ? tokens.text.withValues(alpha: 0.88)
            : tokens.textSubtle;

    return Semantics(
      button: true,
      selected: selected,
      label: widget.item.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          onHover: (v) => setState(() => _hovered = v),
          onHighlightChanged: (v) => setState(() => _pressed = v),
          onFocusChange: (v) => setState(() => _focused = v),
          onTap: widget.onTap,
          child: Container(
            foregroundDecoration: _focused
                ? BoxDecoration(
                    border: Border.all(color: tokens.focus, width: 1.5),
                  )
                : null,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: AnimatedContainer(
                    duration: calm ? Duration.zero : AppMotion.micro,
                    curve: AppMotion.orbitalCurve,
                    color: _hovered
                        ? tokens.surfaceRaised.withValues(alpha: 0.36)
                        : Colors.transparent,
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 2,
                  child: Center(
                    child: AnimatedContainer(
                      duration: calm ? Duration.zero : AppMotion.micro,
                      curve: AppMotion.orbitalCurve,
                      width: selected ? 28 : 0,
                      height: 2,
                      color: selected ? tokens.accentLabel : Colors.transparent,
                    ),
                  ),
                ),
                AnimatedScale(
                  scale: _pressed && !calm ? 0.94 : 1.0,
                  duration: AppMotion.micro,
                  curve: AppMotion.orbitalCurve,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIconGlyph(
                          widget.item.glyph,
                          color: fgColor,
                          size: 18,
                          strokeWidth: selected ? 1.85 : 1.55,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.monoStyle(
                            context,
                            size: 10.0,
                            weight: selected ? FontWeight.w600 : FontWeight.w500,
                            letterSpacing: 0.4,
                            color: fgColor,
                          ).copyWith(height: 1.15),
                        ),
                      ],
                    ),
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
