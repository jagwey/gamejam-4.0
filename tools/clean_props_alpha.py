"""Batch remove uniform chromakey / border backgrounds from hand-inked 2.5D prop PNGs.

Handles bright green (#00FF00) chromakey with spill suppression OR uniform flat border tones,
smooth 1px edge anti-aliasing, and tight transparent margin trimming.
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
from PIL import Image, ImageFilter

PROPS_DIR = Path(__file__).resolve().parent.parent / "assets" / "props"


def _is_green_chroma(r: int, g: int, b: int) -> bool:
    return g > 110 and (g - r) > 38 and (g - b) > 38


def _clean_one(path: Path) -> None:
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    px = im.load()

    corners = [px[4, 4][:3], px[w - 5, 4][:3], px[4, h - 5][:3], px[w - 5, h - 5][:3]]
    bg_r = sum(c[0] for c in corners) // 4
    bg_g = sum(c[1] for c in corners) // 4
    bg_b = sum(c[2] for c in corners) // 4
    green_mode = _is_green_chroma(bg_r, bg_g, bg_b)

    def bg_match(r: int, g: int, b: int, tol: float) -> bool:
        if green_mode:
            dom = g - max(r, b)
            return dom > (24.0 - tol * 0.45) and g > 85
        dr, dg, db = r - bg_r, g - bg_g, b - bg_b
        return (dr * dr + dg * dg + db * db) ** 0.5 <= (22.0 + tol)

    bg_mask = bytearray(w * h)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, _ = px[x, y]
            if bg_match(r, g, b, 0.0):
                idx = y * w + x
                if not bg_mask[idx]:
                    bg_mask[idx] = 1
                    q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            r, g, b, _ = px[x, y]
            if bg_match(r, g, b, 0.0):
                idx = y * w + x
                if not bg_mask[idx]:
                    bg_mask[idx] = 1
                    q.append((x, y))

    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not bg_mask[idx]:
                    r, g, b, _ = px[nx, ny]
                    if bg_match(r, g, b, 14.0):
                        bg_mask[idx] = 1
                        q.append((nx, ny))

    for y in range(h):
        for x in range(w):
            r, g, b, _ = px[x, y]
            if bg_mask[y * w + x]:
                if green_mode:
                    dom = g - max(r, b)
                    if dom > 22:
                        a = 0
                    else:
                        a = int(max(0.0, min(1.0, (22.0 - dom) / 14.0)) * 200)
                else:
                    a = 0
                px[x, y] = (r, g, b, a)
            elif green_mode and g > max(r, b) + 12:
                # De-spill any green bounce light along the charcoal outline edge
                g_clamped = max(r, b) + 8
                px[x, y] = (r, g_clamped, b, 255)

    r_ch, g_ch, b_ch, a_ch = im.split()
    a_blur = a_ch.filter(ImageFilter.GaussianBlur(radius=0.65))
    a_final = Image.composite(a_ch, a_blur, a_ch.point(lambda v: 255 if v > 235 else 0))
    out = Image.merge("RGBA", (r_ch, g_ch, b_ch, a_final))

    bbox = out.getbbox()
    if bbox:
        pad = 6
        out = out.crop((max(0, bbox[0] - pad), max(0, bbox[1] - pad), min(w, bbox[2] + pad), min(h, bbox[3] + pad)))
    out.save(path, "PNG")
    print(f"cleaned {path.name} -> {out.size} {out.mode} (green_mode={green_mode})")


def main() -> None:
    if not PROPS_DIR.exists():
        print("no props dir")
        return
    for p in sorted(PROPS_DIR.glob("*.png")):
        _clean_one(p)


if __name__ == "__main__":
    main()
