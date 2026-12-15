"""Generate master v5 M3 Sculpted Balance Analemma SVG assets and trajectory metadata.

Iteration v5.0 — Spectral Contemporary (M3 · Sculpted Balance):
- Inclination 11.0 deg CW, x_gain=1.16, lobe_symmetry=0.30, box_span=80 inside 100x100 viewBox.
- Sculpted variable-width trajectory ribbon (outer arcs 7.9u, smooth tapered
  crossing 5.1u, waist_exp=23.0; micro 6.9..9.5u) traced cleanly as dual offset
  Catmull-Rom boundaries with nonzero winding rule.
- Calibrated solar coordinate point (r=4.9 standard, r=6.4 micro) on the
  upper-right orbital shoulder with expanded optical knockout separation gap
  (r=9.6 / 11.2) masked cleanly from the loop.
- Spectral Contemporary palette: Obsidian/Mineral ink + Spectral Cobalt coordinate
  accent (#82A0FF dark / #2346D9 light).
"""
import json
import math
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
BRAND_DIR = ROOT / "assets" / "brand"
BRAND_DIR.mkdir(parents=True, exist_ok=True)


def raw_point(day_of_year: float, x_gain: float = 1.16, tilt_deg: float = 11.0, lobe_symmetry: float = 0.30):
    b = 2.0 * math.pi * (day_of_year - 81.0) / 365.0
    eq = 9.87 * math.sin(2.0 * b) - 7.53 * math.cos(b) - 1.5 * math.sin(b)
    dec = 23.44 * math.sin(2.0 * math.pi * (284.0 + day_of_year) / 365.0)
    if lobe_symmetry > 0 and dec > 0:
        north_factor = max(0.0, min(1.0, dec / 23.44))
        eq *= 1.0 + lobe_symmetry * north_factor
    x = eq * x_gain
    y = -dec
    t = math.radians(tilt_deg)
    return (x * math.cos(t) - y * math.sin(t), x * math.sin(t) + y * math.cos(t))


def sample_curve(count: int = 360, x_gain: float = 1.16, tilt_deg: float = 11.0, box_span: float = 80.0):
    pts = [raw_point(1.0 + i * 365.0 / count, x_gain=x_gain, tilt_deg=tilt_deg) for i in range(count)]
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    xmin, xmax = min(xs), max(xs)
    ymin, ymax = min(ys), max(ys)
    scale = box_span / max(xmax - xmin, ymax - ymin)
    cx = (xmin + xmax) / 2.0
    cy = (ymin + ymax) / 2.0
    return [(50.0 + (x - cx) * scale, 50.0 + (y - cy) * scale) for x, y in pts]


def find_crossing_center(pts):
    """Find approximate waist crossing where upper and lower diagonal branches meet."""
    # Day indices roughly 80..130 (ascending branch) vs 230..280 (descending branch)
    n = len(pts)
    best_dist = float("inf")
    best_pt = (50.0, 40.0)
    for i in range(n // 5, (n * 2) // 5):
        for j in range((n * 3) // 5, (n * 4) // 5):
            dx = pts[i][0] - pts[j][0]
            dy = pts[i][1] - pts[j][1]
            d = dx * dx + dy * dy
            if d < best_dist:
                best_dist = d
                best_pt = ((pts[i][0] + pts[j][0]) * 0.5, (pts[i][1] + pts[j][1]) * 0.5)
    return best_pt


def ribbon_contours(pts, min_hw: float, max_hw: float):
    """Compute left and right offset boundary points for a variable-width ribbon."""
    n = len(pts)
    cross_x, cross_y = find_crossing_center(pts)
    left = []
    right = []
    for i in range(n):
        p_prev = pts[(i - 1) % n]
        p_next = pts[(i + 1) % n]
        tx = p_next[0] - p_prev[0]
        ty = p_next[1] - p_prev[1]
        length = math.hypot(tx, ty) or 1.0
        tx /= length
        ty /= length
        # Left unit normal
        nx, ny = -ty, tx

        px, py = pts[i]
        # Smooth waist taper near crossing + balanced outer arcs without crossing pinch
        dist_cross = math.hypot(px - cross_x, py - cross_y)
        waist_factor = 1.0 - math.exp(-(dist_cross * dist_cross) / (23.0 * 23.0))
        vertical_bias = max(0.0, min(1.0, (py - 12.0) / 76.0))
        swell = 0.88 * waist_factor + 0.12 * vertical_bias
        hw = min_hw + (max_hw - min_hw) * swell

        left.append((px + nx * hw, py + ny * hw))
        right.append((px - nx * hw, py - ny * hw))
    return left, right


def catmull_rom_closed_subpath(pts) -> str:
    """Smooth closed Catmull-Rom subpath converted to cubic Bezier commands."""
    n = len(pts)
    cmds = [f"M{pts[0][0]:.3f} {pts[0][1]:.3f}"]
    for i in range(n):
        p0 = pts[(i - 1) % n]
        p1 = pts[i]
        p2 = pts[(i + 1) % n]
        p3 = pts[(i + 2) % n]
        c1x = p1[0] + (p2[0] - p0[0]) / 6.0
        c1y = p1[1] + (p2[1] - p0[1]) / 6.0
        c2x = p2[0] - (p3[0] - p1[0]) / 6.0
        c2y = p2[1] - (p3[1] - p1[1]) / 6.0
        cmds.append(f"C{c1x:.3f} {c1y:.3f} {c2x:.3f} {c2y:.3f} {p2[0]:.3f} {p2[1]:.3f}")
    cmds.append("Z")
    return " ".join(cmds)


def ribbon_svg_path(pts, micro: bool = False) -> str:
    min_hw = 3.45 if micro else 2.55
    max_hw = 4.75 if micro else 3.95
    left, right = ribbon_contours(pts, min_hw=min_hw, max_hw=max_hw)
    # Reverse right boundary so left(+) + right(-) creates consistent nonzero fill
    return catmull_rom_closed_subpath(left) + " " + catmull_rom_closed_subpath(list(reversed(right)))


def main():
    pts = sample_curve(count=360, x_gain=1.16, tilt_deg=11.0, box_span=80.0)
    # Calibrated coordinate point centered cleanly on the upper-right orbital shoulder.
    marker_idx = max(
        (i for i in range(len(pts)) if 20.0 <= pts[i][1] <= 38.0),
        key=lambda i: pts[i][0],
    )
    mx, my = pts[marker_idx]
    center_path = catmull_rom_closed_subpath(pts)
    std_ribbon = ribbon_svg_path(pts, micro=False)
    micro_ribbon = ribbon_svg_path(pts, micro=True)
    cross_x, cross_y = find_crossing_center(pts)

    metadata = {
        "method": (
            "Schematic annual equation-of-time & solar declination harmonic curve "
            "(V5 M3 Sculpted Balance: x_gain=1.16, tilted 11.0 deg CW, lobe_symmetry=0.30, "
            "normalized to 80 units inside 100x100 viewBox). Not a local sky ephemeris."
        ),
        "selectedIteration": "v5.0-M3",
        "conventions": {
            "viewBox": "0 0 100 100",
            "xAxis": "Equation of time (min) * 1.16 with upper-lobe balance, rotated 11.0 deg CW",
            "yAxis": "Negated solar declination (deg), North up",
            "clearSpace": "25% of mark width around outer bounds",
        },
        "crossing": [round(cross_x, 3), round(cross_y, 3)],
        "points": [[round(x, 3), round(y, 3)] for x, y in pts],
        "fixedMarkerIndex": marker_idx,
        "path": center_path,
        "ribbonPath": std_ribbon,
        "microRibbonPath": micro_ribbon,
    }
    (BRAND_DIR / "trajectory.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")

    variants = [
        ("core", "#10131C", "#2346D9", std_ribbon, 4.9, 9.6, False),
        ("inverse", "#F3F5FA", "#82A0FF", std_ribbon, 4.9, 9.6, False),
        ("micro", "#10131C", "#2346D9", micro_ribbon, 6.4, 11.2, False),
        ("solar", "url(#appod-solar-grad)", "#82A0FF", std_ribbon, 4.9, 9.6, True),
    ]
    for name, fill, dot_fill, ribbon, dot_r, gap_r, has_grad in variants:
        grad_def = (
            '<linearGradient id="appod-solar-grad" x1="12%" y1="92%" x2="88%" y2="8%">'
            '<stop offset="0%" stop-color="#C8D4EA"/>'
            '<stop offset="52%" stop-color="#F3F5FA"/>'
            '<stop offset="100%" stop-color="#82A0FF"/>'
            "</linearGradient>"
            if has_grad
            else ""
        )
        mask_id = f"appod-gap-{name}"
        defs = (
            "<defs>"
            f"{grad_def}"
            f'<mask id="{mask_id}">'
            '<rect width="100" height="100" fill="white"/>'
            f'<circle cx="{mx:.3f}" cy="{my:.3f}" r="{gap_r:.2f}" fill="black"/>'
            "</mask>"
            "</defs>"
        )
        svg = (
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" fill="none">'
            f"{defs}"
            f'<path d="{ribbon}" fill="{fill}" fill-rule="nonzero" mask="url(#{mask_id})"/>'
            f'<circle cx="{mx:.3f}" cy="{my:.3f}" r="{dot_r:.2f}" fill="{dot_fill}"/>'
            "</svg>\n"
        )
        (BRAND_DIR / f"analemma-{name}.svg").write_text(svg, encoding="utf-8")
    print(f"Generated v4.2 Spectral Solar SVG variants + trajectory.json (marker={marker_idx} at {mx:.2f},{my:.2f}, cross={cross_x:.2f},{cross_y:.2f})")


if __name__ == "__main__":
    main()
