"""Build character-style hand-inked assets for Esinti v3.4.

Eliminates ALL generic glowing Gaussian orbs, polygonal SphereMesh dots, and clip-art strips:
  1. Three distinct 4-frame Little Spirit companions/orbs (512x160, #241816 ink outline):
       assets/fx/mini_spirit_{gold,blue,ash}.png
  2. Hand-inked particle & marker sprites:
       assets/fx/wind_head_swirl.png  (128x128) - painterly wind crest head
       assets/fx/ink_mote.png         (64x64)   - curled parchment/ink wind mote
       assets/fx/ink_spark_star.png   (64x64)   - hand-inked 4-point star spark
       assets/fx/ink_ember.png        (64x64)   - inked cel ember petal for Hell
       assets/fx/rain_streak.png      (32x128)  - hand-inked angled raindrop streak
       assets/fx/smoke_puff.png       (128x128) - cel-shaded curled smoke puff
       assets/fx/clue_ring.png        (128x128) - delicate inked double seal ring
       assets/fx/memory_shard_{0..3}.png (128x128) - single inked keepsake fragments
  3. Door peek hero pose (aligned to exact 284x746 canvas):
       assets/art/hero_spirit_peek.png
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
FX_DIR = ROOT / "assets" / "fx"
ART_DIR = ROOT / "assets" / "art"
INK = (36, 24, 22, 255)  # #241816 warm espresso ink matching hero linework


def _draw_mini_spirit_frame(
    kind: str,
    frame_idx: int,
) -> Image.Image:
    """Render one 128x160 frame (2x SS) of a faceless hand-inked cel-animated spirit wisp/flame."""
    W, H = 256, 320
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))

    phase = frame_idx * (math.tau / 4.0)
    bob_y = math.sin(phase) * 7.0
    sway = math.sin(phase + 0.6) * 14.0
    sway_mid = math.sin(phase - 0.7) * 9.0

    if kind == "gold":
        outer_col = (242, 198, 114, 248)
        inner_col = (255, 246, 214, 252)
        aura_col = (248, 214, 128, 42)
        spark_col = (255, 236, 174, 245)
    elif kind == "ash":
        outer_col = (118, 102, 128, 245)
        inner_col = (224, 134, 72, 236)
        aura_col = (146, 118, 146, 32)
        spark_col = (232, 142, 78, 235)
    else:  # blue (matching hero one-wing sky blue)
        outer_col = (158, 196, 222, 248)
        inner_col = (240, 248, 255, 252)
        aura_col = (166, 206, 234, 40)
        spark_col = (212, 236, 250, 245)

    cx = 128.0
    cy_bot = 264.0 + bob_y
    flame_h = 196.0 + math.cos(phase) * 8.0

    # Whisper-soft watercolor halo behind the flame
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo, "RGBA")
    hd.ellipse([cx - 72, cy_bot - 165, cx + 72, cy_bot + 18], fill=aura_col)
    halo = halo.filter(ImageFilter.GaussianBlur(radius=18))
    im = Image.alpha_composite(im, halo)

    # Outer artistic tapered S-curve spirit flame silhouette (strictly faceless!)
    def flame_polygon(width_scale: float, h_scale: float, dx_bias: float, dy_bias: float) -> list[tuple[float, float]]:
        right_edge: list[tuple[float, float]] = []
        left_edge: list[tuple[float, float]] = []
        steps = 22
        fh = flame_h * h_scale
        base_y = cy_bot + dy_bias
        for k in range(steps + 1):
            t = k / float(steps)  # 0 bottom -> 1 pointed upper wisp tip
            y = base_y - t * fh
            # Plump base belly around t=0.28 tapering smoothly into ribbon-like top flame tip
            env = math.sin(min(1.0, t * 1.12) * math.pi * 0.88) * pow(1.0 - t, 0.42) + 0.08 * math.sin(t * math.pi)
            half_w = max(1.5, 48.0 * width_scale * env)
            center_x = cx + dx_bias + sway_mid * math.sin(t * math.pi) * 0.55 + sway * (t ** 1.7)
            right_edge.append((center_x + half_w, y))
            left_edge.append((center_x - half_w, y))
        return right_edge + list(reversed(left_edge))

    outer_pts = flame_polygon(1.0, 1.0, 0.0, 0.0)
    inner_pts = flame_polygon(0.56, 0.68, -sway * 0.12, -10.0)

    d = ImageDraw.Draw(im, "RGBA")
    d.polygon(outer_pts, fill=outer_col)
    d.polygon(inner_pts, fill=inner_col)
    # Clean warm espresso ink linework matching team character lines
    d.line(outer_pts + [outer_pts[0]], fill=INK, width=6, joint="curve")

    # Subtle lower wisp tail curl beneath base (makes it feel buoyant like a gliding spirit)
    tail_x = cx - sway * 0.35
    d.arc([tail_x - 22, cy_bot - 14, tail_x + 22, cy_bot + 16], 15, 165, fill=INK, width=4)

    # 2 rising hand-inked spark droplets detaching upward across the 4-frame loop
    drop_spots = [
        (cx + sway * 0.8 + 18.0 - frame_idx * 4.0, cy_bot - flame_h - 14.0 - frame_idx * 9.0, 8.0),
        (cx - 22.0 + frame_idx * 5.0, cy_bot - flame_h * 0.72 - frame_idx * 10.0, 6.0),
    ]
    for dx, dy, r in drop_spots:
        if dy > 16.0:
            drop = [(dx, dy - r * 1.4), (dx + r * 0.9, dy), (dx, dy + r * 1.1), (dx - r * 0.9, dy)]
            d.polygon(drop, fill=spark_col)
            d.line(drop + [drop[0]], fill=INK, width=4, joint="curve")

    return im.resize((128, 160), Image.Resampling.LANCZOS)


def build_mini_spirit_strip(kind: str) -> Image.Image:
    strip = Image.new("RGBA", (512, 160), (0, 0, 0, 0))
    for i in range(4):
        strip.paste(_draw_mini_spirit_frame(kind, i), (i * 128, 0))
    return strip


def build_wind_head_swirl() -> Image.Image:
    S = 256
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    cx, cy = S * 0.5, S * 0.5
    # Flowing hand-brushed double spiral crest with soft espresso outer contour
    for sign in (-1.0, 1.0):
        pts: list[tuple[float, float]] = []
        for k in range(36):
            t = k / 35.0
            ang = t * 2.4 + (0.0 if sign > 0 else math.pi * 0.25)
            r = 8.0 + t * 92.0
            x = cx - t * 44.0 + math.cos(ang) * r * 0.55 * sign
            y = cy + math.sin(ang) * r * 0.42 * sign
            pts.append((x, y))
        for k in range(len(pts) - 1):
            t = k / float(len(pts) - 1)
            a = int(215 * (1.0 - t * 0.85))
            d.line([pts[k], pts[k + 1]], fill=(36, 24, 22, int(a * 0.55)), width=max(4, int(22 * (1.0 - t * 0.65))))
            d.line([pts[k], pts[k + 1]], fill=(252, 247, 236, a), width=max(2, int(14 * (1.0 - t * 0.65))))
    d.ellipse([cx - 18, cy - 14, cx + 18, cy + 14], fill=(255, 250, 238, 235), outline=(36, 24, 22, 175), width=3)
    return im.resize((128, 128), Image.Resampling.LANCZOS)


def build_ink_mote() -> Image.Image:
    S = 128
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    # Smooth curved comma/petal brush mote with espresso outline (zero angular polygon!)
    pts: list[tuple[float, float]] = []
    for k in range(24):
        t = k / 23.0
        a = t * math.tau
        rx = 34.0 * math.cos(a)
        ry = 14.0 * math.sin(a) - 10.0 * math.sin(a * 0.5)
        # Rotate -28 deg for dynamic wind flow
        ca, sa = math.cos(-0.48), math.sin(-0.48)
        pts.append((64.0 + rx * ca - ry * sa, 64.0 + rx * sa + ry * ca))
    d.polygon(pts, fill=(250, 244, 230, 238))
    d.line(pts + [pts[0]], fill=(36, 24, 22, 215), width=5, joint="curve")
    return im.resize((64, 64), Image.Resampling.LANCZOS)


def build_ink_spark_star() -> Image.Image:
    S = 128
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    cx, cy = 64.0, 64.0
    star = [
        (cx, 12), (cx + 12, cy - 12), (116, cy), (cx + 12, cy + 12),
        (cx, 116), (cx - 12, cy + 12), (12, cy), (cx - 12, cy - 12),
    ]
    d.polygon(star, fill=(255, 244, 198, 250))
    d.line(star + [star[0]], fill=(36, 24, 22, 215), width=5, joint="curve")
    return im.resize((64, 64), Image.Resampling.LANCZOS)


def build_ink_ember() -> Image.Image:
    S = 128
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    # Cel-shaded orange/yellow ember petal with espresso rim
    petal = [(64, 12), (88, 46), (92, 82), (64, 112), (38, 80), (44, 42)]
    d.polygon(petal, fill=(240, 124, 46, 248))
    inner = [(64, 34), (78, 60), (64, 96), (50, 60)]
    d.polygon(inner, fill=(252, 204, 102, 245))
    d.line(petal + [petal[0]], fill=(36, 24, 22, 225), width=5, joint="curve")
    return im.resize((64, 64), Image.Resampling.LANCZOS)


def build_rain_streak() -> Image.Image:
    W, H = 64, 256
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    # Tapered inked comic rain streak (top thin -> lower soft droplet)
    for k in range(18):
        t0, t1 = k / 18.0, (k + 1) / 18.0
        x0, y0 = 24.0 + t0 * 14.0, 18.0 + t0 * 212.0
        x1, y1 = 24.0 + t1 * 14.0, 18.0 + t1 * 212.0
        a = int(200 * math.sin(t0 * math.pi))
        d.line([(x0, y0), (x1, y1)], fill=(204, 224, 242, a), width=max(2, int(6 * (0.4 + t0 * 0.6))))
    return im.resize((32, 128), Image.Resampling.LANCZOS)


def build_smoke_puff() -> Image.Image:
    S = 256
    sil = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sil, "RGBA")
    # Overlapping billowy cloud lobes (soft storybook S-curl smoke, zero polygon!)
    lobes = [
        (82, 168, 30), (112, 186, 26), (92, 128, 36),
        (134, 96, 44), (170, 128, 36), (138, 154, 34),
    ]
    for lx, ly, lr in lobes:
        sd.ellipse([lx - lr - 5, ly - lr - 5, lx + lr + 5, ly + lr + 5], fill=(36, 24, 22, 195))
    for lx, ly, lr in lobes:
        sd.ellipse([lx - lr, ly - lr, lx + lr, ly + lr], fill=(148, 156, 170, 200))
    for lx, ly, lr in ((102, 118, 24), (138, 88, 30), (160, 118, 22)):
        sd.ellipse([lx - lr, ly - lr, lx + lr, ly + lr], fill=(182, 190, 202, 175))
    return sil.filter(ImageFilter.GaussianBlur(radius=0.6)).resize((128, 128), Image.Resampling.LANCZOS)


def build_clue_ring() -> Image.Image:
    S = 256
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    # Delicate hand-inked outer ring + inner warm parchment seal ring + 4 corner ticks
    d.ellipse([24, 24, S - 24, S - 24], outline=(36, 24, 22, 210), width=10)
    d.ellipse([24, 24, S - 24, S - 24], outline=(244, 214, 140, 235), width=5)
    d.ellipse([48, 48, S - 48, S - 48], outline=(244, 226, 178, 155), width=3)
    for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
        px = 128 + dx * 108
        py = 128 + dy * 108
        d.ellipse([px - 8, py - 8, px + 8, py + 8], fill=(248, 226, 162, 245), outline=(36, 24, 22, 220), width=3)
    return im.resize((128, 128), Image.Resampling.LANCZOS)


def build_memory_shards() -> list[Image.Image]:
    """Four standalone single inked keepsakes (replaces clip-art void_fragments strip)."""
    out: list[Image.Image] = []

    # 0: Torn notebook sheet with ink scribbles
    im0 = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    d0 = ImageDraw.Draw(im0, "RGBA")
    p0 = [(56, 42), (196, 52), (186, 206), (144, 192), (104, 210), (48, 188)]
    d0.polygon(p0, fill=(238, 228, 210, 240))
    d0.line(p0 + [p0[0]], fill=INK, width=7, joint="curve")
    for ly in (88, 114, 140, 166):
        d0.line([(76, ly), (164, ly + 4)], fill=(128, 118, 112, 180), width=4)
    out.append(im0.resize((128, 128), Image.Resampling.LANCZOS))

    # 1: Folded pink letter note
    im1 = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    d1 = ImageDraw.Draw(im1, "RGBA")
    rect1 = [(42, 72), (214, 72), (214, 184), (42, 184)]
    d1.polygon(rect1, fill=(238, 198, 204, 240))
    d1.line([(42, 72), (128, 138), (214, 72)], fill=INK, width=6, joint="curve")
    d1.line(rect1 + [rect1[0]], fill=INK, width=7, joint="curve")
    out.append(im1.resize((128, 128), Image.Resampling.LANCZOS))

    # 2: Single muted sky-blue & gold wing feather with hand-inked barbs
    im2 = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(im2, "RGBA")
    f_pts = [
        (56, 210), (70, 152), (82, 134), (72, 130), (96, 94), (132, 62), (198, 36),
        (176, 102), (152, 136), (140, 132), (146, 146), (118, 178), (82, 198),
    ]
    d2.polygon(f_pts, fill=(182, 214, 232, 242))
    d2.line(f_pts + [f_pts[0]], fill=INK, width=7, joint="curve")
    d2.line([(42, 224), (186, 52)], fill=(232, 196, 118, 220), width=5)
    out.append(im2.resize((128, 128), Image.Resampling.LANCZOS))

    # 3: Cracked pocket watch silhouette
    im3 = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    d3 = ImageDraw.Draw(im3, "RGBA")
    d3.rectangle([112, 30, 144, 54], fill=(198, 160, 92, 245), outline=INK, width=6)
    d3.ellipse([54, 52, 202, 200], fill=(208, 174, 108, 245), outline=INK, width=7)
    d3.ellipse([72, 70, 184, 182], fill=(238, 230, 214, 245), outline=INK, width=5)
    d3.line([(128, 126), (128, 86)], fill=INK, width=6)
    d3.line([(128, 126), (160, 138)], fill=INK, width=6)
    d3.line([(86, 94), (124, 124), (156, 168)], fill=(68, 50, 48, 200), width=3)
    out.append(im3.resize((128, 128), Image.Resampling.LANCZOS))

    return out


def build_hero_peek() -> Image.Image:
    """Align a curious door-peeking hero sprite (284x746) from hero_spirit_surprised.png."""
    src_path = ART_DIR / "hero_spirit_surprised.png"
    src = Image.open(src_path).convert("RGBA")
    w, h = src.size

    # Progressive forward/right lean per horizontal scanline keeping ghost tail anchored
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(h):
        row = src.crop((0, y, w, y + 1))
        t = max(0.0, min(1.0, (560.0 - float(y)) / 560.0))
        dx = int(round(18.0 * (t ** 1.35)))
        dy = int(round(6.0 * t))
        if dy < h - y:
            out.paste(row, (dx, y + dy))

    # Gentle curious head tilt (-5.5 deg) rotated on padded canvas then cropped cleanly
    pad = Image.new("RGBA", (w + 80, h + 80), (0, 0, 0, 0))
    pad.paste(out, (40, 40))
    rot_head = pad.rotate(-5.5, resample=Image.Resampling.BICUBIC, center=(w * 0.5 + 40, 390))
    rot_crop = rot_head.crop((40, 40, w + 40, h + 40))

    final = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    final.paste(out.crop((0, 365, w, h)), (0, 365))
    head_slice = rot_crop.crop((0, 0, w, 370))
    final.paste(head_slice, (0, 0), head_slice)
    return final


def main() -> None:
    FX_DIR.mkdir(parents=True, exist_ok=True)
    ART_DIR.mkdir(parents=True, exist_ok=True)

    for kind in ("gold", "blue", "ash"):
        im = build_mini_spirit_strip(kind)
        p = FX_DIR / f"mini_spirit_{kind}.png"
        im.save(p, "PNG")
        print(f"wrote {p.name} ({im.size})")

    singles = {
        "wind_head_swirl.png": build_wind_head_swirl(),
        "ink_mote.png": build_ink_mote(),
        "ink_spark_star.png": build_ink_spark_star(),
        "ink_ember.png": build_ink_ember(),
        "rain_streak.png": build_rain_streak(),
        "smoke_puff.png": build_smoke_puff(),
        "clue_ring.png": build_clue_ring(),
    }
    for name, im in singles.items():
        p = FX_DIR / name
        im.save(p, "PNG")
        print(f"wrote {p.name} ({im.size})")

    for i, im in enumerate(build_memory_shards()):
        p = FX_DIR / f"memory_shard_{i}.png"
        im.save(p, "PNG")
        print(f"wrote {p.name} ({im.size})")

    peek = build_hero_peek()
    pp = ART_DIR / "hero_spirit_peek.png"
    peek.save(pp, "PNG")
    print(f"wrote {pp.name} ({peek.size})")


if __name__ == "__main__":
    main()
