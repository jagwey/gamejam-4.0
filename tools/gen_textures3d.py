"""Generate 12 seamless painterly 512x512 textures for Esinti v3.1 HD-2D / Stylized 3D.

Uses multi-octave bicubic-interpolated value noise + soft shading via Pillow (no numpy required),
guaranteeing smooth organic surfaces with zero blocky pixel artifacts.
"""

from __future__ import annotations

import math
import os
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "textures3d"
SIZE = 512


def _fbm_field(seed: int, size: int = SIZE, octaves=(8, 16, 32, 64), weights=(0.45, 0.28, 0.17, 0.10)) -> Image.Image:
    """Create a seamless grayscale 0..255 smooth fBm heightmap using toroidal tiling + bicubic resampling."""
    rng = random.Random(seed)
    acc = [0.0] * (size * size)
    for grid_n, w in zip(octaves, weights):
        low = Image.new("L", (grid_n, grid_n))
        low.putdata([rng.randint(0, 255) for _ in range(grid_n * grid_n)])
        # Tile 3x3 before bicubic upsample to guarantee seamless wrapping
        tiled = Image.new("L", (grid_n * 3, grid_n * 3))
        for ty in range(3):
            for tx in range(3):
                tiled.paste(low, (tx * grid_n, ty * grid_n))
        up = tiled.resize((size * 3, size * 3), Image.Resampling.BICUBIC)
        crop = up.crop((size, size, size * 2, size * 2))
        data = crop.getdata()
        for i, val in enumerate(data):
            acc[i] += val * w
    out = Image.new("L", (size, size))
    out.putdata([max(0, min(255, int(v))) for v in acc])
    return out


def _blend_from_noise(noise_img: Image.Image, col_a: tuple[int, int, int], col_b: tuple[int, int, int]) -> Image.Image:
    a = Image.new("RGB", noise_img.size, col_a)
    b = Image.new("RGB", noise_img.size, col_b)
    return Image.composite(b, a, noise_img)


def _apply_grout_lines(
    img: Image.Image,
    cols: int,
    rows: int,
    grout_col: tuple[int, int, int],
    grout_w: int = 3,
    stagger: bool = False,
    bevel_light: int = 12,
    seed: int = 7,
) -> Image.Image:
    rng = random.Random(seed)
    draw = ImageDraw.Draw(img, "RGBA")
    cw = img.width // cols
    ch = img.height // rows

    # Subtle per-tile tonal warmth/coolness variation before grout
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for r in range(rows):
        off = (cw // 2) if (stagger and r % 2 == 1) else 0
        y0 = r * ch
        y1 = (r + 1) * ch if r < rows - 1 else img.height
        for c in range(-1, cols + 1):
            x0 = c * cw + off
            x1 = x0 + cw
            dv = rng.randint(-14, 14)
            tint = (255, 250, 240, abs(dv)) if dv > 0 else (10, 12, 20, abs(dv))
            od.rectangle([x0, y0, x1, y1], fill=tint)
    img = Image.alpha_composite(img.convert("RGBA"), overlay)

    # Soft inner bevel + dark smoothed mortar lines
    line_layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(line_layer)
    for r in range(rows):
        y = r * ch
        ld.line([(0, y), (img.width, y)], fill=(*grout_col, 215), width=grout_w)
        if bevel_light > 0:
            ld.line([(0, y + grout_w), (img.width, y + grout_w)], fill=(255, 255, 255, bevel_light), width=2)
    for r in range(rows):
        off = (cw // 2) if (stagger and r % 2 == 1) else 0
        y0 = r * ch
        y1 = (r + 1) * ch
        for c in range(cols + 1):
            x = (c * cw + off) % img.width
            ld.line([(x, y0), (x, y1)], fill=(*grout_col, 210), width=grout_w)
            if x == 0:
                ld.line([(img.width - 1, y0), (img.width - 1, y1)], fill=(*grout_col, 210), width=grout_w)
    line_layer = line_layer.filter(ImageFilter.GaussianBlur(radius=0.8))
    return Image.alpha_composite(img, line_layer).convert("RGB")


def _make_corridor_obsidian() -> Image.Image:
    f1 = _fbm_field(101, octaves=(4, 10, 24, 56), weights=(0.50, 0.25, 0.15, 0.10))
    f2 = _fbm_field(102, octaves=(6, 14, 32), weights=(0.5, 0.3, 0.2))
    base = _blend_from_noise(f1, (16, 20, 36), (34, 42, 72))
    # Subtle indigo marble veining
    veins = f2.point(lambda v: max(0, 255 - abs(v - 128) * 14))
    vein_rgb = _blend_from_noise(veins, (22, 26, 44), (68, 92, 148))
    merged = Image.blend(base, vein_rgb, 0.22)
    return _apply_grout_lines(merged, cols=4, rows=4, grout_col=(8, 10, 20), grout_w=4, stagger=False, bevel_light=18, seed=103)


def _make_corridor_carpet() -> Image.Image:
    f = _fbm_field(201, octaves=(12, 28, 64), weights=(0.45, 0.35, 0.20))
    img = _blend_from_noise(f, (26, 30, 56), (48, 52, 92)).convert("RGBA")
    d = ImageDraw.Draw(img)
    # Ornate gold/indigo edge trims running along V
    d.rectangle([10, 0, 22, SIZE], fill=(176, 142, 74, 215))
    d.rectangle([30, 0, 35, SIZE], fill=(104, 142, 198, 170))
    d.rectangle([SIZE - 22, 0, SIZE - 10, SIZE], fill=(176, 142, 74, 215))
    d.rectangle([SIZE - 35, 0, SIZE - 30, SIZE], fill=(104, 142, 198, 170))
    # Subtle woven diamond centerpiece motif
    for y in range(64, SIZE, 128):
        cx = SIZE // 2
        pts = [(cx, y - 34), (cx + 28, y), (cx, y + 34), (cx - 28, y)]
        d.polygon(pts, outline=(196, 160, 88, 130))
    return img.filter(ImageFilter.GaussianBlur(radius=0.5)).convert("RGB")


def _make_corridor_stone() -> Image.Image:
    f = _fbm_field(301, octaves=(6, 16, 40), weights=(0.50, 0.30, 0.20))
    base = _blend_from_noise(f, (36, 40, 58), (64, 70, 96))
    return _apply_grout_lines(base, cols=2, rows=6, grout_col=(14, 16, 26), grout_w=4, stagger=True, bevel_light=16, seed=302)


def _make_alley_cobble() -> Image.Image:
    f = _fbm_field(401, octaves=(8, 20, 48), weights=(0.45, 0.35, 0.20))
    base = _blend_from_noise(f, (72, 58, 52), (108, 86, 74))
    return _apply_grout_lines(base, cols=6, rows=8, grout_col=(36, 28, 26), grout_w=4, stagger=True, bevel_light=18, seed=402)


def _make_alley_plaster() -> Image.Image:
    f1 = _fbm_field(501, octaves=(4, 12, 32), weights=(0.55, 0.30, 0.15))
    f2 = _fbm_field(502, octaves=(16, 40), weights=(0.6, 0.4))
    base = _blend_from_noise(f1, (148, 102, 80), (192, 138, 106))
    weathered = _blend_from_noise(f2, (116, 82, 66), (174, 124, 96))
    img = Image.blend(base, weathered, 0.35).convert("RGBA")
    # Subtle horizontal architectural molding band near lower dado
    d = ImageDraw.Draw(img)
    d.rectangle([0, SIZE - 96, SIZE, SIZE], fill=(96, 66, 54, 125))
    d.line([(0, SIZE - 96), (SIZE, SIZE - 96)], fill=(64, 44, 36, 200), width=4)
    return img.filter(ImageFilter.GaussianBlur(radius=0.6)).convert("RGB")


def _make_wood_grain(seed: int, dark: tuple[int, int, int], light: tuple[int, int, int], plank_cols: int, plank_rows: int, stagger: bool) -> Image.Image:
    rng = random.Random(seed)
    # Stretched vertical noise for realistic smooth wood fiber grain
    grain = Image.new("L", (48, 8))
    grain.putdata([rng.randint(0, 255) for _ in range(48 * 8)])
    tiled = Image.new("L", (144, 24))
    for ty in range(3):
        for tx in range(3):
            tiled.paste(grain, (tx * 48, ty * 8))
    grain_big = tiled.resize((SIZE * 3, SIZE * 3), Image.Resampling.BICUBIC).crop((SIZE, SIZE, SIZE * 2, SIZE * 2))
    broad = _fbm_field(seed + 1, octaves=(6, 16), weights=(0.6, 0.4))
    combined = Image.blend(grain_big, broad, 0.4)
    base = _blend_from_noise(combined, dark, light)
    return _apply_grout_lines(base, cols=plank_cols, rows=plank_rows, grout_col=(28, 18, 12), grout_w=3, stagger=stagger, bevel_light=12, seed=seed + 5)


def _make_class_wall() -> Image.Image:
    f = _fbm_field(701, octaves=(4, 10, 24), weights=(0.55, 0.30, 0.15))
    img = _blend_from_noise(f, (132, 148, 162), (168, 182, 194)).convert("RGBA")
    d = ImageDraw.Draw(img)
    # Warm painted lower classroom wainscoting
    d.rectangle([0, int(SIZE * 0.62), SIZE, SIZE], fill=(74, 94, 112, 185))
    d.line([(0, int(SIZE * 0.62)), (SIZE, int(SIZE * 0.62))], fill=(52, 42, 34, 220), width=6)
    return img.convert("RGB")


def _make_bar_brick() -> Image.Image:
    f = _fbm_field(801, octaves=(8, 22, 48), weights=(0.5, 0.3, 0.2))
    base = _blend_from_noise(f, (86, 42, 40), (126, 62, 54))
    brick = _apply_grout_lines(base, cols=4, rows=10, grout_col=(34, 22, 24), grout_w=4, stagger=True, bevel_light=10, seed=802).convert("RGBA")
    d = ImageDraw.Draw(brick)
    d.rectangle([0, int(SIZE * 0.68), SIZE, SIZE], fill=(42, 26, 22, 215))
    d.line([(0, int(SIZE * 0.68)), (SIZE, int(SIZE * 0.68))], fill=(26, 14, 12, 240), width=6)
    return brick.convert("RGB")


def _make_road_asphalt() -> Image.Image:
    f = _fbm_field(901, octaves=(10, 26, 64), weights=(0.40, 0.35, 0.25))
    base = _blend_from_noise(f, (20, 22, 30), (36, 40, 52)).convert("RGBA")
    d = ImageDraw.Draw(base)
    # Soft wet shoulder sheen & dashed highway center stripes
    for y in range(28, SIZE, 128):
        d.rounded_rectangle([SIZE // 2 - 7, y, SIZE // 2 + 7, y + 66], radius=3, fill=(214, 178, 72, 210))
    # Subtle side shoulder lines
    d.rectangle([28, 0, 35, SIZE], fill=(185, 190, 200, 120))
    d.rectangle([SIZE - 35, 0, SIZE - 28, SIZE], fill=(185, 190, 200, 120))
    return base.filter(ImageFilter.GaussianBlur(radius=0.7)).convert("RGB")


def _make_spirit_flame() -> Image.Image:
    """Smooth ethereal teardrop spirit-wisp alpha mask (white RGB + smooth radial glow & wispy tail)."""
    img = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    px = img.load()
    cx = SIZE * 0.5
    cy = SIZE * 0.60
    for y in range(SIZE):
        ny = (y - cy) / (SIZE * 0.34)
        for x in range(SIZE):
            nx = (x - cx) / (SIZE * 0.28)
            # Teardrop squeeze tapering upward as flame rises (-ny)
            taper = max(0.28, 1.0 - max(0.0, -ny) * 0.52)
            dx = nx / taper
            # Subtle organic tail sway near tip
            sway = math.sin(ny * 3.8) * 0.08 * max(0.0, -ny)
            d = math.sqrt((dx + sway) * (dx + sway) + ny * ny)
            halo = math.exp(-d * d * 2.2) * 0.65
            core = math.exp(-d * d * 8.5) * 0.95
            val = min(1.0, halo + core)
            # Fade gently near borders
            edge = min(x, SIZE - 1 - x, y, SIZE - 1 - y) / 48.0
            val *= max(0.0, min(1.0, edge))
            px[x, y] = (255, 255, 255, int(val * 255.0))
    return img


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    builders = {
        "corridor_obsidian.png": _make_corridor_obsidian,
        "corridor_carpet.png": _make_corridor_carpet,
        "corridor_stone.png": _make_corridor_stone,
        "alley_cobble.png": _make_alley_cobble,
        "alley_plaster.png": _make_alley_plaster,
        "class_parquet.png": lambda: _make_wood_grain(601, (108, 76, 48), (154, 112, 74), 4, 8, True),
        "class_wall.png": _make_class_wall,
        "wood_oak.png": lambda: _make_wood_grain(651, (112, 74, 44), (156, 108, 68), 1, 2, False),
        "bar_wood.png": lambda: _make_wood_grain(751, (44, 28, 24), (72, 46, 38), 3, 6, True),
        "bar_brick.png": _make_bar_brick,
        "road_asphalt.png": _make_road_asphalt,
        "spirit_flame.png": _make_spirit_flame,
    }
    for name, fn in builders.items():
        path = OUT_DIR / name
        im = fn()
        im.save(path, "PNG")
        print(f"wrote {path.name} ({im.size[0]}x{im.size[1]} {im.mode})")


if __name__ == "__main__":
    main()
