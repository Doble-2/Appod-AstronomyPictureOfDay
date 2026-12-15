# 05 — Resumen de Entrega (Handoff Appod V4)

**Proyecto:** `Appod — Astronomy Picture of the Day`  
**Rama:** `redesign/showcase`  
**Dirección artística final:** **Appod V4 — Astronomical Editorial Maximalism (Variant C: Spectral Experience)** + **Analemma v4.2**

---

## 1. Resumen Ejecutivo

Se completó el salto a **Appod V4** preservando íntegramente los contratos funcionales de la aplicación (`AppRoutes`, `ApodBloc`, `ApodRepositoryImpl`, `AuthService`, `ApodCache`, `ThemeProvider`, `LocaleProvider`, L10n EN/ES y avisos oficiales de aplicación no afiliada a la NASA).

Tras el **Visual Quality Gate** comparando 3 prototipos ejecutables (`A`, `B` y `C`), la auditoría independiente de **Agente A8 (`a7718ec4`)** sobre toda la matriz `320..1920` y la resolución visual de todos los bloqueadores P0 y refinamientos P1/P2, destacan cuatro pilares:

1. **Sistema Spectral & Atmósfera Dinámica (`AppTokens`, `AppTheme`, `AppMotion`, `SpectralAtmosphereController`):**
   - Paletas **Spectral Void Dark (`#0A0A0C`)** y **Warm Paper Light (`#F6F4EF`)** con acento Solar **`#E7A977` / `#97532C`**.
   - Extracción cromática no bloqueante por RGBA (`<= 0.14` dark / `<= 0.08` light) y caché de relación de aspecto con fallback seguro para vídeo y láminas monocromas.
   - Titulares íntegros en `InstrumentSerif` (`letterSpacing: 0.0`, `wordSpacing: 2.0`), wordmark `SpaceGrotesk`, lectura `Manrope`, metría `JetBrainsMono` y movimientos orbitales `AppMotion` (`140..650 ms`) sensibles a `reduceMotion`.
2. **Identidad Analemma v4.2 (`generate_analemma.py`, `BrandMark`, `BrandLockup`, `AppIcon`, `SolarTrajectoryIndicator`):**
   - Analema esculpido a `18.0° CW`, nodo Solar con separación óptica `dotR = 3.8` / `gapR = 7.0` (`5.4` / `8.5` en micro), `AppIcon` escalado a `0.70 * size` e iconografía astronómica custom (`1.65 px`) en `lib/ui/widgets/app_icons.dart`.
3. **Experiencias Insignia V4 por Pantalla:**
   - **Today (`home.dart`):** `AdaptiveHero` de 6 modos (`HeroCompositionMode`) sin scrim sobre la fotografía, crédito completo sin elipsis en `320 px`, regleta temporal `< strip > | Other date` con fade limpio en tablet/desktop, ticks cronológicos en `_OnThisDay`, `_BirthdayInterlude` cursivo y footer legal estrictamente bajo `From the archive` sin errores duplicados.
   - **Detail & Observation (`apod.dart`):** Reading Mode con atmósfera espectral, fecha completa clicable hacia `SolarIndex`, ledger técnico y **`ObservationViewer`** inmersivo (`FIT` con las 4 esquinas intactas, `1:1`, `HD`, píldora oscura bajo el crédito, atajos de teclado y HUD ocultable).
   - **Solar Index (`solar_index.dart`) y Calendario (`apod_calendar.dart`):** analema interactivo con de-clustering de puntos reales de `ApodCache.instance.cachedDates` y chips `2×2` de equinoccios y solsticios.
   - **Favorites (`favorites.dart`):** filtros `ALL | PLATES | VIDEOS` y retícula `_CollectionMasonry` proporcional sin overlays sobre las fotos.
   - **Share Card (`share_composition.dart`), Auth (`auth_form.dart`), Settings (`settings.dart`) & Shell (`layout.dart`, `web/index.html`):** tarjeta editorial `ShareComposition`, portada atmosférica de Auth con último APOD descendente (`2026-12-08`), `MachinedSegmentedControl` refinado, barra móvil/tablet continua `_FlushBottomBar` sin colisión vertical y splash web con trazado SVG progresivo (`stroke-dashoffset` + `prefers-reduced-motion`).

---

## 2. Decisiones Arquitectónicas Clave

- **ADR-V4-01:** Selección de **Variante C (Spectral Experience)** en el Gate A/B/C incorporando barrido panorámico sin scrim (`A`) y montaje neutro (`B`) dentro de `HeroCompositionMode`.
- **ADR-V4-02:** Eliminación total de palabras sueltas estilizadas en cursiva en favor de titulares íntegros en `InstrumentSerif` con tracking relajado (`wordSpacing: 2.0`).
- **ADR-V4-03:** Geometría Analemma única `v4.2` sincronizada entre `generate_analemma.py`, SVG estáticos y `SolarTrajectory` en Dart.
- **ADR-V4-04:** Preservación estricta de rutas, BLoC, caché offline (`cachedDates` reales sin inventar datos) y avisos oficiales NASA.

---

## 3. Inventario de archivos clave

- **Identidad y marca:** `assets/brand/generate_analemma.py`, `assets/brand/trajectory.json`, `assets/brand/analemma-{core,inverse,solar,micro}.svg`, `lib/ui/brand/solar_trajectory.dart`, `lib/ui/brand/brand_mark.dart`, `web/appod.svg`, `web/index.html`, `web/manifest.json`, `flutter_native_splash.yaml`
- **Tema, atmósfera y moción:** `lib/ui/theme/{app_tokens,app_motion,app_theme,spectral_atmosphere}.dart`
- **Datos y utilidades:** `lib/data/apod_cache.dart`, `lib/data/nasa_site.dart`, `lib/utils/image_proxy.dart`, `lib/l10n/app_{en,es}.arb`
- **Widgets y shell:** `lib/ui/widgets/{app_icons,common}.dart`, `lib/ui/widgets/organisms/{layout,apod_calendar,solar_index}.dart`, `lib/ui/widgets/molecules/share_composition.dart`
- **Páginas:** `lib/ui/pages/{home,apod,favorites,settings,auth_form,get_app_web,not_found}.dart`
- **Tests y documentación:** `test/{nasa_site,theme_contrast,brand_identity,art_direction_poc,render_suite,ui_polish,v4_features,v4_visual_gate,v4_render_matrix}_test.dart`, `docs/v4/{VISUAL-REVIEW,IMPLEMENTATION-STATUS,ACCEPTANCE-CRITERIA}.md`, `docs/rebrand/{03-verification,04-brand-guide,05-handoff,brand-optical-sheet.png}`, `docs/v4/gate/*`, `docs/v4/matrix/*`, `docs/rebrand/before-after/after-*.png`

---

## 4. Comparativa cuantitativa Baseline vs V4 Final

| Métrica | Baseline | Final V4 verificado |
|---|---|---|
| `flutter analyze` | `0` issues | **`No issues found!`** |
| `flutter test` (suite por defecto) | `38 passed` | **`+60: All tests passed!`** (`14` archivos; `4` con marcador skip salvo `EXPORT_RENDERS=true`) |
| Renders & Matriz (`EXPORT_RENDERS=true`) | N/A | **`38/38` aprobados** (`brand-optical-sheet.png`, `10` `after-*.png`, `25` `docs/v4/matrix/*.png`) + `9` `docs/v4/gate/*.png` |
| `build/web/main.dart.js` | `3.6M` | **`3.5M`** (`Wasm dry run succeeded`, `30,5s`) |
| `build/web/flutter_bootstrap.js` | `13K` | **`13K`** |
| `docs/` o fixtures `/tmp/` en `build/web/assets/` | — | **Ausentes** (`0` archivos filtrados) |

---

## 5. Bloqueos conocidos y rollback

- **Bloqueos del entorno:** este host no dispone de Xcode completo/`simctl`, emulador Android ni binario Chrome instalado; la compilación nativa iOS/macOS, APK y la validación interactiva en vivo quedan pendientes para un entorno con esos SDK configurados. Además, `docs/rebrand/before-after/` no incluye `before-desktop-today-dark.png` ni `before-mobile-today-dark.png`.
- **Estado del árbol de trabajo y rollback:** los cambios están en local sobre la rama `redesign/showcase` sin `git push`. (`assets/icon/appod.png` y `design-system/appod/MASTER.md` conservan modificaciones heredadas de pases previos; `.agents/` y `skills-lock.json` permanecen locales sin rastrear).
