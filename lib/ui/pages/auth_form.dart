import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:nasa_apod/data/apod_cache.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/routes.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/brand/solar_trajectory.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/theme/spectral_atmosphere.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/ui/widgets/organisms/layout.dart';

/// Shared login and register screen: true full-bleed 50/50 architectural split
/// on desktop (`>= 905px`), quiet borderless studio stack on mobile.
class AuthForm extends StatefulWidget {
  final String title;
  final String submitLabel;
  final String switchLabel;
  final VoidCallback onSwitch;
  final int minPasswordLength;
  final Iterable<String> passwordAutofill;
  final Future<String?> Function(String email, String password) submit;

  const AuthForm({
    super.key,
    required this.title,
    required this.submitLabel,
    required this.switchLabel,
    required this.onSwitch,
    required this.submit,
    required this.passwordAutofill,
    this.minPasswordLength = 1,
  });

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final i10n = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final toast = Toaster.of(context);
    final message = await widget.submit(_email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (message != null && message.contains('Success')) {
      navigator.pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
    } else {
      final errorText = (message ?? '').trim().isEmpty ? i10n.genericError : message!.trim();
      toast.show(errorText, icon: Icons.error_outline_rounded, tone: ToastTone.error);
    }
  }

  Map<String, dynamic>? _latestAtmosphericApod() {
    final sorted = List<String>.from(ApodCache.instance.cachedDates)
      ..sort((a, b) => b.compareTo(a));
    for (final date in sorted) {
      final item = ApodCache.instance.get(date);
      if (item != null &&
          item['media_type'] == 'image' &&
          (item['url'] as String? ?? '').isNotEmpty) {
        return item;
      }
    }
    return null;
  }

  Widget _buildCosmicPoster(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final latest = _latestAtmosphericApod();
    final ambientUrl = latest != null ? (latest['url'] as String) : ambientPicture.value;
    final hasPlate = ambientUrl != null && ambientUrl.isNotEmpty;
    final palette = spectralAtmosphere.palette.value;
    final isEs = Localizations.localeOf(context).languageCode == 'es';
    const bone = Color(0xFFF4F1EA);
    const mutedBone = Color(0xFFB5B2AA);
    const subtleBone = Color(0xFF8C8A84);
    const cobalt = Color(0xFF8AA8FF);
    const darkroom = Color(0xFF050608);

    return ColoredBox(
      color: darkroom,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasPlate)
            Opacity(
              opacity: 0.70,
              child: ApodImage(
                url: ambientUrl,
                fit: BoxFit.cover,
                background: darkroom,
              ),
            )
          else
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.32, -0.30),
                  radius: 1.15,
                  colors: [
                    palette.primary.withValues(alpha: 0.22),
                    darkroom,
                  ],
                ),
              ),
              child: const Center(
                child: Opacity(
                  opacity: 0.16,
                  child: SolarTrajectoryIndicator(
                    size: 184,
                    solarGradient: true,
                    dotColor: cobalt,
                  ),
                ),
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.48, 1.0],
                colors: [
                  Color(0x47050608),
                  Color(0x88050608),
                  Color(0xF0050608),
                ],
              ),
            ),
          ),
          // Corner registration crosshairs
          const IgnorePointer(
            child: CustomPaint(
              painter: _CornerCrosshairsPainter(color: Color(0x4DF4F1EA)),
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(44),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: max(0.0, constraints.maxHeight - 88),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const SolarTrajectoryIndicator(
                          size: 16,
                          solarGradient: true,
                          dotColor: cobalt,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${isEs ? 'EDICIÓN DE ARCHIVO' : 'ARCHIVE EDITION'} · 1995–${DateTime.now().year}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.monoStyle(
                              context,
                              size: 11,
                              color: cobalt,
                              weight: FontWeight.w600,
                              letterSpacing: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 36),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const BrandLockup(
                          variant: BrandVariant.solar,
                          layout: BrandLockupLayout.stacked,
                          markSize: 48,
                          color: bone,
                        ),
                        const SizedBox(height: 22),
                        Text(
                          i10n.brandTagline,
                          style: AppTheme.editorialDisplay(
                            context,
                            size: 42,
                            height: 1.02,
                            color: bone,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          width: 40,
                          height: 1,
                          color: cobalt.withValues(alpha: 0.72),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          i10n.favoritesLocalHint,
                          style: theme.textTheme.bodyMedium?.copyWith(color: mutedBone),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          latest != null
                              ? '${isEs ? 'PLACA' : 'PLATE'} · ${latest['date']}'
                              : '${isEs ? 'EFEMÉRIDES' : 'EPHEMERIS'} · NASA APOD',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.monoStyle(
                            context,
                            size: 11,
                            color: subtleBone,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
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

  Widget _buildFormFields(BuildContext context, {required bool wide}) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;

    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              i10n.archiveSubtitle.toUpperCase(),
              style: AppTheme.monoStyle(
                context,
                size: 11,
                color: tokens.accentLabel,
                weight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              widget.title,
              style: AppTheme.editorialDisplay(
                context,
                size: wide ? 48 : 38,
                height: 1.02,
                color: tokens.text,
              ),
            ),
            const SizedBox(height: 28),
            TextFormField(
              controller: _email,
              decoration: InputDecoration(labelText: i10n.email),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return i10n.pleaseInterEmail;
                }
                if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value.trim())) {
                  return i10n.pleaseInterValidEmail;
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: i10n.password,
                suffixIcon: IconButton(
                  tooltip: i10n.showPassword,
                  icon: Icon(
                    _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 18,
                    color: tokens.textMuted,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              autofillHints: widget.passwordAutofill,
              onFieldSubmitted: (_) => _submit(),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return i10n.pleaseInterPassword;
                }
                if (value.length < widget.minPasswordLength) {
                  return i10n.digitsPass;
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  ),
                ),
                child: _loading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: tokens.onAction,
                        ),
                      )
                    : Text(widget.submitLabel),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: widget.onSwitch,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                ),
                child: _SwitchPrompt(label: widget.switchLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final wide = MediaQuery.of(context).size.width >= 905;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AppBackground()),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 24 : 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: tokens.border)),
                  ),
                  child: Row(
                    children: [
                      _BackToTodayButton(
                        label: i10n.today,
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        onTap: () {
                          final nav = Navigator.of(context);
                          if (nav.canPop()) {
                            nav.pop();
                          } else {
                            nav.pushReplacementNamed(AppRoutes.home);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _buildCosmicPoster(context)),
                            Container(width: 1, color: tokens.border),
                            Expanded(
                              child: LayoutBuilder(
                                builder: (context, constraints) => SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 48,
                                    vertical: 32,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: max(0.0, constraints.maxHeight - 64),
                                    ),
                                    child: Center(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 420),
                                        child: _buildFormFields(context, wide: true),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) => SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(0, 20, 0, 32),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: max(0.0, constraints.maxHeight - 52),
                              ),
                              child: Center(
                                child: PageBody(
                                  maxWidth: 420,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Align(
                                        alignment: Alignment.centerLeft,
                                        child: AppodLogo(),
                                      ),
                                      const SizedBox(height: 24),
                                      _buildFormFields(context, wide: false),
                                    ],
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
        ],
      ),
    );
  }
}

class _CornerCrosshairsPainter extends CustomPainter {
  final Color color;
  const _CornerCrosshairsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const inset = 22.0;
    const arm = 10.0;
    final corners = [
      const Offset(inset, inset),
      Offset(size.width - inset, inset),
      Offset(inset, size.height - inset),
      Offset(size.width - inset, size.height - inset),
    ];

    for (final c in corners) {
      canvas.drawLine(Offset(c.dx - arm / 2, c.dy), Offset(c.dx + arm / 2, c.dy), paint);
      canvas.drawLine(Offset(c.dx, c.dy - arm / 2), Offset(c.dx, c.dy + arm / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_CornerCrosshairsPainter old) => old.color != color;
}

class _BackToTodayButton extends StatefulWidget {
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  const _BackToTodayButton({
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_BackToTodayButton> createState() => _BackToTodayButtonState();
}

class _BackToTodayButtonState extends State<_BackToTodayButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final active = _hovered || _focused;
    final fg = active ? tokens.text : tokens.textMuted;

    return Semantics(
      button: true,
      label: widget.tooltip,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Material(
        color: _hovered
            ? tokens.surfaceRaised.withValues(alpha: 0.72)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          side: BorderSide(
            color: _focused
                ? tokens.focus
                : _hovered
                    ? tokens.border
                    : Colors.transparent,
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIconGlyph(AppGlyph.arrowLeft, size: 15, color: fg),
                  const SizedBox(width: 8),
                  Text(
                    widget.label,
                    style: TextStyle(
                      fontFamily: AppTheme.fontUI,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: fg,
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

class _SwitchPrompt extends StatefulWidget {
  final String label;
  const _SwitchPrompt({required this.label});

  @override
  State<_SwitchPrompt> createState() => _SwitchPromptState();
}

class _SwitchPromptState extends State<_SwitchPrompt> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final label = widget.label;
    final actionColor = _hovered ? tokens.accentLabel : tokens.text;
    final q = label.indexOf('?');

    Widget content;
    if (q < 0) {
      content = Container(
        padding: const EdgeInsets.only(bottom: 1),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: _hovered ? tokens.accentLabel : tokens.textMuted,
              width: 1,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTheme.fontUI,
            fontWeight: FontWeight.w500,
            color: actionColor,
          ),
        ),
      );
    } else {
      final prompt = label.substring(0, q + 1);
      final action = label.substring(q + 1).trim();
      content = Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          Text(
            prompt,
            style: TextStyle(
              fontFamily: AppTheme.fontUI,
              fontSize: 13.5,
              color: _hovered ? tokens.text : tokens.textMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
          Container(
            padding: const EdgeInsets.only(bottom: 1),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: actionColor, width: 1.1),
              ),
            ),
            child: Text(
              action,
              style: TextStyle(
                fontFamily: AppTheme.fontUI,
                fontSize: 13.5,
                color: actionColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    }

    return MouseRegion(
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: content,
    );
  }
}
