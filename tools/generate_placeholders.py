"""Generate placeholder PNGs under assets/.

Existing files are NEVER overwritten (so designer art is safe) unless --force is given.
Usage:  python tools/generate_placeholders.py [--force]
Every path + size here is listed in README.md ("Asset naming").
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent / "assets"
FORCE = "--force" in sys.argv
random.seed(7)


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def save(img, rel):
    path = ROOT / rel
    if path.exists() and not FORCE:
        print("skip (exists)", rel)
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print("wrote", rel, img.size)


def soft_dot(size, rgb, falloff=2.0):
    img = new(size, size)
    px = img.load()
    c = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - c, y - c) / c
            a = max(0.0, 1.0 - d) ** falloff
            px[x, y] = (*rgb, int(255 * a))
    return img


def ring(size, thickness, rgba):
    img = new(size, size)
    d = ImageDraw.Draw(img)
    d.ellipse([2, 2, size - 3, size - 3], fill=rgba)
    d.ellipse([2 + thickness, 2 + thickness, size - 3 - thickness, size - 3 - thickness], fill=(0, 0, 0, 0))
    return img


# ---------- player ----------
def player():
    img = new(96, 160)
    d = ImageDraw.Draw(img)
    col = (214, 222, 240, 255)
    d.ellipse([22, 50, 74, 150], fill=col)          # body
    d.ellipse([30, 8, 66, 44], fill=col)            # head
    d.ellipse([52, 20, 58, 26], fill=(40, 40, 60, 255))  # eye (faces right)
    d.rectangle([30, 146, 44, 159], fill=col)       # feet
    d.rectangle([52, 146, 66, 159], fill=col)
    return img


def slash():
    img = new(160, 96)
    d = ImageDraw.Draw(img)
    d.ellipse([10, 4, 150, 92], fill=(255, 255, 255, 230))
    d.ellipse([0, 14, 130, 100], fill=(0, 0, 0, 0))
    return img.filter(ImageFilter.GaussianBlur(1.2))


# ---------- npc ----------
def archangel():
    img = new(160, 260)
    d = ImageDraw.Draw(img)
    wing = (255, 236, 170, 200)
    d.ellipse([0, 60, 70, 200], fill=wing)
    d.ellipse([90, 60, 160, 200], fill=wing)
    robe = (255, 252, 235, 255)
    d.polygon([(80, 70), (40, 255), (120, 255)], fill=robe)
    d.ellipse([58, 30, 102, 74], fill=robe)            # head
    d.ellipse([52, 6, 108, 24], outline=(255, 215, 90, 255), width=4)  # halo
    return img


# ---------- fx ----------
def wisp_black():
    img = new(48, 48)
    px = img.load()
    for y in range(48):
        for x in range(48):
            dd = math.hypot(x - 23.5, y - 23.5) / 23.5
            if dd > 1:
                continue
            if dd < 0.6:
                px[x, y] = (12, 6, 18, 255)
            else:
                a = (1 - dd) / 0.4
                px[x, y] = (120, 60, 170, int(255 * a))
    return img


# ---------- env (tileable horizontally) ----------
def specks(w, h, count, rmin, rmax, alpha):
    img = new(w, h)
    d = ImageDraw.Draw(img)
    for _ in range(count):
        x, y = random.randrange(w), random.randrange(h)
        r = random.uniform(rmin, rmax)
        a = int(alpha * random.uniform(0.3, 1.0))
        for ox in (-w, 0, w):  # wrap so the tile seams are invisible
            d.ellipse([x + ox - r, y - r, x + ox + r, y + r], fill=(200, 210, 255, a))
    return img


def floor_dust():
    w, h = 2048, 256
    img = new(w, h)
    d = ImageDraw.Draw(img)
    for y in range(h):  # faint band, strongest at the walk lane
        t = 1 - abs(y - 110) / 128
        a = int(max(0, t) ** 2 * 26)
        d.line([(0, y), (w, y)], fill=(120, 120, 150, a))
    for _ in range(900):
        x, y = random.randrange(w), int(random.gauss(110, 45)) % h
        r = random.uniform(0.6, 2.2)
        a = random.randint(25, 110)
        for ox in (-w, 0, w):
            d.ellipse([x + ox - r, y - r, x + ox + r, y + r], fill=(170, 170, 200, a))
    return img


# ---------- memories ----------
MEM = {
    "cat": (255, 190, 120),
    "letter": (255, 150, 190),
    "call": (140, 190, 255),
    "crash": (255, 120, 90),
}


def memory_img(accent, variant, kind):
    w, h = 640, 400
    img = new(w, h)
    px = img.load()
    if variant == "redeemed":
        base = (255, 225, 140)
    elif variant == "failed":
        base = (60, 50, 70)
    else:
        base = accent
    for y in range(h):  # floating light island (ellipse glow)
        for x in range(w):
            dd = math.hypot((x - w / 2) / (w / 2), (y - h / 2) / (h / 2))
            if dd < 1:
                a = (1 - dd) ** 1.4
                px[x, y] = (*base, int(220 * a))
    d = ImageDraw.Draw(img)
    sil = (20, 20, 30, 255) if variant != "failed" else (5, 5, 8, 255)
    hi = (255, 255, 255, 255) if variant != "failed" else (90, 80, 100, 255)
    # child/person silhouette on the left
    d.ellipse([170, 170, 210, 210], fill=sil)
    d.ellipse([160, 205, 220, 300], fill=sil)
    if kind == "cat":
        d.ellipse([380, 260, 450, 300], fill=sil)      # cat body
        d.ellipse([440, 240, 472, 272], fill=sil)      # head
        d.polygon([(444, 246), (448, 230), (456, 244)], fill=sil)
        d.polygon([(458, 244), (466, 230), (470, 248)], fill=sil)
        if variant == "redeemed":
            d.ellipse([400, 290, 430, 300], fill=hi)  # food
    elif kind == "letter":
        if variant == "redeemed":
            d.rectangle([380, 200, 450, 260], fill=hi)
        else:
            for i in range(6):
                x = 360 + i * 22
                d.rectangle([x, 250 + (i % 2) * 18, x + 16, 266 + (i % 2) * 18], fill=hi)
    elif kind == "call":
        d.rectangle([300, 270, 520, 290], fill=sil)    # table
        d.rectangle([390, 250, 420, 268], fill=hi)     # phone
    elif kind == "crash":
        d.rectangle([330, 230, 500, 290], fill=sil)    # car
        d.rectangle([520, 120, 545, 300], fill=sil)    # tree
        if variant == "redeemed":
            d.ellipse([250, 170, 290, 210], fill=hi)   # wife beside him
            d.ellipse([240, 205, 300, 300], fill=hi)
    return img


def dialog_box():
    img = new(96, 96)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, 95, 95], radius=18, fill=(8, 8, 14, 225), outline=(200, 190, 150, 255), width=3)
    return img


def key_e():
    img = new(64, 64)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([2, 2, 61, 61], radius=10, fill=(240, 240, 240, 255), outline=(120, 120, 120, 255), width=3)
    # letter E
    c = (30, 30, 30, 255)
    d.rectangle([20, 14, 26, 50], fill=c)
    d.rectangle([20, 14, 44, 20], fill=c)
    d.rectangle([20, 29, 40, 35], fill=c)
    d.rectangle([20, 44, 44, 50], fill=c)
    return img


def eyelid():
    w, h, feather = 1920, 700, 160
    img = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    for i in range(feather):  # soft bottom edge
        a = int(255 * (1 - i / feather) ** 0.8)
        d.line([(0, h - feather + i), (w, h - feather + i)], fill=(0, 0, 0, a))
    return img


def icon():
    img = Image.new("RGBA", (128, 128), (0, 0, 0, 255))
    img.alpha_composite(soft_dot(96, (255, 230, 150)), (16, 16))
    return img


# ---------- story additions (ghosts, endings, letter fx) ----------
def ghost():
    img = new(96, 128)
    d = ImageDraw.Draw(img)
    col = (200, 210, 235, 200)
    d.ellipse([14, 6, 82, 74], fill=col)                       # head/top
    d.rectangle([14, 40, 82, 104], fill=col)                    # body
    for i in range(4):                                         # wavy tail
        x = 14 + i * 17
        d.ellipse([x, 92, x + 17, 122], fill=col)
    d.ellipse([30, 32, 42, 50], fill=(20, 20, 35, 230))         # eyes
    d.ellipse([54, 32, 66, 50], fill=(20, 20, 35, 230))
    d.ellipse([40, 58, 56, 72], fill=(20, 20, 35, 200))         # mouth
    return img.filter(ImageFilter.GaussianBlur(1.2))


def wings():
    img = new(240, 150)
    d = ImageDraw.Draw(img)
    col = (255, 252, 235, 235)
    for side in (-1, 1):
        cx = 120
        pts = [(cx, 80), (cx + side * 40, 20), (cx + side * 110, 4),
               (cx + side * 118, 40), (cx + side * 100, 90), (cx + side * 60, 120)]
        d.polygon(pts, fill=col)
        for k in range(3):                                    # feather lines
            d.line([(cx + side * 15, 85), (cx + side * (60 + k * 22), 30 + k * 28)],
                   fill=(220, 210, 170, 255), width=3)
    return img.filter(ImageFilter.GaussianBlur(0.8))


def paper_piece():
    img = new(24, 18)
    d = ImageDraw.Draw(img)
    d.polygon([(1, 2), (22, 0), (23, 15), (3, 17)], fill=(245, 235, 210, 255), outline=(170, 150, 120, 255))
    d.line([(5, 7), (18, 6)], fill=(150, 130, 150, 255))
    d.line([(5, 11), (15, 11)], fill=(150, 130, 150, 255))
    return img


def rope():
    """Tileable horizontal rope strip (Line2D tile texture)."""
    w, h = 64, 24
    img = new(w, h)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 5, w, h - 6], fill=(30, 18, 34, 255))
    for x in range(-16, w + 16, 16):                           # twisted strands
        d.line([(x, 5), (x + 16, h - 6)], fill=(70, 40, 75, 255), width=4)
    return img


# ---------- PLAN v2 manifest (docs/PLAN.md §5) ----------
from PIL import ImageFont  # noqa: E402

_FONT_CACHE = {}


def font(size):
    if size not in _FONT_CACHE:
        try:
            _FONT_CACHE[size] = ImageFont.truetype("arial.ttf", size)
        except OSError:
            _FONT_CACHE[size] = ImageFont.load_default()
    return _FONT_CACHE[size]


def gradient(w, h, top, bottom, alpha=255):
    """Fast vertical gradient (row lines)."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, alpha))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        d.line([(0, y), (w, y)], fill=(*c, alpha))
    return img


def label(img, text, size=None, color=(235, 225, 200, 255)):
    d = ImageDraw.Draw(img)
    w, h = img.size
    f = font(size or max(10, min(w // max(4, len(text)), h // 4)))
    box = d.textbbox((0, 0), text, font=f)
    tw, th = box[2] - box[0], box[3] - box[1]
    d.text(((w - tw) / 2, (h - th) / 2), text, font=f, fill=color)
    return img


def panel(title, top=(10, 10, 18), bottom=(40, 30, 50)):
    img = gradient(1920, 1080, top, bottom)
    label(img, title, 64)
    foot = Image.new("RGBA", (1920, 80), (0, 0, 0, 0))
    label(foot, "PLACEHOLDER", 28, (160, 150, 140, 255))
    img.alpha_composite(foot, (0, 960))
    return img.convert("RGB")


def bg(title, top, bottom):
    img = gradient(1920, 1080, top, bottom)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 760, 1920, 1080], fill=(*[max(0, c - 20) for c in bottom], 255))  # ground
    label(img, title, 56, (255, 255, 255, 90))
    return img.convert("RGB")


def strip(frame_w, frame_h, n, draw_fn, title=""):
    """S4 strip: n frames side by side; draw_fn(draw, w, h, i) draws frame i."""
    img = new(frame_w * n, frame_h)
    for i in range(n):
        fr = new(frame_w, frame_h)
        draw_fn(ImageDraw.Draw(fr), frame_w, frame_h, i)
        if title:
            label(fr, f"{title} {i + 1}", max(10, frame_w // 12), (255, 255, 255, 160))
        img.alpha_composite(fr, (i * frame_w, 0))
    return img


def figure(col, bob=0.04, lean=0.0):
    """Generic standing figure silhouette; frames bob slightly."""
    def fn(d, w, h, i):
        dy = int(math.sin(i / 4 * math.tau) * h * bob)
        cx = w / 2 + int(lean * w * math.sin(i / 4 * math.tau))
        hr = w * 0.16
        d.ellipse([cx - hr, h * 0.12 + dy, cx + hr, h * 0.12 + 2 * hr + dy], fill=col)
        d.rounded_rectangle([cx - w * 0.22, h * 0.12 + 2 * hr + dy, cx + w * 0.22, h * 0.98],
                            radius=int(w * 0.12), fill=col)
    return fn


def blob(col, squash=0.1):
    def fn(d, w, h, i):
        s = 1 + math.sin(i / 4 * math.tau) * squash
        rw, rh = w * 0.42 * s, h * 0.4 / s
        d.ellipse([w / 2 - rw, h - 2 * rh - 2, w / 2 + rw, h - 2], fill=col)
    return fn


def single(w, h, col, title):
    img = new(w, h)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([4, 4, w - 5, h - 5], radius=min(w, h) // 6, fill=col)
    return label(img, title, max(10, w // 10), (255, 255, 255, 200))


def fragments(d, w, h, i):
    col = (190, 180, 160, 230)
    if i == 0:    # photo
        d.rectangle([w * .2, h * .25, w * .8, h * .75], fill=col, outline=(255, 255, 255, 255), width=6)
    elif i == 1:  # toy car
        d.rounded_rectangle([w * .15, h * .45, w * .85, h * .7], radius=20, fill=(200, 80, 70, 230))
        d.ellipse([w * .22, h * .62, w * .38, h * .78], fill=col)
        d.ellipse([w * .62, h * .62, w * .78, h * .78], fill=col)
    elif i == 2:  # ball
        d.ellipse([w * .25, h * .25, w * .75, h * .75], fill=(90, 150, 220, 230))
    else:         # key
        d.ellipse([w * .2, h * .35, w * .45, h * .6], outline=(230, 200, 90, 255), width=10)
        d.rectangle([w * .45, h * .45, w * .85, h * .5], fill=(230, 200, 90, 255))


def phone_strip(d, w, h, i):
    d.rounded_rectangle([w * .25, h * .08, w * .75, h * .92], radius=12, fill=(20, 20, 26, 255),
                        outline=(120, 120, 140, 255), width=3)
    if i == 0:
        return
    d.rectangle([w * .3, h * .18, w * .7, h * .8], fill=(80, 140, 230, 255) if i != 2 else (200, 60, 60, 255))
    d.text((w * .32, h * .44), {1: "Annem", 2: "3 Cev.", 3: "~~~"}[i], font=font(16), fill=(255, 255, 255, 255))


def truck_lights():
    img = Image.new("RGBA", (1024, 512), (0, 0, 0, 255))
    for cx in (340, 684):
        img.alpha_composite(soft_dot(360, (255, 245, 210), 1.3), (cx - 180, 76))
    return img


def logo():
    img = new(1024, 384)
    d = ImageDraw.Draw(img)
    d.text((90, 70), "ESİNTİ", font=font(190), fill=(255, 231, 163, 255))
    d.arc([700, 40, 980, 360], 200, 320, fill=(242, 193, 78, 255), width=10)  # feather hint
    return img


def void_far():
    img = gradient(1920, 1080, (5, 5, 8), (12, 10, 20))
    img.alpha_composite(specks(1920, 1080, 220, 0.5, 1.4, 90))
    return img.convert("RGB")


PANELS = {
    "intro": [("01", "Kalp monitörü düzleşir"), ("02", "Yağmur, kırık far ışığı"), ("03", "Boşlukta süzülen beden")],
    "cat": [("01", "Sokakta çocuk, köşede aç kedi"), ("02", "Kedinin gözleri"),
            ("redeem", "Çocuk kediyi seviyor"), ("fail", "Boş sokak, siyah duman")],
    "letter": [("01", "Kız mektubu uzatıyor"), ("02", "Yırtılan kâğıt"),
               ("redeem", "Birleşen mektup"), ("fail", "Karanlık odada yalnız")],
    "call": [("01", "Bar, kahkaha"), ("02", "Titreşen telefon: Annem"),
             ("redeem", "Sokak lambası altında telefon"), ("fail", "Hastane koridoru, boş sandalye")],
    "crash": [("01", "Şişe, hız göstergesi"), ("02", "Ağaca çarpma"), ("03", "Adam kaçıyor"),
              ("redeem", "Yol kenarında kadın"), ("fail", "Kırmızı-siyah boşluk")],
    "end": [("heaven", "Cennet: altın ışık"), ("hell", "Cehennem: kızıl uçurum"), ("void", "Hiçlik")],
}
PANEL_TINT = {
    "intro": ((6, 6, 10), (30, 26, 44)), "cat": ((30, 16, 8), (120, 70, 30)),
    "letter": ((10, 16, 26), (60, 80, 110)), "call": ((20, 6, 26), (90, 30, 80)),
    "crash": ((4, 8, 20), (90, 20, 24)), "end": ((8, 8, 12), (70, 60, 40)),
}


def manifest_v2():
    gold, soul, ghostc = (242, 193, 78, 230), (169, 199, 232, 235), (91, 58, 122, 220)
    save(strip(256, 384, 4, figure(soul), "idle"), "player/hero_idle.png")
    save(strip(256, 384, 4, figure(soul, 0.02, 0.08), "walk"), "player/hero_walk.png")
    save(strip(384, 384, 4, figure(soul, 0.0, 0.1), "attack"), "player/hero_attack.png")
    save(strip(768, 512, 4, lambda d, w, h, i: d.ellipse(
        [w / 2 - w * (0.1 + 0.1 * i), h * .2, w / 2 + w * (0.1 + 0.1 * i), h * .8], fill=(255, 250, 230, 200)),
        "wings"), "player/wings_open.png")
    save(single(512, 512, soul, "hero portrait"), "player/hero_portrait.png")
    save(strip(512, 768, 4, figure(gold, 0.02), "archangel"), "npc/archangel_idle.png")
    save(single(512, 512, gold, "archangel portrait"), "npc/archangel_portrait.png")
    save(strip(256, 320, 4, blob(ghostc), "ghost"), "enemies/ghost_float.png")
    save(void_far(), "env/void_far.png")
    save(strip(256, 256, 4, fragments), "env/void_fragments.png")
    save(panel("ESİNTİ", (5, 5, 8), (26, 30, 52)), "ui/title_bg.png")
    save(logo(), "ui/logo.png")
    # memories
    save(bg("Arka sokak (akşam)", (60, 30, 20), (150, 90, 50)), "memories/cat/bg.png")
    save(strip(256, 320, 4, figure((240, 200, 160, 235)), "çocuk"), "memories/cat/child_idle.png")
    save(strip(192, 160, 4, blob((230, 140, 60, 235)), "aç"), "memories/cat/cat_hungry.png")
    save(strip(192, 160, 4, blob((250, 170, 80, 235), 0.05), "yiyor"), "memories/cat/cat_eating.png")
    save(single(192, 128, (110, 80, 60, 220), "kedi"), "memories/cat/cat_dead.png")
    save(single(128, 96, (250, 250, 250, 240), "süt"), "memories/cat/bowl.png")
    save(bg("Lise sınıfı", (20, 30, 44), (70, 90, 110)), "memories/letter/bg.png")
    for n, c in (("teen_idle", (150, 170, 200)), ("teen_tear", (170, 150, 200)),
                 ("girl_idle", (240, 170, 200)), ("girl_cry", (200, 140, 170))):
        save(strip(256, 384, 4, figure((*c, 235)), n), f"memories/letter/{n}.png")
    save(single(256, 192, (255, 190, 210, 240), "mektup"), "memories/letter/letter.png")
    save(strip(128, 128, 4, lambda d, w, h, i: d.polygon(
        [(w * .2, h * (.2 + .05 * i)), (w * .8, h * .25), (w * (.75 - .05 * i), h * .8), (w * .25, h * .75)],
        fill=(245, 235, 210, 255)), "parça"), "memories/letter/pieces.png")
    save(bg("Bar (neon)", (30, 8, 34), (100, 30, 70)), "memories/call/bg.png")
    save(strip(320, 384, 4, figure((220, 160, 200, 235)), "gülüyor"), "memories/call/young_laugh.png")
    save(strip(320, 384, 4, figure((180, 160, 220, 235)), "telefon"), "memories/call/young_phone.png")
    save(strip(256, 384, 4, figure((80, 40, 90, 230), 0.05), "A"), "memories/call/friend_a.png")
    save(strip(256, 384, 4, figure((90, 30, 70, 230), 0.05), "B"), "memories/call/friend_b.png")
    save(strip(256, 384, 4, figure((40, 20, 50, 240), 0.08, 0.15), "kalabalık"), "memories/call/crowd.png")
    save(strip(128, 128, 4, phone_strip), "memories/call/phone.png")
    save(bg("Gece karayolu", (4, 8, 20), (30, 40, 70)), "memories/crash/bg.png")
    save(strip(640, 384, 4, lambda d, w, h, i: d.rounded_rectangle(
        [w * .1, h * .4, w * .8, h * .9], radius=40, fill=(60, 70, 90, 240)), "araba"),
        "memories/crash/car_crashed.png")
    save(strip(256, 384, 4, figure((150, 120, 100, 235), 0.03, 0.2), "adam"), "memories/crash/man_stumble.png")
    save(strip(256, 256, 4, blob((200, 170, 160, 220), 0.03), "eşi"), "memories/crash/wife_trapped.png")
    save(strip(256, 384, 4, figure((220, 190, 180, 235)), "eşi"), "memories/crash/wife_stand.png")
    save(truck_lights(), "memories/crash/truck_lights.png")
    for group, items in PANELS.items():
        top, bottom = PANEL_TINT[group]
        for name, title in items:
            save(panel(title, top, bottom), f"panels/{group}/{name}.png")


def main():
    manifest_v2()
    save(player(), "player/player.png")
    save(slash(), "player/attack_slash.png")
    save(archangel(), "npc/archangel.png")
    save(soft_dot(32, (190, 240, 255)), "fx/breeze_particle.png")
    save(soft_dot(256, (255, 255, 255), 1.6), "fx/glow_soft.png")
    save(soft_dot(48, (255, 205, 70), 1.2), "fx/wisp_yellow.png")
    save(wisp_black(), "fx/wisp_black.png")
    save(soft_dot(32, (110, 90, 130), 1.5), "fx/smoke_particle.png")
    save(specks(2048, 1080, 160, 0.6, 1.6, 140), "env/specks_far.png")
    save(specks(2048, 1080, 70, 1.2, 3.0, 200), "env/specks_mid.png")
    save(floor_dust(), "env/floor_dust.png")
    for kind, accent in MEM.items():
        for variant in ("scene", "redeemed", "failed"):
            save(memory_img(accent, variant, kind), f"memories/{kind}/{variant}.png")
    save(dialog_box(), "ui/dialog_box.png")
    save(ring(192, 22, (255, 255, 255, 50)), "ui/timer_ring_bg.png")
    save(ring(192, 22, (255, 255, 255, 255)), "ui/timer_ring_fill.png")
    save(key_e(), "ui/key_e.png")
    save(eyelid(), "ui/eyelid.png")
    save(icon(), "ui/icon.png")
    save(ghost(), "enemies/ghost.png")
    save(wings(), "player/wings.png")
    save(paper_piece(), "fx/paper_piece.png")
    save(rope(), "fx/rope.png")


if __name__ == "__main__":
    main()
