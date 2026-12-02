"""Import and process v3.4 team artworks, parchment storybook UI, wind FX, and cinematics.

Generates:
- assets/ui/parchment_frame.png (512x256 RGBA, 9-patch safe 34px borders)
- assets/ui/parchment_brush.png (512x64 RGBA, 9-patch safe 72px L/R, 14px T/B)
- assets/ui/parchment_seal.png (64x64 RGBA)
- assets/fx/wind_vortex.png (512x512 RGBA, clean studio keying & icy-blue decontamination)
- assets/fx/wind_leaf_green.png, assets/fx/wind_leaf_amber.png (64x64 RGBA)
- assets/memories/cat/cat_hungry.png (1024x192 RGBA, 4x 256x192 MESH shiver/breathe)
- assets/memories/cat/cat_eating.png (1024x192 RGBA, 4x 256x192 MESH happy lick/tail wag)
- assets/memories/cat/cat_dead.png (256x192 RGBA, 1 static frame)
- assets/memories/cat/bowl.png (256x256 RGBA, isolated filled "BÖREK" bowl)
- assets/portraits/cat.png (256x256 RGBA, tight headshot crop)
- assets/cinematics/<id>_{1,2,3}.png (12x 1280x720 PNG)
"""

from __future__ import annotations

import math
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parent.parent
ATTACHMENTS = Path(r"C:\Users\Osman\.lunax\app\userdata\attachments")
BRAIN_CINE = Path(
    r"C:\Users\Osman\.lunax\app\userdata\providers\antigravity"
    r"\7be9b928ae8cba283f02640839db79b9ad29c4740201527659e873129d9e1991"
    r"\antigravity-acp\brain\b0983c51-0bc7-4eb1-b138-6beaee5c29e7"
)

VORTEX_SRC = ATTACHMENTS / "e27bed92-1580-450d-8f30-777772f2029a-c7218bc0-3567-4098-98a9-1f2145d9c3bc.jpg"
CAT_HUNGRY_SRC = ATTACHMENTS / "e27bed92-1580-450d-8f30-777772f2029a-859580cf-98c2-4f13-8ed0-2f3132ff68f7.jpg"
CAT_EATING_SRC = ATTACHMENTS / "e27bed92-1580-450d-8f30-777772f2029a-a3fe7b04-e3dd-4526-be85-2fefac0c3ac6.jpg"
CAT_DEAD_SRC = ATTACHMENTS / "e27bed92-1580-450d-8f30-777772f2029a-700d262e-7ec8-48f6-a42b-75d2a5a59d43.jpg"

CINEMATICS_MAP = {
    "cat_1.png": "cat_1_1796173089877.jpg",
    "cat_2.png": "cat_2_1796173104190.jpg",
    "cat_3.png": "cat_3_1796173116379.jpg",
    "letter_1.png": "letter_1_1796173087300.jpg",
    "letter_2.png": "letter_2_1796173104769.jpg",
    "letter_3.png": "letter_3_1796173122124.jpg",
    "call_1.png": "call_1_1796173134121.jpg",
    "call_2.png": "call_2_1796173095246.jpg",
    "call_3.png": "call_3_1796173146703.jpg",
    "crash_1.png": "crash_1_1796173093174.jpg",
    "crash_2.png": "crash_2_1796173104540.jpg",
    "crash_3.png": "crash_3_1796173119541.jpg",
}


def _hex(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def _smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def _wobble_rect_poly(
    x0: float, y0: float, x1: float, y1: float, amp: float, step: float, seed: int
) -> list[tuple[float, float]]:
    """Build a closed hand-wobbled polygon around a rectangle with corner-locked endpoints."""
    rng = np.random.default_rng(seed)
    pts: list[tuple[float, float]] = []

    def add_edge(ax: float, ay: float, bx: float, by: float, nx: float, ny: float) -> None:
        length = math.hypot(bx - ax, by - ay)
        n = max(4, int(round(length / step)))
        for i in range(n):
            t = i / float(n)
            # Zero wobble right at corners so miter joins stay sharp
            env = math.sin(math.pi * t) ** 0.65
            jitter = (
                math.sin(t * math.pi * 6.0 + rng.uniform(0.0, 6.28)) * 0.45
                + rng.normal(0.0, 0.55)
            ) * amp * env
            pts.append((ax + (bx - ax) * t + nx * jitter, ay + (by - ay) * t + ny * jitter))

    add_edge(x0, y0, x1, y0, 0.0, 1.0)
    add_edge(x1, y0, x1, y1, -1.0, 0.0)
    add_edge(x1, y1, x0, y1, 0.0, -1.0)
    add_edge(x0, y1, x0, y0, 1.0, 0.0)
    return pts


def _draw_wobbly_polyline(
    draw: ImageDraw.ImageDraw,
    pts: list[tuple[float, float]],
    color: tuple[int, int, int, int],
    width: int,
    closed: bool = True,
) -> None:
    seq = pts + [pts[0]] if closed else pts
    draw.line(seq, fill=color, width=width, joint="curve")


# --------------------------------------------------------------------------- A) Parchment UI
def build_parchment_ui() -> None:
    ui_dir = ROOT / "assets/ui"
    ui_dir.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(3401)

    # 1. parchment_frame.png (512x256 RGBA, 9-patch safe 34px borders)
    # Render at 2x (1024x512) then LANCZOS downsample to 512x256
    W2, H2 = 1024, 512
    paper = np.zeros((H2, W2, 4), dtype=np.float32)
    cream = np.array(_hex("#F2E9D8"), dtype=np.float32)
    toast = np.array(_hex("#E1D1B5"), dtype=np.float32)
    espresso_outer = _hex("#241816")
    espresso_inner = _hex("#4A3F3B")
    ochre_gold = _hex("#9E7734")

    # Subtle woven paper fiber texture (gentle variance so 9-patch stretching stays seamless)
    yy, xx = np.mgrid[0:H2, 0:W2].astype(np.float32)
    fiber_x = np.sin(xx * 0.09 + np.sin(yy * 0.04) * 1.6) * 1.4
    fiber_y = np.cos(yy * 0.11 + np.cos(xx * 0.05) * 1.4) * 1.3
    grain = rng.normal(0.0, 1.8, size=(H2, W2)).astype(np.float32)
    paper_delta = fiber_x + fiber_y + grain

    # Outer edge pad = 20px (10px at 1x); 9-patch safe inset = 68px (34px at 1x)
    pad = 20.0
    dx_edge = np.minimum(xx - pad, (W2 - 1 - pad) - xx)
    dy_edge = np.minimum(yy - pad, (H2 - 1 - pad) - yy)
    dist_in = np.minimum(dx_edge, dy_edge)

    # Toasted shading #E1D1B5 confined cleanly between outer ink (pad+4) and 9-patch boundary (66px)
    toast_t = np.clip((64.0 - dist_in) / 40.0, 0.0, 1.0) ** 1.45
    base_rgb = cream[None, None, :] * (1.0 - toast_t[..., None]) + toast[None, None, :] * toast_t[..., None]
    base_rgb = np.clip(base_rgb + paper_delta[..., None], 0.0, 255.0)
    paper[..., :3] = base_rgb

    # Build slightly wobbled organic paper mask so the cut exterior edge stays hand-crafted
    outer_poly = _wobble_rect_poly(pad, pad, W2 - 1 - pad, H2 - 1 - pad, amp=2.6, step=16.0, seed=11)
    mask_img = Image.new("L", (W2, H2), 0)
    md = ImageDraw.Draw(mask_img)
    md.polygon(outer_poly, fill=255)
    # Soften mask edge slightly inside 2x before compositing
    paper[..., 3] = np.array(mask_img, dtype=np.float32)
    frame_2x = Image.fromarray(paper.astype(np.uint8), "RGBA")

    draw = ImageDraw.Draw(frame_2x)
    # Outer espresso-ink border (#241816, ~2.5px at 1x -> width=5 at 2x)
    _draw_wobbly_polyline(draw, outer_poly, (*espresso_outer, 248), width=5, closed=True)
    # Inner espresso-ink hairline (#4A3F3B, ~1.5px at 1x -> width=3 at 2x), at inset ~36px (18px at 1x)
    inner_poly = _wobble_rect_poly(36.0, 36.0, W2 - 1 - 36.0, H2 - 1 - 36.0, amp=1.6, step=18.0, seed=29)
    _draw_wobbly_polyline(draw, inner_poly, (*espresso_inner, 224), width=3, closed=True)

    # Antique ochre-gold (#9E7734) corner diamonds + delicate ticks inside 68px (34px at 1x) corners
    corners = [
        (48.0, 48.0, 1.0, 1.0),
        (W2 - 1 - 48.0, 48.0, -1.0, 1.0),
        (48.0, H2 - 1 - 48.0, 1.0, -1.0),
        (W2 - 1 - 48.0, H2 - 1 - 48.0, -1.0, -1.0),
    ]
    for cx, cy, sx, sy in corners:
        r_d = 9.0
        diamond = [(cx, cy - r_d), (cx + r_d, cy), (cx, cy + r_d), (cx - r_d, cy)]
        draw.polygon(diamond, fill=(*ochre_gold, 240), outline=(*espresso_outer, 220))
        # Short corner tick lines staying strictly inside the 34px (68px@2x) 9-patch corner
        draw.line([(cx + sx * 10.0, cy), (cx + sx * 17.0, cy)], fill=(*ochre_gold, 225), width=2)
        draw.line([(cx, cy + sy * 10.0), (cx, cy + sy * 17.0)], fill=(*ochre_gold, 225), width=2)

    frame_1x = frame_2x.resize((512, 256), Image.Resampling.LANCZOS)
    frame_1x.save(ui_dir / "parchment_frame.png", "PNG")

    # 2. parchment_brush.png (512x64 RGBA, 9-patch safe 72px L/R, 14px T/B)
    # Render at 2x (1024x128) -> LANCZOS downsample to 512x64
    BW2, BH2 = 1024, 128
    brush_cream = np.array(_hex("#F3EBDC"), dtype=np.float32)
    brush_toast = np.array(_hex("#E2D2B6"), dtype=np.float32)
    yy_b, xx_b = np.mgrid[0:BH2, 0:BW2].astype(np.float32)

    # Row-wise bristle streak envelope at L/R ends (< 144px and > 880px, i.e., 72px L/R at 1x)
    bristle_len = np.zeros(BH2, dtype=np.float32)
    for y_i in range(BH2):
        # Deterministic organic horizontal dry-brush bristle lengths
        wave = math.sin(y_i * 0.42) * 18.0 + math.cos(y_i * 1.15) * 11.0 + rng.uniform(-16.0, 16.0)
        bristle_len[y_i] = 68.0 + wave

    left_reach = np.clip(bristle_len[:, None], 16.0, 130.0)
    right_reach = BW2 - 1.0 - np.clip(bristle_len[::-1, None], 16.0, 130.0)
    t_left = np.clip((xx_b - (left_reach - 46.0)) / 52.0, 0.0, 1.0)
    t_right = np.clip(((right_reach + 46.0) - xx_b) / 52.0, 0.0, 1.0)
    edge_zero = np.clip((xx_b - 4.0) / 14.0, 0.0, 1.0) * np.clip(((BW2 - 5.0) - xx_b) / 14.0, 0.0, 1.0)
    horiz_env = np.minimum(t_left, t_right) * edge_zero

    # Vertical profile: top & bottom wobbly #4A3F3B rules bound the parchment body cleanly
    y_center = (BH2 - 1) * 0.5
    top_rule_y = np.zeros(BW2, dtype=np.float32)
    bot_rule_y = np.zeros(BW2, dtype=np.float32)
    t_arr = np.clip((xx_b[0] - 96.0) / float(BW2 - 192.0), 0.0, 1.0)
    top_rule_y[:] = 22.0 + np.sin(t_arr * math.pi * 10.0) * 1.4
    bot_rule_y[:] = 105.0 + np.sin(t_arr * math.pi * 10.0 + 1.1) * 1.4

    # Keep parchment fill softly inside [top_rule_y .. bot_rule_y] (0px bumps poking outside the ink!)
    dist_top = yy_b - top_rule_y[None, :]
    dist_bot = bot_rule_y[None, :] - yy_b
    vert_env = np.clip(np.minimum(dist_top, dist_bot) / 5.0 + 0.5, 0.0, 1.0)

    # Subtle horizontal brush fiber streaks & warm paper tooth
    streak_y = np.sin(yy_b * 0.95) * 0.5 + np.cos(yy_b * 2.1) * 0.35 + rng.normal(0.0, 0.45, (BH2, 1))
    streak_tex = streak_y * 2.5 + rng.normal(0.0, 1.4, (BH2, BW2))
    edge_shade = np.clip((np.abs(yy_b - y_center) - 24.0) / 18.0, 0.0, 1.0) * 0.38

    b_rgb = brush_cream[None, None, :] * (1.0 - edge_shade[..., None]) + brush_toast[None, None, :] * edge_shade[..., None]
    b_rgb = np.clip(b_rgb + streak_tex[..., None], 0.0, 255.0)
    b_alpha = np.clip(horiz_env * vert_env * (244.0 + streak_y * 3.0), 0.0, 250.0)

    brush_arr = np.dstack([b_rgb, b_alpha[..., None]]).astype(np.uint8)
    brush_2x = Image.fromarray(brush_arr, "RGBA")
    bdraw = ImageDraw.Draw(brush_2x)

    # Thin wobbly #4A3F3B top & bottom ink rules matching the exact brush boundaries
    for rule_arr, rseed in [(top_rule_y, 101), (bot_rule_y, 202)]:
        rrng = np.random.default_rng(rseed)
        pts_rule: list[tuple[float, float]] = []
        x_start, x_end = 96.0, BW2 - 96.0
        steps = 48
        for idx in range(steps + 1):
            t = idx / float(steps)
            rx = int(round(x_start + (x_end - x_start) * t))
            ry = float(rule_arr[min(BW2 - 1, max(0, rx))]) + rrng.normal(0.0, 0.35)
            pts_rule.append((float(rx), ry))
        for idx in range(len(pts_rule) - 1):
            t_mid = (idx + 0.5) / float(steps)
            fade = min(1.0, t_mid / 0.09, (1.0 - t_mid) / 0.09)
            a_seg = int(round(212 * fade))
            bdraw.line([pts_rule[idx], pts_rule[idx + 1]], fill=(*espresso_inner, a_seg), width=2)

    brush_1x = brush_2x.resize((512, 64), Image.Resampling.LANCZOS)
    brush_1x.save(ui_dir / "parchment_brush.png", "PNG")

    # 3. parchment_seal.png (64x64 RGBA)
    # Render at 4x (256x256) -> LANCZOS downsample to 64x64
    SW, SH = 256, 256
    seal_cream = np.array(_hex("#F4ECDD"), dtype=np.float32)
    seal_toast = np.array(_hex("#E3D3B7"), dtype=np.float32)
    yy_s, xx_s = np.mgrid[0:SH, 0:SW].astype(np.float32)
    spad = 24.0  # 6px at 1x
    s_poly = _wobble_rect_poly(spad, spad, SW - 1 - spad, SH - 1 - spad, amp=3.2, step=14.0, seed=77)
    smask = Image.new("L", (SW, SH), 0)
    ImageDraw.Draw(smask).polygon(s_poly, fill=255)
    sdist = np.minimum(
        np.minimum(xx_s - spad, (SW - 1 - spad) - xx_s),
        np.minimum(yy_s - spad, (SH - 1 - spad) - yy_s),
    )
    st_shade = np.clip((38.0 - sdist) / 34.0, 0.0, 1.0) * 0.45
    s_rgb = seal_cream[None, None, :] * (1.0 - st_shade[..., None]) + seal_toast[None, None, :] * st_shade[..., None]
    s_rgb = np.clip(s_rgb + rng.normal(0.0, 1.6, (SH, SW, 1)), 0.0, 255.0)
    s_arr = np.dstack([s_rgb, np.array(smask, dtype=np.float32)[..., None]]).astype(np.uint8)
    seal_4x = Image.fromarray(s_arr, "RGBA")
    sdraw = ImageDraw.Draw(seal_4x)

    # Hand-wobbled #241816 3px outline (width=12 at 4x)
    _draw_wobbly_polyline(sdraw, s_poly, (*espresso_outer, 250), width=12, closed=True)
    # Subtle #9E7734 inner tick accents at corners & top/bottom notch
    in_pad = 44.0
    tick_len = 22.0
    for cx, cy, dx_s, dy_s in [
        (in_pad, in_pad, 1.0, 1.0),
        (SW - 1 - in_pad, in_pad, -1.0, 1.0),
        (in_pad, SH - 1 - in_pad, 1.0, -1.0),
        (SW - 1 - in_pad, SH - 1 - in_pad, -1.0, -1.0),
    ]:
        sdraw.line([(cx, cy), (cx + dx_s * tick_len, cy)], fill=(*ochre_gold, 215), width=4)
        sdraw.line([(cx, cy), (cx, cy + dy_s * tick_len)], fill=(*ochre_gold, 215), width=4)
    # Tiny centered top/bottom ochre register tick
    sdraw.line([(SW * 0.5, in_pad - 4), (SW * 0.5, in_pad + 10)], fill=(*ochre_gold, 190), width=4)
    sdraw.line([(SW * 0.5, SH - 1 - in_pad - 10), (SW * 0.5, SH - 1 - in_pad + 4)], fill=(*ochre_gold, 190), width=4)

    seal_1x = seal_4x.resize((64, 64), Image.Resampling.LANCZOS)
    seal_1x.save(ui_dir / "parchment_seal.png", "PNG")
    print("Built parchment UI textures.")


# --------------------------------------------------------------------------- B) Wind Vortex & Leaves
def _draw_hand_leaf(out_path: Path, base_hex: str, hi_hex: str, vein_hex: str, seed: int) -> None:
    """Draw a 64x64 RGBA espresso-inked leaf at 4x supersampling matching the wind vortex leaves."""
    S = 256
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    espresso = _hex("#241816")
    base = _hex(base_hex)
    hi = _hex(hi_hex)
    vein = _hex(vein_hex)

    # Curved organic leaf silhouette angled ~32 deg for natural wind drift
    pts_top: list[tuple[float, float]] = []
    pts_bot: list[tuple[float, float]] = []
    steps = 28
    rng = np.random.default_rng(seed)
    for i in range(steps + 1):
        t = i / float(steps)
        # Span from petiole (44, 174) to pointed tip (210, 82)
        cx = 44.0 + (210.0 - 44.0) * t
        cy = 174.0 + (82.0 - 174.0) * t - math.sin(math.pi * t) * 26.0
        half_w = math.sin(math.pi * (t ** 0.72)) * 42.0
        wob = math.sin(t * 14.0 + seed) * 1.4 + rng.normal(0.0, 0.5)
        # Normal roughly (-0.48, -0.88)
        nx, ny = -0.48, -0.88
        pts_top.append((cx + nx * (half_w + wob), cy + ny * (half_w + wob)))
        pts_bot.append((cx - nx * (half_w * 0.72 - wob), cy - ny * (half_w * 0.72 - wob)))

    poly = pts_top + list(reversed(pts_bot))
    d.polygon(poly, fill=(*base, 255))

    # Soft sunlit upper highlight ridge
    hi_pts_t = pts_top[3:-3]
    hi_pts_m = [
        (44.0 + (210.0 - 44.0) * (i / float(steps)), 174.0 + (82.0 - 174.0) * (i / float(steps)) - math.sin(math.pi * (i / float(steps))) * 26.0)
        for i in range(3, steps - 2)
    ]
    d.polygon(hi_pts_t + list(reversed(hi_pts_m)), fill=(*hi, 195))

    # Central midrib vein + tiny lateral veins + stem
    mid = [
        (30.0, 184.0),
        (44.0, 174.0),
    ] + [
        (
            44.0 + (210.0 - 44.0) * (i / 14.0),
            174.0 + (82.0 - 174.0) * (i / 14.0) - math.sin(math.pi * (i / 14.0)) * 26.0,
        )
        for i in range(1, 14)
    ]
    d.line(mid, fill=(*vein, 225), width=5, joint="curve")
    for k in (4, 7, 10):
        vx, vy = mid[k]
        d.line([(vx, vy), (vx + 4.0, vy - 18.0)], fill=(*vein, 165), width=3)
        d.line([(vx, vy), (vx + 16.0, vy + 7.0)], fill=(*vein, 165), width=3)

    # Espresso-ink exterior contour (#241816)
    _draw_wobbly_polyline(d, poly, (*espresso, 250), width=7, closed=True)
    # Stem tip ink
    d.line([(28.0, 185.0), (45.0, 173.0)], fill=(*espresso, 250), width=7)

    img.resize((64, 64), Image.Resampling.LANCZOS).save(out_path, "PNG")


def build_wind_fx() -> None:
    fx_dir = ROOT / "assets/fx"
    fx_dir.mkdir(parents=True, exist_ok=True)

    arr = np.array(Image.open(VORTEX_SRC).convert("RGB"), dtype=np.float32)
    h, w, _ = arr.shape
    bg = np.median(arr[:40, :40], axis=(0, 1))  # ~[35, 35, 35]

    R, G, B = arr[..., 0], arr[..., 1], arr[..., 2]
    # Saturated green leaves (G > R + 10) and warm amber leaves (R > B + 16) with luminance floor
    # so dark #212121 studio noise pixels with slight chroma jitter never trigger leaf opacity
    green_raw = (G > R + 10.0) & (G > B + 8.0) & (G > 58.0)
    amber_raw = (R > B + 16.0) & (R > G + 2.0) & (R > 68.0)

    # Drop isolated 1-3px JPEG noise specks from leaf cores
    def _filter_leaf_components(mask: np.ndarray, min_area: int = 20) -> np.ndarray:
        out_m = np.zeros_like(mask)
        vis = np.zeros_like(mask)
        ys_m, xs_m = np.where(mask)
        mh, mw = mask.shape
        for sy, sx in zip(ys_m, xs_m):
            if vis[sy, sx]:
                continue
            q_m: deque[tuple[int, int]] = deque([(int(sy), int(sx))])
            vis[sy, sx] = True
            pts: list[tuple[int, int]] = []
            while q_m:
                cy_m, cx_m = q_m.popleft()
                pts.append((cy_m, cx_m))
                for ny_m, nx_m in ((cy_m - 1, cx_m), (cy_m + 1, cx_m), (cy_m, cx_m - 1), (cy_m, cx_m + 1)):
                    if 0 <= ny_m < mh and 0 <= nx_m < mw and not vis[ny_m, nx_m] and mask[ny_m, nx_m]:
                        vis[ny_m, nx_m] = True
                        q_m.append((ny_m, nx_m))
            if len(pts) >= min_area:
                p_arr = np.array(pts)
                out_m[p_arr[:, 0], p_arr[:, 1]] = True
        return out_m

    green_core = _filter_leaf_components(green_raw, min_area=20)
    amber_core = _filter_leaf_components(amber_raw, min_area=20)
    leaf_core = green_core | amber_core

    # 1px chroma-aware anti-aliased leaf rim (only bright leaf-colored neighbors, never dark studio bg)
    adj_green = (
        np.roll(green_core, 1, axis=0)
        | np.roll(green_core, -1, axis=0)
        | np.roll(green_core, 1, axis=1)
        | np.roll(green_core, -1, axis=1)
    )
    adj_amber = (
        np.roll(amber_core, 1, axis=0)
        | np.roll(amber_core, -1, axis=0)
        | np.roll(amber_core, 1, axis=1)
        | np.roll(amber_core, -1, axis=1)
    )
    green_rim = (~leaf_core) & adj_green & (G > R + 4.0) & (G > B + 3.0) & (G > 48.0)
    amber_rim = (~leaf_core) & adj_amber & (R > B + 8.0) & (R > G + 1.0) & (R > 56.0)
    leaf_rim = green_rim | amber_rim

    # Excess luminance over dark #212121 / #232323 studio backdrop
    lum_arr = 0.2126 * R + 0.7152 * G + 0.0722 * B
    lum_bg = float(0.2126 * bg[0] + 0.7152 * bg[1] + 0.0722 * bg[2])
    excess = np.maximum(0.0, lum_arr - lum_bg)

    # Organic alpha ramp for pale blue/white swirl strokes (zero dark noise floor)
    swirl_alpha = np.clip((excess - 9.0) / 168.0, 0.0, 1.0) ** 0.88

    # Decontaminate swirl RGB away from bg=[35,35,35] toward bright icy white-blue
    denom = np.maximum(swirl_alpha, 0.12)[..., None]
    decontam_rgb = bg[None, None, :] + (arr - bg[None, None, :]) / denom
    decontam_rgb = np.clip(decontam_rgb, 0.0, 255.0)
    icy_target = np.array([226.0, 245.0, 255.0], dtype=np.float32)
    icy_mix = np.clip((0.75 - swirl_alpha) / 0.75, 0.0, 1.0)[..., None] * 0.45
    swirl_rgb = decontam_rgb * (1.0 - icy_mix) + icy_target[None, None, :] * icy_mix

    # Decontaminate 1px leaf rim pixels smoothly against dark studio background
    rim_f_g = np.clip((G - R) / 11.0, 0.25, 1.0)
    rim_f_a = np.clip((R - B) / 17.0, 0.25, 1.0)
    rim_f = np.where(green_rim, rim_f_g, np.where(amber_rim, rim_f_a, 0.0))
    rim_rgb = np.clip(bg[None, None, :] + (arr - bg[None, None, :]) / np.maximum(rim_f, 0.30)[..., None], 0.0, 255.0)

    out_rgb = np.where(leaf_core[..., None], arr, np.where(leaf_rim[..., None], rim_rgb, swirl_rgb))
    out_alpha = np.where(leaf_core, 1.0, np.where(leaf_rim, np.maximum(swirl_alpha, rim_f), swirl_alpha))

    # Suppress tiny distant JPEG specks far from vortex center
    rgba = np.dstack([np.clip(out_rgb, 0, 255), np.clip(out_alpha * 255.0, 0, 255)]).astype(np.uint8)
    vortex_raw = Image.fromarray(rgba, "RGBA")

    # Crop tightly around meaningful alpha > 12 and center inside 512x512
    alpha_mask = rgba[..., 3] > 12
    ys, xs = np.where(alpha_mask)
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    cropped = vortex_raw.crop((x0, y0, x1, y1))

    target_box = 476
    scale = min(target_box / float(cropped.width), target_box / float(cropped.height))
    nw = max(1, int(round(cropped.width * scale)))
    nh = max(1, int(round(cropped.height * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    px = (512 - nw) // 2
    py = (512 - nh) // 2
    canvas.paste(resized, (px, py), resized)
    canvas.save(fx_dir / "wind_vortex.png", "PNG")

    # Hand-drawn espresso-inked leaves matching vortex leaves
    _draw_hand_leaf(fx_dir / "wind_leaf_green.png", "#4D7E28", "#6EA33C", "#2E4C18", seed=17)
    _draw_hand_leaf(fx_dir / "wind_leaf_amber.png", "#C87D44", "#E59E5C", "#723D1B", seed=31)
    print("Built wind_vortex.png + wind_leaf_green.png + wind_leaf_amber.png.")


# --------------------------------------------------------------------------- C) Börek Cat Artworks
def _bfs_white_bg_cutout(
    src_path: Path,
    extra_bg_seeds: list[tuple[int, int]] | None = None,
    white_thr: int = 243,
) -> Image.Image:
    """Remove near-white studio background using EXTERIOR BORDER BFS FLOOD-FILL.

    Preserves 100% of Börek's white chest, muzzle, paw, and tail-tip fur while
    feathering 1px along the exterior contour edge to eliminate bright JPEG halos.
    """
    arr = np.array(Image.open(src_path).convert("RGB"))
    # Clear 8px outer scan/border artifacts before border BFS
    arr[:8, :] = 255
    arr[-8:, :] = 255
    arr[:, :8] = 255
    arr[:, -8:] = 255

    h, w, _ = arr.shape
    ch_min = arr.min(axis=2)
    ch_max = arr.max(axis=2)
    near_white = (ch_min >= white_thr) & ((ch_max - ch_min) <= 14)

    bg = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()

    for x in range(w):
        for y in (0, h - 1):
            if near_white[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if near_white[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))

    if extra_bg_seeds:
        for sx, sy in extra_bg_seeds:
            if 0 <= sy < h and 0 <= sx < w and near_white[sy, sx] and not bg[sy, sx]:
                bg[sy, sx] = True
                q.append((sy, sx))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not bg[ny, nx] and near_white[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))

    # 1px exterior-edge feather: identify foreground pixels touching bg
    bg_dilated = (
        np.roll(bg, 1, axis=0)
        | np.roll(bg, -1, axis=0)
        | np.roll(bg, 1, axis=1)
        | np.roll(bg, -1, axis=1)
    )
    ext_edge = (~bg) & bg_dilated

    alpha = np.where(bg, 0.0, 255.0).astype(np.float32)
    lum = (0.2126 * arr[..., 0] + 0.7152 * arr[..., 1] + 0.0722 * arr[..., 2]).astype(np.float32)
    sat = (ch_max - ch_min).astype(np.float32)

    # Soften bright anti-aliased fringe pixels sitting directly on the exterior contour
    fringe = ext_edge & (lum >= 195.0) & (sat <= 24.0)
    ramp = np.clip((250.0 - lum) / 58.0, 0.25, 0.92) * 255.0
    alpha = np.where(fringe, ramp, alpha)

    # Subtle 1px RGB decontamination on semi-transparent exterior fringe pixels
    rgb_f = arr.astype(np.float32)
    fringe_f = fringe & (alpha < 245.0)
    a_norm = np.maximum(alpha / 255.0, 0.35)[..., None]
    unwhite = 255.0 - (255.0 - rgb_f) / a_norm
    rgb_f = np.where(fringe_f[..., None], np.clip(unwhite, 0.0, 255.0), rgb_f)

    rgba = np.dstack([rgb_f, alpha[..., None]]).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def _fit_cat_frame(cutout: Image.Image, target_w: int = 256, target_h: int = 192, bottom_y: int = 190) -> Image.Image:
    """Scale cutout proportionally into 256x192 with bottom-most opaque pixel flush at y = 190."""
    bbox = cutout.getbbox()
    if bbox is None:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    trimmed = cutout.crop(bbox)
    max_w = target_w - 18  # 9px L/R breathing room for MESH motion
    max_h = bottom_y - 14  # headroom above y=0 for breathing MESH motion
    scale = min(max_w / float(trimmed.width), max_h / float(trimmed.height))
    nw = max(1, int(round(trimmed.width * scale)))
    nh = max(1, int(round(trimmed.height * scale)))
    resized = trimmed.resize((nw, nh), Image.Resampling.LANCZOS)

    # Verify exact bottom opaque row inside resized
    r_arr = np.array(resized)
    opaque_rows = np.where(r_arr[..., 3] > 24)[0]
    actual_bot = int(opaque_rows.max()) if len(opaque_rows) > 0 else nh - 1

    frame = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    px = (target_w - nw) // 2
    py = bottom_y - actual_bot
    frame.paste(resized, (px, py), resized)
    return frame


def _cat_mesh_frame(
    base: Image.Image,
    phase: float,
    frame_idx: int,
    mode: str,
    y_anchor: float = 190.0,
) -> Image.Image:
    """Continuous Pillow Image.Transform.MESH deformation with zero scanline gaps."""
    w, h = base.size
    nx, ny = 8, 10
    meshes: list[tuple[tuple[int, int, int, int], tuple[float, ...]]] = []

    def src_pt(gx: float, gy: float) -> tuple[float, float]:
        u = gx / float(w)
        v = gy / float(h)
        t_up = max(0.0, min(1.0, (y_anchor - gy) / (y_anchor - 20.0)))

        if mode == "hungry":
            # Gentle cold shivering + slow hungry breathing anchored at y=190
            breath = math.sin(phase)
            scale_x = 1.0 + breath * 0.022
            scale_y = 1.0 - breath * 0.028
            shiver_pattern = (0.0, 1.5, -1.3, 1.2)[frame_idx % 4]
            sx = (gx - w * 0.5) / scale_x + w * 0.5
            sy = y_anchor - (y_anchor - gy) / scale_y
            sx -= shiver_pattern * (t_up ** 1.15)
            # Subtle tail droop sway on far right
            tail_w = _smoothstep(0.72, 0.94, u) * _smoothstep(0.55, 0.88, v)
            sy -= math.sin(phase) * 2.0 * tail_w
            return (sx, sy)

        # mode == "eating": keep filled "BÖREK" bowl planted (left-bottom) while head bobs & tail wags
        bowl_lock = (1.0 - _smoothstep(0.28, 0.48, u)) * _smoothstep(0.52, 0.72, v)
        free = 1.0 - bowl_lock

        breath = math.sin(phase)
        scale_x = 1.0 + breath * 0.018 * free
        scale_y = 1.0 - breath * 0.024 * free
        sx = (gx - w * 0.55) / scale_x + w * 0.55
        sy = y_anchor - (y_anchor - gy) / scale_y

        # Happy licking head-nod around muzzle/head (u ~ 0.14..0.52, t_up > 0.30)
        head_w = _smoothstep(0.10, 0.25, u) * (1.0 - _smoothstep(0.45, 0.62, u)) * _smoothstep(0.28, 0.55, t_up)
        sy -= math.sin(phase) * 3.2 * head_w
        sx -= math.cos(phase) * 1.4 * head_w

        # Cheerful tail wag on far right (u > 0.72)
        tail_w = _smoothstep(0.70, 0.94, u) * _smoothstep(0.55, 0.86, v)
        sy -= math.sin(phase) * 4.8 * tail_w
        sx -= math.cos(phase) * 2.2 * tail_w
        return (sx, sy)

    for iy in range(ny):
        y0 = int(round(iy * h / float(ny)))
        y1 = int(round((iy + 1) * h / float(ny)))
        for ix in range(nx):
            x0 = int(round(ix * w / float(nx)))
            x1 = int(round((ix + 1) * w / float(nx)))
            nw_x, nw_y = src_pt(float(x0), float(y0))
            sw_x, sw_y = src_pt(float(x0), float(y1))
            se_x, se_y = src_pt(float(x1), float(y1))
            ne_x, ne_y = src_pt(float(x1), float(y0))
            meshes.append(((x0, y0, x1, y1), (nw_x, nw_y, sw_x, sw_y, se_x, se_y, ne_x, ne_y)))

    return base.transform((w, h), Image.Transform.MESH, meshes, resample=Image.Resampling.BILINEAR)


def _extract_bowl(eating_cutout: Image.Image) -> Image.Image:
    """Isolate ONLY the filled 'BÖREK' bowl from the eating cutout cleanly into 256x256."""
    arr = np.array(eating_cutout)
    h, w, _ = arr.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    # Exact bowl geometry measured on eating_cutout (1179x896):
    # - Top rim outer ellipse: center (294, 626), rx=148, ry=44.5 (hugs outer black ink, excludes fur/whiskers above)
    # - Trapezoidal terracotta body (y in 620..738): |x - 294| <= 148 + (y - 620)*0.34
    # - Rubber base ellipse (y >= 695): center (294, 734), rx=202, ry=67
    in_rim = (((xx - 294.0) / 148.0) ** 2 + ((yy - 626.0) / 44.5) ** 2) <= 1.0
    in_body = (yy >= 620.0) & (yy <= 738.0) & (np.abs(xx - 294.0) <= (148.0 + (yy - 620.0) * 0.34))
    in_base = (yy >= 695.0) & ((((xx - 294.0) / 202.0) ** 2 + ((yy - 734.0) / 67.0) ** 2) <= 1.0)
    bowl_env = in_rim | in_body | in_base

    # Exclude floor crumbs outside the bottom rubber base (y > 798 or disconnected tiny blobs)
    masked = arr.copy()
    masked[~bowl_env, 3] = 0

    # Keep only the single largest connected foreground component (drops any stray crumbs/whisker tips)
    fg = masked[..., 3] > 20
    ys_fg, xs_fg = np.where(fg)
    visited = np.zeros((h, w), dtype=bool)
    best_comp: list[tuple[int, int]] = []
    for sy, sx in zip(ys_fg, xs_fg):
        if visited[sy, sx]:
            continue
        q: deque[tuple[int, int]] = deque([(int(sy), int(sx))])
        visited[sy, sx] = True
        comp: list[tuple[int, int]] = []
        while q:
            cy, cx = q.popleft()
            comp.append((cy, cx))
            for ny_i, nx_i in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny_i < h and 0 <= nx_i < w and not visited[ny_i, nx_i] and fg[ny_i, nx_i]:
                    visited[ny_i, nx_i] = True
                    q.append((ny_i, nx_i))
        if len(comp) > len(best_comp):
            best_comp = comp

    keep = np.zeros((h, w), dtype=bool)
    if best_comp:
        by_arr = np.array(best_comp)
        keep[by_arr[:, 0], by_arr[:, 1]] = True
    masked[~keep, 3] = 0

    bowl_img = Image.fromarray(masked, "RGBA")
    bbox = bowl_img.getbbox()
    if bbox is None:
        return Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    trimmed = bowl_img.crop(bbox)
    scale = min(236.0 / float(trimmed.width), 230.0 / float(trimmed.height))
    nw = max(1, int(round(trimmed.width * scale)))
    nh = max(1, int(round(trimmed.height * scale)))
    resized = trimmed.resize((nw, nh), Image.Resampling.LANCZOS)

    out = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    px = (256 - nw) // 2
    py = 250 - nh  # Flush near bottom (y=250)
    out.paste(resized, (px, py), resized)
    return out


def _extract_portrait(hungry_cutout: Image.Image) -> Image.Image:
    """Create a 256x256 RGBA tight headshot portrait crop of Börek's face."""
    # Head + both ears + full cheeks/whiskers + chest sit inside [70..600, 140..655] of 1179x896
    x_off, y_off = 70, 140
    crop = hungry_cutout.crop((x_off, y_off, 600, 655)).copy()
    arr = np.array(crop, dtype=np.float32)
    ch, cw, _ = arr.shape
    yy, xx = np.mgrid[0:ch, 0:cw].astype(np.float32)
    ox = xx + x_off
    oy = yy + y_off

    # Keep BOTH ears (left tip ~89, right tip ~548, y=184) and FULL right cheek (~542) intact,
    # softly fading the rising back/shoulder past x ~ 552..575 so nothing clips against the top edge.
    t_y = np.clip((oy - 260.0) / 340.0, 0.0, 1.0)
    right_cut = 556.0 - 48.0 * (t_y ** 1.4)
    # Near the top-right behind the right ear tip (y < 210), tuck inward slightly to hide shoulder crest
    top_right_tuck = np.clip((210.0 - oy) / 60.0, 0.0, 1.0) * 14.0
    fade_r = np.clip(((right_cut - top_right_tuck) - ox) / 36.0, 0.0, 1.0)
    fade_b = np.clip((608.0 - oy) / 56.0, 0.0, 1.0)
    arr[..., 3] = arr[..., 3] * fade_r * fade_b

    trimmed_img = Image.fromarray(arr.astype(np.uint8), "RGBA")
    bbox = trimmed_img.getbbox()
    if bbox:
        trimmed_img = trimmed_img.crop(bbox)

    scale = min(234.0 / float(trimmed_img.width), 234.0 / float(trimmed_img.height))
    nw = max(1, int(round(trimmed_img.width * scale)))
    nh = max(1, int(round(trimmed_img.height * scale)))
    resized = trimmed_img.resize((nw, nh), Image.Resampling.LANCZOS)

    out = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    px = (256 - nw) // 2
    py = 246 - nh
    out.paste(resized, (px, py), resized)
    return out


def build_cat_artworks() -> None:
    cat_dir = ROOT / "assets/memories/cat"
    por_dir = ROOT / "assets/portraits"
    cat_dir.mkdir(parents=True, exist_ok=True)
    por_dir.mkdir(parents=True, exist_ok=True)

    hungry_cut = _bfs_white_bg_cutout(CAT_HUNGRY_SRC)
    eating_cut = _bfs_white_bg_cutout(CAT_EATING_SRC)
    # Dead cat has one enclosed pure-white triangle trapped between a whisker and the bowl rim around (285, 570)
    dead_cut = _bfs_white_bg_cutout(CAT_DEAD_SRC, extra_bg_seeds=[(285, 570)])

    hungry_base = _fit_cat_frame(hungry_cut, 256, 192, bottom_y=190)
    eating_base = _fit_cat_frame(eating_cut, 256, 192, bottom_y=190)
    dead_base = _fit_cat_frame(dead_cut, 256, 192, bottom_y=190)

    hungry_sheet = Image.new("RGBA", (1024, 192), (0, 0, 0, 0))
    eating_sheet = Image.new("RGBA", (1024, 192), (0, 0, 0, 0))
    for i in range(4):
        phase = (i / 4.0) * math.tau
        hf = _cat_mesh_frame(hungry_base, phase, i, "hungry", y_anchor=190.0)
        ef = _cat_mesh_frame(eating_base, phase, i, "eating", y_anchor=190.0)
        hungry_sheet.paste(hf, (i * 256, 0))
        eating_sheet.paste(ef, (i * 256, 0))

    hungry_sheet.save(cat_dir / "cat_hungry.png", "PNG")
    eating_sheet.save(cat_dir / "cat_eating.png", "PNG")
    dead_base.save(cat_dir / "cat_dead.png", "PNG")

    bowl_img = _extract_bowl(eating_cut)
    bowl_img.save(cat_dir / "bowl.png", "PNG")

    portrait_img = _extract_portrait(hungry_cut)
    portrait_img.save(por_dir / "cat.png", "PNG")
    print("Built cat_hungry, cat_eating, cat_dead, bowl, and portrait cat.png.")


# --------------------------------------------------------------------------- D) 12 Cinematics
def build_cinematics() -> None:
    out_dir = ROOT / "assets/cinematics"
    out_dir.mkdir(parents=True, exist_ok=True)
    for out_name, src_name in CINEMATICS_MAP.items():
        src_path = BRAIN_CINE / src_name
        if not src_path.exists():
            raise FileNotFoundError(f"Missing cinematic source: {src_path}")
        im = Image.open(src_path).convert("RGB")
        fitted = ImageOps.fit(im, (1280, 720), method=Image.Resampling.LANCZOS)
        fitted.save(out_dir / out_name, "PNG")
    print(f"Built {len(CINEMATICS_MAP)} cinematic frames (1280x720).")


def verify_fonts() -> None:
    tr = "ğĞşŞıİöÖçÇüÜ"
    for fname in ("VT323-Regular.ttf", "RubikGlitch-Regular.ttf"):
        fpath = ROOT / "assets/fonts" / fname
        font = ImageFont.truetype(str(fpath), 40)
        notdef = Image.new("L", (64, 64), 0)
        ImageDraw.Draw(notdef).text((8, 8), "\uffff", font=font, fill=255)
        nd_arr = np.array(notdef)
        missing = []
        for ch in tr:
            im = Image.new("L", (64, 64), 0)
            ImageDraw.Draw(im).text((8, 8), ch, font=font, fill=255)
            arr = np.array(im)
            if arr.max() == 0 or np.array_equal(arr, nd_arr):
                missing.append(ch)
        print(f"Font {fname}: OK, missing={missing}")


def main() -> None:
    verify_fonts()
    build_parchment_ui()
    build_wind_fx()
    build_cat_artworks()
    build_cinematics()


if __name__ == "__main__":
    main()
