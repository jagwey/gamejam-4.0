"""v3.4: Crop the team's 4 hand-drawn hero expressions into face decals for the 3D spirit head.

Reads  assets/art/hero_spirit_{neutral,sad,angry,surprised,peek}.png (284x746)
Writes assets/art/hero_face_{mood}.png (256x240 RGBA, feathered ellipse alpha)
The 3D head shader (shaders/hero_toon.gdshader) projects this onto the front of the head sphere.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets" / "art"
CROP = (58, 112, 228, 272)  # brows -> chin, between the ears
OUT_SIZE = (256, 240)


def make_face(mood: str) -> None:
    src = ART / f"hero_spirit_{mood}.png"
    if not src.exists():
        print("skip", src.name)
        return
    im = Image.open(src).convert("RGBA").crop(CROP).resize(OUT_SIZE, Image.LANCZOS)
    a = np.asarray(im).astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    nx = (xx - w * 0.5) / (w * 0.5)
    ny = (yy - h * 0.52) / (h * 0.5)
    r = np.sqrt(nx * nx + ny * ny)
    feather = np.clip((1.0 - r) / 0.22, 0.0, 1.0)
    a[..., 3] = a[..., 3] * feather
    Image.fromarray(a.astype(np.uint8), "RGBA").save(ART / f"hero_face_{mood}.png")
    print("wrote", f"hero_face_{mood}.png")


if __name__ == "__main__":
    for m in ("neutral", "sad", "angry", "surprised", "peek"):
        make_face(m)
