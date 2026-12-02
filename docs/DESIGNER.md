# Tasarımcı için görsel listesi

Stil kaynağı: `assets/style/hero_master.jpg` (senin çizimin). Claude yalnız temel karakter + arka planları AI ile üretti; bunlar taban/placeholder. Aynı ad + aynı boyutla üzerine kaydet → oyun kod değişmeden yeni görseli kullanır.

## Kurallar
- PNG, şeffaf arka plan (karakterler). Arka plan/panel: 1920×1080, alfa yok.
- Karakter şeritleri: 4 kare yan yana (`hframes=4`). Tek poz çizdiysen: `python tools/pose_to_strip.py poz.png assets/...png --frame WxH --mode idle|walk|still`.
- Karakter karenin alt-ortasına basar.

## Öncelik 1 — sadece tasarımcı (AI üretmedi)
| Dosya | Boyut | Ne |
|---|---|---|
| `assets/panels/intro/01-06.png` | 1920×1080 | Açılış sineması (v3.5, yoksa kod kompozisyonu): 01 bütün kanatlar · 02 tüyler yolunuyor · 03 düşüş · 04 araf/isimsiz · 05 Esinti gelir · 06 kanatlarını yeniden tasarla |
| `assets/panels/cat/{01,02,redeem,fail}.png` | 1920×1080 | Kedi anısı sahneleri |
| `assets/panels/letter/{01,02,redeem,fail}.png` | 1920×1080 | Mektup anısı |
| `assets/panels/call/{01,02,redeem,fail}.png` | 1920×1080 | Telefon anısı |
| `assets/panels/crash/{01,02,03,redeem,fail}.png` | 1920×1080 | Kaza anısı |
| `assets/panels/end/{heaven,hell,void}.png` | 1920×1080 | 3 final |
| `assets/ui/logo.png` | 1024×384 | "ESİNTİ" + tüy |
| `assets/ui/title_bg.png` | 1920×1080 | Başlık ekranı |
| `assets/player/hero_attack.png` | 4×384×384 | Vuruş |
| `assets/player/wings_open.png` | 4×768×512 | Kanat açılışı (cennet finali) |
| `assets/fx/wisp_yellow.png`, `wisp_black.png` | 4×128×128 | Sarı / siyah hüzme |

## Öncelik 2 — AI tabanı var, istersen yeniden çiz
Karakterler (`assets/memories/*/`, `npc/archangel_idle`, `enemies/ghost_float`) ve 4 anı arka planı. Tam liste + boyutlar: `docs/PLAN.md` §5.
