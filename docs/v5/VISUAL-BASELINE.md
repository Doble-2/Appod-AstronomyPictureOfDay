# APPOD V5 — VISUAL & TECHNICAL BASELINE (`R1`)

Recorded directly from branch `redesign/showcase` prior to any V5 visual edits.

## Verified Technical Baseline

- **Analyzer:** `flutter analyze` -> `No issues found! (ran in 2.6s)`.
- **Test suite:** `flutter test` -> `60/60` passed (`00:04 +60: All tests passed!`; `art_direction_poc_test.dart`, `render_suite_test.dart`, and `v4_visual_gate_test.dart` skip without `--dart-define=EXPORT_RENDERS=true`).
- **Existing Web Build Artifacts:** `build/web/main.dart.js` (`3.5M`), `build/web/flutter_bootstrap.js` (`13K`).
- **Environment Constraints:** macOS `darwin-arm64`, Flutter `3.47.9` / Dart `3.13.7`, Android SDK `36.0.0` present; `Xcode.app`, `CocoaPods`, `Chrome`, and local Android/iOS simulators/emulators are absent (verified via `device_list` + tool checks). Verification therefore anchors on headless Flutter golden renders (`EXPORT_RENDERS=true`), programmatic layout/accessibility/WCAG assertions, and `flutter build web --release`.

## Visual Inspection of V4 Baseline Captures

Copied under equivalent viewport conditions to [`docs/v5/baseline/`](./baseline/):

1. **Desktop Today Dark & Light** ([`after-desktop-today-dark.png`](./baseline/after-desktop-today-dark.png), [`after-desktop-today-light.png`](./baseline/after-desktop-today-light.png))
   - **What works:** Clear two-column focal split protecting full-bleed mosaic crops (Carina Roman mosaic edges intact), clean contrast between text and Void backdrop, uncluttered action bar (`Open observation` + bookmark).
   - **What fails V5 mandate:**
     - **Aesthetic anachronism:** Copper eyebrow (`DAY 342 / 365 · APOD · DEC 8, 2026`), dominant classic `InstrumentSerif` headline (`Carina Nebula Complex from Roman Space Telescope`), and cursive/italic `What about your birthday?` lower band create a digitized 20th-century archival magazine / museum brochure atmosphere instead of contemporary space software.
     - **Rigid monospace calendar strip:** Top `THU 10 ... FRI 27` bar renders in uppercase monospace with flat underline indicator, feeling bureaucratic and lacking tactile continuity, visual memory, or orbital character.
     - **Static dark mass without spectral life:** `SpectralAtmosphereBackdrop` is nearly imperceptible against `#0A0A0C` Obsidian, leaving Carina's cosmic blues and ionized gold unreflected in peripheral atmosphere.
     - **Inverted cream paper light mode:** `#F6F4EF` warm parchment + `#97532C` brown-copper reinforces retro book aesthetics rather than crisp celestial daylight.

2. **Mobile Today Dark & Light** ([`after-mobile-today-dark.png`](./baseline/after-mobile-today-dark.png), [`after-mobile-today-light.png`](./baseline/after-mobile-today-light.png))
   - **What works:** Unobstructed rectangular image above title, clear `48dp` interactive targets, single-column legibility.
   - **What fails V5 mandate:**
     - **Web-article stacking cadence:** Vertical flow reads as header -> strip -> image -> serif headline -> credits -> body -> form button (`Open observation`), lacking first-impression photographic drama or rhythmic reveal.
     - **Flat featureless bottom nav:** Solid `#0A0A0C`/`#F6F4EF` edge-to-edge bar with hairline top border and tiny flat underline beneath `Today` looks visually stripped/generic rather than crafted with layered digital materiality.

3. **Desktop Detail Dark** ([`after-desktop-detail-dark.png`](./baseline/after-desktop-detail-dark.png))
   - **What works:** Generous plate canvas on the left (`100%` uncropped view), persistent credits & Reading Mode completeness, dedicated `View full screen` launch to `ObservationViewer`.
   - **What fails V5 mandate:**
     - **Administrative spec ledger:** Right-hand drawer mixes classic serif headline with `OBSERVATION / 2026-12-08`, `MEDIA FORMAT / STILL PLATE`, `ARCHIVE / NASA APOD` uppercase monospace key-value table and boxed `View full screen` button, reading like a CMS inspector panel rather than curated celestial contemplation.

4. **Desktop Favorites Dark** ([`after-desktop-favorites-dark.png`](./baseline/after-desktop-favorites-dark.png))
   - **What works:** Variable masonry heights preserve vertical M83 vs landscape Carina vs 16:9 Gaia without forced square crops; `ALL / PLATES / VIDEOS` filter is responsive and clean.
   - **What fails V5 mandate:**
     - **Promotional login banner strip + serif header:** Thin wide hairline box (`Favorites are saved on this device...`) sits heavy above the collection; copper bookmarks and monospace dates repeat V4 journal motifs.

## Decisions Entering Round 2

- **Problem:** Copper accents (`#E7A977`/`#97532C`), antique cream light background (`#F6F4EF`), serif headline dominance, monospace calendar/metadata saturation, weak spectral atmosphere, and flat mobile navigation bar fail Spectral Contemporary goals.
- **Hypothesis:** Replacing copper + serif + paper with 1 of 5 contemporary chromatic systems paired with refined grotesk typography, active `SpectralAtmosphere`, tactile temporal navigation, and selective spatial glass materiality will resolve V4's retro-magazine bias while retaining its photographic integrity.
- **Next Action (`R2`):** Build the Flutter Chromatic & Spectral Atmosphere Lab across 5 territories (`Event Horizon`, `Ultraviolet`, `Cryosphere`, `Silver Spectrum`, `Chromatic Observatory`) + independent Light themes + multi-subject media edge cases.
