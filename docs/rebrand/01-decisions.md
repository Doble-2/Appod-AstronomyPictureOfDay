# 01 — Architecture & Art Direction Decisions (ADR)

## ADR-01: Selección de Dirección Artística — Dirección A ("Observatorio") [R24]
- **Contexto:** Se prototiparon y renderizaron en Flutter real (`test/art_direction_poc_test.dart`, `1440×900` y `390×844`, temas Dark y Light, con fuentes reales `Manrope` e `InstrumentSerif` y fotos reales de NASA APOD) dos direcciones genuinamente distintas: **A (Observatorio)** y **B (Atlas)**.
- **Decisión:** Se selecciona **Dirección A ("Observatorio")**, incorporando la claridad de subtítulo externo y ritmo de láminas de B sin sacrificar ergonomía.
- **Justificación (evidencia en `docs/rebrand/art-direction/` y revisión independiente):**
  1. **Ergonomía diaria (R07):** Observatorio integra de forma natural el dial temporal de 14 días, acceso directo al calendario (`showApodCalendar`), carrusel semanal, CTA principal y favorito sin ocultar controles. Atlas desplazaba o eliminaba el dial rápido.
  2. **Protagonismo fotográfico (P0):** Separa título, créditos y resumen en la columna editorial (desktop) o debajo de la foto (móvil), eliminando el degradado negro pesado (`heroScrim` / `photoScrim`) que tapaba el tercio inferior de las fotografías en el baseline.
  3. **Identidad en escala de grises y accesibilidad:** Tabs superiores con indicador de línea inferior + peso tipográfico, dial temporal con borde/superficie activa y dock móvil con cápsula + icono + etiqueta; ningún estado depende solo del color.
  4. **Limitación registrada:** El revisor independiente (`6bc88be9`) inspeccionó los PNG generados dentro del workspace pero no pudo abrir los archivos externos del kit fuera del workspace por restricciones de lectura externa del sandbox de subagente; todas las refinaciones propuestas fueron verificadas contra `ART-DIRECTION.md` por el integrador.
- **Refinamientos aplicados sobre el PoC antes de extender:**
  1. En desktop, subir `Open observation` + botón Favorito inmediatamente debajo del resumen (a ~20 px) y mantener acceso explícito al carrusel semanal (`<` / `>` + puntos).
  2. En móvil, incluir acción de favorito, acceso a pantalla completa y resumen/apertura directa sin abreviaturas ambiguas (`Yest`).
  3. Añadir flechas `<` / `>` o scroll claro en el dial temporal y unificar el peso de trazo de los iconos en el dock móvil.
  4. Definir tratamiento explícito para vídeos (thumbnail real de `wp:featuredmedia` o YouTube, o placeholder informativo con play sin inventar imagen) y para fotos verticales.

## ADR-02: Sistema de Identidad Analemma (`BrandMark`, `BrandLockup`, `SolarTrajectory`) [R02, R03, R18, R22]
- **Decisión:** Curva matemática determinista basada en Ecuación del Tiempo + declinación solar (`x_gain = 0.86`, rotación `24°` horaria, spline cúbico cerrado Catmull-Rom normalizado a `0..100` con span `76`), compartida entre `assets/brand/generate_analemma.py` (SVGs maestros + `trajectory.json`) y `lib/ui/brand/solar_trajectory.dart` (`BrandMark`, `BrandLockup`, `AppIcon`, `SolarTrajectoryIndicator`).
- **Motivo:** Garantiza silueta idéntica en `core`, `inverse`, `solar` y `micro`, cero colisiones de IDs de gradientes SVG, engrosamiento óptico automático `<= 24 px` y soporte determinista para el marcador anual (`SolarTrajectory.progressForDate`, incluyendo años bisiestos).
- **Wordmark:** `appod` en minúscula editorial usando `Manrope` SemiBold (`600`) con tracking ajustado (`-0.035em`), licencia SIL OFL verificada (`docs/rebrand/licenses/OFL-Manrope.txt`, `OFL-InstrumentSerif.txt`).

## ADR-03: Tokens Semánticos Obsidian + Solar (`AppTokens` + `ThemeExtension`) [R04]
- **Decisión:** Implementar `AppTokens` como `ThemeExtension<AppTokens>` en `lib/ui/theme/app_tokens.dart` conectada a `AppTheme.dark` (Obsidian `#0B0B0F` / `#16161B`, texto `#F2E9E2`, acción Solar `#E7A977` con `onAction` `#24160F`) y `AppTheme.light` (Dust `#F6F3EC` / `#FFFCF7`, texto `#1B191B`, acción Wine `#6B2342` sobre blanco `#FFFFFF`).
- **Motivo:** Mantiene un único punto de verdad cromático y de radios/espaciado accesible mediante `context.tokens` (sin hex dispersos en pantallas), cumpliendo WCAG 2.2 AA (`>= 4.5:1` texto, `>= 3:1` controles y foco) y eliminando la dependencia del azul neón/espacial anterior.

## ADR-04: Preservación de Contratos, Rutas y Datos [R08, R10, R13, R16]
- **Decisión:** Conservar intactas todas las rutas (`AppRoutes`), `ApodBloc`, `ApodRepositoryImpl`, `AuthService` (Firebase Auth + Firestore + `localFavorites`), `ApodCache`, `ThemeProvider`, `LocaleProvider` y textos legales/atribución NASA.
- **Fiabilidad media:** Enriquecer `NasaSiteSource` con `_embed=wp:featuredmedia` para obtener miniaturas reales en días de vídeo MP4 y corregir el parseo de prefijos con `:` y detección de YouTube `watch?v=` en `image_proxy.dart`.
