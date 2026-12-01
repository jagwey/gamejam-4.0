"""Esinti v2.0 — Zero-Quota Style-Matched Art Pipeline (Polished Iteration 2).
Synthesizes and upgrades all non-chibi / placeholder assets to match the exact
thin dark-brown (#3A2B24) ink lineart and muted cel-shaded aesthetic of
assets/style/hero_master.jpg and the v3 assets.
"""
import math
import os
import shutil
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INK = (58, 43, 36, 255)          # #3A2B24 hero_master ink


def p(*parts: str) -> str:
    return os.path.join(ROOT, *parts)


def save_rgba(im: Image.Image, *parts: str) -> None:
    out = p(*parts)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    im.save(out)
    print(f"SAVED {os.path.join(*parts)}: {im.size}")


def draw_soft_glow(canvas: Image.Image, center: tuple, radius: float, color: tuple) -> None:
    w, h = canvas.size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dist = np.sqrt((xx - center[0]) ** 2 + (yy - center[1]) ** 2) / max(radius, 1.0)
    falloff = np.exp(-2.6 * (dist ** 1.6)) * (dist < 1.3)
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[..., 0] = color[0]
    rgba[..., 1] = color[1]
    rgba[..., 2] = color[2]
    rgba[..., 3] = np.clip(falloff * color[3], 0, 255).astype(np.uint8)
    canvas.alpha_composite(Image.fromarray(rgba, "RGBA"))


def build_hero_attack() -> None:
    """4x 384x384 strip using real hero_master_cut.png emitting a calm golden-ice breeze pulse."""
    hero = Image.open(p("assets", "style", "hero_master_cut.png")).convert("RGBA")
    bb = hero.getbbox()
    if bb:
        hero = hero.crop(bb)
    fw, fh = 384, 384
    scale = (fh - 46) / hero.height
    hw, hh = round(hero.width * scale), round(hero.height * scale)
    hero_rs = hero.resize((hw, hh), Image.LANCZOS)

    strip = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
    offsets = [(0, 0), (5, -3), (10, -5), (4, -2)]
    radii = [42.0, 95.0, 148.0, 178.0]
    alphas = [140, 220, 200, 110]

    for i in range(4):
        frame = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        dx, dy = offsets[i]
        hx = (fw - hw) // 2 - 18 + dx
        hy = fh - 10 - hh + dy

        glow_layer = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        origin = (hx + hw * 0.72, hy + hh * 0.48)
        draw_soft_glow(glow_layer, origin, radii[i], (169, 199, 232, int(alphas[i] * 0.65)))
        draw_soft_glow(glow_layer, origin, radii[i] * 0.7, (246, 217, 139, alphas[i]))
        frame.alpha_composite(glow_layer)
        frame.alpha_composite(hero_rs, (hx, hy))

        fx_layer = Image.new("RGBA", (fw * 2, fh * 2), (0, 0, 0, 0))
        d = ImageDraw.Draw(fx_layer)
        ox, oy = origin[0] * 2, origin[1] * 2
        r = radii[i] * 2.0
        a = alphas[i]
        arc_box = [ox - r * 0.85, oy - r * 0.85, ox + r * 0.85, oy + r * 0.85]
        d.arc(arc_box, start=-58, end=52, fill=(248, 225, 160, a), width=12 if i < 3 else 7)
        d.arc([ox - r * 0.68, oy - r * 0.68, ox + r * 0.68, oy + r * 0.68],
              start=-48, end=42, fill=(180, 214, 244, int(a * 0.85)), width=7)
        for k in range(5):
            ang = math.radians(-38 + k * 19 + i * 6)
            mx = ox + math.cos(ang) * (r * (0.72 + (k % 2) * 0.16))
            my = oy + math.sin(ang) * (r * (0.72 + (k % 2) * 0.16))
            mr = 7 - i
            d.ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=(255, 240, 190, a))
        frame.alpha_composite(fx_layer.resize((fw, fh), Image.LANCZOS))
        strip.alpha_composite(frame, (i * fw, 0))

    save_rgba(strip, "assets", "player", "hero_attack.png")


def build_wings_open() -> None:
    """4x 768x512 strip extracting the real outer wing from archangel_idle.png cleanly (no robe bits)."""
    angel = Image.open(p("assets", "npc", "archangel_idle.png")).convert("RGBA")
    f0 = angel.crop((0, 0, angel.width // 4, angel.height))
    arr = np.array(f0)
    h, w = arr.shape[:2]

    # Strict wing boundary excluding robe hem (x < 108 below y=450, x < 100 above y=450)
    # and excluding top-right ear area; then keep largest connected region via flood/row filter
    yy, xx = np.mgrid[0:h, 0:w]
    wing_mask = (xx < 112) & (yy >= 325) & (yy <= 690)
    # Trim inner-lower corner where robe sleeve/hem overlaps (diagonal boundary from (96,430) to (68,690))
    slope_bound = 110.0 - np.maximum(0.0, (yy - 430.0)) * 0.14
    wing_mask &= (xx < slope_bound) & ~((xx > 92) & (yy < 368))

    wing_arr = np.zeros_like(arr)
    wing_arr[wing_mask] = arr[wing_mask]
    raw_wing = Image.fromarray(wing_arr, "RGBA")
    bb = raw_wing.getbbox()
    raw_wing = raw_wing.crop(bb)

    # Smooth organic feather shoulder cap at top-right so cut looks like a curved wing arch
    cw, ch = raw_wing.size
    canvas_w, canvas_h = cw + 32, ch + 28
    clean_left = Image.new("RGBA", (canvas_w, canvas_h), (0, 0, 0, 0))
    d = ImageDraw.Draw(clean_left)
    # Cream wing base bridge rounding the top-inner shoulder cleanly
    bridge = [
        (cw - 24, 18), (cw + 18, 52), (cw + 20, 150),
        (cw + 4, 245), (cw - 22, 230), (cw - 32, 62),
    ]
    d.polygon(bridge, fill=(242, 228, 191, 255))
    d.line([(cw - 26, 20), (cw + 18, 52), (cw + 20, 150), (cw + 4, 245)], fill=INK, width=4)
    clean_left.alpha_composite(raw_wing, (0, 12))
    # Gentle inner fade so root tucks softly behind hero's back
    cl_arr = np.array(clean_left).astype(np.float32)
    fade_w = 24
    cl_arr[:, -fade_w:, 3] *= np.linspace(1.0, 0.25, fade_w)[None, :]
    left_wing = Image.fromarray(cl_arr.astype(np.uint8), "RGBA")
    right_wing = ImageOps.mirror(left_wing)

    fw, fh = 768, 512
    strip = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
    poses = [
        (0.46, 0.86, -15.0, 4, 24),
        (0.68, 0.94, -5.0, 12, 12),
        (0.88, 1.00, 5.0, 22, 4),
        (1.04, 1.04, 12.0, 28, -4),
    ]
    base_scale = 385.0 / left_wing.height
    for i, (sx, sy, deg, gap, y_off) in enumerate(poses):
        frame = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        nw = max(8, round(left_wing.width * base_scale * sx))
        nh = max(8, round(left_wing.height * base_scale * sy))
        lw = left_wing.resize((nw, nh), Image.LANCZOS).rotate(-deg, resample=Image.BICUBIC, expand=True)
        rw = right_wing.resize((nw, nh), Image.LANCZOS).rotate(deg, resample=Image.BICUBIC, expand=True)
        cy = fh // 2 + y_off - lw.height // 2
        cx = fw // 2
        frame.alpha_composite(lw, (cx - gap // 2 - lw.width + int(22 * sx), cy))
        frame.alpha_composite(rw, (cx + gap // 2 - int(22 * sx), cy))
        strip.alpha_composite(frame, (i * fw, 0))

    save_rgba(strip, "assets", "player", "wings_open.png")


def _to_chibi_silhouette(im: Image.Image) -> Image.Image:
    arr = np.array(im.convert("RGBA"))
    alpha = arr[..., 3]
    alpha_img = Image.fromarray(alpha, "L")
    eroded = np.array(alpha_img.filter(ImageFilter.MinFilter(5)))
    rim = np.clip(alpha.astype(np.float32) - eroded.astype(np.float32), 0, 255) / 255.0
    out = np.zeros_like(arr, dtype=np.float32)
    out[..., 0] = 27.0 + rim * (184.0 - 27.0)
    out[..., 1] = 16.0 + rim * (86.0 - 16.0)
    out[..., 2] = 40.0 + rim * (168.0 - 40.0)
    out[..., 3] = alpha.astype(np.float32)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def build_crowd() -> None:
    """4x 256x384 chibi bar silhouettes derived from v3 friend_a & friend_b."""
    fa = Image.open(p("assets", "memories", "call", "friend_a.png")).convert("RGBA")
    fb = Image.open(p("assets", "memories", "call", "friend_b.png")).convert("RGBA")
    sa = _to_chibi_silhouette(fa.crop((0, 0, fa.width // 4, fa.height)))
    sb = _to_chibi_silhouette(fb.crop((0, 0, fb.width // 4, fb.height)))
    sa = sa.crop(sa.getbbox())
    sb = sb.crop(sb.getbbox())

    fw, fh = 256, 384
    strip = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
    seq = [(sa, -4, 0, -2.0), (sb, 0, -6, 1.5), (sa, 4, -2, 2.5), (sb, -2, -5, -1.5)]
    for i, (sil, dx, dy, rot) in enumerate(seq):
        sc = (fh - 24) / sil.height
        rs = sil.resize((round(sil.width * sc), round(sil.height * sc)), Image.LANCZOS)
        rs = rs.rotate(rot, resample=Image.BICUBIC, expand=True)
        frame = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        frame.alpha_composite(rs, ((fw - rs.width) // 2 + dx, fh - 8 - rs.height + dy))
        strip.alpha_composite(frame, (i * fw, 0))

    save_rgba(strip, "assets", "memories", "call", "crowd.png")


def grade_car_crashed() -> None:
    """Apply subtle matte muted-slate cel grade to car_crashed.png so it blends into crash/bg.png."""
    src_path = p("assets", "memories", "crash", "car_crashed.png")
    bak_path = p("assets", "_raw", "crash", "car_crashed_orig.png")
    os.makedirs(os.path.dirname(bak_path), exist_ok=True)
    if not os.path.exists(bak_path):
        shutil.copy2(src_path, bak_path)
    im = Image.open(bak_path).convert("RGBA")
    rgb = im.convert("RGB")
    rgb = ImageEnhance.Color(rgb).enhance(0.68)
    rgb = ImageEnhance.Contrast(rgb).enhance(0.88)
    rgb = ImageEnhance.Brightness(rgb).enhance(0.86)
    arr = np.array(rgb).astype(np.float32)
    arr[..., 0] *= 0.94
    arr[..., 1] *= 0.96
    arr[..., 2] = np.clip(arr[..., 2] * 1.04, 0, 255)
    orig_a = np.array(im)[..., 3]
    out = Image.fromarray(np.dstack([arr.astype(np.uint8), orig_a]), "RGBA")
    save_rgba(out, "assets", "memories", "crash", "car_crashed.png")


def _sample_bg_peek(bg_rel: str, box: tuple, tint: tuple) -> Image.Image:
    bg = Image.open(p(bg_rel)).convert("RGBA")
    w, h = bg.size
    crop = bg.crop((int(w * box[0]), int(h * box[1]), int(w * box[2]), int(h * box[3])))
    arr = np.array(crop).astype(np.float32)
    arr[..., 0] = np.clip(arr[..., 0] * tint[0], 0, 255)
    arr[..., 1] = np.clip(arr[..., 1] * tint[1], 0, 255)
    arr[..., 2] = np.clip(arr[..., 2] * tint[2], 0, 255)
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def _ink_rect(d: ImageDraw.ImageDraw, rect: list, fill: tuple, outline: tuple = INK, width: int = 6, radius: int = 8) -> None:
    d.rounded_rectangle(rect, radius=radius, fill=fill, outline=outline, width=width)


def build_doors() -> None:
    """4 symbolic hand-inked corridor doors (384x512 RGBA, 2x supersampled) with glowing bg peeks."""
    W, H = 768, 1024
    specs = [
        ("door_cat.png", "assets/memories/cat/bg.png", (0.28, 0.25, 0.72, 0.90),
         (1.25, 1.05, 0.85), (146, 104, 78, 255), (108, 76, 56, 255), (252, 200, 120, 160), "arch"),
        ("door_letter.png", "assets/memories/letter/bg.png", (0.25, 0.20, 0.75, 0.85),
         (0.95, 1.08, 1.25), (118, 130, 145, 255), (86, 98, 114, 255), (165, 205, 240, 150), "glass"),
        ("door_call.png", "assets/memories/call/bg.png", (0.30, 0.22, 0.78, 0.88),
         (1.22, 0.78, 1.18), (92, 62, 68, 255), (62, 42, 48, 255), (210, 95, 155, 165), "neon"),
        ("door_crash.png", "assets/memories/crash/bg.png", (0.35, 0.15, 0.85, 0.85),
         (0.92, 1.02, 1.15), (78, 86, 98, 255), (56, 62, 72, 255), (235, 150, 88, 155), "lantern"),
    ]
    for fname, bg_rel, crop_box, tint, frame_col, panel_col, glow_col, kind in specs:
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        draw_soft_glow(im, (W // 2, H // 2 + 40), 330, glow_col)
        d = ImageDraw.Draw(im)

        _ink_rect(d, [112, H - 72, W - 112, H - 18], (122, 112, 104, 255), INK, 6, 10)
        _ink_rect(d, [136, H - 102, W - 136, H - 56], (138, 128, 118, 255), INK, 6, 8)

        fx0, fy0, fx1, fy1 = 152, 110, W - 152, H - 94
        _ink_rect(d, [fx0, fy0, fx1, fy1], frame_col, INK, 7, 14)

        ix0, iy0, ix1, iy1 = fx0 + 34, fy0 + 34, fx1 - 34, fy1 - 6
        peek = _sample_bg_peek(bg_rel, crop_box, tint).resize((ix1 - ix0, iy1 - iy0), Image.LANCZOS)
        im.alpha_composite(peek, (ix0, iy0))

        dx1 = ix1 - 74
        skew = 14
        leaf = [(ix0, iy0), (dx1, iy0 + skew), (dx1, iy1 - skew // 2), (ix0, iy1)]
        d.polygon(leaf, fill=panel_col, outline=INK)
        d.line(leaf + [leaf[0]], fill=INK, width=7)

        if kind == "arch":
            _ink_rect(d, [ix0 + 34, iy0 + 54, dx1 - 34, iy0 + 300], (94, 66, 48, 255), INK, 5, 6)
            _ink_rect(d, [ix0 + 34, iy0 + 348, dx1 - 34, iy1 - 54], (94, 66, 48, 255), INK, 5, 6)
        elif kind == "glass":
            _ink_rect(d, [ix0 + 38, iy0 + 54, dx1 - 38, iy0 + 270], (165, 194, 220, 210), INK, 5, 6)
            d.line([ix0 + 54, iy0 + 95, ix0 + 96, iy0 + 70], fill=(225, 240, 255, 180), width=5)
            _ink_rect(d, [ix0 + 38, iy0 + 320, dx1 - 38, iy1 - 54], (74, 86, 100, 255), INK, 5, 6)
        elif kind == "neon":
            # Blurred glowing bar interior peek inside the upper neon glass window
            glass_w, glass_h = (dx1 - 44) - (ix0 + 44), 188
            g_peek = _sample_bg_peek(bg_rel, (0.08, 0.16, 0.45, 0.45), (1.35, 0.85, 1.25)) \
                .resize((glass_w, glass_h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(2.2))
            im.alpha_composite(g_peek, (ix0 + 44, iy0 + 62))
            d = ImageDraw.Draw(im)
            d.rounded_rectangle([ix0 + 44, iy0 + 62, dx1 - 44, iy0 + 250], radius=10, outline=INK, width=6)
            _ink_rect(d, [ix0 + 34, iy0 + 310, dx1 - 34, iy1 - 50], (52, 34, 40, 255), INK, 5, 6)
        elif kind == "lantern":
            _ink_rect(d, [ix0 + 36, iy0 + 64, dx1 - 36, iy0 + 280], (66, 74, 86, 255), INK, 5, 8)
            _ink_rect(d, [ix0 + 36, iy0 + 330, dx1 - 36, iy1 - 54], (66, 74, 86, 255), INK, 5, 8)
            # Bracket lantern mounted cleanly on the right post above the ajar gap
            lx, ly = fx1 - 24, fy0 + 28
            d.line([fx1 - 6, fy0 + 28, lx + 26, fy0 + 28], fill=INK, width=6)
            d.rounded_rectangle([lx + 4, ly + 8, lx + 46, ly + 56], radius=8,
                                fill=(242, 168, 86, 240), outline=INK, width=5)

        d.ellipse([dx1 - 42, (iy0 + iy1) // 2 - 12, dx1 - 18, (iy0 + iy1) // 2 + 12],
                  fill=(212, 178, 102, 255), outline=INK, width=5)
        d.line([dx1 + 4, iy0 + skew, dx1 + 4, iy1 - skew // 2], fill=(255, 240, 200, 175), width=6)

        save_rgba(im.resize((384, 512), Image.LANCZOS), "assets", "env", fname)


def build_echo_props() -> None:
    """4 hand-inked echo props (256x256 RGBA, 2x supersampled) + void_fragments.png (4x 256x256)."""
    S = 512

    # 1. echo_photo.png
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw_soft_glow(im, (256, 230), 170, (169, 199, 232, 120))
    d = ImageDraw.Draw(im)
    for poly in [[(176, 300), (156, 466), (186, 466), (206, 300)],
                 [(306, 300), (326, 466), (356, 466), (336, 300)]]:
        d.polygon(poly, fill=(108, 82, 64, 255))
        d.line(poly + [poly[0]], fill=INK, width=6)
    _ink_rect(d, [132, 274, 380, 312], (138, 104, 80, 255), INK, 6, 8)
    _ink_rect(d, [176, 120, 336, 276], (164, 134, 102, 255), INK, 6, 8)
    _ink_rect(d, [196, 140, 316, 256], (224, 212, 190, 255), INK, 4, 4)
    child = Image.open(p("assets", "portraits", "child.png")).convert("RGBA").resize((92, 92), Image.LANCZOS)
    child = child.filter(ImageFilter.GaussianBlur(1.5))
    im.alpha_composite(child, (210, 154))
    # Organic charcoal smudge brushstrokes over the face (not a flat circle)
    smudge = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(smudge)
    sd.line([(230, 174), (278, 178), (232, 188), (282, 192), (238, 200), (274, 204)],
            fill=(50, 40, 38, 215), width=10, joint="curve")
    smudge = smudge.filter(ImageFilter.GaussianBlur(1.8))
    im.alpha_composite(smudge)
    save_rgba(im.resize((256, 256), Image.LANCZOS), "assets", "env", "echo_photo.png")

    # 2. echo_locker.png
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw_soft_glow(im, (256, 256), 185, (165, 200, 235, 115))
    d = ImageDraw.Draw(im)
    _ink_rect(d, [154, 70, 358, 466], (102, 114, 128, 255), INK, 7, 10)
    _ink_rect(d, [286, 88, 342, 448], (38, 42, 54, 255), INK, 4, 4)
    _ink_rect(d, [168, 86, 304, 450], (134, 148, 164, 255), INK, 6, 6)
    for vy in (122, 140, 158):
        d.line([198, vy, 274, vy], fill=INK, width=5)
    _ink_rect(d, [286, 224, 356, 294], (238, 232, 218, 255), INK, 4, 4)
    poly_env = [(296, 272), (366, 254), (374, 296), (304, 314)]
    d.polygon(poly_env, fill=(230, 174, 182, 255))
    d.line(poly_env + [poly_env[0]], fill=INK, width=5)
    d.ellipse([272, 260, 290, 278], fill=(215, 182, 110, 255), outline=INK, width=4)
    save_rgba(im.resize((256, 256), Image.LANCZOS), "assets", "env", "echo_locker.png")

    # 3. echo_phonebooth.png: detailed glass mullions, payphone handset & keypad glow
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw_soft_glow(im, (256, 220), 190, (242, 182, 92, 145))
    d = ImageDraw.Draw(im)
    _ink_rect(d, [142, 58, 370, 466], (92, 68, 62, 255), INK, 7, 12)
    _ink_rect(d, [166, 88, 346, 310], (236, 188, 112, 215), INK, 5, 6)
    # Top lamp diffuser + glass pane grid
    _ink_rect(d, [202, 92, 310, 112], (255, 240, 195, 240), INK, 3, 4)
    d.line([166, 188, 346, 188], fill=(120, 88, 70, 130), width=4)
    d.line([212, 148, 212, 310], fill=(120, 88, 70, 90), width=3)
    # Payphone unit + keypad + coin slot
    _ink_rect(d, [212, 148, 300, 262], (74, 78, 88, 255), INK, 5, 6)
    _ink_rect(d, [224, 162, 276, 196], (190, 220, 225, 235), INK, 4, 4)
    for row in range(3):
        for col in range(3):
            kx = 228 + col * 14
            ky = 208 + row * 12
            d.rectangle([kx, ky, kx + 8, ky + 7], fill=(210, 205, 195, 220))
    d.arc([230, 246, 296, 330], start=10, end=175, fill=INK, width=6)
    d.rounded_rectangle([274, 292, 300, 344], radius=8, fill=(52, 48, 54, 255), outline=INK, width=4)
    _ink_rect(d, [166, 326, 346, 444], (116, 86, 76, 255), INK, 5, 6)
    _ink_rect(d, [186, 344, 326, 424], (98, 72, 62, 255), INK, 4, 4)
    save_rgba(im.resize((256, 256), Image.LANCZOS), "assets", "env", "echo_phonebooth.png")

    # 4. echo_watch.png: resting horizontally/angled along a rain-wet curb & puddle
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw_soft_glow(im, (256, 290), 175, (150, 180, 220, 115))
    d = ImageDraw.Draw(im)
    d.ellipse([78, 344, 434, 452], fill=(66, 82, 108, 175), outline=(145, 175, 210, 160), width=4)
    d.ellipse([116, 366, 396, 432], fill=(82, 102, 134, 120))
    _ink_rect(d, [96, 292, 416, 384], (88, 92, 102, 255), INK, 6, 14)
    # Watch strap resting softly on top of curb
    strap_l = [(126, 300), (206, 274), (218, 306), (138, 334)]
    strap_r = [(296, 260), (380, 240), (390, 272), (306, 292)]
    for poly in (strap_l, strap_r):
        d.polygon(poly, fill=(98, 70, 54, 255))
        d.line(poly + [poly[0]], fill=INK, width=5)
    d.ellipse([198, 220, 314, 336], fill=(198, 192, 180, 255), outline=INK, width=7)
    d.ellipse([210, 232, 302, 324], fill=(236, 230, 216, 255), outline=INK, width=4)
    d.line([256, 278, 278, 252], fill=INK, width=6)
    d.line([256, 278, 228, 302], fill=INK, width=4)
    d.line([224, 244, 256, 278, 290, 268], fill=(120, 48, 48, 220), width=3)
    save_rgba(im.resize((256, 256), Image.LANCZOS), "assets", "env", "echo_watch.png")

    # 5. void_fragments.png: 4x 256x256 hand-inked floating keepsakes
    fw, fh = 256, 256
    strip = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))

    c0 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d0 = ImageDraw.Draw(c0)
    p0 = [(140, 128), (368, 108), (382, 330), (316, 366), (274, 342), (218, 376), (154, 346)]
    d0.polygon(p0, fill=(224, 210, 186, 235))
    d0.line(p0 + [p0[0]], fill=INK, width=6)
    _ink_rect(d0, [178, 156, 336, 296], (164, 148, 130, 215), INK, 4, 4)
    d0.ellipse([232, 186, 282, 234], fill=(92, 82, 76, 180))
    strip.alpha_composite(c0.resize((fw, fh), Image.LANCZOS), (0, 0))

    c1 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d1 = ImageDraw.Draw(c1)
    for poly, col in [
        ([(96, 276), (420, 174), (242, 314)], (238, 230, 216, 240)),
        ([(242, 314), (420, 174), (318, 366)], (208, 198, 184, 240)),
        ([(242, 314), (266, 380), (294, 332)], (166, 156, 144, 240)),
    ]:
        d1.polygon(poly, fill=col)
        d1.line(poly + [poly[0]], fill=INK, width=6)
    strip.alpha_composite(c1.resize((fw, fh), Image.LANCZOS), (fw, 0))

    # Organic notched feather
    c2 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(c2)
    f_poly = [
        (146, 372), (168, 282), (206, 206), (222, 224), (222, 182),
        (288, 118), (366, 92), (356, 168), (308, 236), (274, 244),
        (292, 266), (228, 336), (174, 366),
    ]
    d2.polygon(f_poly, fill=(242, 224, 176, 245))
    d2.line(f_poly + [f_poly[0]], fill=INK, width=6)
    d2.line([(116, 412), (218, 294), (344, 118)], fill=(176, 146, 96, 255), width=6)
    strip.alpha_composite(c2.resize((fw, fh), Image.LANCZOS), (fw * 2, 0))

    c3 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d3 = ImageDraw.Draw(c3)
    d3.ellipse([104, 186, 226, 308], fill=(214, 178, 104, 245), outline=INK, width=7)
    d3.ellipse([136, 218, 194, 276], fill=(0, 0, 0, 0), outline=INK, width=6)
    _ink_rect(d3, [218, 232, 398, 262], (214, 178, 104, 245), INK, 6, 4)
    _ink_rect(d3, [332, 256, 356, 304], (214, 178, 104, 245), INK, 5, 2)
    _ink_rect(d3, [370, 256, 394, 292], (214, 178, 104, 245), INK, 5, 2)
    strip.alpha_composite(c3.resize((fw, fh), Image.LANCZOS), (fw * 3, 0))

    save_rgba(strip, "assets", "env", "void_fragments.png")


def main() -> None:
    build_hero_attack()
    build_wings_open()
    build_crowd()
    grade_car_crashed()
    build_doors()
    build_echo_props()


if __name__ == "__main__":
    main()
