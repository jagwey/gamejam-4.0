#!/usr/bin/env python3
"""Import the 3 hand-drawn team artworks into assets/art/ as both:
1) Seamless 1920x1080 void-vignetted canvases (preserves 100% of linework & glow)
2) Clean transparent RGBA cutouts for Title Screen, Prologue, 3D MirrorPool & Endings.
"""
from __future__ import annotations

from collections import deque
from pathlib import Path
from PIL import Image, ImageFilter
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
ATT = Path(r"C:\Users\Osman\.lunax\app\userdata\attachments")
OUT = ROOT / "assets" / "art"
OUT.mkdir(parents=True, exist_ok=True)

SRC_ONE_WING = ATT / "e27bed92-1580-450d-8f30-777772f2029a-95d77ca5-ff4a-429d-b8bc-5e0b41d5a87e.jpg"
SRC_HEAVEN   = ATT / "e27bed92-1580-450d-8f30-777772f2029a-c74d4a37-a011-4689-a0fb-5271c34ca268.png"
SRC_HELL     = ATT / "e27bed92-1580-450d-8f30-777772f2029a-188f9f6b-b3cc-44f0-a03d-f07bca62452b.png"


def flood_bg_mask(rgb: np.ndarray, bg_rgb=(35, 35, 35), tol: float = 18.0) -> np.ndarray:
    h, w, _ = rgb.shape
    diff = np.sqrt(np.sum((rgb.astype(np.float32) - np.array(bg_rgb, dtype=np.float32)) ** 2, axis=2))
    cand = diff <= tol
    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        if cand[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if cand[h - 1, x] and not visited[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if cand[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if cand[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))
    while q:
        cy, cx = q.popleft()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and cand[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))
    return ~visited


def crop_tight(img: Image.Image, pad: int = 24) -> Image.Image:
    bbox = img.getbbox()
    if not bbox:
        return img
    return img.crop((
        max(0, bbox[0] - pad),
        max(0, bbox[1] - pad),
        min(img.width, bbox[2] + pad),
        min(img.height, bbox[3] + pad),
    ))


def make_full_canvas(src: Path, dst: Path, void_rgb=(5, 6, 12)) -> None:
    """Place the 1600x1131 artwork cleanly onto 1920x1080 with smooth void feathering."""
    im = Image.open(src).convert("RGB")
    target_h = 1080
    target_w = int(round(im.width * (target_h / im.height)))  # ~1528
    resized = im.resize((target_w, target_h), Image.Resampling.LANCZOS)

    # First place on a 1920x1080 sheet filled with source's exact corner tone (35,35,35)
    canvas = Image.new("RGB", (1920, 1080), (35, 35, 35))
    ox = (1920 - target_w) // 2
    canvas.paste(resized, (ox, 0))

    arr = np.array(canvas, dtype=np.float32)
    h, w, _ = arr.shape
    yy, xx = np.mgrid[0:h, 0:w]
    nx = (xx - w * 0.495) / (w * 0.40)
    ny = (yy - h * 0.57) / (h * 0.44)
    dist = np.sqrt(nx * nx + ny * ny)
    vign = np.clip((dist - 0.62) / 0.46, 0.0, 1.0)
    vign = vign * vign * (3.0 - 2.0 * vign)

    # Gently pull flat #232323 background toward deep #05060C void without hurting the center art
    diff_bg = np.sqrt(np.sum((arr - 35.0) ** 2, axis=2))
    bg_w = np.clip(1.0 - diff_bg / 15.0, 0.0, 1.0)
    blend = np.maximum(vign, bg_w * 0.88)[:, :, None]

    out = arr * (1.0 - blend) + np.array(void_rgb, dtype=np.float32)[None, None, :] * blend
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGB").save(dst)


def main() -> None:
    make_full_canvas(SRC_ONE_WING, OUT / "hero_one_wing.png")
    make_full_canvas(SRC_HEAVEN,   OUT / "ending_heaven.png")
    make_full_canvas(SRC_HELL,     OUT / "ending_hell.png")

    # 1. One-wing wounded hero cutout
    im1 = Image.open(SRC_ONE_WING).convert("RGB")
    fg1 = flood_bg_mask(np.array(im1), (35, 35, 35), tol=20.0)
    a1 = Image.fromarray((fg1 * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(2.0))
    rgba1 = im1.convert("RGBA")
    rgba1.putalpha(a1)
    crop_tight(rgba1, 20).save(OUT / "hero_one_wing_cut.png")

    # 2. Luminous heaven silhouette cutout
    im2 = Image.open(SRC_HEAVEN).convert("RGB")
    arr2 = np.array(im2, dtype=np.float32)
    dist2 = np.sqrt(np.sum((arr2 - 35.0) ** 2, axis=2))
    a2 = np.clip((dist2 - 5.0) / 50.0, 0.0, 1.0)
    rgba2 = np.zeros((arr2.shape[0], arr2.shape[1], 4), dtype=np.uint8)
    rgba2[:, :, :3] = np.clip(arr2, 0, 255).astype(np.uint8)
    rgba2[:, :, 3] = np.clip(a2 * 255.0, 0, 255).astype(np.uint8)
    crop_tight(Image.fromarray(rgba2, "RGBA"), 24).save(OUT / "ending_heaven_cut.png")

    # 3. Shadow-bound hell silhouette cutout
    im3 = Image.open(SRC_HELL).convert("RGB")
    fg3 = flood_bg_mask(np.array(im3), (35, 35, 35), tol=12.0)
    a3 = Image.fromarray((fg3 * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(2.0))
    rgba3 = im3.convert("RGBA")
    rgba3.putalpha(a3)
    crop_tight(rgba3, 20).save(OUT / "ending_hell_cut.png")

    for p in sorted(OUT.glob("*.png")):
        im = Image.open(p)
        print(f"SAVED {p.name}: {im.size} {im.mode}")


if __name__ == "__main__":
    main()
