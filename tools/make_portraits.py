"""Crops clean 256x256 (512x512 for archangel) transparent bust portraits
directly from the v3 chibi sprite strips so dialog portraits match world sprites 100%.
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def make_bust(src_rel: str, dst_rel: str, n_frames: int, crop_box_ratio: tuple, out_size: int = 256, pad: int = 10) -> None:
    src_path = os.path.join(ROOT, src_rel)
    dst_path = os.path.join(ROOT, dst_rel)
    os.makedirs(os.path.dirname(dst_path), exist_ok=True)
    im = Image.open(src_path).convert("RGBA")
    fw = im.width // n_frames if n_frames > 1 else im.width
    frame = im.crop((0, 0, fw, im.height))
    bb = frame.getbbox()
    if bb:
        frame = frame.crop(bb)
    w, h = frame.size
    x0 = int(w * crop_box_ratio[0])
    y0 = int(h * crop_box_ratio[1])
    x1 = int(w * crop_box_ratio[2])
    y1 = int(h * crop_box_ratio[3])
    bust = frame.crop((x0, y0, x1, y1))
    scale = min((out_size - pad * 2) / bust.width, (out_size - pad * 2) / bust.height)
    nw = max(1, round(bust.width * scale))
    nh = max(1, round(bust.height * scale))
    bust = bust.resize((nw, nh), Image.LANCZOS)
    canvas = Image.new("RGBA", (out_size, out_size), (0, 0, 0, 0))
    canvas.alpha_composite(bust, ((out_size - nw) // 2, (out_size - nh) // 2))
    canvas.save(dst_path)
    print(f"OK {dst_rel}: {out_size}x{out_size} from {src_rel} ({w}x{h})")


def main() -> None:
    # Overwrite marble statue archangel portrait with real chibi archangel bust
    make_bust("assets/npc/archangel_idle.png", "assets/npc/archangel_portrait.png", 4, (0.0, 0.0, 1.0, 0.62), 512, 16)
    make_bust("assets/player/hero_portrait.png", "assets/portraits/hero.png", 1, (0.0, 0.0, 1.0, 1.0), 256, 8)
    make_bust("assets/memories/cat/child_idle.png", "assets/portraits/child.png", 4, (0.0, 0.0, 1.0, 0.56), 256, 12)
    make_bust("assets/memories/cat/cat_hungry.png", "assets/portraits/cat.png", 4, (0.0, 0.0, 1.0, 0.80), 256, 14)
    make_bust("assets/memories/letter/girl_idle.png", "assets/portraits/girl.png", 4, (0.0, 0.0, 1.0, 0.56), 256, 12)
    make_bust("assets/memories/letter/teen_idle.png", "assets/portraits/teen.png", 4, (0.0, 0.0, 1.0, 0.56), 256, 12)
    make_bust("assets/memories/call/young_phone.png", "assets/portraits/young.png", 4, (0.0, 0.0, 1.0, 0.56), 256, 12)
    make_bust("assets/memories/crash/wife_stand.png", "assets/portraits/wife.png", 4, (0.0, 0.0, 1.0, 0.56), 256, 12)


if __name__ == "__main__":
    main()
