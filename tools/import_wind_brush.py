"""Extract the hand-drawn wind brushstroke texture cleanly from its 24x24 checkerboard RGB source.

Input:
  C:\\Users\\Osman\\.lunax\\app\\userdata\\attachments\\e27bed92-1580-450d-8f30-777772f2029a-997f8b62-8e74-49b2-a3f3-f252007e03c7.png
  (670x360 RGB on exact 24x24 checkerboard alternating 143 / 153 gray with white painted wind strokes)

Output:
  - assets/fx/wind_brush.png (614x360 horizontally tileable pure white RGBA wind brushstroke texture)
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image

SRC = Path(r"C:\Users\Osman\.lunax\app\userdata\attachments\e27bed92-1580-450d-8f30-777772f2029a-997f8b62-8e74-49b2-a3f3-f252007e03c7.png")
ROOT = Path(__file__).resolve().parent.parent


def extract_wind_brush(im: Image.Image) -> Image.Image:
    gray = im.convert("L")
    w, h = gray.size
    px = gray.load()

    recovered = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    out = recovered.load()

    for y in range(h):
        edge_y = 1.0
        if y < 8:
            edge_y = y / 8.0
        elif y > h - 9:
            edge_y = (h - 1 - y) / 8.0
        for x in range(w):
            v = float(px[x, y])
            bg = 143.0 if ((x // 24 + y // 24) % 2 == 0) else 153.0
            a_raw = max(0.0, min(1.0, (v - bg) / (255.0 - bg)))
            a = max(0.0, min(1.0, (a_raw - 0.015) * 1.48)) * edge_y
            out[x, y] = (255, 255, 255, int(round(a * 255.0)))

    # Horizontally tileable crossfade across 56px overlap so continuous 3D UV scrolling never pops
    wrap_w = 56
    tile_w = w - wrap_w
    tiled = Image.new("RGBA", (tile_w, h), (255, 255, 255, 0))
    r_px = recovered.load()
    t_px = tiled.load()
    for y in range(h):
        for x in range(tile_w):
            a = r_px[x, y][3]
            if x < wrap_w:
                t = float(x) / float(wrap_w)
                a_left = float(a)
                a_right = float(r_px[tile_w + x, y][3])
                a = int(round(a_right * (1.0 - t) + a_left * t))
            t_px[x, y] = (255, 255, 255, max(0, min(255, a)))
    return tiled


def main() -> None:
    if not SRC.exists():
        raise FileNotFoundError(f"Missing wind texture source: {SRC}")
    im = Image.open(SRC)
    out = extract_wind_brush(im)
    dst = ROOT / "assets" / "fx" / "wind_brush.png"
    dst.parent.mkdir(parents=True, exist_ok=True)
    out.save(dst, "PNG")
    print(f"wrote {dst} -> {out.size} {out.mode}")


if __name__ == "__main__":
    main()
