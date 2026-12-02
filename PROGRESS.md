# PROGRESS — GameJam 4.0

## Tema
"Kanatlarını tasarla, rüzgarı arkana al"
Yön: felsefi oyun (detaylar kullanıcıdan bekleniyor)

## Konsept (kullanıcıdan, 2026-12-01)
Ölen karakter simsiyah boşlukta uyanır, esintiyi takip eder, baş melekle karşılaşır ("dümdüz ilerle, günahlarınla ve kötü ruhlarla karşılaşacaksın").
Yolda hayatından günah anları (anılar):
1. Çocukluk: aç kediyi beslemedi, kedi öldü. E → besler ("HAYIRRR BU KEZ BUNA İZİN VERMEM"); geçerse kedi ölür, siyah duman.
2. 16-17 yaş: sevilen kızın aşk mektubunu yırttı, kız depresyona girdi. E → mektubu birleştirir, sarı hüzme peşe takılır; geçerse siyah hüzme.
3. 25 yaş: BOŞ (içerik yok)
4. 37 yaş: alkollü, hızlı araba kullanıyor, ağaca çarpıyor; eşini bırakıp kaçıyor, tır çarpıp ölüyor. E → eşi kurtarır, beyaz parlama ("bazen başkalarını kurtarmak gerekir").
Kurtarılan her şey = sarı hüzme, kurtarılmayan = siyah.
Kontroller: WASD hareket, sol tık vurma (hayalet), E kurtar, Space diyalog ilerlet / seçimde Geç (ilk 1 sn kilitli), R finalde yeniden başla.
Ref: attachment "şimdi karakter gözlerini bir simsiy.txt"

## Durum
- [x] Repo hazır (boş, main)
- [x] Oyun konsepti alındı
- [x] Cevaplar: "sağ-sol som" = sonsuz boşluk; siyah hüzmeler sadece takip eder, sayıları cennet/cehennemi belirler; 25 yaşı Claude yazdı ("Cevapsız Arama", docs/GDD.md)
- [x] Final + tam hikâye geldi → docs/STORY.md (asıl kaynak). Cennet/cehennem/eşit final, 37'de ret = "BENCİLSİN", iyi seçim = hayaletler (sol tık)
- [x] Hikâyenin tamamı + final kodu (2026-12-01): STORY.md metinleri, [E] Kurtar / [SPACE] Geç (1 sn Space kilidi), hayaletler (2 vuruş, dokununca itme), 3 final (Cennet/Cehennem/Boşluk) + [R] yeniden başla. Smoke test tüm finalleri kapsıyor ve geçiyor
- [ ] Açık: bakış açısı (varsayılan yandan + dar derinlik). Sol tık = hayaletler (karar verildi)
- [x] GDD: docs/GDD.md
- [x] Godot iskeleti (2026-12-01): intro göz açılışı, esinti, Baş Melek, 4 anı (data .tres), an-kaçıyor sayacı (E kurtarır / süre=siyah, Space seçim yapmaz), sarı/siyah hüzme zinciri, GameState, sol tık vuruş kancası, bitişte sayaç yer tutucusu. Smoke test geçiyor: `tools/smoke_test.gd`. Asset listesi README.md
- [x] Görsel üretimi: Google Flow (Nano Banana 2.1) ile chibi 4 anı arka planı + 17 karakter/kedi sprite'ı üretildi ve oyuna işlendi (`assets/style/hero_master.jpg` stili)
- [x] Geri bildirim (2026-12-01): "grafik çok kötü, oyun 20 sn". Plan v2: docs/PLAN.md (hedef 10-12 dk, panel/cutscene, mini oyunlar, asset manifest). tools/process_sprite.py (chroma key + grid → şerit) hazır
- [x] v2 kod (cutscene, mini oyun, ara yollar, başlık, jenerik) · tamamlandı ve smoke test PASSED
- [x] v2/v3 temel chibi görseller: 4 anı BG + 17 karakter/kedi sprite'ı tamamlandı (panel/final/fx/logo tasarımcıda: `docs/DESIGNER.md`)
- [x] STİL v3 (kullanıcı 2026-12-01): ekibin chibi çizimi = tek stil kaynağı → assets/style/hero_master.jpg (+ _cut.png). Ana karakter ADSIZ. hero_idle/walk/portrait bu çizimden üretildi (eskiler assets/_raw/core/old_style/). PLAN §4 güncellendi. tools/pose_to_strip.py (tek poz → 4 kare şerit).
- [x] Kapsam (kullanıcı 2026-12-01): "tasarımcı var, temel görseller yeter" → AI sadece karakter tek poz + 4 anı BG; panel/final/fx/logo tasarımcıda → docs/DESIGNER.md.
- [x] Google Flow + Flow Music (Lyria 3.5): 21 temel chibi görsel + 11 özgün sahne müziği (`assets/audio/music/*.ogg`) ve 22 CC0/CC-BY SFX (`assets/audio/sfx/*.ogg`) üretildi (`assets/audio/ATTRIBUTION.md`)
- [x] EPİLOG (kullanıcı 2026-12-01): her finalden sonra `"Onun bir adı yoktu."` + 10 sn tamamen `#000000` siyah yansıma ekranı eklendi (`scripts/world/ending.gd`)
- [x] RELEASE (2026-12-01): smoke test → Windows export (`build/windows/Esinti.exe`) → `C:\Users\Osman\Games\Esinti` kurulum + masaüstü kısayolu → git commit/push + `gh release create v1.0`
- [x] v2.0 (2026-12-02): Mürekkep & Altın Esinti UI/UX/GUI (SIL OFL 1.1 değişken Lora/Nunito fontlar + `FontVariation`, şeffaf chibi portreler, `Atmosphere`/`PauseMenu`/`FeatherHUD`/`SpeechBubble`/`InteractPrompt`), placeholder'ların temizlenip stil uyumlu v2.0 asset ve shader'ların eklenmesi, 14.800 px Anılar Koridoru (4 oynanabilir anı odası + keşif noktaları, 5 `CorridorEcho`, felsefi Başmelek S&C, `MirrorPool`), barışçıl Esinti Dalgası, 1. tekil Türkçe senaryo, saf motor içi 3 son + gerçek ekip jeneriği (OSMAN, FATİH, AYDIN, ARDA, EDA), `smoke_test.gd` tam geçiş (`SMOKE EXIT: 0`) → Windows export + `Esinti-v2.0-win64.zip` → `C:\Users\Osman\Games\Esinti` kurulum güncellemesi → git commit/push + `gh release create v2.0`
- [x] v2.0.1 (2026-12-02): 4 SFX ses seviyesi dengelemesi (`truck_horn`, `glass_clink`, `hit`, `paper_flutter`), yinelenen `_alt`/`CREDITS.md` temizliği, `README.md` v2 düzeltmeleri, `smoke_test.gd` tam geçiş → Windows export + `Esinti-v2.0.1-win64.zip` → `C:\Users\Osman\Games\Esinti` güncellemesi → git commit/push + `gh release create v2.0.1`
- [x] v3.2 HD-2D / 3D (2026-12-02): Gerçek Godot 3D/2.5D mimari (Mullet MadJack & HD-2D esinli Gotik Anılar Koridoru, canlı 3D başlangıç ekranı, Undertale monokrom seçim UI + kısaltılmış 4.5 sn Prolog, ayaksız kuyruklu uçan ruh kahraman `hero_spirit_cut.png` + `spirit_hero.gdshader` + kor izli portre, el çizimi 3D kapılar + animasyonlu açılış, 48° Havadan Ruh Görüşü ve shader ruh alevleri, `ink_outline.gdshader` + `starry_sky.gdshader` + `light_shaft.gdshader` + `mirror_water.gdshader`, tam duvarlı 4 orantılı anı odası + el çizimi 2.5D prop'lar), `smoke_test.gd` tam geçiş (`SMOKE EXIT: 0`) + 11 açılı gerçek Vulkan GPU doğrulama (`v32_01..v32_11`) → Windows export → `C:\Users\Osman\Games\Esinti` kurulumu
- [x] v3.3 (2026-12-02): Boyalı el çizimi 3D Esinti Rüzgâr Formu (`WindGust3D` + `wind_brush.png` + `wind_ribbon.gdshader`, fare/WASD yönlendirme, 0.36x bullet-time, 35ms hit-stop, kamera sarsıntısı, dönüş parçacıkları, fener uyandırma, Ruh Görüşü altın kıvılcım güçlendirmesi, mektup/kalabalık oda içi rüzgâr süpürmesi), ortak hizalı 4 canlı yüz ifadesi (`neutral`, `surprised`, `sad`, `angry`) + seçim gezintisiyle senkronize portreler, sıfır eğimli kesintisiz 2.5D anı odaları (`FOV 34°`, `roll 0°`) ve düz koridor kamerası (`FOV 46°`), ahlaki gökyüzü/kor/sis tepkisi, 6 kare animasyonlu yanan Cehennem sonu (`hero_hell_burn_strip.png`), el çizimi mürekkep/fırça/tüy HUD ve UI (`sketch_frame.png`, `brush_banner.png`, `feather_{empty,gold,ash}.png`), `smoke_test.gd` tam geçiş + 11 açılı gerçek Vulkan görsel doğrulama → Windows export (`Esinti-v3.3-win64.zip`) + `C:\Users\Osman\Games\Esinti` kurulumu + GitHub Release `v3.3`
- [x] v3.4 (2026-12-02): Gerçek 3D cel-shaded ruh kahraman (#241816 mürekkep konturu, 360° baş/saç, kravat, sallanan 3D hayalet kuyruk, ekip yüz ifadeleri `hero_face_*.png`), koridor+odalarda ~44° yüksek 3/4 kamera + otomatik kemer/duvar kesme (cutaway), 4 anı odası gerçek 3D açık-ön diorama (oda başına set, katı engeller), kahraman ışığında falloff + oda `light_scale`, Baş Melek kullanıcının kendi çizimi (`archangel_master`), `smoke_test.gd` tam geçiş + 12 açılı Vulkan doğrulama (`build/shots_v34/`) → Windows export (`Esinti-v3.4-windows.zip`) + GitHub Release `v3.4` + `C:\Users\Osman\Games\Esinti` kurulumu
- [x] v3.5 (2026-12-02): v3.4.1 görsel düzeltmeler (çocuk NPC ölçeği, kedi odası renk, kâğıt sprite 30°) + 3D kahramanda kırık kanatlar (sol kanat kırık, çaresiz çırpınma, 0/4 anı tüyüyle onarım, cennet sonunda `wings_open` açılır) + 6 panelli açılış sineması (Ken Burns, basılı tut-geç, `assets/panels/intro/0N.png` varsa kullanır) + Esinti ayrı rehber varlık (oyuncunun 1.7–3 m önünde, F/Sol Tık ile görev) + Baş Melek kadrajı/cutaway + `smoke_test.gd` PASSED + Vulkan çekimleri `build/shots_v35/` → `build/Esinti-v3.5-windows.zip` + GitHub Release `v3.5` + kurulum
- [x] Motor / teknoloji seçimi (Godot 4.7.2, 2D)
- [x] Core loop prototipi (iskelet içinde; düşmanlar ve final yok)

## Kararlar
- Motor: Godot 4.7.2 standard (GDScript), v3.2'den beri 3D/2.5D HD-2D
  - Exe: `C:\Users\Osman\tools\godot472\Godot_v4.7.2-stable_win64_console.exe`
  - Export template 4.7.2.stable kurulu
- Süre: ~15 saat kaldı (2026-12-01 itibarıyla), ekip 4 kişi
- Görseller: ekipte tasarımcı var. Claude AI ile ilk/placeholder görselleri üretir, tasarımcı düzenler

## Görsel/animasyon hattı
- Kullanıcı 2D görselleri verir → Claude frame/animasyon üretir
- Erişim: Nim'de Nano Banana Pro Edit (25 kr/görsel), Nano Banana 2.1 Edit (8 kr), Veo 3.1 Fast (200 kr/8 sn), Seedance 2 Fast (125 kr/5 sn)
- ENGEL: Nim kredisi 0 (2026-12-01). Gemini/fal API anahtarı yok. ffmpeg + python var.
- Plan: döngü animasyonları → Nano Banana ile tek görselde sprite sheet grid; karmaşık hareket → Veo yeşil ekran → ffmpeg ile frame çıkar + chroma key

## Ajan defteri
- AI görsel testi · antigravity/gemini-4-neon · assets/_probe/ · bitti · generate_image çalışıyor (referans görsel destekli, max 16:9, JPG çıktı, alfa yok). Kalan: karakterler için düz renk arka plan + key ile PNG alfa
- Godot iskeleti · claudeAgent/claude-opus-5-5 · project.godot, scenes/, scripts/, data/, tools/, assets/ (player,npc,fx,env,memories,ui), README.md, .gitignore · durum: bitti · import+headless run temiz, smoke test PASSED · kalan: düşmanlar (player.gd `_apply_hits` kancası), final (main.gd `_on_end_reached`), gerçek görseller (README tablosu), ses
- STORY.md uygulaması (anı metinleri, E/Space seçimi, hayaletler, 3 final) · claudeAgent/claude-opus-5-5 · data/memories/*.tres, scripts/ui/moment_timer.gd, scripts/memory/, scripts/actors/ghost*, scripts/world/main.gd, scenes/, tools/, README.md, docs/GDD.md · bitti · anı metinleri STORY.md'den, E/Space seçimi + hint, hayaletler (ghost.gd/ghost_spawner.gd), ending.gd (3 final + R restart), 4 yeni placeholder (ghost, wings, paper_piece, rope), smoke test genişletildi ve PASSED · kalan: gerçek görseller, ses, final efektlerinin gözle ayarı
- PLAN v2 kod + ayna epiloğu + test · antigravity_2/gemini-4-neon (devir ← claudeAgent) · scripts/, scenes/, data/, tools/smoke_test.gd, project.godot · bitti · başlık ekranı, mini oyunlar, 10 sn #000000 ayna epiloğu ("Onun bir adı yoktu."), jenerik + CC-BY atıfı ve runtime düzeltmeleri tamamlandı; `smoke_test.gd` PASSED
- Görsel v3 chibi temel varlıklar (Google Flow Nano Banana 2.1) · antigravity/gemini-4-neon · assets/memories/*, assets/npc/archangel_idle.png, assets/enemies/ghost_float.png · bitti · 21/21 tamamlandı (4 anı BG 1920x1080 + 17 karakter/kedi sprite'ı yeşil despill + #050508 QA temiz; hamlar `assets/_raw/*/v3/`, eskiler `old_style/`)
- Ses SFX + Google Flow Music (Lyria 3.5) · antigravity_2/gemini-4-neon (devir ← antigravity_3 ← claudeAgent) · assets/audio/sfx, assets/audio/music, assets/audio/ATTRIBUTION.md, assets/_raw/music_cc0 · bitti · 22/22 SFX (CC0/CC-BY, 44.1kHz OGG) + 11/11 Flow Music (Lyria 3.5 Instrumental, 44.1kHz OGG) + 11 CC0 yedek doğrulandı
- Canlı hikâye kitabı doğrulama (cutscene/mini oyun/final/jenerik) · claudeAgent/claude-opus-5-5 · scripts/minigames/*, scripts/world/{main,ending,path_dressing}.gd, scripts/actors/archangel.gd, scripts/ui/{title_screen,credits}.gd, tools/smoke_test.gd · bitti · v2.0 commit'inde (ea88432) entegre; headless import temiz, smoke_test 3 final + 4 mini oyun PASSED · kalan: gerçek oyunda süre/zorluk elle test (yürüyüş araları ~30 sn sıkıcı olabilir)
- Ses SFX + yedek müzik (v2.0.1 temizlik) · claudeAgent/claude-opus-5-5 · assets/audio/sfx/{truck_horn,glass_clink,hit,paper_flutter}.ogg, assets/_raw/.gdignore · bitti · yinelenen `_alt/` ve `CREDITS.md` v2.0.1'de temizlendi, 4 SFX dengelendi (`truck_horn` -16.1 LUFS, `glass_clink` -17.8 LUFS, `paper_flutter` -16.8 LUFS, `hit` -23.7 LUFS; tümünde max ≤ -1.5 dB), import + `smoke_test.gd` PASSED
- v3.4 bitirme (smoke fix, 3D rig/kamera/odalar doğrula, görsel test, export, release, kurulum) · claudeAgent/claude-opus-5-5 · scripts/world3d/*, tools/smoke_test.gd, PROGRESS.md · bitti · smoke PASSED, 3D oda setleri + kahraman ışık düzeltmesi, Vulkan görsel test, export, release v3.4, kurulum (antigravity kotası dolmuştu, devir)
- Baş melek = kullanıcı çizimi (yüzsüz, mavi kimono) · ana thread · assets/style/archangel_master{.jpg,_cut.png}, assets/npc/archangel{,_idle,_portrait}.png · bitti · eski AI melek assets/_raw/core/old_style/*_v34ai.png; script'ler bunu ezmemeli
- v3.4 ana thread doğrulama · bitti · melek koridorda kullanıcı çizimi (shots_v34/v34_03). failed.png eski değil, anı .tres'lerinde kullanılıyor. build/.gdignore eklendi. Kalan: kâğıt NPC billboard eğimi, odada kahraman/NPC ölçek farkı, kedi odası aşırı turuncu
- v3.5 (v3.4.1 görsel düzeltmeler + kırık kanat/araf açılış sinematiği + ayrı Esinti varlığı + hata avı) + release + kurulum · claudeAgent/claude-opus-5-5 · scripts/world3d/*, scripts/world/prologue.gd, scripts/ui/*, tools/{smoke_test,capture_v35,capture_wings}.gd, docs/{DESIGNER,PLAN}.md, PROGRESS.md · bitti · kırık kanat rig + onarım, 6 panel açılış (hero kuyruk alfa fade), Esinti önde/ayrı/kısa iz, melek kadrajı + kemer cutaway, smoke PASSED, shots_v35, export+zip, release v3.5, kurulum · kalan: el yazısı font yok (Lora italic), 3D tüyler stilize, feather_hud.gd/wind_node_3d.gd'de kozmetik 'Wind Form' yorumları
