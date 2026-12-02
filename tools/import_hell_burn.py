"""Extract the Hell ending burning character and build a 6-frame looping animation strip.

Input:
  C:\\Users\\Osman\\.lunax\\app\\userdata\\attachments\\e27bed92-1580-450d-8f30-777772f2029a-cf699ced-0d81-4e6b-97ed-c118159206fc.jpg

Outputs:
  - assets/art/hero_hell_burn_cut.png (clean RGBA cutout with generous motion padding)
  - assets/art/hero_hell_burn_strip.png (6-frame seamless looping spritesheet)
"""

from __future__ import annotations

import math
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

SRC = Path(r"C:\Users\Osman\.lunax\app\userdata\attachments\e27bed92-1580-450d-8f30-777772f2029a-cf699ced-0d81-4e6b-97ed-c118159206fc.jpg")
ROOT = Path(__file__).resolve().parent.parent
FRAMES = 6


def _flood_extract(im: Image.Image, tol: int = 28, soft: int = 18) -> Image.Image:
    rgb = im.convert("RGB")
    w, h = rgb.size
    px = rgb.load()
    corners = [px[4, 4], px[w - 5, 4], px[4, h - 5], px[w - 5, h - 5]]
    bg_r = sum(c[0] for c in corners) // 4
    bg_g = sum(c[1] for c in corners) // 4
    bg_b = sum(c[2] for c in corners) // 4

    def bg_dist(x: int, y: int) -> float:
        r, g, b = px[x, y]
        dr = r - bg_r
        dg = g - bg_g
        db = b - bg_b
        return (dr * dr + dg * dg + db * db) ** 0.5

    bg_mask = bytearray(w * h)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            if bg_dist(x, y) <= tol:
                idx = y * w + x
                if not bg_mask[idx]:
                    bg_mask[idx] = 1
                    q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if bg_dist(x, y) <= tol:
                idx = y * w + x
                if not bg_mask[idx]:
                    bg_mask[idx] = 1
                    q.append((x, y))

    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not bg_mask[idx] and bg_dist(nx, ny) <= tol + soft:
                    bg_mask[idx] = 1
                    q.append((nx, ny))

    rgba = rgb.convert("RGBA")
    out_px = rgba.load()
    for y in range(h):
        for x in range(w):
            if bg_mask[y * w + x]:
                d = bg_dist(x, y)
                if d <= tol:
                    a = 0
                else:
                    t = max(0.0, min(1.0, (d - tol) / float(soft)))
                    a = int(t * t * 180)
                r, g, b, _ = out_px[x, y]
                out_px[x, y] = (r, g, b, a)

    r_ch, g_ch, b_ch, a_ch = rgba.split()
    a_smooth = a_ch.filter(ImageFilter.GaussianBlur(radius=0.7))
    a_merged = Image.composite(a_ch, a_smooth, a_ch.point(lambda v: 255 if v > 235 else 0))
    rgba = Image.merge("RGBA", (r_ch, g_ch, b_ch, a_merged))

    bb = rgba.getbbox()
    if bb:
        pad = 42
        x0 = max(0, bb[0] - pad)
        y0 = max(0, bb[1] - pad)
        x1 = min(w, bb[2] + pad)
        y1 = min(h, bb[3] + pad)
        rgba = rgba.crop((x0, y0, x1, y1))
    return rgba


def _compute_outer_flame_mask(cut: Image.Image) -> Image.Image:
    """Return an L-mode smooth mask: 0 over the charred body & roots, 255 over outer flame tongues."""
    w, h = cut.size
    src = cut.load()
    body_mask = Image.new("L", (w, h), 0)
    bm = body_mask.load()

    for y in range(h):
        for x in range(w):
            r, g, b, a = src[x, y]
            if a <= 30:
                continue
            # Dark charred body / ink outlines (exclude bright yellow/orange flame pixels)
            is_flame = (r > 140 and (r - b) > 70 and g > 55)
            if not is_flame:
                bm[x, y] = 255

    # Remove tiny isolated outline flecks outside the central figure via open/close
    body_solid = body_mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(5))
    # Dilate body zone by ~18px so foreground flame roots stay solidly anchored to the body,
    # then Gaussian-blur so outer flames bend smoothly with zero seams.
    anchor_zone = body_solid.filter(ImageFilter.MaxFilter(37)).filter(ImageFilter.GaussianBlur(radius=14.0))
    # Invert: 255 = pure outer flames, 0 = locked body + flame roots
    return anchor_zone.point(lambda v: max(0, min(255, 255 - v)))


def _sample_premul_bilinear(px, w: int, h: int, sx: float, sy: float) -> tuple[int, int, int, int]:
    if sx < 0.0 or sy < 0.0 or sx >= w - 1 or sy >= h - 1:
        return (0, 0, 0, 0)
    x0 = int(sx)
    y0 = int(sy)
    fx = sx - x0
    fy = sy - y0
    w00 = (1.0 - fx) * (1.0 - fy)
    w10 = fx * (1.0 - fy)
    w01 = (1.0 - fx) * fy
    w11 = fx * fy

    c00 = px[x0, y0]
    c10 = px[x0 + 1, y0]
    c01 = px[x0, y0 + 1]
    c11 = px[x0 + 1, y0 + 1]

    a_f = c00[3] * w00 + c10[3] * w10 + c01[3] * w01 + c11[3] * w11
    if a_f < 1.5:
        return (0, 0, 0, 0)

    pr = (c00[0] * c00[3] * w00 + c10[0] * c10[3] * w10 + c01[0] * c01[3] * w01 + c11[0] * c11[3] * w11) / a_f
    pg = (c00[1] * c00[3] * w00 + c10[1] * c10[3] * w10 + c01[1] * c01[3] * w01 + c11[1] * c11[3] * w11) / a_f
    pb = (c00[2] * c00[3] * w00 + c10[2] * c10[3] * w10 + c01[2] * c01[3] * w01 + c11[2] * c11[3] * w11) / a_f
    return (
        max(0, min(255, int(round(pr)))),
        max(0, min(255, int(round(pg)))),
        max(0, min(255, int(round(pb)))),
        max(0, min(255, int(round(a_f)))),
    )


def _draw_embers(canvas: Image.Image, frame_idx: int) -> None:
    w, h = canvas.size
    draw = ImageDraw.Draw(canvas, "RGBA")
    seeds = [
        (0.24, 0.78, 5, 0.0),
        (0.32, 0.55, 4, 0.25),
        (0.41, 0.86, 6, 0.55),
        (0.58, 0.82, 5, 0.15),
        (0.67, 0.62, 4, 0.70),
        (0.75, 0.74, 5, 0.40),
        (0.49, 0.36, 4, 0.85),
    ]
    for sx, base_y, rad, off in seeds:
        prog = (float(frame_idx) / float(FRAMES) + off) % 1.0
        px = int(w * sx + math.sin(prog * math.tau + off * 9.0) * 14.0)
        py = int(h * (base_y - prog * 0.56))
        if 8 <= py <= h - 8:
            alpha = int(235 * math.sin(prog * math.pi))
            draw.ellipse((px - rad, py - rad, px + rad, py + rad), fill=(255, 205, 88, max(35, alpha)))


def build_strip(cut: Image.Image) -> Image.Image:
    w, h = cut.size
    outer_mask = _compute_outer_flame_mask(cut)
    src_px = cut.load()
    om_px = outer_mask.load()
    strip = Image.new("RGBA", (w * FRAMES, h), (0, 0, 0, 0))

    for i in range(FRAMES):
        phase = (math.tau * float(i)) / float(FRAMES)
        frame = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        out_px = frame.load()
        pulse = 1.0 + 0.08 * math.sin(phase + 0.5)

        for y in range(h):
            y_norm = 1.0 - (float(y) / float(max(1, h - 1)))
            wave_x = math.sin(y_norm * 7.2 - phase) * 16.0 * (0.35 + 0.65 * y_norm)
            wave_y = math.cos(y_norm * 5.0 - phase) * 7.0 * (0.25 + 0.75 * y_norm)
            for x in range(w):
                mw = float(om_px[x, y]) / 255.0
                if mw <= 0.01:
                    r, g, b, a = src_px[x, y]
                    if a > 0:
                        is_bright_flame = (r > 155 and (r - b) > 75 and g > 65)
                        if is_bright_flame:
                            r = min(255, int(r * pulse))
                            g = min(255, int(g * (0.98 + 0.06 * math.sin(phase))))
                        out_px[x, y] = (r, g, b, a)
                else:
                    sx = float(x) - wave_x * mw
                    sy = float(y) + wave_y * mw
                    r, g, b, a = _sample_premul_bilinear(src_px, w, h, sx, sy)
                    if a > 0:
                        if r > 140 and (r - b) > 65:
                            r = min(255, int(r * pulse))
                            g = min(255, int(g * (0.97 + 0.07 * math.sin(phase + y_norm * 3.0))))
                        out_px[x, y] = (r, g, b, a)

        _draw_embers(frame, i)
        strip.paste(frame, (i * w, 0))
    return strip


def main() -> None:
    if not SRC.exists():
        raise FileNotFoundError(f"Missing Hell burn artwork: {SRC}")
    src = Image.open(SRC)
    cut = _flood_extract(src, tol=28, soft=18)

    art_dir = ROOT / "assets" / "art"
    art_dir.mkdir(parents=True, exist_ok=True)
    cut_path = art_dir / "hero_hell_burn_cut.png"
    cut.save(cut_path, "PNG")
    print(f"wrote {cut_path} -> {cut.size} {cut.mode}")

    strip = build_strip(cut)
    strip_path = art_dir / "hero_hell_burn_strip.png"
    strip.save(strip_path, "PNG")
    print(f"wrote {strip_path} -> {strip.size} {strip.mode}")


if __name__ == "__main__":
    main()
