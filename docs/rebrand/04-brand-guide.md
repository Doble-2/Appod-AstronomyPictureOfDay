# 04 — Guía de Marca y Sistema Visual (`appod` / V4 Spectral Experience)

**Dirección artística activa:** **Appod V4 — Astronomical Editorial Maximalism (Variant C: Spectral Experience)**  
**Archivo maestro vectorial:** [`assets/brand/generate_analemma.py`](../../assets/brand/generate_analemma.py) (`v4.2`)  
**Iconografía astronómica custom:** [`lib/ui/widgets/app_icons.dart`](../../lib/ui/widgets/app_icons.dart)  
**Sistema en Flutter:** [`lib/ui/brand/brand_mark.dart`](../../lib/ui/brand/brand_mark.dart), [`lib/ui/brand/solar_trajectory.dart`](../../lib/ui/brand/solar_trajectory.dart), [`lib/ui/theme/app_tokens.dart`](../../lib/ui/theme/app_tokens.dart), [`lib/ui/theme/app_theme.dart`](../../lib/ui/theme/app_theme.dart), [`lib/ui/theme/app_motion.dart`](../../lib/ui/theme/app_motion.dart), [`lib/ui/theme/spectral_atmosphere.dart`](../../lib/ui/theme/spectral_atmosphere.dart)

---

## 1. Concepto e identidad del símbolo: Analemma v4.2

El isotipo representa un **analema solar esquemático** en forma de `8` asimétrico esculpido mediante un **contorno ribbon de ancho variable**, inclinado **18.0°** en sentido horario para proyectar precisión instrumental junto al wordmark.

- **Modelo matemático determinista (`v4.2`):**
  - Ecuación del Tiempo armónica + declinación solar (`x_gain = 0.90`, inclinación `18.0° CW`, normalizado a `box_span = 80` unidades dentro de un `viewBox 0 0 100 100`, precalculado en `360` vértices en [`assets/brand/trajectory.json`](../../assets/brand/trajectory.json)).
  - **Punto solar (`#E7A977` Dark / `#97532C` Light) con canal de separación óptico:**
    - Variante estándar: `dotR = 3.8`, `gapR = 7.0`.
    - Variante micro (`size <= 24 px`, salvo `solar`): `dotR = 5.4`, `gapR = 8.5` para mantener legibilidad nítida a `16 px` sobre fondo oscuro y claro.
  - *Nota astronómica:* representa una trayectoria anual esquemática de marca, **no** una efeméride local calculada por observador.
- **Versión viva (`SolarTrajectoryIndicator`):** calcula el progreso anual exacto mediante `SolarTrajectory.progressForDate(date)` (soporta años bisiestos de `366` días), ofrece modo `.reveal` para trazado progresivo (`stroke-dashoffset` / Canvas) y respeta `MediaQuery.disableAnimations`.

---

## 2. Variantes oficiales (`BrandMark`, `BrandLockup`, `AppIcon` y SVG)

| Variante | Archivo SVG maestro | Código Flutter | Uso recomendado |
|---|---|---|---|
| **Core** | `assets/brand/analemma-core.svg` | `BrandVariant.core` | Trazo oscuro `#171719` sobre Warm Paper (`#F6F4EF`) con nodo Solar `#97532C`. |
| **Inverse** | `assets/brand/analemma-inverse.svg` | `BrandVariant.inverse` | Trazo platino `#F3F1EE` sobre Spectral Void (`#0A0A0C`) con nodo Solar `#E7A977`. |
| **Solar** | `assets/brand/analemma-solar.svg` | `BrandVariant.solar` | Trazo luminoso/gradiente sobre oscuro con punto `#E7A977`; usado en splash, Auth y `AppIcon`. |
| **Micro** | `assets/brand/analemma-micro.svg` | `BrandVariant.micro` | Ribbon y nodo reforzados (`dotR = 5.4`, `gapR = 8.5`); activado automáticamente en `BrandMark` para `size <= 24 px` (salvo `solar`). |

- **Wordmark oficial:** `appod` en minúscula usando `SpaceGrotesk` `SemiBold (600)`, `letterSpacing: -0.04em`.
- **`BrandLockup`:** `horizontal` (cabeceras desktop y móvil) y `stacked` (Auth / Specimen Sheet con tagline editorial).
- **`AppIcon`:** contenedor oscuro `#0A0A0C` con isotipo centrado a escala `0.70 * size`.
- **Espacio libre (`Clear space`):** mínimo `0.25W` alrededor del perímetro completo ([`brand-optical-sheet.png`](./brand-optical-sheet.png)).

---

## 3. Tipografía, Movimiento y Geometría

### Tipografía (`assets/fonts/`, licencias SIL OFL en `docs/rebrand/licenses/`)

| Rol tipográfico | Familia (`AppTheme`) | Pesos empaquetados | Regla V4 |
|---|---|---|---|
| **Display editorial completo** | `InstrumentSerif` (`fontEditorial`) | `Regular (400)`, `Italic (400)` | Titulares completos (`editorialDisplay`, `editorialItalic`) con `letterSpacing: 0.0` y `wordSpacing: 2.0`. **Prohibido** estilizar palabras sueltas aleatorias en cursiva dentro de frases sans. |
| **Identidad & Títulos UI** | `SpaceGrotesk` (`fontDisplay`) | `SemiBold (600)`, `Bold (700)` | Wordmark `appod`, subtítulos estructurales y controles focales. |
| **Lectura e interfaz** | `Manrope` (`fontUI`) | `400`, `500`, `600`, `700` | Texto curatorial, reseñas monográficas y formularios. |
| **Telemetría e índices** | `JetBrainsMono` (`fontMono`) | `Regular (400)`, `Medium (500)` | Eyebrows (`DAY 342 / 365 · APOD · DEC 8, 2026`), regleta temporal, `ObservationViewer`, ledger técnico y avisos. |

### Movimiento (`AppMotion`)
- Curva orbital unificada (`orbitalCurve`) y duraciones graduadas: `micro (140 ms)`, `control (200 ms)`, `layout (380 ms)`, `immersive (580 ms)`, `atmosphere (650 ms)`. Todo componente animado colapsa instantáneamente bajo `reduceMotion` (`MediaQuery.disableAnimations`).

---

## 4. Sistema Cromático Spectral & Atmósfera Dinámica (`AppTokens` + `SpectralAtmosphereController`)

- **Spectral Void Dark (`AppTokens.dark`):** `background: #0A0A0C` | `surface: #131316` | `surfaceRaised: #202023` | `text: #F3F1EE` | `textMuted: #ABA9AD` | Solar `#E7A977`.
- **Warm Paper Light (`AppTokens.light`):** `background: #F6F4EF` | `surface: #FBFAF7` | `surfaceRaised: #EBE8E2` | `text: #171719` | `textMuted: #59585E` | Solar `#97532C`.
- **Atmósfera Dinámica (`SpectralAtmosphereController`):** extrae de forma no bloqueante el matiz dominante vía muestreo RGBA para teñir sutilmente la luz de fondo tras la lámina (`<= 0.14` opacidad en Dark / `<= 0.08` en Light), con fallback seguro para vídeos y placas monocromas y caché de relación de aspecto (`recordAspectRatio`) por URL. Todos los pares semánticos pasan contraste WCAG AA en [`test/theme_contrast_test.dart`](../../test/theme_contrast_test.dart).

---

## 5. Experiencias Insignia V4 y Reglas de Composición

1. **`AdaptiveHero` (`HeroCompositionMode` en `home.dart`):** adapta automáticamente la portada según proporción y tipo de medio (`standardPlate`, `panoramicSweep`, `portraitDiptych`, `cinematicVideo`, `scientificMonochrome`, `archivalDocument`) sin colocar scrims ni texto encima de la fotografía ni mat negros en modo claro.
2. **`ObservationViewer` (`apod.dart`):** modo inmersivo libre de distracciones con modos `FIT` (sin recorte en las 4 esquinas) y `1:1`, conmutador `HD`, título ajustado al texto, crédito sobre píldora oscura legible, navegación `Prev / Next` y atajos de teclado.
3. **`SolarIndex` (`solar_index.dart`):** explorador modal desde el calendario o cabecera con analema interactivo, equinoccios/solsticios en parrilla `2×2` con chip activo marcado, de-clustering de fechas cacheadas y conteo real desde `ApodCache.instance.cachedDates`.
4. **`ShareComposition` (`share_composition.dart`):** previsualización de lámina compartible con foto, titular único `InstrumentSerif` (`25 px`), fecha, crédito, marca única del Analemma y aviso legal `UNOFFICIAL APP · NOT AFFILIATED WITH NASA` + fecha ISO.
5. **Navegación & Colección:** cabecera limpia con enlace activo subrayado de `2 px` Solar; en móvil/tablet `_FlushBottomBar` a ras con `0.98` opacidad, máximo `520 px` centrados en tablet e indicador activo en `bottom: 4`; `Favorites` con filtro `ALL | PLATES | VIDEOS` y `_CollectionMasonry` proporcional sin overlays sobre las fotos.
