# GDD — "Esinti" (çalışma adı)

Tema: **Kanatlarını tasarla, rüzgarı arkana al**

> **Kaynak:** hikâye, metinler ve finaller için tek doğru [STORY.md](STORY.md). Bu dosya özet; çelişirse STORY.md geçerli.
Bağ: Yolda peşine takılan her hüzme sonunda kanadının bir tüyü olur. Kanatlarını seçimlerin tasarlar; esinti (rüzgâr) seni yukarı (cennet) ya da aşağı (cehennem) taşır.

## Akış
1. **Uyanış** — Simsiyah, sağa sola sonsuz boşluk. Karakter gözlerini açar (ekran karanlıktan açılır).
2. **Esinti** — Işıklı bir esinti belirir, bir yöne akar. Oyuncu takip eder.
3. **Baş melek** — "Dümdüz ilerle. Yolda günahlarınla ve kötü ruhlarla karşılaşacaksın."
4. **Anılar** (sırayla, yol boyunca karanlıkta yüzen ışıklı adalar):
   - **Anı 1 – Çocukluk:** Çocuk, aç kediyi umursamaz, kedi ölür. E → kediyi besler.
   - **Anı 2 – 16-17 yaş:** Sınıfta, kendisinden hoşlanan kızın aşk mektubunu yırtar. Kız depresyona girer. E → mektubu birleştirir.
   - **Anı 3 – 25 yaş:** (aşağıda)
   - **Anı 4 – 37 yaş:** Alkollü, hızlı sürüyor, eşi yanında, ağaca çarpar. Kendini kurtarır, eşini bırakır, yola atlar, tır çarpar ve ölür. E → eşini kurtarır. Kadın onu görmez ama yanında durur: "Bazen sadece kendini değil, başkalarını da kurtarmak gerekir." Beyaz parlama.
5. **Final** (x=11000, sadece sayılar belirler — `GameState.get_ending()`, `scripts/world/ending.gd`):
   - **Cennet** (sarı > siyah): karakter beyaz parlar → ekran beyazlar → parlama söner, kanatlar açılır → sarı hüzmeler altına toplanıp yukarı rüzgâr estirir → sıcak ışığa yükselir. "Önemli olan günahların değil; onlardan vazgeçip doğru yolu bulabilmektir."
   - **Cehennem** (siyah > sarı): siyah hüzmeler dumanlı bir ipe dönüşüp aşağı uzanır → ip gerilir → karakteri aşağı çeker, alttan kızıl ışık. "Vazgeçmediğin her günah, seni aşağı çeken bir düğüm oldu."
   - **Boşluk** (eşit): her şey söner, karakter karanlıkta yalnız küçülüp noktaya döner. "Ne yükselecek kadar hafif, ne düşecek kadar ağır..."
   - Sonra "[R] Yeniden başla".
6. **Kötü ruhlar (hayaletler)** — Baş meleğin "dümdüz ilerle" emrine karşı gelip anıyı kurtarınca 2 hayalet (anı 4'te 3) belirir, en fazla 5. Yavaşça süzülerek yaklaşır, yarı saydam. Sol tıkla 2 vuruşta dağılır; dokunursa geri iter + kısa karanlık titreme, can sistemi yok. (`STEALS_WISP_ON_TOUCH` açılırsa sarı hüzme çalar; varsayılan kapalı.) Diyalog/final sırasında doğmaz.
   - (Claude önerisi, onaylanmadı) hüzmeler kanada dönüşür → tema bağı.

## Anı 3 – 25 yaş: "Cevapsız Arama"
**Sahne:** Karanlıkta loş, mor-kırmızı ışıklı bir bar adası belirir. Boğuk müzik. 25 yaşındaki karakter bir masada iki arkadaşıyla, ellerinde bardaklar, kahkaha atıyor.
Masadaki telefon titrer, ekranı yanar: **"Annem"**. Genç karakter ekrana bakar, telefonu ters çevirir, bardağını kaldırır: *"Bir tane daha!"*
Telefon yeniden titrer (2.), sonra yeniden (3.). Her titreşimde masada küçük bir ışık nabzı.

**Karakter (ruh hâli, kenardan izler):**
*"Aaa... bu benim 25 yaşım. O gece annem üç kere aradı. Açmadım, eğleniyordum."*
*"Sabah hastaneden aradılar. Kalp krizi geçirmiş... Son kez sesimi duymak istemiş."*

**E'ye basarsa:**
*"HAYIRRR BU KEZ BUNA İZİN VERMEM!"*
Ruh masaya uzanır, telefonu çevirir. Genç karakter durur, bardağı bırakır, telefonu açar. Müzik kısılır, bar ışıkları söner, sadece telefonun sıcak ışığı kalır.
Anne (kısık, yorgun ses): *"Oğlum... bir şey yok, sadece sesini duymak istedim."*
Genç karakter: *"Buradayım anne. Hemen geliyorum. Seni seviyorum."*
→ Telefondan **sarı hüzme** çıkar, peşimize takılır.

**E'ye basmazsa (süre biter):**
Telefon son kez titrer ve susar. Ekranda: **"3 Cevapsız Arama – Annem"**. Ekran söner. Masada bardaklar tokuşur.
Ruh: *"O geceden sonra içkiyi hiç bırakmadım..."* (37 yaşına köprü)
→ Bardaktan **siyah hüzme** çıkar, peşimize takılır.

**Neden bu anı:** (1) üretimi ucuz: masa, telefon, bar ışığı, 3 silüet; (2) 37 yaştaki alkollü kazayı haber veriyor: içki burada başlıyor; (3) günah türü farklı: ihmal → zalimlik → **vurdumduymazlık** → bencillik.
**Görsel listesi:** bar masası + 2 bardak, telefon (kapalı / "Annem" arıyor / "3 Cevapsız Arama" ekranı), genç karakter oturur + telefon açarken, 2 arkadaş silüeti.
Neden bu: (1) üretimi ucuz: bir masa, telefon, bar ışığı; (2) 37 yaştaki alkol kazasını önceden haber veriyor: içki burada başlıyor; (3) günah türü farklı: ihmal → zalimlik → **vurdumduymazlık** → bencillik.

## Seçim kuralı
- Son pişmanlık satırında "[E] Kurtar" ipucu çıkar; o an E'ye basmak da kurtarır.
- Sonra "[E] Kurtar    [SPACE] Geç" + "an kaçıyor" çemberi (~6 sn). E = kurtar (sarı), Space = geç (siyah), süre biterse = geç (siyah).
- Seçim çıktıktan sonraki **ilk 1 sn Space yok sayılır** (gri görünür) — diyaloğu hızla geçen oyuncu yanlışlıkla anıyı kaçırmasın. Seçim dışında Space sadece diyaloğu ilerletir.

## Kontroller
WASD hareket · Sol tık vurma (hayalet) · E kurtar · Space diyalog ilerlet / seçimde Geç · R finalde yeniden başla

## Görsel dil
- Simsiyah boşluk, sağa sola sonsuz (tekrarlayan/procedural zemin + parallax toz).
- Anılar karanlıkta yüzen ışık adaları; anı içi karakterler yarı silüet + tek vurgu rengi.
- Sarı hüzme: sıcak altın parçacık izi. Siyah hüzme: duman gibi, kenarı mor.

## Teknik
- Godot 4.7.2, GDScript, 2D, 1920×1080, stretch canvas_items.
- Asset yolu: `res://assets/<kategori>/<isim>.png` — placeholder ile gerçek çizim aynı ad/boyut, kod değişmez.
- Animasyon: döngüler sprite sheet (grid), anılar sahne başına birkaç kare + tween.

## Açık sorular
- Bakış açısı: yandan (side-scroller, W/S ile sınırlı derinlik) mı, kuşbakışı mı? Varsayılan: **yandan, beat'em-up tarzı dar derinlik şeridi**.
- ~~Sol tık neye vuruyor?~~ Karar: kurtarıştan sonra beliren hayaletler (yukarıda madde 6).
