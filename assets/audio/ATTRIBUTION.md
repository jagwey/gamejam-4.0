# Ses ve Müzik Kaynak / Lisans Bildirimi (ATTRIBUTION)

Bu dosya **Esinti** oyununda kullanılan tüm ses efektleri (`assets/audio/sfx/`) ve müziklerin (`assets/audio/music/` ile `assets/_raw/music_cc0/` yedekleri) kaynak, üretici ve lisans bilgilerini içerir.

Tüm üretim dosyaları `ffmpeg` ile **44.1 kHz, Stereo, OGG Vorbis (`-c:a libvorbis -ar 44100 -q:a 5`, video akışı olmadan `-vn`)** biçiminde normalize edilmiş ve döngü/fade-in-out noktaları temizlenmiştir.

## 1. Aktif Oyun Müzikleri (`assets/audio/music/*.ogg` — 11 parça)

Tüm 11 aktif müzik parçası **Google Flow Music** (`https://www.flowmusic.app/`, Google Labs MusicFX yönlendirmesi, **Lyria 3.5**, Instrumental modu) ile bu oyun için özel olarak üretilmiş, kayıpsız WAV olarak indirilmiş ve 44.1 kHz OGG Vorbis formatına dönüştürülmüştür.

| Dosya | Başlık | Kullanım / Tarz | Kaynak / Araç |
|---|---|---|---|
| `assets/audio/music/title.ogg` | Esinti - Title | Başlık ekranı — hüzünlü solo piyano + yumuşak ambiyans pad (fade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |
| `assets/audio/music/void.ogg` | Esinti - Void | Boşluk / yürüyüş — karanlık uzay/boşluk drone (kesintisiz crossfade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |
| `assets/audio/music/angel.ogg` | Esinti - Angel | Baş melek — uhrevi sözsüz koro + parıltılı pad (kesintisiz crossfade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |
| `assets/audio/music/cat.ogg` | Esinti - Cat | Anı 1 (Kedi) — kırık, hafif detone çocukluk müzik kutusu (fade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |
| `assets/audio/music/letter.ogg` | Esinti - Letter | Anı 2 (Mektup) — soğuk lise sınıfı, yalnız kırılgan piyano (fade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |
| `assets/audio/music/call.ogg` | Esinti - Call | Anı 3 (Telefon / Bar) — lo-fi neon bar beat + sıcak low-pass filtre (fade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |
| `assets/audio/music/crash.ogg` | Esinti - Crash | Anı 4 (Kaza) — yükselen gerilim ve karanlık çello/drone (kesintisiz crossfade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |
| `assets/audio/music/heaven.ogg` | Esinti - Heaven | Final: Cennet — yükselen sıcak yaylılar ve melek korosu (fade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |
| `assets/audio/music/hell.ogg` | Esinti - Hell | Final: Cehennem — derin karanlık uçurum drone (kesintisiz crossfade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |
| `assets/audio/music/emptiness.ogg` | Esinti - Emptiness | Final: Hiçlik — sessizliğe yakın minimal tek nota / drone (kesintisiz crossfade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |
| `assets/audio/music/credits.ogg` | Esinti - Credits | Jenerik — buruk ama umutlu kapanış piyanosu ve hafif yaylılar (fade döngü) | Google Flow Music (Lyria 3.5, Instrumental) |

## 2. Ses Efektleri (`assets/audio/sfx/*.ogg` — 22 dosya)

Tüm SFX dosyaları Openverse / Freesound üzerinden CC0 (Kamu Malı) veya CC-BY lisanslı kayıtlardan seçilip `ffmpeg` ile kırpılmış ve normalize edilmiştir.

| Dosya | Kaynak Başlık | Üretici | Lisans | Kaynak Bağlantı |
|---|---|---|---|---|
| `assets/audio/sfx/black_wisp.ogg` | Dark Whoosh | The-Sacha-Rush | CC0 1.0 | https://freesound.org/people/The-Sacha-Rush/sounds/657795 |
| `assets/audio/sfx/car_crash.ogg` | S36-08 Car crash metal sweetener.wav | craigsmith | CC0 1.0 | https://freesound.org/people/craigsmith/sounds/675469 |
| `assets/audio/sfx/choir_rise.ogg` | Choir of Voices - Single Chord | bone666138 | CC0 1.0 | https://freesound.org/people/bone666138/sounds/274121 |
| `assets/audio/sfx/crowd_laugh.ogg` | Crowd laughing and clapping inside a bar in Chile (Valparaiso) | felix.blume | CC0 1.0 | https://freesound.org/people/felix.blume/sounds/397034 |
| `assets/audio/sfx/door_force.ogg` | Car Door opening and Closing | agnelowayne | CC0 1.0 | https://freesound.org/people/agnelowayne/sounds/170544 |
| `assets/audio/sfx/flatline.ogg` | Flatline 1 | magnuswaker | CC0 1.0 | https://freesound.org/people/magnuswaker/sounds/528831 |
| `assets/audio/sfx/ghost_moan.ogg` | Cavernous Moan | magnuswaker | CC0 1.0 | https://freesound.org/people/magnuswaker/sounds/581090 |
| `assets/audio/sfx/glass_clink.ogg` | Glass Clinking 2.mp3 | antwash | CC0 1.0 | https://freesound.org/people/antwash/sounds/118563 |
| `assets/audio/sfx/heartbeat.ogg` | Four Heartbeats HQ_BeatSmith.wav | Lunardrive | CC0 1.0 | https://freesound.org/people/Lunardrive/sounds/22416 |
| `assets/audio/sfx/hit.ogg` | Clothed Body Hit 1 .wav | Flem0527 | CC0 1.0 | https://freesound.org/people/Flem0527/sounds/629977 |
| `assets/audio/sfx/lap_milk.ogg` | Dogs Drinking Water 3.wav | basedMedia | CC0 1.0 | https://freesound.org/people/basedMedia/sounds/548128 |
| `assets/audio/sfx/meow_weak.ogg` | Kitten02amplified.wav | Kyster | CC-BY 4.0 | https://freesound.org/people/Kyster/sounds/83834 |
| `assets/audio/sfx/paper_flutter.ogg` | Paper Rustle | BenjaminNelan | CC0 1.0 | https://freesound.org/people/BenjaminNelan/sounds/353125 |
| `assets/audio/sfx/paper_tear.ogg` | Paper Ripping | piedoom | CC0 1.0 | https://freesound.org/people/piedoom/sounds/234221 |
| `assets/audio/sfx/phone_vibrate.ogg` | Phone vibration | Breviceps | CC0 1.0 | https://freesound.org/people/Breviceps/sounds/515295 |
| `assets/audio/sfx/rope_creak.ogg` | Rope - leash - medium - stretched - tighten - whoosh.wav | ValentinPetiteau | CC0 1.0 | https://freesound.org/people/ValentinPetiteau/sounds/624485 |
| `assets/audio/sfx/truck_horn.ogg` | Truck Horn Medium Length.wav | MisticalSounds2.o | CC0 1.0 | https://freesound.org/people/MisticalSounds2.o/sounds/652996 |
| `assets/audio/sfx/ui_select.ogg` | Soft UI Button Click | Jummit | CC0 1.0 | https://freesound.org/people/Jummit/sounds/528561 |
| `assets/audio/sfx/whisper.ogg` | whisper trail 3.ogg | sleepCircle | CC0 1.0 | https://freesound.org/people/sleepCircle/sounds/22330 |
| `assets/audio/sfx/wind_loop.ogg` | Cold howling wind | alanmckinney | CC-BY 3.0 | https://freesound.org/people/alanmckinney/sounds/145230 |
| `assets/audio/sfx/wing_flap.ogg` | Wing Flap Heavy (prototype).mp3 | GearArcanaNo37 | CC0 1.0 | https://freesound.org/people/GearArcanaNo37/sounds/561364 |
| `assets/audio/sfx/wisp_chime.ogg` | Chime Glissando | bone666138 | CC-BY 4.0 | https://freesound.org/people/bone666138/sounds/198850 |

### CC-BY Atıf Özeti (Zorunlu Atıflar)

- **`assets/audio/sfx/meow_weak.ogg`**: "Kitten02amplified.wav" by Kyster (https://freesound.org/people/Kyster/sounds/83834) — licensed under CC-BY 4.0. Modified (trimmed/normalized/converted to OGG Vorbis).
- **`assets/audio/sfx/wind_loop.ogg`**: "Cold howling wind" by alanmckinney (https://freesound.org/people/alanmckinney/sounds/145230) — licensed under CC-BY 3.0. Modified (trimmed/normalized/converted to OGG Vorbis).
- **`assets/audio/sfx/wisp_chime.ogg`**: "Chime Glissando" by bone666138 (https://freesound.org/people/bone666138/sounds/198850) — licensed under CC-BY 4.0. Modified (trimmed/normalized/converted to OGG Vorbis).

## 3. CC0 Yedek Müzikler (`assets/_raw/music_cc0/*.ogg` — 11 parça)

Google Flow Music parçaları devreye alınmadan önce hazırlanan %100 CC0 yedek müzikler (istenirse doğrudan `assets/audio/music/` altına kopyalanarak kullanılabilir):

| Yedek Dosya | Kaynak Başlık | Üretici | Lisans | Kaynak Bağlantı |
|---|---|---|---|---|
| `assets/_raw/music_cc0/angel.ogg` | heaven choir 1_1.wav | xxamoney27xx | CC0 1.0 | https://freesound.org/people/xxamoney27xx/sounds/630618 |
| `assets/_raw/music_cc0/call.ogg` | Hip Hop beat Chill , calm, music | klaudux | CC0 1.0 | https://freesound.org/people/klaudux/sounds/264081 |
| `assets/_raw/music_cc0/cat.ogg` | broken music box 2 | f-r-a-g-i-l-e | CC0 1.0 | https://freesound.org/people/f-r-a-g-i-l-e/sounds/613091 |
| `assets/_raw/music_cc0/crash.ogg` | 23. Something's Not Right (dark cinematic drone) | secondbody | CC0 1.0 | https://freesound.org/people/secondbody/sounds/614485 |
| `assets/_raw/music_cc0/credits.ogg` | Emotional Original Soundtrack - FORGIVENESS | Magmi.Soundtracks | CC0 1.0 | https://freesound.org/people/Magmi.Soundtracks/sounds/478246 |
| `assets/_raw/music_cc0/emptiness.ogg` | Quiet Drone Atmosphere | Raining-0n-Satrn | CC0 1.0 | https://freesound.org/people/Raining-0n-Satrn/sounds/616406 |
| `assets/_raw/music_cc0/heaven.ogg` | Orchestral Score 1 - Mastered WITH Stereo Imaging.wav | WelvynZPorterSamples | CC0 1.0 | https://freesound.org/people/WelvynZPorterSamples/sounds/621289 |
| `assets/_raw/music_cc0/hell.ogg` | Dark Drone 1 | nomiqbomi | CC0 1.0 | https://freesound.org/people/nomiqbomi/sounds/579259 |
| `assets/_raw/music_cc0/letter.ogg` | Piano for Documentaries | Fabio_Martinez | CC0 1.0 | https://freesound.org/people/Fabio_Martinez/sounds/731621 |
| `assets/_raw/music_cc0/title.ogg` | Melancholic piano music.mp3 | ZHRØ | CC0 1.0 | https://freesound.org/people/ZHR%C3%98/sounds/623426 |
| `assets/_raw/music_cc0/void.ogg` | dark-ambient-layered-atmosphere.wav | ilmari_freesound | CC0 1.0 | https://freesound.org/people/ilmari_freesound/sounds/634708 |

## 4. Tipografi (SIL Open Font License 1.1)

Oyun arayüzü, diyaloglar ve jenerikte kullanılan değişken TrueType fontlar **SIL Open Font License (OFL) 1.1** ile lisanslıdır:

- **Lora** (`assets/fonts/Lora-Regular.ttf`, `assets/fonts/Lora-Italic.ttf`): Cyreal (Google Fonts, SIL OFL 1.1).
- **Nunito** (`assets/fonts/Nunito-Regular.ttf`): Vernon Adams, Jacques Le Bailly (Google Fonts, SIL OFL 1.1).
