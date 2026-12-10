# APPOD V5 — CONSOLIDATED ARCHITECTURAL DECISION LOG (`R7`)

All progressive rounds (`R1`–`R6`) and independent visual jury critique (`A9`) are consolidated into one coherent production architecture (**Appod V5 — Spectral Contemporary**).

## 1. Consolidated System Choices

### Brand & Symbol (`M3` + `Geist w600`)
- **Problem:** V4 Analemma pinched upper northern loop below `24 px`; `SpaceGrotesk` wordmark leaned retrospective sci-fi.
- **Decision:** Adopt **`M3 · Sculpted Balance`** (`xGain=1.16`, `tilt=11°`, `lobeSymmetry=0.30`, `hw 2.55..3.95` / micro `3.45..4.75`, smooth waist taper `23.0`, cobalt solar dot with expanded `9.6u` / `11.2u` optical separation clearance) + **`appod`** wordmark in **`Geist w600`** (`letter-spacing: -0.025em`). Regenerate master SVGs (`analemma-core`, `analemma-inverse`, `analemma-micro`, `analemma-solar`) and regenerate `assets/icon/` + splash + `web/icons/`.
- **Status:** `LOCKED FOR R8 PRODUCTION`

### Color & Spectral Atmosphere (`Chromatic Observatory V5` + Split CTA Polarity)
- **Problem:** Copper (`#E7A977`/`#97532C`) + cream `#F6F4EF` evoked antiquated science books; single muted slate accents lacked AA contrast on credits/captions; bright `#FFFFFF` diagrams caused dark-mode glare; `#8CA6FF` pastel buttons looked soft.
- **Decision:**
  - **Dark Canvas:** Deep obsidian `#090B10` void / `#0B0D14` canvas / `#131722` surface / `#1C2232` elevated / `Luminous Paper #F3F5FA` Primary CTA (`#090B10` label `>15:1`) / `Spectral Cobalt` `#466BFF` indicators & focus / `Spectral Cobalt Label` `#82A0FF` (`~7.2:1` on dark canvas for eyebrow/orbital glyphs/links) / `inkSubtle #9AA4C0` (`>5.8:1` AA on dark).
  - **Light Canvas (Designed Independently):** Cool gallery zenith daylight `#F6F8FC` / `#FFFFFF` elevated plate / `#E8EEF7` secondary / `Deep Astronomical Cobalt #2346D9` Primary CTA (`#FFFFFF` label `>7.3:1`) / `#10131C` text / `#515A72` subtle (`>6.3:1`). Astrophotography plates preserve natural framing and sit in `#07090E` dark museum mattes on Light mode so mosaic stepped edges remain composed.
  - **Upgraded `SpectralAtmosphereController`:** Multi-band extraction with automatic `SpectralMediaClass` detection (`photographic`, `monochrome` -> cool titanium halo, `brightDiagram` -> softened `0xFFE6E9F0` dark-mode exposure modulation + low-glare halo, `video` -> damped scrim halo, `lowRes` -> restrained gradient). Semantic error/warning/success tokens stay strictly isolated from dynamic palette swaps.
- **Status:** `LOCKED FOR R8 PRODUCTION`

### Typography (`T1 Contemporary Grotesk · Geist`)
- **Problem:** `InstrumentSerif` titles + random italic accents + omnipresent `JetBrainsMono` failed contemporary software precision; `SpaceGrotesk` and CDN `PlusJakartaSans` subsets dropped Greek `μ`.
- **Decision:** Bundle **`Geist` (400/500/600/700, SIL OFL/MIT-compatible `Geist_OFL.txt`)** as unified Display and UI font (`tabularFigures` via `FontFeature.tabularFigures()` for date numbers, Day NNN/365 counters, and Solar Index timestamps). Retire `InstrumentSerif` headline domination and replace omnipresent mono chrome. Retain existing public helper signatures only if aliased cleanly to `Geist` tabular typography for zero breaking call sites before full migration.
- **Status:** `LOCKED FOR R8 PRODUCTION`

### Temporal Navigation (`C2 Time Lens` + Flagship `Solar Index V5`)
- **Problem:** Monospace weekday strip felt bureaucratic; `C1` wrapped `"Today"` on mobile; `C2` early build leaked unreachable future dates and 11 arbitrary micro-dots; V4 `Solar Index` was a tiny admin dialog with waist-crossing jump bugs.
- **Decision:**
  - Replace `_TemporalRuler` with **`Time Lens` (`V5`)**: shows centered focal date + `Day NNN`, only valid historical neighbor links (`<= todayDate`), subtle 1-tick optical focal indicator, ghost `Return to today` link, horizontal swipe stepping, and dedicated **orbital Solar Index trigger** (`AppGlyph.solarOrbit`, never calendar icon).
  - Elevate **`SolarIndex`** to a spacious flagship surface featuring `1995..today` full scrollable year selector, matte Equatorial/Meridian coordinate plane (`Declination / Equation of Time` cues), seasonal anchors (`March Equinox`, `June Solstice`, `September Equinox`, `December Solstice`) plotted directly along the curve, visible luminous nodes for real cached observations from `ApodCache`, direction-aware `solveAnalemmaDragProgress` crossing continuity solver, keyboard stepping (`←/→`, `Shift+←/→`), and polarity-matched `16:10` preview card.
- **Status:** `LOCKED FOR R8 PRODUCTION`

### Flagship Composition, Mobile Dock & Multi-Screen Cohesion (`H3 Spectral Experience` Refined)
- **Problem:** R5 Mobile `H3` added duplicate archive bars, 115px dead voids, truncated credits, and brand Analemma tab collisions; R5 Desktop had redundant Fullscreen button beside Bookmark and obscured ESA timestamps with corner expand button.
- **Decision:**
  - **Today Desktop:** Left editorial copy column (`Day NNN · Full Date`, `Geist w600` Display, full AA credit, concise description, `Open observation ->` + Bookmark) paired with adaptive right uncropped photographic frame (maxHeight-capped for tall vertical/1:1 plates; tap anywhere opens `ObservationViewer` with hover-only subtle expand affordance, keeping NASA/ESA legends unobstructed at rest) above a quiet single-row Archive/Birthday discovery link.
  - **Today Mobile (`320–599px`):** Single unified **3-tab frosted translucent bottom dock (`Today · Favorites · Settings`)** matching desktop hierarchy (using bespoke `solarMeridian` zenith icon for Today—never repeating appod Analemma), clean header (`appod` + `Day NNN`), compact `Time Lens`, **full-width generous photographic stage**, unclipped credits + summary + primary `Open observation ->` + Bookmark, and natural scrollable `On This Day` + Archive discovery cards below fold without redundant bars.
  - **Favorites, Detail, ObservationViewer, Auth, Settings, Share:** Extended cohesively using the same `SpectralAtmosphere`, `Geist` typography scale, `AppGlyph` family (`1.65px` uniform vector strokes), asymmetrical un-boxed Detail inspector, clean masonry Favorites without heavy promo banners, and uncropped `16:10` credited Share Card.
- **Status:** `LOCKED FOR R8 PRODUCTION`
