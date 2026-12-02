"""Generate cohesive hand-inked charcoal, ivory, and golden feather UI art assets.

Outputs (all clean RGBA in assets/ui/):
  - sketch_frame.png   (512x256, 9-patch ready with patch_margin=34)
  - brush_banner.png   (760x112, painterly ink-wash banner with frayed ends)
  - flourish_line.png  (480x32, calligraphic wind-swirl divider)
  - key_seal.png       (72x72, hand-sketched key stamp)
  - feather_empty.png  (48x68, delicate unfilled wing feather outline)
  - feather_gold.png   (48x68, glowing redeemed golden wing feather)
  - feather_ash.png    (48x68, smoky ember-tipped regret feather)
  - wind_gauge_bg.png  (420x26, slim hand-inked wind & progress gauge frame)
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "assets" / "ui"


def _hash(x: float, y: float) -> float:
    v = math.sin(x * 12.9898 + y * 78.233) * 43758.5453
    return v - math.floor(v)


def _wobble(t: float, seed: float, amp: float = 1.2) -> float:
    return (
        math.sin(t * 7.3 + seed) * 0.55
        + math.sin(t * 17.1 + seed * 2.1) * 0.30
        + math.cos(t * 31.7 + seed * 0.7) * 0.15
    ) * amp


def build_sketch_frame() -> Image.Image:
    w, h = 512, 256
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()

    m = 14.0
    # Warm ink-charcoal watercolor interior with organic wobble & faint paper texture
    for y in range(h):
        for x in range(w):
            tx = float(x) / float(w)
            ty = float(y) / float(h)
            dx = min(x - m - _wobble(ty * 6.0, 1.3, 1.4), (w - m) - x + _wobble(ty * 6.0, 4.7, 1.4))
            dy = min(y - m - _wobble(tx * 11.0, 2.9, 1.4), (h - m) - y + _wobble(tx * 11.0, 5.1, 1.4))
            dist = min(dx, dy)
            if dist <= -3.0:
                continue
            edge_a = max(0.0, min(1.0, (dist + 3.0) / 6.0))
            grain = (_hash(float(x), float(y)) - 0.5) * 9.0
            cx = (x - w * 0.5) / (w * 0.5)
            cy = (y - h * 0.5) / (h * 0.5)
            vig = 1.0 - 0.14 * (cx * cx + cy * cy)
            alpha = int(round(230.0 * edge_a * max(0.84, min(1.0, vig))))
            r = max(8, min(32, int(15 + grain)))
            g = max(6, min(26, int(12 + grain * 0.8)))
            b = max(12, min(38, int(21 + grain)))
            px[x, y] = (r, g, b, alpha)

    draw = ImageDraw.Draw(im, "RGBA")

    def draw_wobbly_rect(inset: float, col: tuple[int, int, int, int], width: float, amp: float, seed: float) -> None:
        pts_top = []
        pts_bot = []
        pts_left = []
        pts_right = []
        steps_x = 96
        steps_y = 48
        for i in range(steps_x + 1):
            t = float(i) / float(steps_x)
            xx = inset + t * (w - 2.0 * inset)
            pts_top.append((xx, inset + _wobble(t * 14.0, seed, amp)))
            pts_bot.append((xx, h - inset + _wobble(t * 14.0, seed + 3.1, amp)))
        for j in range(steps_y + 1):
            t = float(j) / float(steps_y)
            yy = inset + t * (h - 2.0 * inset)
            pts_left.append((inset + _wobble(t * 8.0, seed + 6.2, amp), yy))
            pts_right.append((w - inset + _wobble(t * 8.0, seed + 9.4, amp), yy))
        for poly in (pts_top, pts_bot, pts_left, pts_right):
            draw.line(poly, fill=col, width=max(1, int(round(width))), joint="curve")

    # Outer soft dark charcoal ink shadow rim + warm antique ivory stroke + fine gold inner hairline
    draw_wobbly_rect(14.0, (24, 18, 20, 175), 3.0, 1.35, 1.0)
    draw_wobbly_rect(16.0, (238, 226, 204, 232), 2.2, 1.20, 2.0)
    draw_wobbly_rect(22.0, (218, 186, 118, 125), 1.2, 0.95, 5.0)

    # Delicate hand-inked corner feather-scroll flourishes (strictly inside 34x34 corners)
    for cx_s, cy_s in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        ox = 23.0 if cx_s > 0 else float(w) - 23.0
        oy = 23.0 if cy_s > 0 else float(h) - 23.0
        diamond = [
            (ox, oy - 4.0),
            (ox + 4.0, oy),
            (ox, oy + 4.0),
            (ox - 4.0, oy),
        ]
        draw.polygon(diamond, fill=(240, 214, 146, 215))
        draw.line(
            [(ox + cx_s * 5.0, oy), (ox + cx_s * 10.0, oy + cy_s * 2.0)],
            fill=(240, 214, 146, 170),
            width=1,
        )
        draw.line(
            [(ox, oy + cy_s * 5.0), (ox + cx_s * 2.0, oy + cy_s * 10.0)],
            fill=(240, 214, 146, 170),
            width=1,
        )
    return im


def build_brush_banner() -> Image.Image:
    w, h = 760, 112
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()

    for y in range(h):
        yn = (float(y) / float(h - 1)) * 2.0 - 1.0  # -1..+1
        for x in range(w):
            xn = float(x) / float(w - 1)  # 0..1
            # Taper softly at left & right bristle tips, solid wide watercolor band in center
            end_fade = min(1.0, min(xn / 0.14, (1.0 - xn) / 0.14))
            end_fade = end_fade ** 0.72
            bristle_jitter = math.sin(yn * 26.0 + xn * 5.0) * 0.18 + (_hash(float(x) * 0.25, float(y)) - 0.5) * 0.22
            # Dry-brush frayed tips at edges
            tip_mask = 1.0
            if xn < 0.14 or xn > 0.86:
                edge_t = (xn / 0.14) if xn < 0.14 else ((1.0 - xn) / 0.14)
                streak = 0.5 + 0.5 * math.sin(yn * 18.0 + _wobble(yn * 4.0, 2.2, 2.0))
                tip_mask = max(0.0, min(1.0, (edge_t * 1.15 + streak * 0.45 - 0.28) * 1.35))

            half_h = 0.78 - (1.0 - end_fade) * 0.30 + _wobble(xn * 9.0, 3.3, 0.05)
            vy = 1.0 - abs(yn) / max(0.15, half_h)
            vert_fade = max(0.0, min(1.0, vy * 2.4))
            alpha_f = vert_fade * end_fade * tip_mask * (0.90 + bristle_jitter * 0.08)
            alpha = max(0, min(255, int(round(224.0 * alpha_f))))
            if alpha <= 2:
                continue

            grain = (_hash(float(x), float(y)) - 0.5) * 8.0
            r = max(8, min(32, int(15 + grain)))
            g = max(6, min(28, int(12 + grain * 0.8)))
            b = max(12, min(40, int(21 + grain)))
            px[x, y] = (r, g, b, alpha)

    # Whisper-thin antique gold & ivory brushstroke accents tucked inside the charcoal edge
    draw = ImageDraw.Draw(im, "RGBA")
    for yy_base, col, seed in ((24.0, (232, 218, 192, 145), 1.4), (87.0, (242, 210, 134, 195), 4.8)):
        pts = []
        for i in range(60, w - 60, 6):
            t = float(i) / float(w)
            pts.append((float(i), yy_base + _wobble(t * 16.0, seed, 1.25)))
        draw.line(pts, fill=col, width=2, joint="curve")
    return im


def build_flourish_line() -> Image.Image:
    w, h = 480, 32
    ss = 2
    im = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im, "RGBA")
    cx, cy = (w * ss) * 0.5, (h * ss) * 0.5

    # Soft dark charcoal ink drop-shadow so calligraphic line pops over both light and dark rooms
    for sign in (-1.0, 1.0):
        pts = []
        for k in range(85):
            t = float(k) / 84.0
            x = cx + sign * (14.0 + t * 420.0)
            y = cy + math.sin(t * math.pi * 1.35) * (-7.0) + (t ** 2.6) * 8.0 * math.sin(t * 9.0)
            pts.append((x, y))
        for k in range(len(pts) - 1):
            t = float(k) / float(len(pts) - 1)
            a_sh = int(round(175.0 * math.sin((1.0 - t) * math.pi * 0.5 + 0.1)))
            rad = max(1.2, (1.0 - t) * 3.0)
            p0 = (pts[k][0], pts[k][1] + 2.5)
            p1 = (pts[k + 1][0], pts[k + 1][1] + 2.5)
            draw.line([p0, p1], fill=(18, 14, 24, a_sh), width=int(round(rad * 1.9)))
        for k in range(len(pts) - 1):
            t = float(k) / float(len(pts) - 1)
            a = int(round(240.0 * math.sin((1.0 - t) * math.pi * 0.5 + 0.1)))
            rad = max(1.1, (1.0 - t) * 2.8)
            draw.line([pts[k], pts[k + 1]], fill=(246, 226, 168, a), width=int(round(rad * 1.65)))

    # Center 4-point star knot with subtle ink rim
    star_sh = [
        (cx, cy - 15), (cx + 5, cy - 5), (cx + 15, cy), (cx + 5, cy + 5),
        (cx, cy + 15), (cx - 5, cy + 5), (cx - 15, cy), (cx - 5, cy - 5),
    ]
    draw.polygon(star_sh, fill=(22, 16, 26, 190))
    star = [
        (cx, cy - 13), (cx + 4, cy - 4), (cx + 13, cy), (cx + 4, cy + 4),
        (cx, cy + 13), (cx - 4, cy + 4), (cx - 13, cy), (cx - 4, cy - 4),
    ]
    draw.polygon(star, fill=(252, 236, 182, 245))
    return im.resize((w, h), Image.Resampling.LANCZOS)


def build_key_seal() -> Image.Image:
    s = 72
    ss = 2
    im = Image.new("RGBA", (s * ss, s * ss), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im, "RGBA")

    # Hand-sketched irregular stamp shape
    pts = []
    m = 16.0
    sz = float(s * ss)
    for k in range(20):
        t = k / 20.0
        pts.append((m + t * (sz - 2 * m), m + _wobble(t * 9.0, 1.1, 2.2)))
    for k in range(20):
        t = k / 20.0
        pts.append((sz - m + _wobble(t * 9.0, 2.3, 2.2), m + t * (sz - 2 * m)))
    for k in range(20):
        t = k / 20.0
        pts.append((sz - m - t * (sz - 2 * m), sz - m + _wobble(t * 9.0, 3.7, 2.2)))
    for k in range(20):
        t = k / 20.0
        pts.append((m + _wobble(t * 9.0, 5.1, 2.2), sz - m - t * (sz - 2 * m)))

    draw.polygon(pts, fill=(16, 13, 22, 232))
    draw.line(pts + [pts[0]], fill=(246, 224, 158, 235), width=4, joint="curve")
    return im.resize((s, s), Image.Resampling.LANCZOS)


def build_feather(kind: str) -> Image.Image:
    w, h = 48, 68
    ss = 4
    W, H = w * ss, h * ss
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im, "RGBA")

    # Curved feather centerline from bottom-left quill (0.34, 0.90) to top-right tip (0.68, 0.08)
    spine_pts: list[tuple[float, float]] = []
    left_edge: list[tuple[float, float]] = []
    right_edge: list[tuple[float, float]] = []

    steps = 44
    for i in range(steps + 1):
        t = float(i) / float(steps)  # 0 = quill base, 1 = feather tip
        cx = W * (0.34 + t * 0.34 + math.sin(t * math.pi) * 0.06)
        cy = H * (0.90 - t * 0.80)
        spine_pts.append((cx, cy))

        # Vane width starts narrow above quill (t > 0.16), blooms in mid-blade, tapers sharply at tip
        if t < 0.16:
            vw = 2.0
        else:
            bt = (t - 0.16) / 0.84
            vw = math.sin(bt * math.pi) ** 0.72 * (W * 0.27)
            # Signature natural feather notch near upper third
            if 0.62 < t < 0.70:
                vw *= 0.62

        # Perpendicular direction roughly (-0.90, -0.38) / (0.90, 0.38)
        nx, ny = 0.90, 0.36
        left_edge.append((cx - nx * vw * 0.82, cy - ny * vw * 0.82))
        right_edge.append((cx + nx * vw * 1.05, cy + ny * vw * 1.05))

    poly = left_edge + list(reversed(right_edge))

    if kind == "gold":
        fill_col = (248, 206, 98, 245)
        inner_col = (255, 244, 198, 235)
        outline_col = (64, 42, 24, 245)
        rachis_col = (255, 248, 214, 250)
        barb_col = (212, 140, 44, 155)
    elif kind == "ash":
        fill_col = (74, 58, 92, 235)
        inner_col = (114, 88, 134, 210)
        outline_col = (22, 16, 28, 245)
        rachis_col = (185, 160, 204, 220)
        barb_col = (40, 28, 52, 165)
    else:
        fill_col = (24, 22, 34, 82)
        inner_col = (52, 50, 68, 55)
        outline_col = (232, 222, 202, 185)
        rachis_col = (232, 222, 202, 175)
        barb_col = (220, 210, 192, 65)

    if kind == "gold":
        glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow, "RGBA")
        gd.polygon(poly, fill=(255, 212, 102, 115))
        glow = glow.filter(ImageFilter.GaussianBlur(radius=10.0))
        im = Image.alpha_composite(im, glow)
        draw = ImageDraw.Draw(im, "RGBA")

    draw.polygon(poly, fill=fill_col)

    # Inner highlight along spine
    inner_poly = []
    for i in range(steps + 1):
        cx, cy = spine_pts[i]
        lx, ly = left_edge[i]
        rx, ry = right_edge[i]
        inner_poly.append(((cx + lx) * 0.5, (cy + ly) * 0.5))
    for i in range(steps, -1, -1):
        cx, cy = spine_pts[i]
        rx, ry = right_edge[i]
        inner_poly.append(((cx + rx) * 0.5, (cy + ry) * 0.5))
    draw.polygon(inner_poly, fill=inner_col)

    # Subtle diagonal barb lines
    for i in range(10, steps - 2, 3):
        cx, cy = spine_pts[i]
        lx, ly = left_edge[i + 2]
        rx, ry = right_edge[i + 2]
        draw.line([(cx, cy), (lx, ly)], fill=barb_col, width=2)
        draw.line([(cx, cy), (rx, ry)], fill=barb_col, width=2)

    # Hand-inked perimeter & central quill rachis (empty feathers get a soft dark ink halo for light-room contrast)
    if kind == "empty":
        draw.line(poly + [poly[0]], fill=(18, 15, 24, 185), width=8, joint="curve")
    draw.line(poly + [poly[0]], fill=outline_col, width=5, joint="curve")
    draw.line(spine_pts, fill=rachis_col, width=5, joint="curve")

    # Faint ember spark at tip of ash feather
    if kind == "ash":
        tx, ty = spine_pts[-3]
        draw.ellipse((tx - 10, ty - 10, tx + 10, ty + 10), fill=(255, 130, 52, 210))
        draw.ellipse((tx - 5, ty - 5, tx + 5, ty + 5), fill=(255, 212, 112, 235))

    return im.resize((w, h), Image.Resampling.LANCZOS)


def build_wind_gauge_bg() -> Image.Image:
    w, h = 420, 26
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im, "RGBA")

    pts_top = []
    pts_bot = []
    for x in range(14, w - 13, 6):
        t = float(x - 14) / float(w - 28)
        pts_top.append((float(x), 5.0 + _wobble(t * 14.0, 2.1, 0.85)))
        pts_bot.append((float(x), float(h - 6) + _wobble(t * 14.0, 5.7, 0.85)))

    poly = pts_top + list(reversed(pts_bot))
    draw.polygon(poly, fill=(14, 12, 20, 210))
    draw.line(poly + [poly[0]], fill=(234, 222, 198, 215), width=2, joint="curve")
    return im


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    outputs = {
        "sketch_frame.png": build_sketch_frame(),
        "brush_banner.png": build_brush_banner(),
        "flourish_line.png": build_flourish_line(),
        "key_seal.png": build_key_seal(),
        "feather_empty.png": build_feather("empty"),
        "feather_gold.png": build_feather("gold"),
        "feather_ash.png": build_feather("ash"),
        "wind_gauge_bg.png": build_wind_gauge_bg(),
    }
    for name, im in outputs.items():
        p = OUT / name
        im.save(p, "PNG")
        print(f"wrote {p} -> {im.size} {im.mode}")


if __name__ == "__main__":
    main()
