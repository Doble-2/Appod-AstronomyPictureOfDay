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

    return PageBody(
      maxWidth: 740,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          EditorialSectionHeading(
            eyebrow: Localizations.localeOf(context).languageCode == 'es'
                ? 'Preferencias · Cliente de archivo'
                : 'Preferences · Archive Client',
            title: i10n.settings,
          ),
          SectionGroup(
            title: i10n.appeareance,
            child: MachinedSegmentedControl<ThemeMode>(
              selected: themeProvider.themeMode,
              onSelected: themeProvider.setThemeMode,
              segments: [
                MachinedSegment(value: ThemeMode.system, label: i10n.systemMode, glyph: AppGlyph.orbitalRings),
                MachinedSegment(value: ThemeMode.light, label: i10n.lightMode, glyph: AppGlyph.solarMeridian),
                MachinedSegment(value: ThemeMode.dark, label: i10n.darkMode, glyph: AppGlyph.lunarCrescent),
              ],
            ),
          ),
          SectionGroup(
            title: i10n.language,
            child: MachinedSegmentedControl<String>(
              selected: localeProvider.selectedLanguage.languageCode,
              onSelected: (code) => localeProvider.setLocale(Locale(code)),
              segments: const [
                MachinedSegment(value: 'en', label: 'English'),
                MachinedSegment(value: 'es', label: 'Español'),
              ],
            ),
          ),
          SectionGroup(
            title: i10n.account,
            child: _isLoggedIn
                ? OutlinedButton(onPressed: _logout, child: Text(i10n.logout))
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
          SectionGroup(
            title: i10n.about,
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
                const SizedBox(height: 6),
                Text(
                  i10n.brandTagline,
                  style: TextStyle(
                    fontFamily: AppTheme.fontUI,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.2,
                    color: tokens.textMuted,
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
                        icon: AppIconGlyph(AppGlyph.downloadTray, size: 15, color: tokens.textMuted),
                        label: Text(i10n.getApp),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => ul.launchUrl(
                        Uri.parse(_repository),
                        mode: ul.LaunchMode.externalApplication,
                      ),
                      icon: AppIconGlyph(AppGlyph.externalArrow, size: 14, color: tokens.textMuted),
                      label: Text(i10n.sourceCode),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
