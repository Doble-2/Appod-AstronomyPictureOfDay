# 02 — Plan de Implementación y Criterios de Verificación

## Fases y orden de dependencias

1. **Fase 1A — Base y Fiabilidad [COMPLETADA]**
   - Descubrimiento (`00-discovery.md`), descarga de fuentes OFL reales (`Manrope`, `InstrumentSerif`) y licencias.
   - Corrección en `lib/data/nasa_site.dart` (`_embed=wp:featuredmedia`, títulos con `:`) y `lib/utils/image_proxy.dart` (`apodMediaThumbnailUrl`, YouTube `watch?v=`).
   - Geometría Analemma v3 (`assets/brand/*`), `SolarTrajectory`, `BrandMark`, `BrandLockup`, `AppIcon`, inspección óptica `brand-optical-sheet.png`.
2. **Fase 1B — Gate de Dirección Artística (P0 / R24) [COMPLETADA]**
   - PoC real en Flutter (`test/art_direction_poc_test.dart`) para Dirección A (*Observatorio*) y Dirección B (*Atlas*) en `1440×900` y `390×844`, Dark y Light.
   - Revisión independiente (`6bc88be9`) -> Selección de Dirección A con 5 refinamientos concretos (`01-decisions.md`).
3. **Fase 2 — Sistema Visual y Primitivas Compartidas [EN CURSO]**
   - `lib/ui/theme/app_tokens.dart` (`AppTokens` semánticos, radios, escalas, motion, `BrandGradients`).
   - `lib/ui/theme/app_theme.dart` (Obsidian + Solar dark, Dust + Wine light, Manrope + InstrumentSerif, foco visible).
   - `test/theme_contrast_test.dart` (verificación automática WCAG AA de todos los pares semánticos).
   - `lib/ui/widgets/primitives.dart` + actualización de `lib/ui/widgets/common.dart` (`AppButton`, `AppIconButton`, `AppSurface`, `StatusBadge`, `EditorialSectionHeading`, `MediaFrame`, `FavoriteToggle`, `Skeleton`, `StateMessage`, `ApodCard`, `ApodMasonry`, `Toaster`).
   - `lib/ui/widgets/organisms/layout.dart` (Observatory desktop masthead con indicador de línea inferior + Floating dock móvil con iconos consistentes, foco y safe area).
4. **Fase 3 — Superficies P0**
   - `lib/ui/pages/home.dart` & `lib/ui/widgets/organisms/apod_calendar.dart` (Today/Observatorio desktop & mobile, dial temporal de precisión, carrusel semanal, vídeo con thumbnail real/play explícito, Birthday editorial, En este día, Del archivo).
   - `lib/ui/pages/favorites.dart` (Favoritos local/sync, empty state con Analemma, masonry curado, error honesto).
   - `lib/ui/pages/apod.dart` (Detalle editorial con lectura cómoda, imagen sin recorte + fullscreen zoom, vídeo, favoritos, traducción, compartir).
   - `lib/ui/pages/settings.dart`, `get_app_web.dart`, `auth_form.dart`, `not_found.dart` (tema system/light/dark, EN/ES, cuenta, about, auth sobrio).
   - `lib/l10n/app_en.arb`, `app_es.arb` + regeneración `app_localizations*.dart` si se añaden claves editoriales nuevas.
5. **Fase 4 — Motion, Splash, Web & Activos de Plataforma (P1)**
   - `web/index.html` (quitar `user-scalable=no`, splash Analemma Solar en Obsidian `#0B0B0F` con `@media (prefers-reduced-motion: reduce)` y fuentes Manrope, `theme-color`).
   - `web/manifest.json` (colores Obsidian `#0B0B0F`, iconos actualizados).
   - Generación de favicons/iconos PNG reales a partir del Analemma maestro para `web/` y `assets/icon/` (`flutter_launcher_icons` / script reproducible si tooling disponible; si no, documentar alcance exacto).
6. **Fase 5 — QA, Capturas Before/After, Regresión y Entrega (Gate E)**
   - Ampliar tests de widgets/regresión (`ui_polish_test.dart`, responsive `320×740`, `390×844`, `768×1024`, `1440×900`, `textScale: 1.4/2.0`, `disableAnimations: true`, keyboard/focus, favorites/auth mocks).
   - Renderizar capturas reales Before/After en `docs/rebrand/before-after/` y revisarlas visualmente.
   - Ejecutar `flutter analyze`, `flutter test`, `flutter build web` (comparando tamaño bundle JS vs `3.6M` baseline) y `flutter build macos` si disponible.
   - Escribir `docs/rebrand/03-verification.md`, `04-brand-guide.md`, `05-handoff.md`.
