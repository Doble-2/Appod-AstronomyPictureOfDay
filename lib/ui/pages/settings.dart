import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:nasa_apod/data/firebase.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/provider/locale_provider.dart';
import 'package:nasa_apod/provider/theme_provider.dart';
import 'package:nasa_apod/routes.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart' as ul;

class SettingsView extends StatefulWidget {
  final AuthService authService;
  const SettingsView({super.key, required this.authService});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  static const _repository = 'https://github.com/Doble-2/Appod-AstronomyPictureOfDay';
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    widget.authService.isLoggedIn().then((value) {
      if (mounted) setState(() => _isLoggedIn = value);
    });
  }

  Future<void> _logout() async {
    final navigator = Navigator.of(context);
    await widget.authService.logout();
    if (mounted) navigator.pushReplacementNamed(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final themeProvider = context.watch<ThemeProvider>();
    final localeProvider = context.watch<LocaleProvider>();
    final isEs = Localizations.localeOf(context).languageCode == 'es';
    final isLedgerWide = MediaQuery.of(context).size.width >= 720;

    return PageBody(
      maxWidth: 960,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Theme(
            data: theme.copyWith(
              textTheme: theme.textTheme.copyWith(
                headlineMedium: AppTheme.editorialDisplay(
                  context,
                  size: isLedgerWide ? 52 : 36,
                  height: 0.98,
                ),
              ),
            ),
            child: EditorialSectionHeading(
              eyebrow: isEs
                  ? 'Preferencias · Cliente de archivo'
                  : 'Preferences · Archive Client',
              title: i10n.settings,
            ),
          ),
          const SizedBox(height: 28),
          _SwissLedgerRow(
            wide: isLedgerWide,
            label: i10n.appeareance,
            subtitle: isEs
                ? 'Polaridad cromática y cuarto oscuro.'
                : 'Interface polarity and darkroom tone.',
            child: MachinedSegmentedControl<ThemeMode>(
              selected: themeProvider.themeMode,
              onSelected: themeProvider.setThemeMode,
              segments: [
                MachinedSegment(
                  value: ThemeMode.system,
                  label: i10n.systemMode,
                  glyph: AppGlyph.orbitalRings,
                ),
                MachinedSegment(
                  value: ThemeMode.light,
                  label: i10n.lightMode,
                  glyph: AppGlyph.solarMeridian,
                ),
                MachinedSegment(
                  value: ThemeMode.dark,
                  label: i10n.darkMode,
                  glyph: AppGlyph.lunarCrescent,
                ),
              ],
            ),
          ),
          _SwissLedgerRow(
            wide: isLedgerWide,
            label: i10n.language,
            subtitle: isEs
                ? 'Idioma de lectura y fechas del archivo.'
                : 'Reading language and archive date formatting.',
            child: MachinedSegmentedControl<String>(
              selected: localeProvider.selectedLanguage.languageCode,
              onSelected: (code) => localeProvider.setLocale(Locale(code)),
              segments: const [
                MachinedSegment(value: 'en', label: 'English'),
                MachinedSegment(value: 'es', label: 'Español'),
              ],
            ),
          ),
          _SwissLedgerRow(
            wide: isLedgerWide,
            label: i10n.account,
            subtitle: isEs
                ? 'Sincroniza tus placas guardadas.'
                : 'Sync your exhibition archive across devices.',
            child: _isLoggedIn
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                      onPressed: _logout,
                      child: Text(i10n.logout),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(i10n.loginToSync, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 14),
                      OutlinedButton(
                        onPressed: () => Navigator.pushNamed(context, AppRoutes.login),
                        child: Text(i10n.login),
                      ),
                    ],
                  ),
          ),
          _SwissLedgerRow(
            wide: isLedgerWide,
            label: i10n.about,
            subtitle: isEs
                ? 'Colofón y código fuente abierto.'
                : 'Colophon, provenance, and open source.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BrandLockup(
                  variant: tokens.brightness == Brightness.dark
                      ? BrandVariant.solar
                      : BrandVariant.core,
                  markSize: 24,
                  color: tokens.text,
                ),
                const SizedBox(height: 8),
                Text(
                  i10n.brandTagline,
                  style: AppTheme.editorialItalic(
                    context,
                    size: 22,
                    color: tokens.textMuted,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 14),
                Text(i10n.aboutBody, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (kIsWeb)
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pushNamed(context, AppRoutes.getApp),
                        icon: AppIconGlyph(
                          AppGlyph.downloadTray,
                          size: 15,
                          color: tokens.textMuted,
                        ),
                        label: Text(i10n.getApp),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => ul.launchUrl(
                        Uri.parse(_repository),
                        mode: ul.LaunchMode.externalApplication,
                      ),
                      icon: AppIconGlyph(
                        AppGlyph.externalArrow,
                        size: 14,
                        color: tokens.textMuted,
                      ),
                      label: Text(i10n.sourceCode),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(color: tokens.border, height: 1),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _SwissLedgerRow extends StatelessWidget {
  final bool wide;
  final String label;
  final String subtitle;
  final Widget child;

  const _SwissLedgerRow({
    required this.wide,
    required this.label,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.tokens;

    final leftColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: AppTheme.monoStyle(
            context,
            size: 11.5,
            color: tokens.text,
            weight: FontWeight.w600,
            letterSpacing: 1.25,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(color: tokens.textSubtle),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Divider(color: tokens.border, height: 1),
        Padding(
          padding: EdgeInsets.symmetric(vertical: wide ? 28 : 22),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 32, child: leftColumn),
                    const SizedBox(width: 32),
                    Expanded(flex: 68, child: child),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    leftColumn,
                    const SizedBox(height: 16),
                    SizedBox(width: double.infinity, child: child),
                  ],
                ),
        ),
      ],
    );
  }
}
