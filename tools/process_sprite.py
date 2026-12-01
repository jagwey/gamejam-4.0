"""AI çıktısını (JPG/PNG, düz yeşil/magenta/siyah arka plan) Godot sprite'ına çevirir.

Kullanım:
  python tools/process_sprite.py IN.jpg OUT.png --cols 2 --rows 2 --frame 512x512
  python tools/process_sprite.py IN.jpg OUT.png                 # tek kare, sadece key + kırp
  python tools/process_sprite.py IN.jpg OUT.png --key black --additive   # ışık efekti: siyah -> alfa

- Arka planı köşelerden otomatik bulur (ya da --key green|magenta|black|#RRGGBB).
- Izgarayı (cols x rows) karelere böler, her kareyi alfa bbox'ına kırpar,
  hepsini AYNI ölçekle, alt-orta hizalı, --frame boyutuna yerleştirir.
- Çıktı: tek satır yatay şerit (frames = cols*rows). Godot'da hframes = cols*rows.
"""
import argparse
import sys

import numpy as np
from PIL import Image

KEYS = {"green": (0, 255, 0), "magenta": (255, 0, 255), "black": (0, 0, 0)}


def parse_key(s, arr):
    if s is None or s == "auto":
        h, w = arr.shape[:2]
        c = max(2, min(h, w) // 50)
        corners = np.concatenate([
            arr[:c, :c].reshape(-1, 3), arr[:c, -c:].reshape(-1, 3),
            arr[-c:, :c].reshape(-1, 3), arr[-c:, -c:].reshape(-1, 3)])
        return tuple(int(v) for v in np.median(corners, axis=0))
    if s in KEYS:
        return KEYS[s]
    s = s.lstrip("#")
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def key_out(arr, key, additive):
    rgb = arr[..., :3].astype(np.float32)
    if additive:
        # parlaklık = alfa; renk normalize edilir (siyah zeminli ışık efektleri)
        lum = rgb.max(axis=2)
        alpha = np.clip(lum / 255.0, 0, 1)
        safe = np.maximum(alpha[..., None], 1e-3)
        col = np.clip(rgb / safe, 0, 255)
        return np.dstack([col, alpha * 255]).astype(np.uint8)
    k = np.array(key, dtype=np.float32)
    dist = np.sqrt(((rgb - k) ** 2).sum(axis=2))
    lo, hi = 60.0, 140.0
    alpha = np.clip((dist - lo) / (hi - lo), 0, 1)
    # renk taşmasını (spill) bastır
    if k[1] > 150 and k[0] < 120 and k[2] < 120:  # yeşile yakın key (auto dahil)
        g = rgb[..., 1]
        rgb[..., 1] = np.minimum(g, np.maximum(rgb[..., 0], rgb[..., 2]) * 1.05 + 10)
    elif k[0] > 150 and k[2] > 150 and k[1] < 120:  # magentaya yakın key
        m = np.minimum(rgb[..., 0], rgb[..., 2])
        cap = rgb[..., 1] * 1.05 + 10
        rgb[..., 0] = np.where(m > cap, np.minimum(rgb[..., 0], cap), rgb[..., 0])
        rgb[..., 2] = np.where(m > cap, np.minimum(rgb[..., 2], cap), rgb[..., 2])
    return np.dstack([rgb, alpha * 255]).astype(np.uint8)


def bbox(a, thr=16):
    ys, xs = np.where(a[..., 3] > thr)
    if len(xs) == 0:
        return None
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def main():
    p = argparse.ArgumentParser()
    p.add_argument("inp")
    p.add_argument("out")
    p.add_argument("--cols", type=int, default=1)
    p.add_argument("--rows", type=int, default=1)
    p.add_argument("--frame", default=None, help="WxH hedef kare boyutu")
    p.add_argument("--key", default="auto")
    p.add_argument("--additive", action="store_true")
    p.add_argument("--pad", type=int, default=8)
    a = p.parse_args()

    src = np.array(Image.open(a.inp).convert("RGB"))
    key = parse_key(a.key, src)
    rgba = key_out(src, key, a.additive)
    H, W = rgba.shape[:2]
    cw, ch = W // a.cols, H // a.rows

    cells = []
    for r in range(a.rows):
        for c in range(a.cols):
            cell = rgba[r * ch:(r + 1) * ch, c * cw:(c + 1) * cw]
            b = bbox(cell)
            cells.append(cell[b[1]:b[3], b[0]:b[2]] if b else cell[:1, :1] * 0)

    if a.frame:
        fw, fh = (int(v) for v in a.frame.lower().split("x"))
    else:
        fw = max(x.shape[1] for x in cells) + a.pad * 2
        fh = max(x.shape[0] for x in cells) + a.pad * 2
    maxw = max(x.shape[1] for x in cells)
    maxh = max(x.shape[0] for x in cells)
    scale = min((fw - a.pad * 2) / maxw, (fh - a.pad * 2) / maxh, 1.0 if not a.frame else 99)

    strip = Image.new("RGBA", (fw * len(cells), fh), (0, 0, 0, 0))
    for i, cell in enumerate(cells):
        im = Image.fromarray(cell, "RGBA")
        nw, nh = max(1, round(im.width * scale)), max(1, round(im.height * scale))
        im = im.resize((nw, nh), Image.LANCZOS)
        x = i * fw + (fw - nw) // 2
        y = fh - a.pad - nh  # alt-orta hiza
        strip.alpha_composite(im, (x, y))
    strip.save(a.out)
    print(f"{a.out}: {len(cells)} kare, {fw}x{fh}, key={key}")


if __name__ == "__main__":
    sys.exit(main())
