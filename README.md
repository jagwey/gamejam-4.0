# ESİNTİ

> *Kanatlarını seçimler örer; rüzgârı arkana al.*

[![Motor](https://img.shields.io/badge/Godot-4.7.2-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Sürüm](https://img.shields.io/badge/S%C3%BCr%C3%BCm-v3.6.3-e8c56b)](https://github.com/jagwey/gamejam-4.0/releases/latest)
[![Platform](https://img.shields.io/badge/Platform-Windows%2064--bit-2b2d42)](https://github.com/jagwey/gamejam-4.0/releases/latest)

**Esinti**, **GameJam 4.0** için Godot 4.7.2 ile geliştirilen, el çizimi HD-2D karakterlerin gerçek 3D mekânlarla buluştuğu anlatı odaklı bir **Araf yolculuğu** oyunudur. Öldükten sonra Araf koridorunda gözlerini tek kırık kanatla açan bir ruhun, dört kilit anısını yeniden yaşayarak verdiği kararlarla kanatlarını — ve nihai yazgısını — örmesini konu alır.

<p align="center">
  <img src="docs/screenshots/01_title.png" alt="Esinti v3.6.3 Ana Menü" width="90%" />
</p>

- **İndir ve Oyna (Windows):** [Son Sürüm (`v3.6.3`)](https://github.com/jagwey/gamejam-4.0/releases/latest)
- **GameJam Sunumu:** [presentation/Esinti_GameJam_Sunum.pptx](presentation/Esinti_GameJam_Sunum.pptx)
- **Ses ve Müzik Atıfları:** [assets/audio/ATTRIBUTION.md](assets/audio/ATTRIBUTION.md)

---

## Hikâye ve Oynanış Akışı

### 1. Açılış Sinematiği (Prolog)
Oyun, altı panellik etkileşimli bir açılışla başlar: *"Bir zamanlar her ruhun bir çift kanadı vardı."* Verdiğin ya da vermekten kaçındığın kararların tüylerini döktüğünü gördükten sonra, Araf'tan seni çağıran ilk rüzgârla uyanırsın.

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/02_prologue_wings.png" alt="Prolog — Kanatların Hikâyesi" /></td>
    <td width="50%"><img src="docs/screenshots/03_prologue_wind.png" alt="Prolog — Kanon Ruh ve Esinti Hüzmesi" /></td>
  </tr>
  <tr>
    <td align="center"><sub><i>"Bir zamanlar her ruhun bir çift kanadı vardı."</i></sub></td>
    <td align="center"><sub><i>"Kanatlarını yeniden tasarla. Rüzgârı arkana al."</i></sub></td>
  </tr>
</table>

### 2. 3D / HD-2D Araf Koridoru ve Dört Anı Odası
Araf koridorunda **Baş Melek** seni karşılar; yol boyunca karşına çıkan **5 yankıyı**, gizli **Ruh Görüşü** kıvılcımlarını ve önüne çıkan gölge tehditlerini **Esinti** rehberinle aşarsın. Her biri ayrı 3D açık-ön diorama olarak kurgulanan dört anı odasında yalnızca izlemezsin — o anı yeniden yaşar ve kararını eyleminle verirsin:

1. **On Üç Yaş Anısı — Kedi Börek:** Aç kalan kedinin mama kabını bul, tehlikeden koru ya da ihmal et.
2. **Yirmi İki Yaş Anısı — Mektup:** Yağmur altında dağılmış **6 mektup parçasını** topla veya yarım bırak.
3. **Yirmi Dokuz Yaş Anısı — Son Telefon:** Barda peşine düşen **4 mor gölgeyi** Esinti'yle dağıtıp telefonu yanıtla.
4. **Otuz Yedi Yaş Anısı — Yağmur Kazası:** Enkazın başında yolunu seç: `[E]` ile yaralıyı kurtar ya da `[Space]` ile geçip git.

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/04_corridor.png" alt="3D Araf Koridoru ve Baş Melek" /></td>
    <td width="50%"><img src="docs/screenshots/05_room_crash.png" alt="Otuz Yedi Yaş Anısı — 3D Yağmur Kazası Odası" /></td>
  </tr>
  <tr>
    <td align="center"><sub>3D Araf Koridoru, Baş Melek kapısı ve rehber Esinti</sub></td>
    <td align="center"><sub>Otuz Yedi Yaş Anısı — kaza diorama sahnesi ve karar anı</sub></td>
  </tr>
</table>

### 3. Ayna Gölü, Üç Yazgı ve Siyah Ayna Epiloğu
Koridorun sonundaki **Ayna Gölü**, seçimlerinle şekillenen ruh yansımanı suyun yüzeyinde gösterir. Ardından merhametinle topladığın **sarı ışıklar** ile bencilliğinden doğan **siyah hüzmelerin** dengesine göre üç sondan birine ulaşırsın:

- **ESİNTİ (Cennet):** Yükselen sarı ışıklar kırık kanatlarını tamamlar ve ruh arınarak göğe yükselir.
- **KÜL (Cehennem):** Karanlık kıvılcımlar birleşir; önden ve arkadan ruhu saran alevli dövme demir zincirler direnişi kırıp aşağı sürükler.
- **ARAF (Void):** İki kefenin tam ortasında, ne yükselecek kadar hafif ne düşecek kadar ağır sıkışmışlık.

> Her üç finalin ardından ekran kararır; siyah ayna epiloğu yalnızca oyuncunun kendi vicdanıyla yüzleştiği *"Onun bir adı yoktu."* kartlarıyla kapanır.

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/06_ending_heaven.png" alt="Esinti — Cennet Sonu" /></td>
    <td width="50%"><img src="docs/screenshots/09_ending_void.png" alt="Araf — Boşluk Sonu" /></td>
  </tr>
  <tr>
    <td align="center"><sub><b>ESİNTİ (Cennet):</b> <i>"Önemli olan günahlarınız değil, o günahlarınızdan vazgeçip doğru yolu bulmaktır."</i></sub></td>
    <td align="center"><sub><b>ARAF (Void):</b> <i>"Ne yükselecek kadar hafif, ne düşecek kadar ağır..."</i></sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/screenshots/07_ending_hell_chains.png" alt="Kül — Alevli Zincirler Direniş" /></td>
    <td width="50%"><img src="docs/screenshots/08_ending_hell_pull.png" alt="Kül — Alevlere Sürükleniş" /></td>
  </tr>
  <tr>
    <td align="center"><sub><b>KÜL (Cehennem):</b> Önden ve arkadan saran alevli zincirler</sub></td>
    <td align="center"><sub><b>KÜL (Cehennem):</b> Şiddetli sarsıntı ve alevlere çekiliş</sub></td>
  </tr>
</table>

---

## Kontroller

| Tuş | İşlev |
| --- | --- |
| `W A S D` / Ok Tuşları | Yürüme / Ana menüde gezinme |
| `E` | Etkileşim (Baş Melek, yankılar, anı kapıları, seçim) |
| `F` / `Sol Tık` | Esinti'yi çağır / gönder (fener yakma, hayalet ve mor gölge dağıtma) |
| `TAB` / `Sağ Tık` | Ruh Görüşü (üstten kamera ve gizli ruh izleri) |
| `Space` / `Enter` | Onayla (Prologda basılı tut-geç · 37 yaş kaza seçiminde geç) |
| `ESC` | Duraklatma / Ses ve Ekran Ayarları |
| `R` / `M` | Final ekranında Yeniden Başla (`R`) veya Ana Menüye Dön (`M`) |

---

## Öne Çıkan Teknik ve İşitsel Özellikler

- **Kanon Ruh Birliği & El Çizimi Estetik:** Açılış ekranından 3D anı odalarına ve üç finale kadar tüm 2D/UI sahneleri ekip çizimi tek kanon ruh modeli (`hero_spirit_cut.png`, `hero_spirit_sad.png`) ve temiz kenarlı kanat silueti (`ending_heaven_cut.png`) etrafında birleşir.
- **4 Kalp Can & Checkpoint Sistemi:** Tehditler kalp eksiltir; düştüğünde baştan başlamak yerine mürekkep örtüyle (`"Araf seni geri çekti..."`) son koridor/oda eşiğine dönersin.
- **Duruma Göre Dinamik Ses ve Müzik:** `Audio` yöneticisi prolog, koridor, gerilim (`threat_pulse.ogg`), Cennet yükselişi (`heaven_rise.ogg`) ve Cehennem çekilişi (`hell_drag.ogg`) katmanlarını diyalog ducking'i ve 6 özel final SFX'iyle (`light_swell`, `heaven_shimmer`, `rope_snap_hook`, `rope_tension`, `drag_down`, `heavy_impact_dark`) gerçek zamanlı miksler.

---

## Geliştirici Kurulumu ve Test

Projeyi kaynaktan çalıştırmak veya paketlemek için **Godot Engine 4.7.2** gereklidir:

```powershell
# 1. Varlıkları içe aktar (ilk açılışta)
Godot_v4.7.2-stable_win64_console.exe --headless --path . --import

# 2. Tam uçtan uca smoke test (Prolog + 3D koridor + 4 anı odası + 3 final + menü)
Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tools/smoke_test.gd

# 3. Windows Desktop release export (varsa export şablonu 4.7.2.stable ile)
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" build/windows/Esinti.exe
```

### Proje Klasör Yapısı

```text
assets/           # Ekip el çizimleri, UI dokuları, fontlar (Lora/Nunito/VT323) ve dinamik ses/müzik
data/memories/    # 4 anı odası veri kaynakları (*.tres)
docs/screenshots/ # README ve sürüm notları görselleri
presentation/     # 14 slaytlık GameJam sunum dosyası (.pptx)
scenes/           # title.tscn, main.tscn ve alt sahneler
scripts/
  autoload/       # GameState ve dinamik Audio katmanı
  ui/             # 2D ana menü, ayarlar, duraklatma, jenerik, diyalog kutusu ve HUD
  world/          # Prolog sinematiği ve ortak anlatı bileşenleri
  world3d/        # 3D Araf koridoru, 4 diorama anı odası, Ayna Gölü, ruh rig ve 3D finaller
tools/            # Otomatik smoke_test.gd ve görsel yakalama doğrulama araçları
```

---

## Ekip

| Alan | Geliştirici |
| --- | --- |
| **Kodlama** | Ali Osman Sönmezgül · Fatih Kaya |
| **Senaryo** | Mehmet Aydın Güzel |
| **Çizim** | Arda Berk Demiröz · Eda Zeynep Alaçam |
