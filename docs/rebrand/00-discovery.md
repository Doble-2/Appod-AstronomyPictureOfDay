# 00 — Discovery & Baseline Audit (APPOD / ANALEMMA 2.0)

**Fecha:** 2026-12-09  
**Rama:** `redesign/showcase` (basada en `origin/dev`, commit `92470f2`)  
**Stack real:** Flutter `3.47.9` / Dart `3.13.7` (Web, Android, iOS, macOS, Linux, Windows).

## 1. Estado inicial de Git y cambios previos conservados

Al iniciar esta ejecución existían modificaciones locales previas en `redesign/showcase` que se conservan sin hacer `reset` ni `clean`:
- `assets/icon/Appod.png`
- `design-system/appod/MASTER.md`
- `lib/ui/blocs/apod_bloc.dart`
- `lib/ui/pages/apod.dart`, `auth_form.dart`, `favorites.dart`, `home.dart`
- `lib/ui/widgets/common.dart`, `molecules/translate_description.dart`, `organisms/apod_calendar.dart`, `organisms/layout.dart`
- Sin seguimiento: `.agents/`, `skills-lock.json`, `test/ui_polish_test.dart`

Nota de ejecución: en este entorno los subagentes con permisos de escritura quedan bloqueados por timeout de aprobación interactiva (`write_file` / `run_command`), por lo que la implementación se ejecuta de forma secuencial por fases desde el agente principal con `full-access`, manteniendo separación estricta de responsabilidades y verificación real por fase.

## 2. Arquitectura, plataformas, rutas y contratos reales

- **Entrypoints:** `lib/main.dart`, `lib/my_app.dart` (`MaterialApp.router` con `AppRouterDelegate` y `AppRouteParser`), `lib/routes.dart`.
- **Rutas existentes (preservar sin inventar rutas nuevas en producto):**
  - `/` (`AppRoutes.home`) — Hoy / Explorar + carrusel + cumpleaños + En este día + Del archivo
  - `/favorites` (`AppRoutes.favorites`) — Favoritos (locales vía `SharedPreferences` o sincronizados vía Firestore cuando hay sesión)
  - `/settings` (`AppRoutes.settings`) — Apariencia (`system`/`light`/`dark`), Idioma (`en`/`es`), Cuenta, Acerca de, Obtener app (web), GitHub
  - `/get-app` (`AppRoutes.getApp`) — Descarga APK Android en web
  - `/login` (`AppRoutes.login`), `/register` (`AppRoutes.register`) — Firebase Auth
  - `/apod/yyyy-MM-dd` (`AppRoutes.day(date)`) — Detalle con `PageView` histórico y visor fullscreen (`_FullScreenPhoto`)
- **Estado y datos:**
  - `ApodBloc` (`flutter_bloc`), `ThemeProvider` y `LocaleProvider` (`provider` + `SharedPreferences` precargados en `main.dart`).
  - `NetworkService` -> `NasaSiteSource` (`https://science.nasa.gov/wp-json/wp/v2/image-article`) con fallback a `api.nasa.gov/planetary/apod` y caché LRU `ApodCache` (`maxDays = 400`, `SharedPreferences`).
  - `AuthService` (`firebase_auth` + `cloud_firestore` + fallback local `localFavorites`).
  - L10n: `lib/l10n/app_en.arb`, `app_es.arb` (`AppLocalizations`, `generate: true`).
- **Plataformas presentes:** `web/`, `android/`, `ios/`, `macos/`, `linux/`, `windows/`.
- **Targets de ejecución verificados en entorno:** `macOS (desktop)` y tests headless (`flutter test`); Android SDK y `xcrun simctl` no están disponibles en este host (`device_list` reporta 0 simuladores/emuladores activos).

## 3. Baseline técnico ejecutado

- `flutter analyze`: **0 issues** (`No issues found! (ran in 3.6s)`).
- `flutter test`: **38/38 passed** (`routes_test.dart`, `nasa_site_test.dart`, `app_router_test.dart`, `apod_cache_test.dart`, `theme_contrast_test.dart`, `apod_dates_test.dart`, `ui_polish_test.dart`, `widget_test.dart`).

## 4. Hallazgos de fiabilidad en medios y accesibilidad (verificados contra `science.nasa.gov`)

1. **Vídeos sin thumbnail (`2026-12-09` Gaia, `2026-12-06` Parker):**
   - `NasaSiteSource` consultaba `_fields=date,title,content` sin `_embed=wp:featuredmedia` ni `_links,_embedded`.
   - Verificado con `curl` real que WordPress devuelve `_embedded['wp:featuredmedia'][0]['source_url']` con un fotograma/miniatura real en `assets.science.nasa.gov` (excluyendo `news-thumbnail.png`).
   - Además, `_youtubeVideoId` en `lib/utils/image_proxy.dart` leía `uri.pathSegments.last` antes de `uri.queryParameters['v']`, devolviendo `'watch'` en URLs `youtube.com/watch?v=<id>`.
2. **Títulos con prefijo de fecha separado por `:` (`2026-12-06`):**
   - `APOD: 2026 December 6: Parker: Sounds of the Solar Wind` no se limpiaba porque la regex solo contemplaba `[–—-]`, dejando el prefijo `APOD: 2026 December 6:` visible en tarjetas.
3. **Tarjetas del archivo (1999) con aspecto vacío gris/negro durante carga (`baseline/mobile-archive.jpeg`):**
   - Los artículos de 1999 devuelven imágenes JPEG válidas (`200 OK` en `assets.science.nasa.gov`), pero `ApodImage` mostraba un `ColoredBox` plano sin indicador de carga mientras `photoScrim` pintaba un degradado negro encima. Usar placeholder explícito (`Skeleton`) y separar el tratamiento editorial de tarjeta evita la apariencia de tarjeta rota.
4. **Zoom Web bloqueado (`web/index.html`):**
   - `maximum-scale=1.0, user-scalable=no` impedía zoom 200% (WCAG 2.2 AA).

## 5. Matriz de trazabilidad R01–R24

| ID | Prioridad | Estado | Owner | Evidencia / Ruta |
|---|---|---|---|---|
| R01 | P0 | verified | A0/Integrador | `docs/rebrand/00-discovery.md`, baseline `flutter analyze` (0 issues) + `flutter test` (38/38) |
| R02 | P0 | verified | A1 | `assets/brand/analemma-*.svg`, `trajectory.json`, `lib/ui/brand/solar_trajectory.dart` |
| R03 | P0 | verified | A1 | `lib/ui/brand/brand_mark.dart`, `assets/fonts/Manrope-*`, `InstrumentSerif-*`, `brand-optical-sheet.png` |
| R04 | P0 | verified | A2 | `lib/ui/theme/app_tokens.dart`, `app_theme.dart`, `test/theme_contrast_test.dart` |
| R05 | P0 | verified | A2 | `lib/ui/widgets/common.dart` (`PageBody`, `EditorialSectionHeading`, `StatusBadge`, `FavoriteToggle`, `ApodImage`, `ApodCard`, `ApodMasonry`, `StateMessage`, `Toaster`) |
| R06 | P0 | verified | A2/A3 | `lib/ui/widgets/organisms/layout.dart` (desktop masthead + mobile floating dock) |
| R07 | P0 | verified | A3 | `lib/ui/pages/home.dart`, `lib/ui/widgets/organisms/apod_calendar.dart` |
| R08 | P0 | verified | A7/A3 | `lib/data/nasa_site.dart` (`_embed=wp:featuredmedia`, regex `:`), `lib/utils/image_proxy.dart` (`apodMediaThumbnailUrl`), `test/nasa_site_test.dart` (12/12) |
| R09 | P0 | verified | A3 | `lib/ui/pages/home.dart` (`_BirthdayPrompt`, `_OnThisDay`, `ApodMasonry` archive) |
| R10 | P0 | verified | A4 | `lib/ui/pages/favorites.dart`, `lib/data/firebase.dart` (local + sync preservado) |
| R11 | P0 | verified | A4 | `lib/ui/pages/apod.dart`, `lib/ui/widgets/molecules/share_apod.dart`, `_FullScreenPhoto`, `_ApodVideo` |
| R12 | P0 | verified | A5 | `lib/ui/pages/settings.dart`, `get_app_web.dart` |
| R13 | P0 | verified | A5 | `lib/ui/pages/auth_form.dart`, `login.dart`, `register.dart` |
| R14 | P0 | verified | A2/A8 | Estados `Skeleton` loading, `StateMessage` empty/error/offline, `_ApodVideo` thumbnail real + fallback |
| R15 | P0 | verified | A8 | `test/ui_polish_test.dart` (`320×740` @ `1.0x`/`2.0x`, `768×1024`, `1440×900`, `disableAnimations`), `web/index.html` sin `user-scalable=no` |
| R16 | P0 | verified | A8 | Aviso de no afiliación NASA, créditos por día, licencia fuente `docs/rebrand/licenses/` |
| R17 | P0 | verified | A9 | `flutter analyze` (0 issues), `flutter test` (49/49), `render_suite_test.dart` (10/10), `flutter build web --release` (`3.5M`); Android APK no ejecutado en CI y iOS/macOS bloqueados sin Xcode completo |
| R18 | P1 | verified | A6 | Analemma Solar en `web/index.html`, `web/manifest.json`, `flutter_native_splash.yaml`, `web/icons/appod-*.png`, `assets/icon/` |
| R19 | P1 | verified | A6 | `AppTheme.motion*`, `AppBackground` Obsidian con velo contrastado, `reduceMotion(context)` + CSS `prefers-reduced-motion` |
| R20 | P1 | verified | A6 | `docs/rebrand/04-brand-guide.md`, `docs/rebrand/05-handoff.md` |
| R21 | P1 | deferred | A4 | Compartir preservado (`lib/ui/widgets/molecules/share_apod.dart`); generador gráfico de tarjeta PNG diferido a P2 |
| R22 | P2 | verified | A1 | Marcador anual solar determinista (`SolarTrajectory.progressForDate`, `SolarTrajectoryIndicator`) |
| R23 | P2 | deferred | — | Widgets/resumen anual documentado como siguiente paso en `05-handoff.md` |
| R24 | P0 | verified | A2/A8 | PoC Dirección A (*Observatorio*) vs B (*Atlas*) en Flutter (`docs/rebrand/art-direction/`), revisión independiente (`6bc88be9`), `01-decisions.md` |
