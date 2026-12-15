import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:url_launcher/url_launcher.dart' as ul;

class GetAppWebPage extends StatelessWidget {
  const GetAppWebPage({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return const SizedBox.shrink();
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    final desktop = MediaQuery.of(context).size.width >= 720;

    return PageBody(
      maxWidth: 820,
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
              title: i10n.getAppTitle,
            ),
          ),
          const SizedBox(height: 28),
          Divider(color: tokens.border, height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i10n.getAppAndroidOnly.toUpperCase()} · APK · 71 MB',
                  style: AppTheme.monoStyle(
                    context,
                    size: 11,
                    color: tokens.accentLabel,
                    weight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 16),
                Text(i10n.getAppIntro, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 10),
                Text(i10n.getAppNotInPlay, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () => ul.launchUrl(
                        Uri.base.resolve('/appod.apk'),
                        mode: ul.LaunchMode.platformDefault,
                      ),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                        ),
                      ),
                      icon: AppIconGlyph(
                        AppGlyph.downloadTray,
                        size: 15,
                        color: tokens.onAction,
                      ),
                      label: Text(i10n.getAppAction),
                    ),
                    Text(
                      '71 MB',
                      style: AppTheme.monoStyle(
                        context,
                        size: 11.5,
                        color: tokens.textSubtle,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(color: tokens.border, height: 1),
        ],
      ),
    );
  }
}
