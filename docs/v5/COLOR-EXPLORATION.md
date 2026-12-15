# APPOD V5 — COLOR & SPECTRAL ATMOSPHERE EXPLORATION (`R2`)

## Problem

V4 relied on `#E7A977`/`#97532C` copper highlights and warm parchment light surfaces (`#F6F4EF`), giving Appod a digitized antique science journal tone while leaving `SpectralAtmosphereBackdrop` near-imperceptible.

## Hypotheses Evaluated

Five chromatic systems were constructed independently in Dark and Light modes and rendered in Flutter under identical Carina Nebula photography, proportions, and layout ([`lib/ui/exploration/v5_palettes.dart`](../../lib/ui/exploration/v5_palettes.dart), [`lib/ui/exploration/chromatic_lab.dart`](../../lib/ui/exploration/chromatic_lab.dart)):

- **A — Event Horizon:** Deep space obsidian (`#090B10`) + crisp electric cobalt (`#88A1FF` / Light `#284AE0`).
- **B — Ultraviolet:** Indigo void (`#0B0912`) + luminous violet (`#B3A3FF` / Light `#563AE0`).
- **C — Cryosphere:** Artic slate (`#090F13`) + polar cyan (`#83DFDE` / Light `#0A7377`).
- **D — Silver Spectrum:** Graphite neutral (`#0B0C0F`) + platinum slate (`#CFD8E8` / Light `#25324B`).
- **E — Chromatic Observatory:** Neutral astronomical structure (`#0A0C12` / Light `#F6F8FC`) + calibrated cobalt/platinum functional accents (`#8CA6FF` / `#2649DB`) + upgraded `V5SpectralEngine` driving dynamic peripheral illumination across all media types.

## Evidence (Rendered Captures & Contrast Audit)

Renders inspected:
- Dark territories: [`A_eventHorizon_dark.png`](./explorations/r2/A_eventHorizon_dark.png), [`B_ultraviolet_dark.png`](./explorations/r2/B_ultraviolet_dark.png), [`C_cryosphere_dark.png`](./explorations/r2/C_cryosphere_dark.png), [`D_silverSpectrum_dark.png`](./explorations/r2/D_silverSpectrum_dark.png), [`E_chromaticObservatory_dark.png`](./explorations/r2/E_chromaticObservatory_dark.png)
- Light territories: [`A_eventHorizon_light.png`](./explorations/r2/A_eventHorizon_light.png), [`B_ultraviolet_light.png`](./explorations/r2/B_ultraviolet_light.png), [`C_cryosphere_light.png`](./explorations/r2/C_cryosphere_light.png), [`D_silverSpectrum_light.png`](./explorations/r2/D_silverSpectrum_light.png), [`E_chromaticObservatory_light.png`](./explorations/r2/E_chromaticObservatory_light.png)
- 6-media Spectral Atmosphere tests: [`spectral_media_6x_dark.png`](./explorations/r2/spectral_media_6x_dark.png), [`spectral_media_6x_light.png`](./explorations/r2/spectral_media_6x_light.png)

### Concrete Findings from Rendered Inspection

1. **WCAG AA Compliance Verified:** All 5 territories pass programmatic checks (`ink/canvasBg >= 7.0`, `inkMuted/surface >= 4.5`, `accentInk/accent >= 4.5` in both Dark & Light).
2. **Eliminated Territories:**
   - **C — Cryosphere:** Teal `#0A7377` light buttons read biomedical/fintech and visually collide with red/hydrogen-alpha nebulae.
   - **B — Ultraviolet:** Light `#563AE0` violet fill evokes generic AI SaaS interfaces.
   - **D — Silver Spectrum (standalone):** Pure silver accent feels overly conservative and neutral when isolated from photographic chromaticity; however, its **neutral structural restraint** strengthens `E`.
3. **Critical Light-Mode & Edge-Case Lessons Observed Directly in Renders:**
   - In [`spectral_media_6x_light.png`](./explorations/r2/spectral_media_6x_light.png), forcing a `16:10` light container around vertical/narrow images (Galactic Center, Mercury) created **bright white letterbox pillars** flanking dark outer-space photography, visibly breaking photographic immersion. Rule: **space plates must maintain natural aspect framing or obsidian photographic matte (`#080A0F`), reserving white mattes solely for `brightDiagram` charts**.
   - In [`E_chromaticObservatory_light.png`](./explorations/r2/E_chromaticObservatory_light.png), a `0.42` peak halo opacity produced excess periwinkle wash in light corners; damping daylight halo peak alpha to `<= 0.18` preserves crisp gallery air.
   - `V5SpectralEngine` (`brightDiagram` detection on `white_bg_diagram.png`, monochrome detection on `mercury_mono.jpg`, warm copper-gold bloom on `galactic_warm.jpg`, crimson-cyan split on `abell35_blue.jpg`, subdued halo on `gaia_video_thumb.jpg`) successfully isolates semantic UI states while reflecting true astronomical palette variations.

## Shortlist Decision (`R2 -> Top 2`)

1. **Shortlisted Primary (`E — Chromatic Observatory`):** Preserves photography as truth through neutral precision surfaces while bringing the original Appod magic (living photography-driven atmosphere) back to life safely across bright diagrams, monochrome moons, videos, and low-res historical frames.
2. **Shortlisted Runner-Up (`A — Event Horizon`):** Crisp deep-space cobalt structural system to pair/benchmark alongside `E`'s adaptive horizon in **R6/R7** (provided solid CTA slabs do not over-dominate photography).

- **Status:** `SHORTLISTED (E & A)`
