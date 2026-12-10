# Appod V5 ("Spectral Contemporary") — Acceptance Criteria Verification

Verified against the repository working tree on branch `redesign/showcase` at commit state built and tested on December 10, 2026.

## 1. Visual Architecture & Token Discipline

| Criterion | Verified Evidence | Status |
| :--- | :--- | :--- |
| Zero copper / tan / parchment (`#E7A977`, `#97532C`, `#F6F4EF`) in active UI code | `grep` across `lib/ui/{brand,pages,theme,widgets}/`, `web/`, and `flutter_native_splash.yaml` returns 0 remaining instances | Pass |
| Spectral Obsidian & Paper palette (`AppTokens.dark` / `AppTokens.light`) | `lib/ui/theme/app_tokens.dart`: Dark `#090B10` / `#131722` / `#1C2232`, Light `#F6F8FC` / `#FFFFFF` / `#EAEFF7`, Cobalt active accents `#82A0FF` (Dark) / `#2346D9` (Light), Luminous Paper primary dark CTA `#F3F5FA` (`onAction #090B10`) and Deep Cobalt primary light CTA `#2346D9` (`onAction #FFFFFF`) | Pass |
| Unified typography without cursive serif or monospace-everywhere chrome | `lib/ui/theme/app_theme.dart` & `pubspec.yaml`: `Geist` (`400`, `500`, `600`, `700`) across display and UI text, with `FontFeature.tabularFigures()` restricted to dates, coordinates, and Day indices (`Day NNN`) | Pass |
| WCAG 2.2 AA contrast verification across semantic tokens | `test/theme_contrast_test.dart` passes (`>= 4.5:1` for text/actions/status pairs including pre-blended `actionSubtle` `#1A223A` / `#E9EEFC`, `>= 3.0:1` for focus/control bounds) | Pass |
| No uppercase admin telemetry tables on Detail page | Removed `_specimenLedger` (`OBSERVATION / MEDIA FORMAT / ARCHIVE`) from `lib/ui/pages/apod.dart`; enforced automatically via `test/v5_visual_matrix_test.dart` | Pass |

## 2. Brand Identity, Assets, and Iconography

| Criterion | Verified Evidence | Status |
| :--- | :--- | :--- |
| V5 `M3 Sculpted Balance` Analemma mathematical curve & separation gap | `assets/brand/generate_analemma.py`, `lib/ui/brand/solar_trajectory.dart`, `lib/ui/brand/brand_mark.dart`, and `test/brand_identity_test.dart` (`+3` passed) | Pass |
| Master SVG assets & Web manifest synced to Obsidian & Cobalt | `assets/brand/analemma-{core,inverse,micro,solar}.svg`, `assets/Appod.svg`, `assets/AppodMargin.svg`, `web/appod.svg`, `web/manifest.json`, `web/index.html` | Pass |
| Raster launcher icons, splashes, favicons, and OpenGraph plate regenerated | Regenerated cleanly via Skia from V5 `BrandMark`/`BrandLockup` into `assets/{Appod,AppodMargin,splash}.png`, `assets/icon/{appod,appodmargin,mini,splash}.png`, `web/{appod,favicon,favicon-16,favicon-32,og}.png`, `web/icons/*.png`, plus Android/iOS bundles via `flutter_launcher_icons` and `flutter_native_splash:create` | Pass |
| Glyph distinction across Navigation & Orbital Triggers | Mobile dock `Today` uses `AppGlyph.solarMeridian` (`lib/ui/widgets/organisms/layout.dart`); all `Solar Index` triggers use `AppGlyph.solarOrbit` (`lib/ui/widgets/app_icons.dart`, `home.dart`, `solar_index.dart`, `apod_calendar.dart`) | Pass |

## 3. Temporal & Media Reliability

| Criterion | Verified Evidence | Status |
| :--- | :--- | :--- |
| Time Lens (`C2`) date navigation clamping & overflow safety | `lib/ui/pages/home.dart`: prevents selecting dates after `todayIso()`, adapts neighbor links & compact Solar trigger via `LayoutBuilder` + `textScaler`, zero `RenderFlex` overflow across `320px..1920px` and `200%` text scaling | Pass |
| `Solar Index` full `1995..today` orbital sheet & pinned mobile actions | `lib/ui/widgets/organisms/solar_index.dart`: continuous crossing-safe drag (`solveDragProgress`), non-colliding seasonal labels & Today ring, `ShaderMask` year rail fade, compact light/dark empty preview card, and pinned action bar visible on `390x844` mobile | Pass |
| Uncropped photographic presentation & per-URL bright diagram attenuation | `lib/ui/theme/spectral_atmosphere.dart` & `lib/ui/widgets/common.dart`: sharp `radiusHero = 3.0`, dark `#07090E` plate matte in Light mode (`home.dart`, `apod.dart`), passive per-URL luminance probe softly attenuating bright diagrams (`#E6E9F0`) in Dark mode across both Hero and `FavoritesView` masonry (`favorites-collection-dark.png`) | Pass |
| WordPress API / ESA video thumbnail & title parsing reliability | `lib/data/nasa_site.dart`, `lib/utils/image_proxy.dart`, `test/nasa_site_test.dart` (`12` tests passing) | Pass |
| Spanish (`es`) & English (`en`) copy coverage | `today-1440-es-dark.png` & widget suites verify translated headings, day stamps (`Día NNN / 365`), eyebrows, and orbital dialog controls | Pass |

## 4. Automated Verification & Release Build

- **`flutter analyze`**: `No issues found! (ran in 1.8s)` — zero errors, zero warnings, zero info lints.
- **`flutter test`**: `+67: All tests passed!` (`5s`) covering routing, API parsing, date bounds, theme WCAG contrast, brand geometry, reduced-motion accessibility, responsive shell overflows (`320px`–`1920px`, `200%` scale), and V5 screen invariants. (Exploratory render tests gated behind `EXPORT_RENDERS=true` report clean skips during standard runs.)
- **`flutter test --dart-define=EXPORT_RENDERS=true test/v5_visual_matrix_test.dart`**: `+36: All tests passed!` exporting 34 visual validation screens into `docs/v5/renders/`.
- **`flutter build web --release`**: `Wasm dry run succeeded` and `✓ Built build/web` in `30.6s` (`build/web/main.dart.js`: `3.5M`; `MaterialIcons-Regular.otf` tree-shaken by 99.3%).

## 5. Known Environment Constraints

- Live desktop browser preview (`Chrome`), native iOS (`Xcode` / `CocoaPods` / iOS Simulator), and Android Emulator runtimes are not installed on this machine (`device_list` empty), so runtime visual checks were performed via headless Flutter Skia test rendering (`EXPORT_RENDERS=true`) across `320x740`–`1920x1080` and verified manually and via independent subagent visual review.
