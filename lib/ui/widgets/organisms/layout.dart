import 'dart:math' show max;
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
class Layout extends StatelessWidget {
  final Widget child;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// False when the page builds its own scrollable list lazily.
  final bool scrollable;

  const Layout({
    super.key,
    required this.child,
    required this.currentIndex,
    required this.onTap,
    this.scrollable = true,
  });

  static const _headerHeight = 64.0;

  /// Space a page must leave clear at the top and bottom.
  static double topInset(BuildContext context) =>
      MediaQuery.of(context).padding.top + (context.isDesktop ? _headerHeight + 20 : 12);
  static double bottomInset(BuildContext context) =>
      MediaQuery.of(context).padding.bottom + (context.isDesktop ? 56 : 92);

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final isDesktop = context.isDesktop;
    final padding = MediaQuery.of(context).padding;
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
              child: scrollable
                  ? SingleChildScrollView(
                      padding: EdgeInsets.only(
                        top: topInset(context),
                        bottom: bottomInset(context),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isDesktop)
                            const PageBody(
                              child: Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: AppodLogo(size: 21),
                              ),
                            ),
                          child,
                        ],
                      ),
                    )
                  : child,
            ),
            if (isDesktop)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: Container(
                      decoration: BoxDecoration(
                        color: tokens.background.withValues(alpha: 0.92),
                        border: Border(bottom: BorderSide(color: tokens.border)),
                      ),
                      padding: EdgeInsets.only(top: padding.top),
                      child: SizedBox(
                        height: _headerHeight,
                        child: PageBody(
                          child: SizedBox(
                            height: _headerHeight,
                            child: Row(
                              children: [
                                currentIndex == 0
                                    ? const AppodLogo(size: 22)
                                    : Semantics(
                                        button: true,
                                        label: i10n.today,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                                          onTap: () => onTap(0),
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                            child: AppodLogo(size: 22),
                                          ),
                                        ),
                                      ),
                                if (context.screenWidth >= 1120) ...[
                                  const SizedBox(width: 20),
                                  Container(width: 1, height: 16, color: tokens.border),
                                  const SizedBox(width: 20),
                                  Flexible(
                                    child: Text(
                                      i10n.archiveSubtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontUI,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: tokens.textSubtle,
                                      ),
                                    ),
                                  ),
                                ] else
                                  const Spacer(),
                                if (context.screenWidth >= 1120) const Spacer(),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0; i < items.length; i++)
                                      Padding(
                                        padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                                        child: _TopNavLink(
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
                ),
              )
            else
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _FlushBottomBar(
                  items: items,
                  currentIndex: currentIndex,
                  onTap: onTap,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Primary brand lockup (sculpted v4 Analemma mark + lowercase `appod` wordmark).
class AppodLogo extends StatelessWidget {
  final Color? color;
  final double size;
  const AppodLogo({super.key, this.color, this.size = 24});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return BrandLockup(
      variant: tokens.brightness == Brightness.dark ? BrandVariant.solar : BrandVariant.core,
      markSize: size,
      color: color ?? tokens.text,
    );
  }
}

class _NavItem {
  final String label;
  final AppGlyph glyph;
  const _NavItem(this.label, this.glyph);
}

/// Quiet typographic desktop nav link with surgical Solar meridian tick on active route.
class _TopNavLink extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TopNavLink({required this.label, required this.selected, required this.onTap});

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
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        hoverColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        onHover: (v) => setState(() => _hovered = v),
        onFocusChange: (v) => setState(() => _focused = v),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: _focused
              ? BoxDecoration(
                  border: Border.all(color: tokens.focus, width: 1.5),
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                )
              : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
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
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 2,
                child: AnimatedContainer(
                  duration: calm ? Duration.zero : AppMotion.micro,
                  curve: AppMotion.orbitalCurve,
                  decoration: BoxDecoration(
                    color: selected ? tokens.accentLabel : Colors.transparent,
                    borderRadius: BorderRadius.circular(1),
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

/// Full-width architectural mobile bottom navigation bar (zero floating capsule/shadow).
class _FlushBottomBar extends StatelessWidget {
  final List<_NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _FlushBottomBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.2);
    final barHeight = max(56.0, 34.0 + 13.0 * textScale);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.surface.withValues(
              alpha: tokens.brightness == Brightness.dark ? 0.84 : 0.90,
            ),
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

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final calm = reduceMotion(context);
    final selected = widget.selected;

    return Semantics(
      button: true,
      selected: selected,
      label: widget.item.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: InkWell(
        onFocusChange: (v) => setState(() => _focused = v),
        onTap: widget.onTap,
        child: Container(
          decoration: _focused
              ? BoxDecoration(
                  border: Border.all(color: tokens.focus, width: 1.5),
                )
              : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIconGlyph(
                      widget.item.glyph,
                      color: selected ? tokens.text : tokens.textSubtle,
                      size: 17,
                      strokeWidth: selected ? 1.85 : 1.55,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontUI,
                        color: selected ? tokens.text : tokens.textSubtle,
                        fontSize: 10.5,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 5,
                width: selected ? 18 : 0,
                height: 2,
                child: AnimatedContainer(
                  duration: calm ? Duration.zero : AppMotion.micro,
                  curve: AppMotion.orbitalCurve,
                  decoration: BoxDecoration(
                    color: selected ? tokens.accentLabel : Colors.transparent,
                    borderRadius: BorderRadius.circular(1),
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
