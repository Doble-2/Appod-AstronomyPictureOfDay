# APPOD V5 — TEMPORAL NAVIGATION & SOLAR INDEX (`R4`)

## Problem

V4's horizontal weekday bar rendered uppercase `JetBrainsMono` codes with static flat underlines, feeling bureaucratic and spreadsheet-like, while `SolarIndex` existed only as a constrained admin-styled dialog with distance-only drag tracking that jumped discontinuously across the figure-8 neck.

## Four Alternatives Prototyped & Tested (`Desktop 1380px` & `Mobile 390px`, Dark & Light)

Implemented in [`lib/ui/exploration/temporal_lab.dart`](../../lib/ui/exploration/temporal_lab.dart):

- **`C1 — Temporal Filmstrip`:** Compact glass sequence of days showing tabular numbers and verified cached indicators (`ApodCache` availability only).
- **`C2 — Time Lens`:** Focal date centered inside an optical tick-scale dial with clickable neighboring days (`-4..+4`), horizontal scrub support, day-of-year readout, contextual `Today` recovery badge, and `Solar Index` trigger.
- **`C3 — Visual History`:** Plate thumbnail timeline sourced strictly from verified local/session cache, displaying explicit uncached dark frames instead of firing speculative batch API requests.
- **`C4 — Temporal Minimalism`:** Low-chrome stepper & date trigger maximizing hero plate viewport area above `88%`.

Renders verified: [`calendar_desktop_4x_dark.png`](./explorations/r4/calendar_desktop_4x_dark.png), [`calendar_desktop_4x_light.png`](./explorations/r4/calendar_desktop_4x_light.png), [`calendar_mobile_4x_dark.png`](./explorations/r4/calendar_mobile_4x_dark.png), [`calendar_mobile_4x_light.png`](./explorations/r4/calendar_mobile_4x_light.png).

### Visual & Ergonomic Critique from Renders

1. **`C1` Mobile Wrapping Fault Caught:** At `390px`, placing 4 items including `"Today"` inside tight equal-width columns wrapped `"Toda / y"` onto two lines (`calendar_mobile_4x_dark.png`), confirming `C1` loses density balance on compact widths unless shortened cleanly.
2. **`C3` Sparse-Cache Reality:** Whenever more than 2–3 recent days remain uncached, `C3` displays dark unpopulated tiles next to loaded plates, creating uneven rhythm as a persistent header bar (better suited inside an on-demand month gallery drawer).
3. **`C2 — Time Lens` Strengths:** Eliminates bureaucratic calendar headers; communicates temporal continuity horizontally with an authentic optical scale bar (`Tuesday, Dec 8 · Day 342`) that works naturally on both `1380px` desktop and `390px` touch viewports.
4. **`C4 — Temporal Minimalism` Strengths:** Leaves virtually the entire viewport clear for giant full-bleed cosmic compositions.

## Shortlist Decision (`R4 -> Top 2`)

1. **Shortlisted Primary (`C2 — Time Lens`):** Carries clear contemporary astronomical character, smooth desktop/mobile adaptation, and direct synergy with interactive orbital motion; can optionally surface live hover/drawer previews borrowed from `C3`.
2. **Shortlisted Runner-Up (`C4 — Temporal Minimalism`):** Retained for testing inside `H1 — Immersive Canvas` in **R5**.

## Flagship `Solar Index V5` Prototype Verification

- Implemented [`R4SolarIndexV5View`](../../lib/ui/exploration/temporal_lab.dart) + direction-aware solver `solveAnalemmaDragProgress`: weighs spatial pointer distance against circular orbital progression (`continuityPenalty`) so dragging through the figure-8 waist stays deterministically on the active annual branch (verified by unit test at `SolarTrajectory.crossingCenter` comparing `p = 0.26` vs `p = 0.76`).
- Correctly separates `"Day X / 365 · Y% of year"` from `"N cached observations in YYYY"` (never conflating calendar progression with collection progress), clamps `firstApodDate` (`1995-06-16`) through today, and accounts for leap years.
- Renders audited: [`solar_index_desktop_dark.png`](./explorations/r4/solar_index_desktop_dark.png), [`solar_index_desktop_light.png`](./explorations/r4/solar_index_desktop_light.png), [`solar_index_mobile_dark.png`](./explorations/r4/solar_index_mobile_dark.png). Visual bug identified in R4 radial canvas gradient (`accent -> opaque surface` inverted perimeter glow on Light) -> fixed in production (`accent -> transparent` over opaque surface) and mobile compact vertical year switcher added for **R6/R8**.

- **Status:** `SHORTLISTED (C2 & C4) + SOLAR INDEX V5 SOLVER VERIFIED`
