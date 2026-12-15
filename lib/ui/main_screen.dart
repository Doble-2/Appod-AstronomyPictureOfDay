import 'package:flutter/material.dart';
import 'package:nasa_apod/data/firebase.dart';
import 'package:nasa_apod/routes.dart';
import 'package:nasa_apod/ui/pages/favorites.dart';
import 'package:nasa_apod/ui/pages/get_app_web.dart';
import 'package:nasa_apod/ui/pages/home.dart';
import 'package:nasa_apod/ui/pages/settings.dart';
import 'package:nasa_apod/ui/widgets/organisms/layout.dart';

class MainScreen extends StatelessWidget {
  final int initialIndex;
  const MainScreen({super.key, this.initialIndex = 0});

  @override
  Widget build(BuildContext context) {
    final safeIndex =
        (initialIndex >= 0 && initialIndex < AppRoutes.tabs.length) ? initialIndex : 0;
    final authService = AuthService();
    return Layout(
      currentIndex: safeIndex,
      // Home builds its endless wall lazily, so it scrolls itself.
      scrollable: safeIndex != 0,
      // Each tab has its own route, so the web address always matches the screen.
      // Re-tapping the active tab is handled by Layout to scroll back to top.
      onTap: (i) {
        if (i != safeIndex && i >= 0 && i < AppRoutes.tabs.length) {
          Navigator.of(context).pushReplacementNamed(AppRoutes.tabs[i]);
        }
      },
      child: switch (safeIndex) {
        1 => FavoritesView(authService: authService),
        2 => SettingsView(authService: authService),
        3 => const GetAppWebPage(),
        _ => const HomeView(),
      },
    );
  }
}
