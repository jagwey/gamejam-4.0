"""Generate 14 seamless 512x512 hand-inked matte cel-shaded 3D textures for Esinti v3.4.

Matches the team's 2D character & door illustration DNA:
  - Warm espresso ink linework (#241816) with slight organic hand jitter
  - Matte 2-tone cel wash (no glossy noise or generic blurry grids)
  - Cohesive palette anchored in hero_spirit_neutral.png, hero_one_wing.png & door_*.png
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "textures3d"
SIZE = 512
INK = (36, 24, 22)  # #241816 warm dark espresso ink


def _soft_wash(seed: int, size: int = SIZE, grid_n: int = 6) -> Image.Image:
    """Subtle seamless watercolor wash (very low contrast, painterly matte feel)."""
    rng = random.Random(seed)
    low = Image.new("L", (grid_n, grid_n))
    low.putdata([rng.randint(40, 215) for _ in range(grid_n * grid_n)])
    tiled = Image.new("L", (grid_n * 3, grid_n * 3))
    for ty in range(3):
        for tx in range(3):
            tiled.paste(low, (tx * grid_n, ty * grid_n))
    up = tiled.resize((size * 3, size * 3), Image.Resampling.BICUBIC)
    return up.crop((size, size, size * 2, size * 2))


def _wash_rgb(seed: int, col_a: tuple[int, int, int], col_b: tuple[int, int, int], grid_n: int = 6) -> Image.Image:
    mask = _soft_wash(seed, SIZE, grid_n)
    a = Image.new("RGB", (SIZE, SIZE), col_a)
    b = Image.new("RGB", (SIZE, SIZE), col_b)
    return Image.composite(b, a, mask)


def _hand_line(
    draw: ImageDraw.ImageDraw,
    p0: tuple[float, float],
    p1: tuple[float, float],
    col: tuple[int, int, int, int],
    width: int,
    rng: random.Random,
    jitter: float = 1.4,
    segs: int = 12,
) -> None:
    pts: list[tuple[float, float]] = []
    dx = p1[0] - p0[0]
    dy = p1[1] - p0[1]
    length = math.hypot(dx, dy) + 1e-6
    nx, ny = -dy / length, dx / length
    for i in range(segs + 1):
        t = i / float(segs)
        j = 0.0 if (i == 0 or i == segs) else rng.uniform(-jitter, jitter)
        pts.append((p0[0] + dx * t + nx * j, p0[1] + dy * t + ny * j))
    draw.line(pts, fill=col, width=width, joint="curve")


def _wrap_hand_line(
    draw: ImageDraw.ImageDraw,
    p0: tuple[float, float],
    p1: tuple[float, float],
    col: tuple[int, int, int, int],
    width: int,
    rng: random.Random,
    jitter: float = 1.4,
) -> None:
    """Draw a hand-jittered segment wrapped around 512x512 boundaries for seamlessness."""
    _hand_line(draw, p0, p1, col, width, rng, jitter)
    for ox in (-SIZE, 0, SIZE):
        for oy in (-SIZE, 0, SIZE):
            if ox == 0 and oy == 0:
                continue
            _hand_line(draw, (p0[0] + ox, p0[1] + oy), (p1[0] + ox, p1[1] + oy), col, width, random.Random(rng.randint(0, 99999)), jitter)


def _inked_tiles(
    base: Image.Image,
    cols: int,
    rows: int,
    stagger: bool,
    seed: int,
    line_w: int = 3,
    jitter: float = 1.5,
    cracks: int = 6,
    tone_var: int = 10,
) -> Image.Image:
    rng = random.Random(seed)
    img = base.convert("RGBA")
    cw = SIZE // cols
    ch = SIZE // rows

    # Subtle matte per-block tonal shift (keeps cel cohesion)
    tint_layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    td = ImageDraw.Draw(tint_layer)
    for r in range(rows):
        off = (cw // 2) if (stagger and r % 2 == 1) else 0
        y0, y1 = r * ch, (r + 1) * ch
        for c in range(-1, cols + 1):
            x0 = c * cw + off
            dv = rng.randint(-tone_var, tone_var)
            fill = (244, 236, 224, abs(dv)) if dv >= 0 else (28, 20, 24, abs(dv))
            td.rectangle([x0 + 2, y0 + 2, x0 + cw - 2, y1 - 2], fill=fill)
    img = Image.alpha_composite(img, tint_layer)

    ink_layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    idraw = ImageDraw.Draw(ink_layer)
    ink_rgba = (*INK, 232)
    hi_rgba = (238, 228, 212, 26)

    for r in range(rows):
        y = r * ch
        _hand_line(idraw, (0, y), (SIZE, y), ink_rgba, line_w, random.Random(seed + r * 31), jitter, 18)
        _hand_line(idraw, (0, y + line_w), (SIZE, y + line_w), hi_rgba, 2, random.Random(seed + r * 37), jitter * 0.7, 14)

    for r in range(rows):
        off = (cw // 2) if (stagger and r % 2 == 1) else 0
        y0, y1 = r * ch, (r + 1) * ch
        for c in range(cols + 1):
            x = (c * cw + off) % SIZE
            _hand_line(idraw, (x, y0), (x, y1), ink_rgba, line_w, random.Random(seed + r * 97 + c * 13), jitter, 6)
            if x == 0:
                _hand_line(idraw, (SIZE - 1, y0), (SIZE - 1, y1), ink_rgba, line_w, random.Random(seed + r * 97 + c * 13), jitter, 6)

    # Small hand-drawn hairline cracks like door_cat steps & cat/bg stones
    for _ in range(cracks):
        cx = rng.randint(24, SIZE - 24)
        cy = rng.randint(24, SIZE - 24)
        pts = [(cx, cy)]
        ang = rng.uniform(0.0, math.tau)
        for _step in range(3):
            cx += int(math.cos(ang) * rng.uniform(8.0, 18.0))
            cy += int(math.sin(ang) * rng.uniform(8.0, 18.0))
            ang += rng.uniform(-0.85, 0.85)
            pts.append((cx, cy))
        idraw.line(pts, fill=(*INK, 155), width=2, joint="curve")

    return Image.alpha_composite(img, ink_layer).convert("RGB")


def _make_corridor_obsidian() -> Image.Image:
    # Warm matte slate-plum floor tiles matching door_cat steps & hero palette
    base = _wash_rgb(101, (44, 40, 52), (56, 51, 66), grid_n=5)
    return _inked_tiles(base, cols=4, rows=4, stagger=False, seed=103, line_w=4, jitter=1.4, cracks=8, tone_var=12)


def _make_corridor_stone() -> Image.Image:
    # Storybook carved sanctuary stonework (#4B4450 .. #5E5563)
    base = _wash_rgb(301, (72, 66, 78), (94, 86, 100), grid_n=5)
    return _inked_tiles(base, cols=2, rows=6, stagger=True, seed=302, line_w=4, jitter=1.6, cracks=7, tone_var=12)


def _make_corridor_carpet() -> Image.Image:
    # Hero necktie navy matte woven runner + parchment stitch borders + warm amber diamond motif
    base = _wash_rgb(201, (46, 50, 96), (60, 65, 118), grid_n=6).convert("RGBA")
    d = ImageDraw.Draw(base)
    rng = random.Random(205)

    # Warm amber outer bands edged in espresso ink
    d.rectangle([12, 0, 26, SIZE], fill=(188, 146, 76, 225))
    d.rectangle([SIZE - 26, 0, SIZE - 12, SIZE], fill=(188, 146, 76, 225))
    for bx in (12, 26, SIZE - 26, SIZE - 12):
        _hand_line(d, (bx, 0), (bx, SIZE), (*INK, 210), 2, rng, 0.8, 20)

    # Hand-stitched dashed parchment inner trim
    for y in range(6, SIZE, 24):
        d.line([(36, y), (36, y + 12)], fill=(230, 220, 202, 185), width=3)
        d.line([(SIZE - 36, y), (SIZE - 36, y + 12)], fill=(230, 220, 202, 185), width=3)

    # Quiet centered diamond quilt motif
    cx = SIZE // 2
    for y in range(64, SIZE, 128):
        pts = [(cx, y - 34), (cx + 28, y), (cx, y + 34), (cx - 28, y), (cx, y - 34)]
        d.line(pts, fill=(*INK, 140), width=4)
        d.line(pts, fill=(214, 174, 98, 175), width=2)
    return base.convert("RGB")


def _make_alley_cobble() -> Image.Image:
    # Warm sunset neighborhood cobble matching memories/cat/bg.png & door_cat.png
    base = _wash_rgb(401, (144, 108, 86), (168, 128, 102), grid_n=5)
    return _inked_tiles(base, cols=5, rows=8, stagger=True, seed=402, line_w=4, jitter=2.1, cracks=10, tone_var=14)


def _make_alley_plaster() -> Image.Image:
    # Warm cream-terracotta Turkish neighborhood wall with lower stone dado & cracks
    img = _wash_rgb(501, (186, 136, 106), (206, 158, 124), grid_n=4).convert("RGBA")
    d = ImageDraw.Draw(img)
    rng = random.Random(505)
    dado_y = SIZE - 112
    d.rectangle([0, dado_y, SIZE, SIZE], fill=(128, 92, 74, 215))
    _hand_line(d, (0, dado_y), (SIZE, dado_y), (*INK, 230), 4, rng, 1.3, 18)
    _hand_line(d, (0, dado_y + 6), (SIZE, dado_y + 6), (235, 204, 176, 80), 2, rng, 1.0, 14)

    # Subtle hand-drawn brick reveal & plaster cracks
    for bx, by in ((110, 160), (360, 260)):
        d.rectangle([bx, by, bx + 44, by + 20], fill=(156, 88, 70, 200), outline=(*INK, 210), width=2)
        d.rectangle([bx + 20, by + 20, bx + 64, by + 40], fill=(144, 78, 62, 200), outline=(*INK, 210), width=2)
    for cx, cy in ((250, 90), (420, 130), (80, 320)):
        d.line([(cx, cy), (cx + 12, cy + 28), (cx - 6, cy + 56)], fill=(*INK, 145), width=2)
    return img.convert("RGB")


def _make_class_floor() -> Image.Image:
    # Muted cool slate-blue Turkish school floor tiles matching door_letter.png
    base = _wash_rgb(601, (124, 140, 154), (138, 154, 168), grid_n=5)
    return _inked_tiles(base, cols=4, rows=4, stagger=False, seed=602, line_w=3, jitter=1.1, cracks=5, tone_var=9)


def _make_class_wall() -> Image.Image:
    # Soft pale blue upper plaster + muted slate lower wainscot like memories/letter/bg.png
    img = _wash_rgb(701, (144, 164, 180), (162, 180, 194), grid_n=4).convert("RGBA")
    d = ImageDraw.Draw(img)
    rng = random.Random(704)
    wy = int(SIZE * 0.62)
    d.rectangle([0, wy, SIZE, SIZE], fill=(104, 122, 136, 235))
    d.rectangle([0, wy - 8, SIZE, wy + 4], fill=(116, 88, 66, 255))
    _hand_line(d, (0, wy - 8), (SIZE, wy - 8), (*INK, 235), 3, rng, 0.9, 18)
    _hand_line(d, (0, wy + 4), (SIZE, wy + 4), (*INK, 235), 3, rng, 0.9, 18)
    for cx, cy in ((96, 180), (390, 240)):
        d.line([(cx, cy), (cx - 10, cy + 26), (cx + 6, cy + 54)], fill=(*INK, 120), width=2)
    return img.convert("RGB")


def _make_wood(seed: int, col_a: tuple[int, int, int], col_b: tuple[int, int, int], cols: int, rows: int, stagger: bool) -> Image.Image:
    img = _wash_rgb(seed, col_a, col_b, grid_n=5).convert("RGBA")
    d = ImageDraw.Draw(img)
    rng = random.Random(seed + 19)
    # Clean sparse hand-drawn wood grain arcs
    for i in range(28):
        x = rng.randint(12, SIZE - 12)
        y = rng.randint(12, SIZE - 48)
        d.line([(x, y), (x + rng.randint(-3, 3), y + rng.randint(24, 58))], fill=(*INK, 55), width=2)
    return _inked_tiles(img.convert("RGB"), cols=cols, rows=rows, stagger=stagger, seed=seed + 31, line_w=3, jitter=1.1, cracks=2, tone_var=9)


def _make_chalkboard() -> Image.Image:
    # Matte dusty green blackboard with subtle chalk smears & ink rim highlight
    img = _wash_rgb(770, (36, 62, 50), (48, 78, 62), grid_n=4).convert("RGBA")
    d = ImageDraw.Draw(img)
    rng = random.Random(775)
    for _ in range(18):
        x0 = rng.randint(36, SIZE - 90)
        y0 = rng.randint(48, SIZE - 48)
        d.line([(x0, y0), (x0 + rng.randint(26, 72), y0 + rng.randint(-6, 6))], fill=(228, 232, 222, rng.randint(24, 52)), width=2)
    d.line([(96, 190), (220, 184), (310, 196)], fill=(232, 236, 226, 48), width=3)
    return img.convert("RGB")


def _make_bar_brick() -> Image.Image:
    # Muted burgundy-plum brick wall + dark wood lower paneling matching memories/call/bg.png
    base = _wash_rgb(801, (92, 48, 52), (114, 60, 62), grid_n=5)
    brick = _inked_tiles(base, cols=4, rows=10, stagger=True, seed=802, line_w=3, jitter=1.4, cracks=6, tone_var=11).convert("RGBA")
    d = ImageDraw.Draw(brick)
    rng = random.Random(809)
    py = int(SIZE * 0.68)
    d.rectangle([0, py, SIZE, SIZE], fill=(56, 36, 32, 250))
    _hand_line(d, (0, py), (SIZE, py), (*INK, 240), 4, rng, 0.9, 18)
    for cx in range(64, SIZE, 128):
        d.rectangle([cx - 46, py + 24, cx + 46, SIZE - 18], outline=(*INK, 190), width=3)
    return brick.convert("RGB")


def _make_road_asphalt() -> Image.Image:
    # Matte wet dark charcoal night road matching door_crash.png & memories/crash/bg.png
    img = _wash_rgb(901, (48, 53, 64), (60, 66, 78), grid_n=5).convert("RGBA")
    d = ImageDraw.Draw(img)
    rng = random.Random(905)
    # Shoulder guidelines
    _hand_line(d, (32, 0), (32, SIZE), (186, 186, 190, 145), 6, rng, 0.9, 16)
    _hand_line(d, (SIZE - 32, 0), (SIZE - 32, SIZE), (186, 186, 190, 145), 6, rng, 0.9, 16)
    # Dashed yellow center stripes with espresso edges
    for y in range(28, SIZE, 128):
        d.rounded_rectangle([SIZE // 2 - 8, y, SIZE // 2 + 8, y + 66], radius=3, fill=(214, 178, 86, 225), outline=(*INK, 185), width=2)
    # Hand-inked asphalt cracks
    for _ in range(10):
        cx = rng.randint(54, SIZE - 54)
        cy = rng.randint(24, SIZE - 48)
        d.line([(cx, cy), (cx + rng.randint(-18, 18), cy + 28), (cx + rng.randint(-26, 26), cy + 58)], fill=(*INK, 170), width=2)
    return img.convert("RGB")


def _make_grass_verge() -> Image.Image:
    # Dark stormy night roadside verge with tiny hand-inked grass tufts
    img = _wash_rgb(940, (44, 54, 46), (56, 68, 58), grid_n=5).convert("RGBA")
    d = ImageDraw.Draw(img)
    rng = random.Random(941)
    for _ in range(44):
        gx = rng.randint(16, SIZE - 16)
        gy = rng.randint(20, SIZE - 12)
        for dx, h in ((-5, 11), (0, 14), (5, 10)):
            d.line([(gx, gy), (gx + dx, gy - h)], fill=(*INK, 175), width=2)
    return img.convert("RGB")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    builders = {
        "corridor_obsidian.png": _make_corridor_obsidian,
        "corridor_carpet.png": _make_corridor_carpet,
        "corridor_stone.png": _make_corridor_stone,
        "alley_cobble.png": _make_alley_cobble,
        "alley_plaster.png": _make_alley_plaster,
        "class_parquet.png": _make_class_floor,
        "class_wall.png": _make_class_wall,
        "wood_oak.png": lambda: _make_wood(651, (112, 82, 58), (134, 98, 70), 2, 2, False),
        "chalkboard.png": _make_chalkboard,
        "bar_wood.png": lambda: _make_wood(751, (64, 40, 34), (82, 52, 44), 3, 6, True),
        "bar_brick.png": _make_bar_brick,
        "road_asphalt.png": _make_road_asphalt,
        "grass_verge.png": _make_grass_verge,
    }
    for name, fn in builders.items():
        path = OUT_DIR / name
        im = fn()
        im.save(path, "PNG")
        print(f"wrote {path.name} ({im.size[0]}x{im.size[1]} {im.mode})")


if __name__ == "__main__":
    main()
