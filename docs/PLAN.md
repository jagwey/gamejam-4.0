# PLAN v2 — "Esinti" sunum sürümü

Sorun (v1): grafikler düz şekil, oyun ~20 sn. Hedef: **10–12 dk**, resimli/animasyonlu hikâye, sunuma hazır.
> **v3.5 tema mantığı: kırık kanat/araf, ayrı Esinti.** Kahraman kırık kanatlarla arafa düşer (açılış 6 panel); her anı tüyü kanadı bir adım onarır, cennet sonunda kanatlar açılır. Esinti oyuncunun formu değil, önden yol gösteren ayrı sarı/beyaz rüzgâr varlığıdır.

Kaynak hikâye: `docs/STORY.md` (değişmez). Bu dosya tasarım + görsel listesi (asset manifest). Kod ve görsel ajanları bu listeye göre paralel çalışır; dosya adı = sözleşme.

## 1. Süre bütçesi (~11 dk)
| Bölüm | İçerik | Süre |
|---|---|---|
| Başlık ekranı | logo, menü, esinti animasyonu | — |
| Açılış | 3 resimli panel (karanlık, kalp atışı durur, nefes) → gözler açılır | 0:45 |
| Boşluk + esinti | yürüyüş, fısıltılar, esinti takibi | 0:45 |
| Baş melek | büyük sahne, 6–8 satır diyalog, kanat çırpması | 1:00 |
| Anı ×4 | her biri: giriş paneli → canlı sahne → pişmanlık → seçim → **mini oyun** (kurtarırsa) → sonuç paneli | 4 × ~1:45 |
| Ara yollar ×4 | 30–45 sn yürüyüş: uçan anı kırıntıları (fotoğraf, oyuncak), fısıltılar, hayalet dalgaları | 4 × 0:35 |
| Final | 3 paneli + animasyon + söz | 1:00 |
| Jenerik | ekip adları | 0:20 |

## 2. Anlatım tekniği: "canlı hikâye kitabı"
AI kare kare tutarlı animasyonda kötü; panel illüstrasyonda çok iyi. O yüzden:
- **Paneller** (1920×1080 tam ekran illüstrasyon): Ken Burns (yavaş pan/zoom), çapraz geçiş, sinematik siyah bantlar, üstüne parçacık (toz, yağmur, kıvılcım), alt yazı. Bu "animasyonlu hikâye" hissini verir.
- **Canlı sahneler** (anı adası): arka plan + 2×2 grid sprite sheet karakterler (4 kare döngü: nefes/titreşim/el hareketi) + tween (kayma, sallanma) + ışık.
- **Oyuncu ve melek**: 4 kare yürüme/bekleme/vuruş.

## 3. Mini oyunlar (E = kurtar seçince başlar, kaybedilemez ama emek ister)
1. **Kedi** — yakındaki çöp kutusu/raf: süt kâsesini bul (3 yerden biri parlar), kediye taşı. Kedi zayıf zayıf peşinden gelir.
2. **Mektup** — yırtık 6 parça rüzgârla odaya savrulur; hepsini topla (bazıları uçuşur, kovala), sonra parçalar birleşir.
3. **Telefon** — bar kalabalığı silüetleri arasından telefona ulaş (kalabalık itiyor), 3. çalış bitmeden E. Ulaşınca anne konuşması.
4. **Kaza** — araba duman içinde, tır farları yaklaşıyor: E'ye art arda bas (kapıyı zorla, kemeri çöz), sonra eşi yol kenarına taşı. Farlar yaklaştıkça ekran beyazlar.
Space = reddet (ilk 1 sn kilitli) kuralı aynen kalır.

## 4. Görsel stil (STYLE BIBLE) — v3 (2026-12-01): TEK KAYNAK kullanıcının çizimi
- **ANA REFERANS:** `assets/style/hero_master.jpg` (ekibin çizimi; kesilmiş hâli `hero_master_cut.png`). Bütün görseller bu çizimin stilinde. Eski `style_key.png`/`hero_ref.png` (yarı gerçekçi) GEÇERSİZ, sadece kompozisyon fikri için bakılabilir.
- **Stil:** chibi / sevimli-hüzünlü 2D, büyük kafa (boy ≈ 2.2 kafa), ince koyu kahve kontur, düz cel boyama + yumuşak hafif gölge, soluk-mat renkler (kahve, gri, ten, tek vurgu rengi: lacivert kravat), sade yüz: yarı kapalı yorgun gözler, nokta burun, düz çizgi ağız. Yara/çizik detayları kırmızımsı. Kâğıt dokusu yok, gerçekçilik yok, anime parıltısı yok.
- **Ana karakter:** ADSIZ. 37 yaş ruh hâli = çizimdeki hâli (yırtık kahve ceket, lacivert kravat, yüzde morluk/çizik, alt gövde aşağı doğru solarak kaybolur = hayalet). Çocuk (8), lise (16-17), 25 yaş hâlleri AYNI yüz/saç, aynı chibi oran, yaşa göre kıyafet. Diğer karakterler (kedi, kız, arkadaşlar, anne, eş) aynı chibi dilde.
- **Dünya:** simsiyah boşluk; tek ışık kaynakları anılar, esinti, hüzmeler. Kontrast çok yüksek.
- **Teknik (eski, v2):** ~~el boyaması yarı gerçekçi~~ → yukarıdaki chibi kuralı geçerli.
- **Palet:** boşluk #050508; esinti/sarı hüzme altın #F2C14E–#FFE7A3; siyah hüzme/hayalet mor-siyah #1A0F24 + #5B3A7A kenar; ruh (ana karakter) soluk buz mavisi #A9C7E8 parıltı; anılar kendi sıcaklığında (çocukluk turuncu akşam, lise soğuk mavi-gri, bar mor-kırmızı neon, kaza gece mavi + kırmızı farlar).
- **Karakter:** ana karakter 37 yaşında, kısa koyu saç, hafif sakal, koyu ceket; ruh hâlinde yarı saydam, buz mavisi ışıltı. Çocuk/genç/25/37 hâlleri aynı yüz hatları.
- **Arka planı silme:** sprite'lar **düz #00FF00 yeşil** zeminde üretilir (yeşil öğe olmayacak), ışık efektleri **siyah** zeminde. Sonra `tools/process_sprite.py`.
- **Sprite sheet:** 1:1 görselde **2×2 ızgara, 4 kare**, karakter her karede aynı boyut/konum, sadece poz değişir.

## 5. ASSET MANIFEST (dosya adı = sözleşme)
Kısaltmalar: `P` = panel 1920×1080 JPG/PNG (alfa yok) · `BG` = arka plan 1920×1080 · `S4` = 4 karelik şerit PNG alfa, verilen kare boyutu (`process_sprite.py --cols 2 --rows 2 --frame WxH`) · `S1` = tek sprite PNG alfa.

### Çekirdek (core)
| Dosya | Tür | Kare | Açıklama |
|---|---|---|---|
| `assets/style/style_key.png` | ref | — | stil anahtarı: ruh karakteri + melek + hayalet + hüzme aynı karede (ajanlar referans alır) |
| `assets/style/hero_ref.png` | ref | — | ana karakter karakter sayfası (ön/yan, 8/16/25/37 yaş yüzleri) |
| `assets/player/hero_idle.png` | S4 | 256×384 | ruh, yandan, sağa bakar, nefes alır |
| `assets/player/hero_walk.png` | S4 | 256×384 | ruh yürüyüş döngüsü sağa |
| `assets/player/hero_attack.png` | S4 | 384×384 | ışık savuruşu |
| `assets/player/wings_open.png` | S4 | 768×512 | kanat açılması (kapalı→tam açık), arkadan takılır |
| `assets/player/hero_portrait.png` | S1 | 512×512 | diyalog portresi |
| `assets/npc/archangel_idle.png` | S4 | 512×768 | baş melek, büyük kanatlar, yavaş çırpış |
| `assets/npc/archangel_portrait.png` | S1 | 512×512 | |
| `assets/enemies/ghost_float.png` | S4 | 256×320 | kötü ruh, mor-siyah duman gövde, boş göz |
| `assets/fx/wisp_yellow.png` | S4 additive | 128×128 | sarı hüzme nabız |
| `assets/fx/wisp_black.png` | S4 | 128×128 | siyah duman hüzme |
| `assets/env/void_far.png` | BG | 1920×1080 | çok uzak sis/yıldız tozu, neredeyse siyah, yatay döşenebilir |
| `assets/env/void_fragments.png` | S4 | 256×256 | uçan anı kırıntıları (fotoğraf, oyuncak araba, top, anahtar) |
| `assets/ui/title_bg.png` | P | | başlık ekranı: boşlukta ruh, uzakta esinti |
| `assets/ui/logo.png` | S1 | 1024×384 | "ESİNTİ" yazısı, tüy motifi |
| `assets/panels/intro/01..03.png` | P | | 01 karanlıkta kalp monitörü çizgisi düzleşir, 02 yağmur, kırık far ışığı (detay yok), 03 boşlukta süzülen beden |

### Anı 1 — Kedi (8 yaş, turuncu akşam, mahalle arka sokağı)
| `assets/memories/cat/bg.png` | BG | | arka sokak, eski apartman, çöp kutusu, akşam ışığı |
| `assets/memories/cat/child_idle.png` | S4 | 256×320 | çocuk topla oynuyor, kediye bakmıyor |
| `assets/memories/cat/cat_hungry.png` | S4 | 192×160 | zayıf kedi miyavlıyor |
| `assets/memories/cat/cat_eating.png` | S4 | 192×160 | kâseden içiyor |
| `assets/memories/cat/cat_dead.png` | S1 | 192×128 | yere uzanmış, hareketsiz (sert değil, hüzünlü) |
| `assets/memories/cat/bowl.png` | S1 | 128×96 | süt kâsesi |
| `assets/panels/cat/01..02.png` | P | | 01 çocuk sokakta, köşede aç kedi; 02 kedinin gözleri yakın plan |
| `assets/panels/cat/redeem.png` / `fail.png` | P | | çocuk kediyi seviyor, sıcak ışık / boş sokak, siyah duman |

### Anı 2 — Mektup (16-17 yaş, lise sınıfı, soğuk mavi-gri)
| `assets/memories/letter/bg.png` | BG | | lise sınıfı, sıralar, pencereden soğuk ışık |
| `assets/memories/letter/teen_idle.png` | S4 | 256×384 | genç, umursamaz duruş |
| `assets/memories/letter/teen_tear.png` | S4 | 256×384 | mektubu yırtıyor |
| `assets/memories/letter/girl_idle.png` | S4 | 256×384 | utangaç kız, elleri önünde |
| `assets/memories/letter/girl_cry.png` | S4 | 256×384 | yüzünü kapatmış |
| `assets/memories/letter/letter.png` | S1 | 256×192 | pembe zarflı mektup |
| `assets/memories/letter/pieces.png` | S4 | 128×128 | 4 farklı yırtık parça (6 parça için tekrar/döndür) |
| `assets/panels/letter/01..02.png` | P | | 01 kız mektubu uzatıyor; 02 yırtılan kâğıt yakın plan |
| `assets/panels/letter/redeem.png` / `fail.png` | P | | birleşen mektup, kız gülümsüyor / kız karanlık odada yalnız |

### Anı 3 — Telefon (25 yaş, bar, mor-kırmızı neon)
| `assets/memories/call/bg.png` | BG | | loş bar, neon, masa |
| `assets/memories/call/young_laugh.png` | S4 | 320×384 | oturmuş, bardak kaldırıyor, gülüyor |
| `assets/memories/call/young_phone.png` | S4 | 320×384 | telefonu kulağına götürmüş, ciddi |
| `assets/memories/call/friend_a.png`, `friend_b.png` | S4 | 256×384 | gülen arkadaş silüetleri |
| `assets/memories/call/crowd.png` | S4 | 256×384 | dans eden kalabalık silüeti (mini oyun engeli) |
| `assets/memories/call/phone.png` | S4 | 128×128 | kare1 kapalı, kare2 "Annem" arıyor, kare3 "3 Cevapsız Arama", kare4 titreşim |
| `assets/panels/call/01..02.png` | P | | 01 bar genel, kahkaha; 02 masada titreşen telefon yakın plan "Annem" |
| `assets/panels/call/redeem.png` / `fail.png` | P | | dışarıda sokak lambası altında telefonda konuşan genç / sabah, hastane koridoru boş sandalye |

### Anı 4 — Kaza (37 yaş, gece yolu, mavi + kırmızı)
| `assets/memories/crash/bg.png` | BG | | gece karayolu, yol kenarında büyük ağaç |
| `assets/memories/crash/car_crashed.png` | S4 | 640×384 | ağaca çarpmış araba, duman (4 kare duman) |
| `assets/memories/crash/man_stumble.png` | S4 | 256×384 | sarhoş, sendeleyen adam |
| `assets/memories/crash/wife_trapped.png` | S4 | 256×256 | araç içinde baygın kadın (yan pencereden) |
| `assets/memories/crash/wife_stand.png` | S4 | 256×384 | kurtarılmış kadın, yol kenarında ayakta |
| `assets/memories/crash/truck_lights.png` | S1 additive | 1024×512 | yaklaşan tır farları (siyah zemin) |
| `assets/panels/crash/01..03.png` | P | | 01 arabada şişe, hız göstergesi; 02 ağaca çarpma; 03 adam kaçıyor, eşi içerde |
| `assets/panels/crash/redeem.png` / `fail.png` | P | | yol kenarında kadın, yanında ruh / büyük kırmızı-siyah "BENCİLSİN" sahnesi (yazısız arka plan, yazıyı kod basar) |

### Finaller
| `assets/panels/end/heaven.png` | P | | bulutların üstünde altın ışık, açılmış kanatlar |
| `assets/panels/end/hell.png` | P | | aşağıda kızıl uçurum, siyah halat |
| `assets/panels/end/void.png` | P | | sonsuz siyah, ortada minicik ruh |

### Ses (OGG, 44.1kHz; müzik döngü noktası temiz)
Müzik `assets/audio/music/`: `title.ogg` (başlık, hüzünlü piyano+pad), `void.ogg` (boşluk/yürüyüş ambiyans, döngü), `angel.ogg` (baş melek, koro pad), `cat.ogg` (çocukluk, kırık müzik kutusu), `letter.ogg` (lise, yalnız piyano), `call.ogg` (bar boğuk beat — kısılınca alçak geçiren filtre ile), `crash.ogg` (gerilim, yükselen drone), `heaven.ogg` (yükselen yaylılar/koro), `hell.ogg` (karanlık drone), `emptiness.ogg` (tek nota, sessizliğe yakın), `credits.ogg`.
SFX `assets/audio/sfx/`: `heartbeat`, `flatline`, `wind_loop`, `wisp_chime`, `black_wisp`, `whisper`, `meow_weak`, `lap_milk`, `paper_tear`, `paper_flutter`, `phone_vibrate`, `crowd_laugh`, `glass_clink`, `car_crash`, `truck_horn`, `door_force`, `ghost_moan`, `hit`, `wing_flap`, `choir_rise`, `rope_creak`, `ui_select` (.ogg).

## 6. İş bölümü (ajanlar)
- **Kod (claudeAgent Opus):** panel/cutscene sistemi, canlı sahne kurgusu, 4 mini oyun, ara yollar + kırıntılar + fısıltılar, başlık ekranı + jenerik, AnimatedSprite2D şerit yükleme, yürüme hızı/ara mesafeler (11 dk hedef), ses bus + hook'lar. Placeholder'larla çalışır, manifestteki adları kullanır.
- **Görsel çekirdek (antigravity):** style_key, hero_ref, oyuncu, melek, hayalet, hüzmeler, boşluk, başlık, açılış panelleri.
- **Görsel anı 1–4 (antigravity, antigravity_2, antigravity_3):** çekirdek bitince stil anahtarını referans alarak, anı başına paralel.
- **Ses (sonra):** CC0 ambiyans, kalp atışı, rüzgâr, kedi, telefon titreşimi, fren/çarpma, melek koro.
- **Ekip (4 kişi):** tasarımcı → AI görsellerini rötuş + logo; diğerleri → oynayıp süre/akış notu, metin düzeltme, ses seçimi, itch sayfası + sunum.
