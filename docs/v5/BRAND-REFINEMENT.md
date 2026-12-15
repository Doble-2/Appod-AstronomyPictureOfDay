# APPOD V5 — ANALEMMA, WORDMARK & ICONOGRAPHY REFINEMENT (`R5`)

## Problem

V4's Analemma (`SolarTrajectory` v4.1: `xGain=0.90`, `tilt=18°`, `minHw=1.65`, `maxHw=2.55`) rendered fragile at navigation icon sizes (`16–24 px`), pinching the upper northern loop tightly and reading closer to a calligraphic loop than a bold precision identity. Its pairing with `SpaceGrotesk w600` (`appod`) echoed retrospective technical fonts.

## Optical Explorations Rendered (`16 · 24 · 32 · 48 · 64 · 128 px`, Dark & Light)

Evaluated in [`lib/ui/exploration/brand_lab.dart`](../../lib/ui/exploration/brand_lab.dart) across 4 parametric variants against App Icon, Splash framing, Header lockups, and Share Cards ([`brand_optical_sheet_dark.png`](./explorations/r5/brand_optical_sheet_dark.png), [`brand_optical_sheet_light.png`](./explorations/r5/brand_optical_sheet_light.png)):

- **`V0 · V4 Baseline` (`xGain 0.90`, `18°`, `1.65..2.55`):** Upper loop collapses nearly shut at `16 px`; overly spindly relative to heavy `Geist w600` wordmarks.
- **`M1 · Optical Monolith` (`xGain 1.12`, `12°`, `lobeSymmetry 0.24`, `2.40..3.70`):** Substantial visual gravity without sacrificing figure-8 tension.
- **`M2 · Instrument Precision` (`xGain 1.08`, `14°`, uniform `2.95..3.35`, crossing clearance gap):** Crisp technical precision, though clearing an artificial interruption at the waist slightly disrupts orbital continuity at `<= 24 px`.
- **`M3 · Sculpted Balance` (`xGain 1.16`, `11°`, `lobeSymmetry 0.28`, `2.25..4.15`, micro `3.30..4.85`, solar dot `5.2 / micro 6.5`):** Maintains unmistakable figure-8 negative space even down at `16 px`, stabilizes silhouette tension across solstice crests, and reads monolithically inside both dark `#07080D` and light `#F6F8FC` App Icons.

## Wordmark & Iconography Family Decisions

1. **Selected Symbol:** **`M3 · Sculpted Balance`** backed by deterministic Equation-of-Time mathematics and exportable as flat/vector SVG (`analemma-core`, `analemma-inverse`, `analemma-micro`, `analemma-solar`) recognizable without gradients or drop shadows.
2. **Selected Wordmark:** Lowercase **`appod`** set in **`Geist w600`** (`letter-spacing: -0.04em`), replacing `SpaceGrotesk` to harmonize geometric circular bowls (`a, p, o, d`) with the sculpted `M3` curve weight (`p` & `d` vertical terminals echo M3's upright `11°` cant).
3. **Custom Vector UI Glyphs:** Uniform `~1.4–2.0px` stroke weight rounded-cap geometric paths (`Today` dynamic/canonical Analemma `16px`, `Archive` calibrated frame, `Favorites` optical bookmark, `Settings` astronomical reticle/orbital dial, `Expand`, `Share`, `Play`, `Chevron`) eliminating Material icon font inconsistencies and fallback tofu across headless tests/platforms.
4. **Dynamic Brand Expression:** Official Appod wordmark lockup and app icons keep the canonical calibrated solar coordinate dot on the eastern shoulder, while in-context views (`Today` specimen pill and `Solar Index`) animate the real orbital day coordinate smoothly along the curve (`progressForDate`).

- **Status:** `SELECTED (M3 + Geist w600 Wordmark)`
