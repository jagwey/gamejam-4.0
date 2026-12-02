"""Animate existing 4-frame sprite sheets with organic secondary motion and ZERO scanline gaps.

Uses Pillow C-level MESH resampling (bilinear backward mapping) so wings flap, cloaks wave,
and characters breathe smoothly while keeping original hand-drawn faces & ink crisp and intact.
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent


def _mesh_warp(
    img: Image.Image,
    dx_top: float,
    dy_bob: float,
    scale_x: float,
    scale_y: float,
    tail_wave_amp: float,
    wing_flutter: float,
    phase: float,
) -> Image.Image:
    w, h = img.size
    # Safe clamp bob so alpha art never clips off canvas borders
    bbox = img.getbbox()
    if bbox:
        top_pad = bbox[1]
        bot_pad = h - bbox[3]
        if dy_bob < 0:
            dy_bob = -min(abs(dy_bob), max(0.0, top_pad - 4.0))
        else:
            dy_bob = min(dy_bob, max(0.0, bot_pad - 2.0))

    # Build a 6x10 grid of (dst_box, src_quad) quads for smooth continuous C bilinear warping
    nx = 6
    ny = 10
    meshes: list[tuple[tuple[int, int, int, int], tuple[float, ...]]] = []

    def src_pt(gx: float, gy: float) -> tuple[float, float]:
        # Target normalized u (0..1 horizontal), v (0..1 vertical bottom=1) -> source coordinates
        u = gx / float(w)
        v = gy / float(h)
        t_up = 1.0 - v
        t_low = v

        # Reverse stretch anchored at bottom-center
        sx = (gx - w * 0.5) / scale_x + w * 0.5
        sy = h - (h - gy) / scale_y - dy_bob

        # Forward horizontal top sway & ghostly bottom cloak ripple
        sway = dx_top * (t_up ** 1.15)
        if tail_wave_amp > 0.0:
            sway += math.sin(t_low * 4.5 + phase) * tail_wave_amp * (t_low ** 1.4)
        sx -= sway

        # Wing flap vertical wave smoothly tapering from center torso toward outer wings
        if wing_flutter != 0.0 and 0.25 <= t_up <= 0.85:
            lat = min(1.0, abs(u - 0.5) / 0.28)
            wing_band = math.sin(max(0.0, min(1.0, (t_up - 0.25) / 0.60)) * math.pi)
            # Smoothly fade out near inner core (center body keeps torso steady)
            lat_smooth = lat * lat * (3.0 - 2.0 * lat)
            sy -= wing_flutter * wing_band * lat_smooth

        return (sx, sy)

    for iy in range(ny):
        y0 = int(round(iy * h / float(ny)))
        y1 = int(round((iy + 1) * h / float(ny)))
        for ix in range(nx):
            x0 = int(round(ix * w / float(nx)))
            x1 = int(round((ix + 1) * w / float(nx)))
            nw_x0, nw_y0 = src_pt(float(x0), float(y0))
            nw_x1, nw_y1 = src_pt(float(x0), float(y1))
            ne_x1, ne_y1 = src_pt(float(x1), float(y1))
            ne_x0, ne_y0 = src_pt(float(x1), float(y0))
            quad = (nw_x0, nw_y0, nw_x1, nw_y1, ne_x1, ne_y1, ne_x0, ne_y0)
            meshes.append(((x0, y0, x1, y1), quad))

    return img.transform((w, h), Image.Transform.MESH, meshes, resample=Image.Resampling.BILINEAR)


def _animate_sheet(rel_path: str, frame_w: int, frame_h: int, mode: str) -> None:
    path = ROOT / rel_path
    if not path.exists():
        print(f"skip missing {rel_path}")
        return

    src = Image.open(path).convert("RGBA")
    cols = max(1, src.width // frame_w)
    if cols <= 1:
        print(f"skip single-frame {rel_path}")
        return

    base = src.crop((0, 0, frame_w, frame_h))
    out = Image.new("RGBA", (frame_w * cols, frame_h), (0, 0, 0, 0))

    for i in range(cols):
        phase = (i / float(cols)) * math.tau
        dx_top = 0.0
        dy_bob = 0.0
        scale_x = 1.0
        scale_y = 1.0
        tail_wave_amp = 0.0
        wing_flutter = 0.0

        if mode == "ghost":
            dy_bob = math.sin(phase) * 5.5
            dx_top = math.sin(phase) * 3.0
            tail_wave_amp = 8.5
            scale_x = 1.0 + math.sin(phase) * 0.025
            scale_y = 1.0 - math.sin(phase) * 0.020
        elif mode == "angel":
            dy_bob = math.sin(phase) * 7.5
            wing_flutter = math.sin(phase) * 14.0
            scale_x = 1.0 + math.sin(phase) * 0.020
            scale_y = 1.0 - math.sin(phase) * 0.012
        elif mode == "cat":
            scale_x = 1.0 + math.sin(phase) * 0.032
            scale_y = 1.0 - math.sin(phase) * 0.034
            dx_top = math.sin(phase * 2.0) * 2.5
        elif mode == "party":
            scale_y = 1.0 + math.sin(phase) * 0.026
            scale_x = 1.0 - math.sin(phase) * 0.016
            dx_top = math.sin(phase) * 4.5
        elif mode == "tear":
            scale_y = 1.0 + math.sin(phase) * 0.018
            dx_top = 3.2 if i % 2 == 0 else -3.2
        elif mode == "stumble":
            dx_top = math.sin(phase) * 6.0
            scale_y = 1.0 + math.cos(phase) * 0.022
            scale_x = 1.0 - math.cos(phase) * 0.014
        else:
            scale_y = 1.0 + math.sin(phase) * 0.020
            scale_x = 1.0 - math.sin(phase) * 0.012
            dx_top = math.sin(phase) * 2.2

        frame = _mesh_warp(base, dx_top, dy_bob, scale_x, scale_y, tail_wave_amp, wing_flutter, phase)
        out.paste(frame, (i * frame_w, 0))

    out.save(path, "PNG")
    print(f"animated {rel_path} ({out.size}, {cols}f, mode={mode})")


def main() -> None:
    targets = [
        ("assets/npc/archangel_idle.png", 512, 768, "angel"),
        ("assets/enemies/ghost_float.png", 256, 320, "ghost"),
        ("assets/memories/cat/child_idle.png", 256, 320, "idle"),
        ("assets/memories/cat/cat_hungry.png", 192, 160, "cat"),
        ("assets/memories/cat/cat_eating.png", 192, 160, "cat"),
        ("assets/memories/letter/teen_tear.png", 256, 384, "tear"),
        ("assets/memories/letter/teen_idle.png", 256, 384, "idle"),
        ("assets/memories/letter/girl_idle.png", 256, 384, "idle"),
        ("assets/memories/letter/girl_cry.png", 256, 384, "cat"),
        ("assets/memories/call/young_laugh.png", 320, 384, "party"),
        ("assets/memories/call/young_phone.png", 320, 384, "idle"),
        ("assets/memories/call/friend_a.png", 256, 384, "party"),
        ("assets/memories/call/friend_b.png", 256, 384, "party"),
        ("assets/memories/crash/man_stumble.png", 256, 384, "stumble"),
        ("assets/memories/crash/wife_stand.png", 256, 384, "idle"),
    ]
    for rel, fw, fh, mode in targets:
        _animate_sheet(rel, fw, fh, mode)


if __name__ == "__main__":
    main()
