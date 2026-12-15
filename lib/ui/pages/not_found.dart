import 'package:flutter/material.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/routes.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/ui/widgets/organisms/layout.dart';

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tokens = context.tokens;
    void goHome() => Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.home,
          (route) => false,
        );

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AppBackground()),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: tokens.border)),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      button: true,
                      label: i10n.today,
                      excludeSemantics: true,
                      onTap: goHome,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                          onTap: goHome,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 44),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [AppodLogo()],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, c) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: c.maxHeight),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Text(
                                  "404 · RA 00h 00m · DEC 00° 00'",
                                  style: AppTheme.monoStyle(
                                    context,
                                    size: 11,
                                    color: tokens.accentLabel,
                                    weight: FontWeight.w600,
                                    letterSpacing: 1.25,
                                  ),
                                ),
                              ),
                              Theme(
                                data: theme.copyWith(
                                  textTheme: theme.textTheme.copyWith(
                                    titleLarge: AppTheme.editorialDisplay(
                                      context,
                                      size: 38,
                                      height: 1.04,
                                      color: tokens.text,
                                    ),
                                  ),
                                ),
                                child: StateMessage(
                                  icon: Icons.explore_off_rounded,
                                  useBrandMark: true,
                                  title: i10n.pageNotFound,
                                  body: i10n.pageNotFoundBody,
                                  actionLabel: i10n.backToToday,
                                  onAction: goHome,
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
          ),
        ],
      ),
    );
  }
}
