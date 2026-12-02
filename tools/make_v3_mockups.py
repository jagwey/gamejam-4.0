#!/usr/bin/env python3
"""Generate clean RGBA cutouts of the 3 new hand-drawn team artworks and
build 4 high-resolution (1600x900) v3 concept mockups (Undertale-inspired
intro/UI + Godot 3D/2.5D corridor, memory interiors, and 3 endings + mirror pool).
"""
from __future__ import annotations

import math
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
ATT = Path(r"C:\Users\Osman\.lunax\app\userdata\attachments")

SRC_ONE_WING = ATT / "e27bed92-1580-450d-8f30-777772f2029a-95d77ca5-ff4a-429d-b8bc-5e0b41d5a87e.jpg"
SRC_HEAVEN   = ATT / "e27bed92-1580-450d-8f30-777772f2029a-c74d4a37-a011-4689-a0fb-5271c34ca268.png"
SRC_HELL     = ATT / "e27bed92-1580-450d-8f30-777772f2029a-188f9f6b-b3cc-44f0-a03d-f07bca62452b.png"

OUT_DIR = ROOT / "docs" / "mockups"
CUT_DIR = OUT_DIR / "_cutouts"
OUT_DIR.mkdir(parents=True, exist_ok=True)
CUT_DIR.mkdir(parents=True, exist_ok=True)

W, H = 1600, 900


def load_font(name: str, size: int) -> ImageFont.FreeTypeFont:
    candidates = {
        "serif": [ROOT / "assets/fonts/Lora-Regular.ttf", Path(r"C:\Windows\Fonts\georgia.ttf")],
        "serif_it": [ROOT / "assets/fonts/Lora-Italic.ttf", Path(r"C:\Windows\Fonts\georgiai.ttf")],
        "serif_b": [ROOT / "assets/fonts/Lora-Regular.ttf", Path(r"C:\Windows\Fonts\georgiab.ttf")],
        "sans": [ROOT / "assets/fonts/Nunito-Regular.ttf", Path(r"C:\Windows\Fonts\segoeui.ttf")],
        "mono": [Path(r"C:\Windows\Fonts\consola.ttf"), Path(r"C:\Windows\Fonts\lucon.ttf")],
        "mono_b": [Path(r"C:\Windows\Fonts\consolab.ttf"), Path(r"C:\Windows\Fonts\consola.ttf")],
    }[name]
    for p in candidates:
        if p.exists():
            return ImageFont.truetype(str(p), size)
    return ImageFont.load_default()


# ------------------------------------------------------------------ Cutouts
def flood_bg_mask(rgb: np.ndarray, bg_rgb=(35, 35, 35), tol: float = 18.0) -> np.ndarray:
    """Border flood-fill returning boolean foreground mask (True = keep)."""
    h, w, _ = rgb.shape
    diff = np.sqrt(np.sum((rgb.astype(np.float32) - np.array(bg_rgb, dtype=np.float32)) ** 2, axis=2))
    is_bg_cand = diff <= tol
    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        if is_bg_cand[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if is_bg_cand[h - 1, x] and not visited[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if is_bg_cand[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if is_bg_cand[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and is_bg_cand[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))
    return ~visited


def crop_tight(img: Image.Image, pad: int = 24) -> Image.Image:
    bbox = img.getbbox()
    if not bbox:
        return img
    x0 = max(0, bbox[0] - pad)
    y0 = max(0, bbox[1] - pad)
    x1 = min(img.width, bbox[2] + pad)
    y1 = min(img.height, bbox[3] + pad)
    return img.crop((x0, y0, x1, y1))


def make_vignette_panel(src_path: Path, out_size=(500, 460), target_bg=(8, 9, 15)) -> Image.Image:
    """Keep 100% of original art & glow intact while smoothly feathering outer #232323 edges into target_bg."""
    im = Image.open(src_path).convert("RGB")
    arr = np.array(im, dtype=np.float32)
    h, w, _ = arr.shape
    yy, xx = np.mgrid[0:h, 0:w]
    # Center focus around artwork character center (approx x=0.49, y=0.58)
    nx = (xx - w * 0.49) / (w * 0.48)
    ny = (yy - h * 0.57) / (h * 0.46)
    dist = np.sqrt(nx * nx + ny * ny)
    bg_fade = np.clip((dist - 0.58) / 0.44, 0.0, 1.0)
    bg_fade = bg_fade * bg_fade * (3.0 - 2.0 * bg_fade)

    # Also subtly pull pure corner charcoal (35,35,35) pixels outside center slightly closer to target_bg
    diff_charcoal = np.sqrt(np.sum((arr - 35.0) ** 2, axis=2))
    charcoal_w = np.clip(1.0 - diff_charcoal / 18.0, 0.0, 1.0)
    blend = np.maximum(bg_fade, charcoal_w * 0.85)[:, :, None]

    out = arr * (1.0 - blend) + np.array(target_bg, dtype=np.float32)[None, None, :] * blend
    panel = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGB")
    # Crop a bit off empty top space so character fills panel heroically
    panel = panel.crop((90, 90, w - 90, h - 30))
    panel = panel.resize(out_size, Image.Resampling.LANCZOS)
    return panel


def prepare_cutouts() -> dict[str, Image.Image]:
    cuts: dict[str, Image.Image] = {}

    # 1. One-wing wounded hero
    im1 = Image.open(SRC_ONE_WING).convert("RGB")
    arr1 = np.array(im1)
    fg1 = flood_bg_mask(arr1, (35, 35, 35), tol=20.0)
    alpha1 = Image.fromarray((fg1 * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(2.0))
    rgba1 = im1.convert("RGBA")
    rgba1.putalpha(alpha1)
    rgba1 = crop_tight(rgba1, 20)
    rgba1.save(CUT_DIR / "hero_one_wing_cut.png")
    cuts["one_wing"] = rgba1

    # 2. Heaven luminous glow cutout (luminance distance from #232323)
    im2 = Image.open(SRC_HEAVEN).convert("RGB")
    arr2 = np.array(im2, dtype=np.float32)
    dist2 = np.sqrt(np.sum((arr2 - 35.0) ** 2, axis=2))
    a2 = np.clip((dist2 - 5.0) / 50.0, 0.0, 1.0)
    # Soft glow boost
    rgba2_arr = np.zeros((arr2.shape[0], arr2.shape[1], 4), dtype=np.uint8)
    rgba2_arr[:, :, :3] = np.clip(arr2, 0, 255).astype(np.uint8)
    rgba2_arr[:, :, 3] = np.clip(a2 * 255.0, 0, 255).astype(np.uint8)
    rgba2 = crop_tight(Image.fromarray(rgba2_arr, "RGBA"), 24)
    rgba2.save(CUT_DIR / "ending_heaven_cut.png")
    cuts["heaven"] = rgba2

    # 3. Hell shadow figure (border flood-fill stops at outer glow rim)
    im3 = Image.open(SRC_HELL).convert("RGB")
    arr3 = np.array(im3)
    fg3 = flood_bg_mask(arr3, (35, 35, 35), tol=12.0)
    alpha3 = Image.fromarray((fg3 * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(2.0))
    rgba3 = im3.convert("RGBA")
    rgba3.putalpha(alpha3)
    rgba3 = crop_tight(rgba3, 20)
    rgba3.save(CUT_DIR / "ending_hell_cut.png")
    cuts["hell"] = rgba3

    # Existing sprite helpers
    hero_strip = Image.open(ROOT / "assets/player/hero_idle.png").convert("RGBA")
    cuts["sprite_hero"] = hero_strip.crop((0, 0, 256, 384))
    cuts["sprite_child"] = Image.open(ROOT / "assets/memories/cat/child_idle.png").convert("RGBA").crop((0, 0, 256, 320))
    cuts["sprite_cat"] = Image.open(ROOT / "assets/memories/cat/cat_hungry.png").convert("RGBA").crop((0, 0, 192, 160))
    cuts["sprite_girl"] = Image.open(ROOT / "assets/memories/letter/girl_idle.png").convert("RGBA").crop((0, 0, 256, 384))
    cuts["sprite_teen"] = Image.open(ROOT / "assets/memories/letter/teen_idle.png").convert("RGBA").crop((0, 0, 256, 384))
    cuts["portrait_hero"] = Image.open(ROOT / "assets/portraits/hero.png").convert("RGBA")
    return cuts


# ------------------------------------------------------------------ Drawing helpers
def draw_undertale_box(
    canvas: Image.Image,
    box: tuple[int, int, int, int],
    lines: list[str],
    portrait: Image.Image | None = None,
    hint: str = "[SPACE / TIKLA]",
    font_size: int = 26,
) -> None:
    x0, y0, x1, y1 = box
    draw = ImageDraw.Draw(canvas, "RGBA")
    draw.rectangle((x0 - 4, y0 - 4, x1 + 4, y1 + 4), fill=(255, 255, 255, 245))
    draw.rectangle((x0, y0, x1, y1), fill=(4, 4, 8, 248))

    tx = x0 + 30
    if portrait is not None:
        psize = (y1 - y0) - 28
        px0, py0 = x0 + 18, y0 + 14
        draw.rectangle((px0, py0, px0 + psize, py0 + psize), outline=(255, 255, 255, 90), width=2, fill=(12, 12, 20, 255))
        pr = portrait.resize((psize - 8, psize - 8), Image.Resampling.LANCZOS)
        canvas.alpha_composite(pr, (px0 + 4, py0 + 4))
        tx = px0 + psize + 26

    f_mono = load_font("mono_b", font_size)
    ty = y0 + 24
    for line in lines:
        draw.text((tx, ty), line, font=f_mono, fill=(246, 244, 240, 255))
        ty += int(font_size * 1.42)

    if hint:
        f_hint = load_font("mono", 16)
        hb = draw.textbbox((0, 0), hint, font=f_hint)
        hw = hb[2] - hb[0]
        draw.text((x1 - hw - 22, y1 - 30), hint, font=f_hint, fill=(255, 224, 122, 230))


def draw_sparkle(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int, col=(255, 224, 122)) -> None:
    # Undertale-inspired crisp 4-point save star
    for k, a in ((int(r * 1.9), 45), (int(r * 1.35), 95)):
        draw.ellipse((cx - k, cy - k, cx + k, cy + k), fill=(col[0], col[1], col[2], a))
    pts = [
        (cx, cy - r), (cx + r * 0.28, cy - r * 0.28),
        (cx + r, cy), (cx + r * 0.28, cy + r * 0.28),
        (cx, cy + r), (cx - r * 0.28, cy + r * 0.28),
        (cx - r, cy), (cx - r * 0.28, cy - r * 0.28),
    ]
    draw.polygon(pts, fill=(col[0], col[1], col[2], 255))
    draw.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=(255, 252, 240, 255))


def paste_scaled(canvas: Image.Image, spr: Image.Image, foot_xy: tuple[int, int], target_h: int,
                 shadow: bool = True, tint: tuple[float, float, float] = (1.0, 1.0, 1.0)) -> None:
    sc = target_h / spr.height
    nw = max(1, int(round(spr.width * sc)))
    nh = max(1, int(round(spr.height * sc)))
    resized = spr.resize((nw, nh), Image.Resampling.LANCZOS)
    if tint != (1.0, 1.0, 1.0):
        arr = np.array(resized, dtype=np.float32)
        arr[:, :, 0] = np.clip(arr[:, :, 0] * tint[0], 0, 255)
        arr[:, :, 1] = np.clip(arr[:, :, 1] * tint[1], 0, 255)
        arr[:, :, 2] = np.clip(arr[:, :, 2] * tint[2], 0, 255)
        resized = Image.fromarray(arr.astype(np.uint8), "RGBA")

    fx, fy = foot_xy
    if shadow:
        sh = Image.new("RGBA", (nw + 40, 44), (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        sw = int(nw * 0.56)
        sd.ellipse((nw // 2 + 20 - sw // 2, 10, nw // 2 + 20 + sw // 2, 34), fill=(0, 0, 0, 145))
        sh = sh.filter(ImageFilter.GaussianBlur(5))
        canvas.alpha_composite(sh, (fx - nw // 2 - 20, fy - 22))
    canvas.alpha_composite(resized, (fx - nw // 2, fy - nh))


def add_radial_glow(canvas: Image.Image, center: tuple[int, int], radius: tuple[int, int],
                    color: tuple[int, int, int, int]) -> None:
    rx, ry = radius
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse((center[0] - rx, center[1] - ry, center[0] + rx, center[1] + ry), fill=color)
    layer = layer.filter(ImageFilter.GaussianBlur(max(12, min(rx, ry) // 3)))
    canvas.alpha_composite(layer)


def add_banner(canvas: Image.Image, tag: str, title: str, subtitle: str) -> None:
    draw = ImageDraw.Draw(canvas, "RGBA")
    draw.rectangle((0, 0, W, 56), fill=(6, 7, 14, 232))
    draw.line((0, 56, W, 56), fill=(255, 224, 122, 115), width=2)
    f_tag = load_font("mono_b", 16)
    f_t = load_font("serif_b", 22)
    f_sub = load_font("sans", 16)
    draw.rectangle((22, 12, 174, 42), fill=(255, 214, 110, 240))
    draw.text((34, 19), tag, font=f_tag, fill=(10, 12, 18, 255))
    draw.text((192, 14), title, font=f_t, fill=(248, 244, 236, 255))
    sb = draw.textbbox((0, 0), subtitle, font=f_sub)
    draw.text((W - (sb[2] - sb[0]) - 24, 18), subtitle, font=f_sub, fill=(196, 206, 224, 225))


# ------------------------------------------------------------------ Mockup 1: Undertale Intro + Title
def build_mockup_1(cuts: dict[str, Image.Image]) -> None:
    canvas = Image.new("RGBA", (W, H), (3, 3, 7, 255))
    draw = ImageDraw.Draw(canvas, "RGBA")

    # Left half: Undertale-style opening story panel (pure #000000, crisp panel, monospace typewriter)
    draw.rectangle((0, 56, 796, H), fill=(0, 0, 0, 255))
    f_cap = load_font("mono_b", 17)
    draw.text((54, 82), "AŞAMA A · UNDERTALE TARZI HİKÂYE AÇILIŞI (TOPLAM ~3.5 SN)", font=f_cap, fill=(140, 180, 225, 220))

    # Centered crisp white-framed story illustration panel (using Team Art 1 toned dramatically)
    px0, py0, pw, ph = 128, 128, 540, 340
    draw.rectangle((px0 - 4, py0 - 4, px0 + pw + 4, py0 + ph + 4), fill=(255, 255, 255, 250))
    panel_art = make_vignette_panel(SRC_ONE_WING, (pw, ph), (10, 8, 10))
    # Subtle Undertale sepia-slate contrast grading for prologue myth feel
    panel_art = ImageEnhance.Color(panel_art).enhance(0.62)
    panel_art = ImageEnhance.Contrast(panel_art).enhance(1.18)
    canvas.paste(panel_art, (px0, py0))

    # Crisp centered Undertale narration directly on black
    f_mono = load_font("mono_b", 26)
    lines = [
        "* Bir uğultu diner...",
        "* Geriye ne bir isim kalır,",
        "  ne bir ağırlık.",
        "* Yalnızca karanlıkta kıpırdayan",
        "  ince bir esinti.",
    ]
    ty = 524
    for ln in lines:
        draw.text((134, ty), ln, font=f_mono, fill=(246, 244, 240, 255))
        ty += 46

    draw.text((134, 796), "[SPACE / ENTER / TIKLA] Anında geç  —  Artık asla siyah ekranda beklemez", font=load_font("mono", 16), fill=(255, 222, 120, 220))

    # Divider
    draw.line((798, 70, 798, H - 20), fill=(255, 255, 255, 65), width=2)

    # Right half: Stark Undertale Minimal Title Screen with Team Art 1 hero centerpiece
    draw.rectangle((800, 56, W, H), fill=(5, 6, 12, 255))
    add_radial_glow(canvas, (1200, 445), (270, 260), (95, 145, 210, 55))
    add_radial_glow(canvas, (1200, 620), (220, 48), (140, 185, 240, 36))

    draw.text((846, 82), "AŞAMA B · ANINDA AÇILAN MİNİMAL BAŞLIK EKRANI", font=f_cap, fill=(140, 180, 225, 220))

    f_title = load_font("serif_b", 82)
    t_str = "E S İ N T İ"
    tb = draw.textbbox((0, 0), t_str, font=f_title)
    draw.text((1200 - (tb[2] - tb[0]) // 2, 126), t_str, font=f_title, fill=(248, 244, 236, 255))

    sub_str = "Kanatlarını seçimlerin örer."
    f_sub = load_font("serif_it", 24)
    sb = draw.textbbox((0, 0), sub_str, font=f_sub)
    draw.text((1200 - (sb[2] - sb[0]) // 2, 222), sub_str, font=f_sub, fill=(195, 206, 224, 220))

    # Team Art 1 hero centerpiece floating softly on right stage
    hero1 = cuts["one_wing"]
    sc = 390.0 / hero1.height
    h_res = hero1.resize((int(hero1.width * sc), 390), Image.Resampling.LANCZOS)
    canvas.alpha_composite(h_res, (1200 - h_res.width // 2 - 20, 272))

    # Subtle drifting golden/blue breeze specks
    rng = np.random.default_rng(7)
    for _ in range(36):
        mx = int(rng.integers(830, 1560))
        my = int(rng.integers(140, 740))
        mr = int(rng.integers(1, 3))
        col = (255, 222, 130, int(rng.integers(70, 175))) if rng.random() > 0.4 else (165, 210, 250, int(rng.integers(70, 160)))
        draw.ellipse((mx - mr, my - mr, mx + mr, my + mr), fill=col)

    # Undertale-clean horizontal menu bar
    menu_y = 708
    draw.rectangle((875, menu_y, 1525, menu_y + 74), fill=(3, 4, 8, 245), outline=(255, 255, 255, 230), width=3)
    f_menu = load_font("mono_b", 26)
    items = [("♦ BAŞLA", True), ("AYARLAR", False), ("EKİP", False), ("ÇIKIŞ", False)]
    ix = 918
    for label, active in items:
        col = (255, 222, 118, 255) if active else (238, 236, 232, 220)
        draw.text((ix, menu_y + 22), label, font=f_menu, fill=col)
        ib = draw.textbbox((0, 0), label, font=f_menu)
        ix += (ib[2] - ib[0]) + 46

    hint_str = "WASD: Yürü  ·  E: Etkileşim  ·  Sol Tık / F: Esinti"
    hb = draw.textbbox((0, 0), hint_str, font=load_font("mono", 16))
    draw.text((1200 - (hb[2] - hb[0]) // 2, 814), hint_str, font=load_font("mono", 16), fill=(180, 185, 200, 180))

    add_banner(canvas, "TASARIM 1 / 4", "Undertale Tarzı Açılış & Tek Kanatlı Başlık Ekranı", "Mevcut 25 sn siyah kilit yerine anında menü + 3.5 sn hikâye")
    canvas.convert("RGB").save(OUT_DIR / "01_undertale_giris_ve_menu.png")


# ------------------------------------------------------------------ Mockup 2: 3D / 2.5D Corridor
def build_mockup_2(cuts: dict[str, Image.Image]) -> None:
    canvas = Image.new("RGBA", (W, H), (5, 6, 13, 255))
    draw = ImageDraw.Draw(canvas, "RGBA")

    vx, vy = 800, 315  # 3D 1-point vanishing point

    # Deep misty sky/void gradient behind arches
    for y in range(56, H):
        t = (y - 56) / (H - 56)
        r = int(8 + 14 * math.sin(t * math.pi * 0.6))
        g = int(10 + 16 * math.sin(t * math.pi * 0.6))
        b = int(20 + 26 * math.sin(t * math.pi * 0.6))
        draw.line((0, y, W, y), fill=(r, g, b, 255))

    # 3D perspective floor plane (y from vy+25 down to H)
    floor_top_y = 355
    draw.polygon([(vx - 90, floor_top_y), (vx + 90, floor_top_y), (1680, H), (-80, H)], fill=(12, 13, 24, 255))

    # 3D stone tile perspective lines
    for k in range(-9, 10):
        bx = vx + k * 195
        tx = vx + int(k * 20)
        draw.line((tx, floor_top_y, bx, H), fill=(48, 54, 82, 95), width=2)
    for row in range(1, 14):
        z = (row / 14.0) ** 2.1
        ry = int(floor_top_y + z * (H - floor_top_y))
        hw = int(90 + z * 820)
        alpha = int(35 + z * 85)
        draw.line((vx - hw, ry, vx + hw, ry), fill=(58, 65, 98, alpha), width=2)

    # Central vanishing glow (far light / MirrorPool distant hint)
    add_radial_glow(canvas, (vx, 330), (140, 120), (130, 165, 230, 70))

    # Receding 3D stone arches & illuminated side walls
    depths = [0.16, 0.28, 0.45, 0.68, 0.96]
    for i, d in enumerate(depths):
        hw = int(95 + d * 735)
        top_y = int(vy - 45 - d * 245)
        bot_y = int(floor_top_y + d * (H - floor_top_y))
        pw = max(6, int(14 + d * 36))
        tone = int(18 + (1.0 - d) * 14)
        col = (tone, tone + 2, tone + 12, 235)
        # Left & Right 3D stone pillars
        draw.rectangle((vx - hw - pw, top_y, vx - hw, bot_y), fill=col, outline=(70, 76, 110, 110), width=1)
        draw.rectangle((vx + hw, top_y, vx + hw + pw, bot_y), fill=col, outline=(70, 76, 110, 110), width=1)
        # Overhead beam
        draw.rectangle((vx - hw - pw, top_y - pw // 2, vx + hw + pw, top_y + pw // 3), fill=(tone - 4, tone - 2, tone + 8, 220))

    # Left foreground 3D Arched Door 1 (Amber warmth spilling volumetric beam across floor!)
    dl_poly = [(150, 210), (355, 255), (355, 655), (150, 750)]
    draw.polygon(dl_poly, fill=(58, 38, 24, 255), outline=(255, 195, 110, 210), width=4)
    # Warm doorway slit spilling onto 3D floor
    draw.polygon([(275, 240), (350, 256), (350, 655), (275, 690)], fill=(255, 198, 115, 220))
    # Volumetric diagonal floor light beam from Door 1
    beam_l = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd_l = ImageDraw.Draw(beam_l)
    bd_l.polygon([(350, 256), (920, 675), (710, 785), (350, 655)], fill=(255, 185, 92, 56))
    beam_l = beam_l.filter(ImageFilter.GaussianBlur(14))
    canvas.alpha_composite(beam_l)
    add_radial_glow(canvas, (300, 470), (140, 230), (255, 180, 88, 70))

    # Right mid-ground 3D Arched Door 2 (Cold icy blue beam)
    dr_poly = [(1110, 290), (1235, 268), (1235, 595), (1110, 540)]
    draw.polygon(dr_poly, fill=(28, 42, 62, 255), outline=(135, 190, 255, 190), width=3)
    draw.polygon([(1112, 292), (1160, 282), (1160, 560), (1112, 540)], fill=(140, 200, 255, 190))
    beam_r = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd_r = ImageDraw.Draw(beam_r)
    bd_r.polygon([(1112, 292), (835, 515), (960, 585), (1112, 540)], fill=(130, 192, 255, 42))
    beam_r = beam_r.filter(ImageFilter.GaussianBlur(12))
    canvas.alpha_composite(beam_r)

    # Door labels floating cleanly
    draw.text((156, 174), "I · SEKİZ YAŞ", font=load_font("serif_b", 24), fill=(255, 214, 132, 245))
    draw.text((1095, 234), "II · ON YEDİ YAŞ", font=load_font("serif_b", 19), fill=(165, 210, 255, 225))
    draw_sparkle(draw, 358, 465, 18, (255, 222, 122))

    # Ground puddle reflection + Chibi protagonist standing in 3D space with floor contact shadow & warm rim tint
    add_radial_glow(canvas, (645, 705), (95, 26), (255, 190, 100, 40))
    paste_scaled(canvas, cuts["sprite_hero"], (645, 705), target_h=270, shadow=True, tint=(1.04, 0.99, 0.94))

    # Golden wisp orb trailing behind protagonist
    add_radial_glow(canvas, (555, 540), (34, 34), (255, 216, 105, 130))
    draw.ellipse((545, 530, 565, 550), fill=(255, 245, 200, 255))

    # Crisp minimal top-right Feather HUD (custom vector diamonds so font never misses glyphs!)
    draw.rectangle((1248, 76, 1568, 128), fill=(5, 6, 12, 238), outline=(255, 255, 255, 200), width=2)
    draw.text((1268, 91), "TÜYLER:", font=load_font("mono_b", 20), fill=(246, 242, 234, 255))
    draw.polygon([(1372, 92), (1382, 102), (1372, 112), (1362, 102)], fill=(255, 218, 108, 255))
    draw.text((1392, 91), "2", font=load_font("mono_b", 20), fill=(255, 224, 122, 255))
    draw.polygon([(1446, 92), (1456, 102), (1446, 112), (1436, 102)], fill=(120, 92, 165, 235), outline=(210, 190, 240, 230))
    draw.text((1466, 91), "1", font=load_font("mono_b", 20), fill=(200, 190, 220, 240))

    # Crisp Undertale-style dialogue box at bottom
    draw_undertale_box(
        canvas,
        (170, 718, 1430, 872),
        [
            "* Bu kapının ardında hâlâ o akşamın kokusu var...",
            "  İçeri girip yarım bıraktığın şeye bakacak mısın?",
        ],
        portrait=cuts["portrait_hero"],
        hint="[E] Kapıyı Arala   ·   [WASD] 3D İlerle",
        font_size=24,
    )

    add_banner(canvas, "TASARIM 2 / 4", "3D / 2.5D Anılar Koridoru (Godot Node3D + El Çizimi)", "3D derinlik, kapılardan taşan volumetrik ışık ve Undertale kutusu")
    canvas.convert("RGB").save(OUT_DIR / "02_3d_25d_anilar_koridoru.png")


# ------------------------------------------------------------------ Mockup 3: 3D/2.5D Inside Memory Doors
def draw_memory_room_panel(
    canvas: Image.Image,
    rect: tuple[int, int, int, int],
    bg_path: Path,
    title: str,
    floor_tint: tuple[int, int, int],
    light_col: tuple[int, int, int, int],
    light_poly: list[tuple[int, int]],
    props_fg: list[tuple[int, int, int, int]],
    actors: list[tuple[Image.Image, tuple[int, int], int, tuple[float, float, float]]],
    sparkles: list[tuple[int, int, str]],
) -> None:
    x0, y0, x1, y1 = rect
    pw, ph = x1 - x0, y1 - y0
    panel = Image.new("RGBA", (pw, ph), (12, 12, 18, 255))
    pd = ImageDraw.Draw(panel, "RGBA")

    # Background wall / street in upper 66%
    bg = Image.open(bg_path).convert("RGBA").resize((pw, ph), Image.Resampling.LANCZOS)
    bg = ImageEnhance.Brightness(bg).enhance(0.84)
    panel.alpha_composite(bg)

    # Simulated true 3D lower ground plane with smooth feathered horizon transition
    horizon_y = int(ph * 0.56)
    fade_h = 36
    for y in range(horizon_y, ph):
        t = (y - horizon_y) / max(1, ph - horizon_y)
        edge_ramp = min(1.0, (y - horizon_y) / fade_h)
        r = int(floor_tint[0] * (0.62 + 0.38 * t))
        g = int(floor_tint[1] * (0.62 + 0.38 * t))
        b = int(floor_tint[2] * (0.62 + 0.38 * t))
        a = int((85 + 110 * (t ** 0.85)) * edge_ramp)
        pd.line((0, y, pw, y), fill=(r, g, b, a))

    # Perspective floor lines
    for k in range(-5, 6):
        pd.line((pw // 2 + k * 28, horizon_y + fade_h, pw // 2 + k * 145, ph), fill=(255, 255, 255, 22), width=1)

    # Volumetric window/sunlight shaft
    beam = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    bd = ImageDraw.Draw(beam)
    bd.polygon(light_poly, fill=light_col)
    beam = beam.filter(ImageFilter.GaussianBlur(16))
    panel.alpha_composite(beam)

    # Sort & paste depth-scaled actors + ground contact shadows
    for spr, foot, th, tint in actors:
        paste_scaled(panel, spr, foot, target_h=th, shadow=True, tint=tint)

    # Foreground 3D silhouette occlusion layer (characters walk BEHIND foreground desks / curbs!)
    for rx0, ry0, rx1, ry1 in props_fg:
        pd.rectangle((rx0, ry0, rx1, ry1), fill=(18, 16, 22, 232), outline=(65, 58, 55, 190), width=2)
        pd.rectangle((rx0 + 6, ry0 + 6, rx1 - 6, ry0 + 18), fill=(48, 42, 46, 210))

    # Undertale-inspired crisp sparkle clues instead of blurry circles
    f_lbl = load_font("mono_b", 15)
    for sx, sy, label in sparkles:
        draw_sparkle(pd, sx, sy, 13, (255, 224, 122))
        lb = pd.textbbox((0, 0), label, font=f_lbl)
        lw = lb[2] - lb[0]
        pd.rectangle((sx - lw // 2 - 10, sy - 42, sx + lw // 2 + 10, sy - 16), fill=(4, 4, 8, 235), outline=(255, 255, 255, 210), width=2)
        pd.text((sx - lw // 2, sy - 37), label, font=f_lbl, fill=(255, 226, 128, 255))

    # Header pill inside frame (auto-sized width so long Turkish titles never overflow)
    f_hdr = load_font("mono_b", 17)
    hb = pd.textbbox((0, 0), title, font=f_hdr)
    hw = (hb[2] - hb[0]) + 28
    pd.rectangle((14, 14, 14 + hw, 48), fill=(4, 4, 8, 228), outline=(255, 255, 255, 195), width=2)
    pd.text((28, 21), title, font=f_hdr, fill=(246, 242, 234, 255))

    # Crisp frame & composite onto main canvas
    pd.rectangle((0, 0, pw - 1, ph - 1), outline=(255, 255, 255, 190), width=2)
    canvas.alpha_composite(panel, (x0, y0))


def build_mockup_3(cuts: dict[str, Image.Image]) -> None:
    canvas = Image.new("RGBA", (W, H), (6, 7, 13, 255))

    # Left panel: Anı I — Street with depth-scaled hero, child, cat, sunlight & foreground occlusion
    draw_memory_room_panel(
        canvas,
        (24, 72, 788, 650),
        ROOT / "assets/memories/cat/bg.png",
        "ANI I · MAHALLE SOKAĞI (3D DERİNLİK)",
        (48, 36, 30),
        (255, 188, 108, 65),
        [(540, 40), (764, 180), (490, 578), (220, 578)],
        props_fg=[(18, 495, 165, 578)],
        actors=[
            (cuts["sprite_child"], (320, 385), 145, (1.02, 0.96, 0.90)),  # far = smaller!
            (cuts["sprite_cat"], (590, 455), 88, (1.0, 0.96, 0.90)),      # mid
            (cuts["sprite_hero"], (210, 510), 215, (1.05, 0.98, 0.92)),   # near = larger + shadow!
        ],
        sparkles=[
            (110, 452, "[E] Eski Kırmızı Top"),
            (590, 345, "[E] Aç Kediye Yaklaş"),
        ],
    )

    # Right panel: Anı II — Classroom with hero standing BETWEEN background & foreground 3D desk!
    draw_memory_room_panel(
        canvas,
        (812, 72, 1576, 650),
        ROOT / "assets/memories/letter/bg.png",
        "ANI II · LİSE SINIFI (ÖN-ARKA KATMAN)",
        (36, 48, 62),
        (145, 198, 255, 58),
        [(20, 60), (190, 30), (500, 578), (150, 578)],
        props_fg=[(200, 470, 535, 576)],  # foreground 3D desk partially overlapping player's shins!
        actors=[
            (cuts["sprite_girl"], (480, 390), 155, (0.94, 0.97, 1.05)),
            (cuts["sprite_teen"], (285, 420), 168, (0.94, 0.97, 1.05)),
            (cuts["sprite_hero"], (365, 505), 215, (0.95, 0.98, 1.06)),  # behind foreground desk!
        ],
        sparkles=[
            (120, 325, "[E] Yağmurlu Pencere"),
            (480, 212, "[E] Mektuba Yaklaş"),
        ],
    )

    # Bottom shared explanation + Undertale dialogue box
    draw = ImageDraw.Draw(canvas, "RGBA")
    draw.text((34, 668), "FARK: Karakterler düz resmin üstünde kayan sticker değil — 3D Z-ekseninde büyüyüp küçülür, eşyaların arkasından yürür, gerçek yer gölgesi düşer.",
              font=load_font("sans", 18), fill=(255, 224, 128, 240))

    draw_undertale_box(
        canvas,
        (170, 704, 1430, 868),
        [
            "* Herkesin ortasında kâğıdı yırttığım o saniye...",
            "  [E] Mektubu birleştir      [SPACE] Susup seyirci kal",
        ],
        portrait=cuts["portrait_hero"],
        hint="SEÇİM ANI  ·  4.5 sn",
        font_size=24,
    )

    add_banner(canvas, "TASARIM 3 / 4", "Kapıların İçi — 3D Zemin, Ön-Arka Katman & Net İpuçları", "Artık sıranın/saksının arkasından geçilir; Z ekseninde derinlik ölçeklenir")
    canvas.convert("RGB").save(OUT_DIR / "03_3d_25d_kapi_ici_odalar.png")


# ------------------------------------------------------------------ Mockup 4: 3 Endings + 3D Mirror Pool
def build_mockup_4(cuts: dict[str, Image.Image]) -> None:
    canvas = Image.new("RGBA", (W, H), (5, 6, 12, 255))
    draw = ImageDraw.Draw(canvas, "RGBA")

    cards = [
        ("CENNET (Sarı > Siyah)", SRC_HEAVEN, (165, 232, 255),
         "\"Önemli olan günahların değil;\nonlardan vazgeçip doğru yolu bulabilmektir.\""),
        ("HİÇLİK / TEK KANAT (Eşit)", SRC_ONE_WING, (226, 226, 234),
         "\"Ne yükselecek kadar hafif,\nne düşecek kadar ağır...\""),
        ("CEHENNEM (Siyah > Sarı)", SRC_HELL, (240, 142, 138),
         "\"Vazgeçmediğin her günah,\nseni aşağı çeken bir düğüm oldu.\""),
    ]

    cw, ch = 492, 470
    gap = 34
    start_x = (W - (3 * cw + 2 * gap)) // 2
    for idx, (label, src, col, quote) in enumerate(cards):
        cx0 = start_x + idx * (cw + gap)
        cy0 = 76
        panel = make_vignette_panel(src, (cw, ch), (8, 9, 15))
        canvas.paste(panel, (cx0, cy0))
        draw.rectangle((cx0, cy0, cx0 + cw, cy0 + ch), outline=(255, 255, 255, 195), width=2)
        draw.rectangle((cx0 + 14, cy0 + 12, cx0 + cw - 14, cy0 + 44), fill=(4, 4, 8, 210), outline=(col[0], col[1], col[2], 140), width=1)
        draw.text((cx0 + 26, cy0 + 18), label, font=load_font("mono_b", 16), fill=(col[0], col[1], col[2], 255))
        # Quote positioned in empty upper dark area above hero's head (NEVER overlapping face!)
        f_q = load_font("serif_it", 19)
        y_q = cy0 + 58
        for qline in quote.split("\n"):
            qb = draw.textbbox((0, 0), qline, font=f_q)
            draw.text((cx0 + cw // 2 - (qb[2] - qb[0]) // 2, y_q), qline, font=f_q, fill=(244, 240, 235, 245))
            y_q += 26

    # Bottom section: 3D Ayna Gölü (MirrorPool) dynamically reflecting the player's current fate!
    px0, py0, px1, py1 = 28, 566, W - 28, 876
    draw.rectangle((px0, py0, px1, py1), fill=(7, 9, 18, 255), outline=(255, 255, 255, 185), width=2)
    draw.text((px0 + 22, py0 + 14), "3D AYNA GÖLÜ (MirrorPool) — Seçimlerin Suda Gerçek Yansımanı Gösterir (3 Çizim Dinamik Kullanılır)",
              font=load_font("mono_b", 17), fill=(255, 224, 122, 240))

    # Draw 3 miniature dark water reflections side by side inside the mirror pool banner
    water_y = py0 + 132
    draw.rectangle((px0 + 12, water_y, px1 - 12, py1 - 12), fill=(5, 8, 17, 255))
    draw.line((px0 + 12, water_y, px1 - 12, water_y), fill=(150, 185, 235, 160), width=2)
    # Water ripple lines
    for ry in range(water_y + 12, py1 - 16, 16):
        draw.line((px0 + 24, ry, px1 - 24, ry), fill=(115, 145, 200, 40), width=1)

    ref_specs = [
        ("Suda Cennet Yansıması", cuts["heaven"], 300, (175, 240, 255)),
        ("Suda Tek Kanat Yansıması", cuts["one_wing"], 800, (215, 220, 235)),
        ("Suda Gölge Bağ Yansıması", cuts["hell"], 1300, (210, 160, 175)),
    ]
    f_rl = load_font("mono", 15)
    for r_lbl, spr, cx, col in ref_specs:
        paste_scaled(canvas, cuts["sprite_hero"], (cx, water_y + 2), target_h=86, shadow=True)
        # Flipped cutout centered right below hero's feet in the dark mirror water
        sc = 112.0 / spr.height
        rw, rh = max(1, int(spr.width * sc)), 112
        flipped = spr.resize((rw, rh), Image.Resampling.LANCZOS).transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        farr = np.array(flipped, dtype=np.float32)
        farr[:, :, 3] *= 0.62
        # Horizontal water wave displacement
        for row_i in range(rh):
            shift = int(round(math.sin(row_i * 0.35) * 4.0))
            if shift != 0:
                farr[row_i] = np.roll(farr[row_i], shift, axis=0)
        flipped = Image.fromarray(np.clip(farr, 0, 255).astype(np.uint8), "RGBA")
        canvas.alpha_composite(flipped, (cx - rw // 2, water_y + 6))
        rb = draw.textbbox((0, 0), r_lbl, font=f_rl)
        draw.text((cx - (rb[2] - rb[0]) // 2, py1 - 36), r_lbl, font=f_rl, fill=(col[0], col[1], col[2], 235))

    add_banner(canvas, "TASARIM 4 / 4", "3 Ekip Çizimiyle 3 Final & Dinamik 3D Ayna Gölü", "Cennet · Tek Kanat (Hiçlik) · Cehennem — görsellerin sıfır bozulmayla oyuna oturması")
    canvas.convert("RGB").save(OUT_DIR / "04_uc_final_ve_ayna_golu.png")


def write_html_board() -> None:
    html = """<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<title>Esinti v3 — Örnek Tasarım Panosu</title>
<style>
  body { margin:0; padding:32px; background:#07080f; color:#ede9df; font-family:system-ui,sans-serif; }
  h1 { margin:0 0 8px; font-size:28px; color:#ffe07a; }
  p { margin:0 0 28px; color:#b7bfcf; }
  .card { margin-bottom:36px; background:#0d0f1a; border:1px solid #353b54; border-radius:10px; padding:16px; }
  .card h2 { margin:0 0 10px; font-size:18px; color:#f4efe4; }
  img { width:100%; max-width:1520px; height:auto; display:block; border-radius:6px; border:1px solid #ffffff30; }
</style>
</head>
<body>
  <h1>Esinti — Yeniden Tasarım Örnekleri (Undertale Açılış + 3D/2.5D Dünya)</h1>
  <p>3 yeni ekip çiziminizin (Tek Kanat, Çift Kanat Cennet, Gölge Bağlı Cehennem) başlık ekranı, açılış, 3D Ayna Gölü ve 3 finale yerleşimi.</p>
  <div class="card"><h2>1. Undertale Tarzı Açılış (3.5 sn) & Başlık Ekranı</h2><img src="01_undertale_giris_ve_menu.png"></div>
  <div class="card"><h2>2. Godot 3D / 2.5D Anılar Koridoru + Undertale Diyalog Kutusu</h2><img src="02_3d_25d_anilar_koridoru.png"></div>
  <div class="card"><h2>3. Kapıların İçi — 3D Zemin Derinliği, Ön-Arka Katman & Parıltı İpuçları</h2><img src="03_3d_25d_kapi_ici_odalar.png"></div>
  <div class="card"><h2>4. 3 Ekip Çizimiyle 3 Final & Dinamik 3D Ayna Gölü</h2><img src="04_uc_final_ve_ayna_golu.png"></div>
</body>
</html>
"""
    (OUT_DIR / "tasarim_panosu.html").write_text(html, encoding="utf-8")


def main() -> None:
    cuts = prepare_cutouts()
    build_mockup_1(cuts)
    build_mockup_2(cuts)
    build_mockup_3(cuts)
    build_mockup_4(cuts)
    write_html_board()
    print("MOCKUPS OK:", sorted(p.name for p in OUT_DIR.glob("*.png")))


if __name__ == "__main__":
    main()
