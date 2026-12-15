# APPOD V5 — MOTION IDENTITY SPECIFICATION

## Philosophy

Motion expresses **orbital continuity, atmospheric light shift, and spatial observation reveal**—never bouncy cartoon physics, gratuitous particle/starfield shaders, or artificial blocking delays. Every animation obeys `MediaQuery.disableAnimationsOf(context)`.

## Standardized Timing & Curves (`AppMotion`)

| Role | Duration | Curve / Behavior | Usage |
| :--- | :--- | :--- | :--- |
| Microinteraction | `120–160 ms` (`140 ms`) | `Curves.easeOutCubic` | Dock active highlight shift, bookmark toggle pulse, button press scale (`0.985`). |
| Control & Tab States | `180–220 ms` (`200 ms`) | `Cubic(0.22, 1.0, 0.36, 1.0)` | Time Lens selected tick focus slide, segmented filter selection, Light/Dark chip. |
| Layout / Date Transition | `300–420 ms` (`360 ms`) | `Cubic(0.22, 1.0, 0.36, 1.0)` | AnimatedSwitcher cross-fade + subtle `1.0 -> 0.992` depth dissolve on APOD date change. |
| Observation & Detail Open | `420–500 ms` (`440 ms`) | Shared `Hero` tag (`apod-plate:<iso>`) | Continuous spatial frame continuity from Today / Favorites plate into Detail & Fullscreen Observation Viewer. |
| Spectral Atmosphere & Solar Trajectory | `580–650 ms` (`620 ms`) | `Curves.easeInOutCubic` | `AnimatedContainer` / custom painter interpolation of peripheral `SpectralPalette` washes and Analemma solar dot travel between dates. |
| Splash / Reduced Motion | Zero artificial wait; `Duration.zero` under `disableAnimations` | Immediate frame settle | Launch renders live UI immediately while Analemma indicator sweeps only on genuine active loading states. |

## Mandatory Verification Scope (`R8–R9`)

- Widget pump tests explicitly stepping fractional animation frames (`tester.pump(Duration(milliseconds: 160))`) verify smooth Time Lens crossfades, Analemma orbital coordinate sliding (`SolarTrajectoryIndicator`), and zero snap-errors under `disableAnimations: true`.
- Limitations: True 60fps screen-recorded video capture cannot run on headless Flutter widget tests in this environment without Chrome/Simulator attached (`VISUAL-BASELINE.md`), so frame-by-frame golden verification + reduced-motion state assertions serve as verifiable evidence.
