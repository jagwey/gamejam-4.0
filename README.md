# Esinti — GameJam 4.0

Tema: *Kanatlarını tasarla, rüzgarı arkana al*. Tasarım: [docs/GDD.md](docs/GDD.md).
Godot **4.7.2** (standard, GDScript), 2D, 1920×1080, stretch `canvas_items`.

## Çalıştırma

```sh
GODOT=C:/Users/Osman/tools/godot472/Godot_v4.7.2-stable_win64_console.exe
"$GODOT" --path . --editor                               # editörde aç
"$GODOT" --path .                                        # oyunu oynat
"$GODOT" --headless --path . -s res://tools/smoke_test.gd   # otomatik test (tüm yolu oynar)
python tools/generate_placeholders.py                    # eksik placeholder PNG'leri üretir
```

Kontroller: **WASD / oklar** hareket · **Sol tık / F** esinti dalgası (hayaletler) · **E** etkileşim / kapı aç / anıyı kurtar / mini oyun eylemi · **Space** diyalog/sahne ilerlet, seçimde Geç (ilk 1,2 sn kilitli) · **ESC** duraklatma ve ayarlar · jenerikte **Space** geç · finalde **R** yeniden başla / **M** ana menü.

Hikâyenin kaynağı: [docs/STORY.md](docs/STORY.md) (GDD ile çelişirse STORY geçerli).

## Klasör yapısı

```
project.godot
assets/<kategori>/<isim>.png     tüm görseller (placeholder → gerçek çizim, aynı ad)
data/memories/0N_<id>.tres       anı metinleri + görselleri (MemoryData)
scenes/
  main.tscn                      dünya: boşluk, melek, 4 anı, bitiş tetikleyici, HUD
  actors/  player, archangel, breeze (esinti), wisp (hüzme), ghost (kötü ruh)
  memory/  memory.tscn           tek anı adası (data ile beslenir)
  ui/      dialog_box (autoload "Dialog"), moment_timer, intro_eyes, theme.tres
scripts/
  autoload/game_state.gd         GameState: yellow_count, black_count, memory_results
  actors/  player, archangel, breeze, wisp, wisp_trail, ghost
  memory/  memory_data.gd (Resource), memory.gd (akış)
  ui/      dialog_box, moment_timer, intro_eyes
  world/   main.gd (akış), ending.gd (3 final), ghost_spawner.gd, infinite_strip.gd (sonsuz tekrar eden zemin/parallax)
tools/     generate_placeholders.py, smoke_test.gd
```

Akış (v2): canlı başlık ekranı (`scenes/title.tscn`) → 4 dizelik edebi prolog (`scripts/world/prologue.gd`) → göz açılır (`IntroEyes`) → Yankı 1 (`photo`) → Baş Melek (x=1900, felsefi soru-cevap) → 14.800 px Anılar Koridoru (4 oynanabilir anı kapısı/odası: kedi 3800, mektup 7000, cevapsız arama 10200, kaza 12800 — her odada 3 keşif noktası + ortam konuşma baloncukları; toplam 5 etkileşimli koridor yankısı) → Ayna Gölü (`MirrorPool`, x=14050) → final (14800). Kurtarılan anı oynanabilir mini oyuna geçer (`scripts/minigames/`: kâseyi bul ve taşı · 6 mektup parçası topla · kalabalığı yarıp 3. çalıştan önce telefonu aç · E spam ile kapıyı zorla, eşini yola taşı); kaybedilemez. Final: sarı > siyah = Cennet, siyah > sarı = Cehennem, eşit = Hiçlik → 10 sn `"Onun bir adı yoktu."` siyah ayna epilogu → gerçek ekip jeneriği (OSMAN, FATİH, AYDIN, ARDA, EDA) → `[R]` yeniden başla / `[M]` ana menü. Ses: `Audio` autoload, Music/SFX/Ambience bus, low-pass filtre ve kalıcı ayarlar.

### Yeni anı / metin değiştirme
`data/memories/*.tres` dosyasını editörde aç: `intro_lines`, `regret_lines`, `action_prompt`, `redeem_shout`, `redeem_lines`, `fail_lines`, `choice_seconds`, `redeem_flash`, `ghosts_on_redeem`, üç görsel. Kod değişmez.
Satır etiketleri: `[Konuşan] metin` (konuşan adı; `[] ` = adsız) · `[EKRAN] metin` (ekranda büyük yazı) · `[EFEKT] mektup|sicak_isik|duman` · `[HUZME]` (hüzme bu satırda çıkar; yoksa anı sonunda). Yeni anı = yeni `.tres` + `main.tscn`'de `scenes/memory/memory.tscn` instance'ı, `data` alanına ata.

### Kancalar
- **Düşmanlar:** `scripts/actors/player.gd` → `_apply_hits()`. `enemy_hurtbox` katmanında (layer 4, değer 8) olup `take_hit(damage, from)` metodu olan her Area2D/Body vurulur. Hayalet (`scripts/actors/ghost.gd`) bunu kullanır: 2 vuruşta dağılır; dokunursa geri itme + kısa karanlık titreme. `STEALS_WISP_ON_TOUCH := false` → `true` yapılırsa dokunuş son sarı hüzmeyi çalar.
- **Hayalet doğurma:** her kurtarıştan sonra `ghosts_on_redeem` kadar (anı 4: 3), aynı anda en fazla 4 (`scripts/world/ghost_spawner.gd`). Diyalog/final sırasında doğmaz; final başında temizlenir.
- **Final:** `scripts/world/ending.gd` → `play()`; sadece `GameState.get_ending()` (sayılar) belirler. Test için `play(&"heaven" | &"hell" | &"void")`.
- **Ekran flaşı / yazı:** `call_group("screen_flash", "flash", Color.WHITE)` · `call_group("screen_flash", "dark_flicker")` · `get_first_node_in_group("screen_text").show_big_text("...")`.

## Asset isimlendirme (tasarımcı için)

Kural: `res://assets/<kategori>/<isim>.png`. Gerçek çizimi **aynı ad ve aynı boyutla** üzerine kaydet; Godot editörü açılınca yeniden import eder, kod değişmez. Boyut değişirse çoğu yerde sorun olmaz ama konumlar bu boyutlara göre ayarlı. `generate_placeholders.py` var olan dosyanın **üzerine yazmaz** (`--force` hariç).
Pivot: karakterler **ayak ortası** zemine oturur (sprite merkezinin altında); şeffaf arka plan (PNG, RGBA).

| Dosya | Boyut (px) | Ne |
|---|---|---|
| `assets/player/player.png` | 96×160 | Oyuncu, sağa bakıyor (sola flip edilir) |
| `assets/player/attack_slash.png` | 160×96 | Vuruş izi, sağa doğru |
| `assets/npc/archangel.png` | 160×260 | Baş Melek |
| `assets/fx/breeze_particle.png` | 32×32 | Esinti parçacığı (beyaz/açık, toplamalı blend) |
| `assets/fx/glow_soft.png` | 256×256 | Yumuşak beyaz ışık lekesi (hale, ada ışığı) |
| `assets/fx/wisp_yellow.png` | 48×48 | Sarı hüzme çekirdeği |
| `assets/fx/wisp_black.png` | 48×48 | Siyah hüzme çekirdeği (kenarı mor) |
| `assets/fx/smoke_particle.png` | 32×32 | Siyah hüzme duman parçacığı |
| `assets/env/specks_far.png` | 2048×1080 | Uzak toz katmanı, **yatayda kesintisiz tekrar** |
| `assets/env/specks_mid.png` | 2048×1080 | Orta toz katmanı, yatayda tekrar |
| `assets/env/floor_dust.png` | 2048×256 | Zemin tozu şeridi, yatayda tekrar (yürüme şeridi ~y 60–200) |
| `assets/memories/cat/scene.png` | 640×400 | Anı 1 (çocukluk, kedi) – ilk hâl |
| `assets/memories/cat/redeemed.png` | 640×400 | Anı 1 – kurtarıldı |
| `assets/memories/cat/failed.png` | 640×400 | Anı 1 – kaçırıldı |
| `assets/memories/letter/scene.png` | 640×400 | Anı 2 (16 yaş, mektup) – ilk hâl |
| `assets/memories/letter/redeemed.png` | 640×400 | Anı 2 – kurtarıldı |
| `assets/memories/letter/failed.png` | 640×400 | Anı 2 – kaçırıldı |
| `assets/memories/call/scene.png` | 640×400 | Anı 3 (25 yaş, cevapsız arama) – ilk hâl |
| `assets/memories/call/redeemed.png` | 640×400 | Anı 3 – kurtarıldı |
| `assets/memories/call/failed.png` | 640×400 | Anı 3 – kaçırıldı |
| `assets/memories/crash/scene.png` | 640×400 | Anı 4 (37 yaş, kaza) – ilk hâl |
| `assets/memories/crash/redeemed.png` | 640×400 | Anı 4 – kurtarıldı |
| `assets/memories/crash/failed.png` | 640×400 | Anı 4 – kaçırıldı |
| `assets/ui/timer_ring_bg.png` | 192×192 | "An kaçıyor" halkası arka planı |
| `assets/ui/timer_ring_fill.png` | 192×192 | Halkanın dolan kısmı (beyaz çiz, kod renklendirir) |
| `assets/ui/key_e.png` | 64×64 | E tuşu ikonu |
| `assets/ui/eyelid.png` | 1920×700 | Göz kapağı (siyah, alt kenar yumuşak); alt kapak bunun dikey flip'i |
| `assets/ui/icon.png` | 128×128 | Uygulama ikonu |
| `assets/enemies/ghost.png` | 96×128 | Kötü ruh / hayalet (yarı saydam çizilebilir; kod ayrıca %60 opaklık verir), ayak ortası pivot |
| `assets/player/wings.png` | 240×150 | Cennet finali kanatları (oyuncunun arkasında, merkez sırt hizası) |
| `assets/fx/paper_piece.png` | 24×18 | Mektup parçası (anı 2 birleştirme efekti) |
| `assets/fx/rope.png` | 64×24 | Cehennem finali ip dokusu, **yatayda kesintisiz tekrar** (Line2D tile) |

v2 ek dosyalar (strip'lerde kare sayısı genişlik/kare boyundan hesaplanır):

| Dosya | Ne |
|---|---|
| `assets/player/hero_idle.png`, `hero_walk.png` | Oyuncu durma ve yürüme animasyon strip'leri (kare 256×384) |
| `assets/player/hero_attack.png` | Esinti Dalgası ışık dalgası animasyon strip'i (kare 384×384) |
| `assets/player/wings_open.png` | Cennet finali kanat açılma strip'i (kare 768×512) |
| `assets/npc/archangel_idle.png`, `archangel_portrait.png` | Baş Melek nefes strip'i (kare 512×768) ve şeffaf diyalog büst portresi |
| `assets/portraits/*.png` | Diyalog kutusu şeffaf chibi portreleri (`hero`, `child`, `cat`, `girl`, `teen`, `young`, `wife`) |
| `assets/fonts/*.ttf` | SIL OFL 1.1 Türkçe tam destekli değişken fontlar (`Lora-Regular`, `Lora-Italic`, `Nunito-Regular`) |
| `assets/shaders/*.gdshader` | Atmosfer ve efekt shader'ları (`vignette_grain`, `pulse_ring`, `water_reflect`) |
| `assets/env/void_far.png`, `void_fragments.png` | Uzak boşluk katmanı · yol kenarı anı parçaları (kare 256×256) |
| `assets/env/door_<anı>.png`, `echo_<nesne>.png` | Sembolik anı kapıları · koridor yankısı nesneleri |
| `assets/memories/<anı>/bg.png` | Anı odası arka planı 1920×1080 |
| `assets/memories/cat/bowl.png` · `letter/pieces.png` (kare 128×128), `letter.png` · `call/crowd.png` (kare 256×384), `phone.png` · `crash/car_crashed.png`, `truck_lights.png`, `wife_trapped.png` | Mini oyun nesneleri |

Not: `assets/_probe/` görsel üretim testine ait, oyun kullanmıyor.
