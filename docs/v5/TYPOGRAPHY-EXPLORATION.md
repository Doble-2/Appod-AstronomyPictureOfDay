# APPOD V5 — TYPOGRAPHY EXPLORATION (`R3`)

## Problem

V4 paired classic `InstrumentSerif` across headlines and callouts (`What about your birthday?`) with ubiquitous uppercase `JetBrainsMono` across the calendar strip and metadata tables—imparting an editorial magazine / retro archival aesthetic even in dark mode.

## Treatments Built & Rendered

Three complete typographic systems were built in [`lib/ui/exploration/typography_lab.dart`](../../lib/ui/exploration/typography_lab.dart) and rendered in Dark and Light (`1440x920`) under `E — Chromatic Observatory`, pairing real Hero photography, a **photo-less architectural UI card** (Settings/Archive typography check), and **6 real APOD headline stress tests** (`SHORT`, `LONG`, `EXTREME`, `SCIENTIFIC`, `NUMERIC / COORDS` with `μm` + `RA`, and `INTERNATIONAL ES`):

- **`T1 — Contemporary Grotesk`:** `Geist` (`w600` Display `-1.15` tracking / `1.06` height) + `Geist` UI + `Geist` tabular figures. Renders: [`T1 Dark`](./explorations/r3/T1_t1ContemporaryGrotesk_dark.png), [`T1 Light`](./explorations/r3/T1_t1ContemporaryGrotesk_light.png).
- **`T2 — Scientific Expressive`:** `SpaceGrotesk` (`w700` Display) + `InstrumentSans` UI + selective `JetBrainsMono` tabular rows. Renders: [`T2 Dark`](./explorations/r3/T2_t2ScientificExpressive_dark.png), [`T2 Light`](./explorations/r3/T2_t2ScientificExpressive_light.png).
- **`T3 — Soft Precision`:** `PlusJakartaSans` (`w600` Display) + `InterTight` UI. Renders: [`T3 Dark`](./explorations/r3/T3_t3SoftPrecision_dark.png), [`T3 Light`](./explorations/r3/T3_t3SoftPrecision_light.png).

## Observed Evidence & Glyphs Audit

1. **Glyph Completeness (`μm`, `→`, Accents):**
   - `T1 (Geist)`: Zero missing glyphs; `4.44 μm + 2.00 μm`, `1995-06-16 → Present`, and Spanish accents (`Oxígeno`, `Misión Sofía`) rendered cleanly.
   - `T2 (SpaceGrotesk)` and `T3 (PlusJakartaSans` CDN latin-only subset`): Dropped `μ` (`U+03BC`) into missing-glyph tofu boxes inside `NUMERIC / COORDS`. (`T3` would require a full non-subset static/variable font build if carried to production.)
2. **Aesthetic Character Without Photographs (`Settings/Archive` specimen):**
   - `T1 (Geist)` conveys unmistakable contemporary software authority—crisp architectural terminals, balanced geometric rhythm, zero retro nostalgia, and clean legibility across 3-line extreme titles (`Deep Wide-Field Emission Filament Complex...`).
   - `T2 (SpaceGrotesk)` introduces quirky display hooks (`1` and `9` stems in `"1995"`) that edge close to speculative sci-fi cliché.
   - `T3 (PlusJakartaSans + InterTight)` maintains poised open counters suited to mobile and long-form descriptions, earning runner-up status (`T1` & `T3` shortlisted over `T2`).

## Shortlist Decision (`R3 -> Top 2`)

1. **Shortlisted Primary (`T1 — Contemporary Grotesk` · `Geist`):** Best synthesis of modern engineering precision, full astronomical/Unicode glyph reliability, legible extreme-title wrapping, and non-editorial clarity. Serif headlines and random italic emphasis are permanently dropped. `JetBrainsMono` is strictly retired or restricted solely to fixed-width orbital coordinates where visual tabular columns require equal character width.
2. **Shortlisted Runner-Up (`T3 — Soft Precision` · `PlusJakartaSans` / `InterTight`):** Warm humanist grotesk alternative evaluated during R6/R7 consolidation.

- **Status:** `SHORTLISTED (T1 & T3)`
