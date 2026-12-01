"""Tek pozlu alfa PNG'yi (chibi karakter) 4 karelik şeride çevirir; kod hframes=4 bekliyor.
Kareler arası küçük nefes/sallanma ofseti verilir (animasyonu asıl Godot tween'i yapar).

Kullanım:
  python tools/pose_to_strip.py IN.png OUT.png --frame 256x384 [--mode idle|walk|still]
"""
import argparse

from PIL import Image

OFFS = {
    "idle": [(0, 0), (0, -3), (0, -5), (0, -3)],
    "walk": [(-3, 0), (0, -6), (3, 0), (0, -6)],
    "still": [(0, 0)] * 4,
}


def main():
    p = argparse.ArgumentParser()
    p.add_argument("inp")
    p.add_argument("out")
    p.add_argument("--frame", required=True)
    p.add_argument("--mode", default="idle", choices=OFFS)
    p.add_argument("--pad", type=int, default=8)
    a = p.parse_args()
    fw, fh = (int(v) for v in a.frame.lower().split("x"))
    src = Image.open(a.inp).convert("RGBA")
    bb = src.getbbox()
    if bb:
        src = src.crop(bb)
    s = min((fw - a.pad * 2) / src.width, (fh - a.pad) / src.height)
    c = src.resize((max(1, round(src.width * s)), max(1, round(src.height * s))), Image.LANCZOS)
    st = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
    for i, (dx, dy) in enumerate(OFFS[a.mode]):
        st.alpha_composite(c, (i * fw + (fw - c.width) // 2 + dx, fh - a.pad // 2 - c.height + dy))
    st.save(a.out)
    print(f"{a.out}: 4 kare {fw}x{fh} ({a.mode})")


if __name__ == "__main__":
    main()
