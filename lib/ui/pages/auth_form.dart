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

/// Shared login and register screen: two-column editorial split on wide
/// screens, quiet borderless stack on mobile.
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

  Widget _buildAtmosphericStage(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final latest = _latestAtmosphericApod();
    final ambientUrl = latest != null ? (latest['url'] as String) : ambientPicture.value;
    final hasPlate = ambientUrl != null && ambientUrl.isNotEmpty;
    final palette = spectralAtmosphere.palette.value;
    final isEs = Localizations.localeOf(context).languageCode == 'es';
    const chalk = Color(0xFFF3F5FA);
    const mutedOnVoid = Color(0xFFC2CAE0);
    const cobalt = Color(0xFF82A0FF);
    const obsidianBg = Color(0xFF090B10);

    return Container(
      constraints: const BoxConstraints(minHeight: 460),
      decoration: BoxDecoration(
        color: obsidianBg,
        borderRadius: BorderRadius.circular(AppTheme.radiusHero),
        border: Border.all(color: tokens.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusHero),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (hasPlate)
              Positioned.fill(
                child: Opacity(
                  opacity: 0.64,
                  child: ApodImage(
                    url: ambientUrl,
                    fit: BoxFit.cover,
                    background: obsidianBg,
                  ),
                ),
              )
            else
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.35, -0.35),
                      radius: 1.1,
                      colors: [
                        palette.primary.withValues(alpha: 0.24),
                        obsidianBg,
                      ],
                    ),
                  ),
                  child: const Center(
                    child: Opacity(
                      opacity: 0.16,
                      child: SolarTrajectoryIndicator(
                        size: 164,
                        solarGradient: true,
                        dotColor: cobalt,
                      ),
                    ),
                  ),
                ),
              ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x33090B10),
                      Color(0x99090B10),
                      Color(0xEB090B10),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(32),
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
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${isEs ? 'Edición de archivo' : 'Archive Edition'} · 1995–${DateTime.now().year}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontUI,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            fontFeatures: AppTheme.tabular,
                            color: cobalt,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const BrandLockup(
                        variant: BrandVariant.solar,
                        layout: BrandLockupLayout.stacked,
                        markSize: 50,
                        color: chalk,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        i10n.brandTagline,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontUI,
                          fontSize: 21.5,
                          fontWeight: FontWeight.w400,
                          letterSpacing: -0.35,
                          height: 1.22,
                          color: chalk,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: 36,
                        height: 1,
                        color: cobalt.withValues(alpha: 0.65),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        i10n.favoritesLocalHint,
                        style: theme.textTheme.bodyMedium?.copyWith(color: mutedOnVoid),
                      ),
                      if (latest != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          '${isEs ? 'Placa' : 'Plate'} · ${latest['date']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontUI,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            fontFeatures: AppTheme.tabular,
                            color: Color(0xFF9AA4C0),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormFields(BuildContext context) {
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
              i10n.archiveSubtitle,
              style: TextStyle(
                fontFamily: AppTheme.fontUI,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: tokens.accentLabel,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.title,
              style: AppTheme.editorialDisplay(
                context,
                size: 42,
                height: 1.06,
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
    final wide = MediaQuery.of(context).size.width >= 900;
    final padding = MediaQuery.of(context).padding;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AppBackground()),
          Positioned.fill(
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: wide
                      ? PageBody(
                          maxWidth: 980,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 40),
                                    child: _buildAtmosphericStage(context),
                                  ),
                                ),
                                Expanded(
                                  flex: 6,
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 16),
                                    child: Center(child: _buildFormFields(context)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : PageBody(
                          maxWidth: 420,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: AppodLogo(size: 24),
                              ),
                              const SizedBox(height: 24),
                              _buildFormFields(context),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ),
          Positioned(
            top: padding.top + 14,
            left: wide ? 24 : 12,
            child: Semantics(
              button: true,
              label: MaterialLocalizations.of(context).backButtonTooltip,
              excludeSemantics: true,
              onTap: () {
                final nav = Navigator.of(context);
                if (nav.canPop()) {
                  nav.pop();
                } else {
                  nav.pushReplacementNamed(AppRoutes.home);
                }
              },
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                hoverColor: tokens.surfaceRaised,
                onTap: () {
                  final nav = Navigator.of(context);
                  if (nav.canPop()) {
                    nav.pop();
                  } else {
                    nav.pushReplacementNamed(AppRoutes.home);
                  }
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIconGlyph(AppGlyph.arrowLeft, size: 15, color: tokens.textMuted),
                        const SizedBox(width: 8),
                        Text(
                          i10n.today,
                          style: TextStyle(
                            fontFamily: AppTheme.fontUI,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchPrompt extends StatelessWidget {
  final String label;
  const _SwitchPrompt({required this.label});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final q = label.indexOf('?');
    if (q < 0) {
      return Container(
        padding: const EdgeInsets.only(bottom: 1),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: tokens.textMuted, width: 1)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTheme.fontUI,
            fontWeight: FontWeight.w500,
            color: tokens.text,
          ),
        ),
      );
    }
    final prompt = label.substring(0, q + 1);
    final action = label.substring(q + 1).trim();
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        Text(
          prompt,
          style: TextStyle(
            fontFamily: AppTheme.fontUI,
            fontSize: 13.5,
            color: tokens.textMuted,
            fontWeight: FontWeight.w400,
          ),
        ),
        Container(
          padding: const EdgeInsets.only(bottom: 1),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.text, width: 1.1)),
          ),
          child: Text(
            action,
            style: TextStyle(
              fontFamily: AppTheme.fontUI,
              fontSize: 13.5,
              color: tokens.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
