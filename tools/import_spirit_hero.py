"""Extract all 4 team-drawn legless floating Spirit Hero expressions & crisp dialog portraits.

Inputs: 1600x1131 RGB illustrations on uniform #232323 charcoal background.
Uses a shared union bounding box across all 4 expressions so swapping sprites
in 3D/2.5D and UI produces zero-pixel alignment jitter.

Outputs:
  - assets/art/hero_spirit_{neutral,surprised,sad,angry}.png (shared-bbox RGBA cutouts)
  - assets/art/hero_spirit_cut.png (backward-compatible copy of neutral)
  - assets/portraits/hero_{neutral,surprised,sad,angry}.png (256x256 centered head+collar)
  - assets/portraits/hero.png & assets/player/hero_portrait.png (copies of neutral)
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
from PIL import Image, ImageFilter

SOURCES: dict[str, Path] = {
    "neutral": Path(r"C:\Users\Osman\.lunax\app\userdata\attachments\e27bed92-1580-450d-8f30-777772f2029a-b180b889-935d-458f-b0bf-b4cc43f63339.png"),
    "surprised": Path(r"C:\Users\Osman\.lunax\app\userdata\attachments\e27bed92-1580-450d-8f30-777772f2029a-ccacd02e-376f-4193-bb8c-5b7e47b369eb.jpg"),
    "sad": Path(r"C:\Users\Osman\.lunax\app\userdata\attachments\e27bed92-1580-450d-8f30-777772f2029a-537e6ffc-69f4-455b-8987-5b460b28bb08.jpg"),
    "angry": Path(r"C:\Users\Osman\.lunax\app\userdata\attachments\e27bed92-1580-450d-8f30-777772f2029a-fee33c00-a3b1-4f76-8ef1-719495363b58.jpg"),
}
ROOT = Path(__file__).resolve().parent.parent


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
            idx = y * w + x
            if bg_mask[idx]:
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
    return Image.merge("RGBA", (r_ch, g_ch, b_ch, a_merged))


def _make_portrait(hero_cut: Image.Image) -> Image.Image:
    w, h = hero_cut.size
    crop_h = min(h, int(h * 0.49))
    square = max(w, crop_h)
    pad_box = Image.new("RGBA", (square, square), (0, 0, 0, 0))
    head_band = hero_cut.crop((0, 0, w, crop_h))
    pad_box.paste(head_band, ((square - w) // 2, 12), head_band)
    return pad_box.resize((256, 256), Image.Resampling.LANCZOS)


def main() -> None:
    extracted: dict[str, Image.Image] = {}
    bboxes: list[tuple[int, int, int, int]] = []
    canvas_w = 0
    canvas_h = 0

    for mood, src_path in SOURCES.items():
        if not src_path.exists():
            raise FileNotFoundError(f"Missing source expression '{mood}': {src_path}")
        src = Image.open(src_path)
        rgba = _flood_extract(src, tol=28, soft=18)
        extracted[mood] = rgba
        canvas_w, canvas_h = rgba.size
        bb = rgba.getbbox()
        if bb:
            bboxes.append(bb)

    if not bboxes:
        raise RuntimeError("No foreground bounding boxes found across expressions.")

    pad = 14
    x0 = max(0, min(b[0] for b in bboxes) - pad)
    y0 = max(0, min(b[1] for b in bboxes) - pad)
    x1 = min(canvas_w, max(b[2] for b in bboxes) + pad)
    y1 = min(canvas_h, max(b[3] for b in bboxes) + pad)
    shared_box = (x0, y0, x1, y1)
    print(f"shared union bbox={shared_box} -> size=({x1 - x0}, {y1 - y0})")

    art_dir = ROOT / "assets" / "art"
    port_dir = ROOT / "assets" / "portraits"
    art_dir.mkdir(parents=True, exist_ok=True)
    port_dir.mkdir(parents=True, exist_ok=True)

    for mood, full_rgba in extracted.items():
        cut = full_rgba.crop(shared_box)
        cut_path = art_dir / f"hero_spirit_{mood}.png"
        cut.save(cut_path, "PNG")
        print(f"wrote {cut_path} -> {cut.size} {cut.mode}")

        port = _make_portrait(cut)
        port_path = port_dir / f"hero_{mood}.png"
        port.save(port_path, "PNG")
        print(f"wrote {port_path} -> {port.size} {port.mode}")

        if mood == "neutral":
            compat_cut = art_dir / "hero_spirit_cut.png"
            cut.save(compat_cut, "PNG")
            print(f"wrote {compat_cut} -> {cut.size} {cut.mode}")
            for rel in ["assets/portraits/hero.png", "assets/player/hero_portrait.png"]:
                p = ROOT / rel
                p.parent.mkdir(parents=True, exist_ok=True)
                port.save(p, "PNG")
                print(f"wrote {p} -> {port.size} {port.mode}")


if __name__ == "__main__":
    main()
