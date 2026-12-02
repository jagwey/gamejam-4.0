"""Create 2 cohesive hand-inked 2D watercolor/charcoal props matching Esinti's 2D art style:
  - assets/props/cat_ball.png (256x256 RGBA): scuffed striped vintage street ball
  - assets/props/letter_board.png (512x320 RGBA): classroom wooden cork board + pinned notices
Supersampled 2x via LANCZOS for crisp anti-aliased charcoal pen strokes.
"""

from __future__ import annotations

import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "props"
INK = (34, 24, 24, 248)


def _wobble_line(draw: ImageDraw.ImageDraw, p0: tuple[float, float], p1: tuple[float, float],
                 width: int, col=INK, steps: int = 12, jitter: float = 1.6, seed: int = 1) -> None:
    rng = random.Random(seed)
    pts = []
    for i in range(steps + 1):
        t = i / steps
        x = p0[0] + (p1[0] - p0[0]) * t + (0.0 if i in (0, steps) else rng.uniform(-jitter, jitter))
        y = p0[1] + (p1[1] - p0[1]) * t + (0.0 if i in (0, steps) else rng.uniform(-jitter, jitter))
        pts.append((x, y))
    draw.line(pts, fill=col, width=width, joint="curve")


def _make_cat_ball() -> Image.Image:
    S = 512  # 2x supersampled -> 256x256
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    cx, cy, r = S // 2, S // 2, 186

    # Muted warm cream-sepia rubber base
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(208, 188, 162, 255))

    # Diagonal muted vintage terracotta-red rubber stripe panel clipped to circle
    stripe = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(stripe, "RGBA")
    sd.chord([cx - r, cy - r, cx + r, cy + r], start=210, end=330, fill=(164, 68, 56, 235))
    sd.chord([cx - r, cy - r, cx + r, cy + r], start=30, end=150, fill=(164, 68, 56, 235))
    # Sunset sepia crescent shading along bottom-right
    sd.chord([cx - r, cy - r, cx + r, cy + r], start=-25, end=165, fill=(72, 42, 34, 72))
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    im = Image.alpha_composite(im, Image.composite(stripe, Image.new("RGBA", (S, S), (0, 0, 0, 0)), mask))

    # Crisp charcoal hand-inked seam arcs + scuffs + irregular outer pen ring
    d = ImageDraw.Draw(im, "RGBA")
    d.arc([cx - r * 0.72, cy - r * 0.92, cx + r * 0.72, cy + r * 0.92], start=230, end=130, fill=INK, width=6)
    d.arc([cx - r * 0.72, cy - r * 0.92, cx + r * 0.72, cy + r * 0.92], start=50, end=310, fill=INK, width=6)
    d.arc([cx - r, cy - r * 0.35, cx + r, cy + r * 0.35], start=0, end=180, fill=INK, width=5)

    # Fine charcoal scuffs
    _wobble_line(d, (cx - 75, cy - 50), (cx - 35, cy - 28), 4, (54, 38, 34, 175), 6, 1.5, 11)
    _wobble_line(d, (cx + 30, cy + 45), (cx + 80, cy + 25), 4, (54, 38, 34, 175), 6, 1.5, 12)

    # Double-stroked slightly hand-wobbled outer silhouette
    rng = random.Random(9)
    pts = []
    for k in range(73):
        a = k * math.tau / 72.0
        rr = r + rng.uniform(-2.0, 2.0)
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.line(pts, fill=INK, width=9, joint="curve")

    return im.resize((256, 256), Image.Resampling.LANCZOS)


def _make_letter_board() -> Image.Image:
    W, H = 1024, 640  # 2x -> 512x320
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")

    # Outer wooden frame
    pad = 24
    frame_w = 34
    d.rounded_rectangle([pad, pad, W - pad, H - pad], radius=8, fill=(102, 74, 52, 255), outline=INK, width=8)
    # Warm muted cork inner field with subtle woodgrain/cork speckles
    cork_box = [pad + frame_w, pad + frame_w, W - pad - frame_w, H - pad - frame_w]
    d.rectangle(cork_box, fill=(146, 108, 76, 255), outline=INK, width=6)

    rng = random.Random(42)
    for _ in range(420):
        px = rng.randint(cork_box[0] + 6, cork_box[2] - 6)
        py = rng.randint(cork_box[1] + 6, cork_box[3] - 6)
        dot_c = (126, 90, 62, 255) if rng.random() < 0.6 else (158, 118, 84, 255)
        d.ellipse([px - 1, py - 1, px + 1, py + 1], fill=dot_c)

    # Pinned hand-inked school notices & timetable sheets (crooked gently)
    notes = [
        (115, 110, 240, 290, -0.05, (226, 224, 214, 255), (168, 56, 56, 255)),
        (400, 125, 250, 240, 0.04, (204, 216, 226, 255), (58, 96, 152, 255)),
        (705, 105, 200, 310, -0.03, (232, 222, 198, 255), (186, 146, 52, 255)),
        (170, 385, 220, 150, 0.03, (218, 222, 212, 255), (58, 96, 152, 255)),
        (465, 395, 260, 140, -0.04, (230, 226, 214, 255), (168, 56, 56, 255)),
    ]
    for idx, (nx, ny, nw, nh, ang, paper_c, pin_c) in enumerate(notes):
        note_im = Image.new("RGBA", (nw + 40, nh + 40), (0, 0, 0, 0))
        nd = ImageDraw.Draw(note_im, "RGBA")
        # Soft drop shadow under sheet
        nd.rectangle([24, 26, 24 + nw, 26 + nh], fill=(30, 22, 20, 75))
        nd.rectangle([18, 18, 18 + nw, 18 + nh], fill=paper_c, outline=INK, width=5)
        # Handwritten squiggle lines
        rows = max(3, nh // 44)
        for r in range(rows):
            ly = 44 + r * 36
            lx1 = 36 + nw - 32 - rng.randint(15, 65)
            _wobble_line(nd, (36, ly), (max(60, lx1), ly), 4, (68, 66, 74, 175), 10, 2.2, idx * 20 + r)
        # Thumbtack near top center
        px, py = 18 + nw // 2, 32
        nd.ellipse([px - 10, py - 10, px + 10, py + 10], fill=pin_c, outline=INK, width=4)
        rot = note_im.rotate(math.degrees(ang), resample=Image.Resampling.BICUBIC, expand=True)
        im.alpha_composite(rot, (nx - 18, ny - 18))

    # Hand-inked charcoal edge bevels on wood frame
    _wobble_line(d, (pad, pad), (W - pad, pad), 7, INK, 16, 1.8, 70)
    _wobble_line(d, (W - pad, pad), (W - pad, H - pad), 7, INK, 12, 1.8, 71)
    _wobble_line(d, (W - pad, H - pad), (pad, H - pad), 7, INK, 16, 1.8, 72)
    _wobble_line(d, (pad, H - pad), (pad, pad), 7, INK, 12, 1.8, 73)

    return im.resize((512, 320), Image.Resampling.LANCZOS)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    ball = _make_cat_ball()
    ball.save(OUT / "cat_ball.png", "PNG")
    print("wrote cat_ball.png", ball.size)
    board = _make_letter_board()
    board.save(OUT / "letter_board.png", "PNG")
    print("wrote letter_board.png", board.size)


if __name__ == "__main__":
    main()
