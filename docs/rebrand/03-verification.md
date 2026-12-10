# 03 — Verificación Integral y Gates de Aceptación (Appod V4)

**Rama:** `redesign/showcase`  
**Toolchain observado:** Flutter `3.47.9` / Dart `3.13.7` en macOS (`darwin-arm64`), Android SDK presente, sin instalación completa de Xcode (`CommandLineTools` únicamente; sin `simctl`) ni emuladores Android o binario Chrome en el host (`device_list` devolvió `0` dispositivos).

---

## 1. Gates V4 y Dirección Editorial

| Gate | Estado | Criterio / Evidencia observada |
|---|---|---|
| **Visual Quality Gate (A vs B vs C)** | **PASS — Variante C (`Spectral Experience`)** | Evaluadas `9` capturas (`docs/v4/gate/v4-gate-{a,b,c}-{dark,light,mobile}.png`) bajo Sección 23/25 en [`docs/v4/VISUAL-REVIEW.md`](../v4/VISUAL-REVIEW.md). Elegida **Variante C** con síntesis de *Panoramic Sweep* y *Plate framing* en `HeroCompositionMode` (6 modos). |
| **Auditoría Independiente Agente A8 (`a7718ec4`)** | **PASS (P0 + P1/P2 resueltos)** | Revisó [`brand-optical-sheet.png`](./brand-optical-sheet.png), `25` capturas en `docs/v4/matrix/` y `10` `after-*.png` en `docs/rebrand/before-after/`. Todos los `7` P0 y refinamientos P1/P2 en código fueron corregidos, re-exportados y re-verificados visualmente. |
| **Identidad Analemma v4.2** | **PASS** | `assets/brand/generate_analemma.py` (`18.0° CW`, `dotR=3.8` / `5.4 micro`, `gapR=7.0` / `8.5 micro`), `BrandMark`, `BrandLockup`, `AppIcon` (`0.70*size`), `SolarTrajectoryIndicator`, iconografía custom (`lib/ui/widgets/app_icons.dart`) y fuentes SIL OFL en `assets/fonts/`. |
| **Tokens Spectral + Contraste WCAG AA** | **PASS (tokens) / N/A (DOM vivo)** | `AppTokens.dark` (`#0A0A0C`, `#F3F1EE`, `#E7A977`) y `AppTokens.light` (`#F6F4EF`, `#171719`, `#97532C`) verificados automáticamente por `test/theme_contrast_test.dart`. Contraste DOM en vivo no ejecutado por ausencia de Chrome. |
| **Calidad Media, Caché & UX V4** | **PASS** | `NasaSiteSource` + thumbnails reales (`nasa_site_test.dart`), `SpectralAtmosphereController` sin timers pendientes, `SolarIndex` con `ApodCache.cachedDates`, `ObservationViewer`, `ShareComposition`, responsive `320×740` (a escala `1.0` y `2.0`), `768×1024` y `1440×900` (`ui_polish_test.dart`, `v4_features_test.dart`). |
| **Ejecución & Web Release** | **PASS (Suite + Goldens + Web) / BLOCKED (Runtime nativo/browser)** | Ver §2 (`flutter analyze`, `flutter test`, renders `EXPORT_RENDERS=true` y `flutter build web --release`). iOS/macOS nativos y dispositivo/Chrome en vivo bloqueados por SDK/herramientas ausentes en el host. |
| **Limpieza de Bundle & Repo** | **PASS (con notas transparentes)** | `docs/` y `/tmp/` ausentes en `build/web/assets/`. *(Nota: `flutter analyze` añade automáticamente `analyzer: exclude:` en `analysis_options.yaml`, y `assets/icon/appod.png` —mismo inodo case-insensitive que `assets/icon/Appod.png`— junto a `design-system/appod/MASTER.md` figuran modificados de pases anteriores).* |

---

## 2. Checks ejecutados tras la edición final

### 2.1 Análisis estático y suite principal
```bash
/Users/doble/development/flutter/bin/flutter analyze
/Users/doble/development/flutter/bin/flutter test
```
- **`flutter analyze`**: **`No issues found!`** (`0` errores, `0` warnings, `0` infos).
- **`flutter test`**: **`+60: All tests passed!`** en `14` archivos de `test/` (`apod_cache_test.dart`, `apod_dates_test.dart`, `app_router_test.dart`, `art_direction_poc_test.dart`, `brand_identity_test.dart`, `nasa_site_test.dart`, `render_suite_test.dart`, `routes_test.dart`, `theme_contrast_test.dart`, `ui_polish_test.dart`, `v4_features_test.dart`, `v4_render_matrix_test.dart`, `v4_visual_gate_test.dart`, `widget_test.dart`).
  - **Nota de transparencia:** `4` archivos (`art_direction_poc_test.dart`, `render_suite_test.dart`, `v4_render_matrix_test.dart` y `v4_visual_gate_test.dart`) ejecutan un marcador que omite el render pesado salvo cuando se pasa `--dart-define=EXPORT_RENDERS=true`.

### 2.2 Suite de renders y matriz visual (`EXPORT_RENDERS=true`)
```bash
/Users/doble/development/flutter/bin/flutter test --dart-define=EXPORT_RENDERS=true test/brand_identity_test.dart test/render_suite_test.dart test/v4_render_matrix_test.dart
```
- **Resultado:** **`38/38`** pruebas verificadas en verde sin `--update-goldens`, cubriendo:
  - [`docs/rebrand/brand-optical-sheet.png`](./brand-optical-sheet.png) (`1280×960`, Specimen v4.2).
  - **`10`** renders en [`docs/rebrand/before-after/`](./before-after/) (`after-*.png` para Desktop Dark/Light, Video, Detail, Favorites, Settings, Login y Mobile `390` Dark/Light & `320` Dark).
  - **`25`** renders en [`docs/v4/matrix/`](../v4/matrix/) (`today-{320,390,768,1024,1440,1920}-dark.png`, `today-{390,1440}-light.png`, `hero-portrait-m83-dark.png`, `hero-video-gaia-dark.png`, `hero-diagram-{dark,light}.png`, `hero-mono-lunar-dark.png`, `hero-long-text-dark.png`, `today-error-dark.png`, `detail-reading-{dark,light}.png`, `detail-observation-viewer.png`, `solar-index-{dark,light}.png`, `favorites-collection-{dark,light}.png`, `login-atmospheric-dark.png`, `settings-dark.png`, `share-composition-card.png`).
  - Adicionalmente, `test/v4_visual_gate_test.dart` generó las **`9`** capturas comparativas del Gate en [`docs/v4/gate/`](../v4/gate/).
- **Gap declarado (`before-*`):** `before-desktop-today-dark.png` y `before-mobile-today-dark.png` no existen en `docs/rebrand/before-after/`.

### 2.3 Compilación Web Release y verificación de artefactos
```bash
/Users/doble/development/flutter/bin/flutter build web --release
ls -lh build/web/main.dart.js build/web/flutter_bootstrap.js
ls -la build/web/assets/
```
- **Resultado:** **exit code 0** (`Compiling lib/main.dart for the Web... 30,5s`, `Wasm dry run succeeded.`).
- **Tree-shaking de iconos:** `CupertinoIcons.ttf` `257628 -> 1472` bytes (`99.4%` reducción); `MaterialIcons-Regular.otf` `1645184 -> 11432` bytes (`99.3%` reducción).
- **Tamaño final:** `build/web/main.dart.js` **`3.5M`** (vs baseline `3.6M`); `build/web/flutter_bootstrap.js` **`13K`**.
- **Limpieza confirmada:** `build/web/assets/` no contiene directorio `docs/` ni archivos temporales de `/tmp/`.

---

## 3. Alcance no ejecutado / Bloqueos del entorno
1. **iOS / macOS nativos (`BLOCKED`):** falta instalación completa de Xcode y `CocoaPods` en el host (`CommandLineTools` únicamente).
2. **Emuladores iOS/Android y Chrome en vivo (`NO DISPONIBLE`):** `device_list` devolvió `0` simuladores/emuladores y no existe binario Chrome instalado en el host para verificación interactiva en vivo.
