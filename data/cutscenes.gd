extends RefCounted
## Panel sequences for the storybook cutscenes (played by the "Cutscene" autoload).
## Key -> Array of panels. Panel fields (all optional except img):
##   img      res:// path of a 1920x1080 panel (missing -> dark gradient + title placeholder)
##   title    shown on the placeholder only
##   lines    captions, one per Space ("[Konuşan] metin" = speaker, "[EKRAN] metin" = big text)
##   fx       particle layer: "dust" | "rain" | "spark" | "snow" | "embers" | "none"
##   zoom     Ken Burns [from, to] scale (default [1.0, 1.08])
##   pan      Ken Burns drift in px over the panel (default Vector2(-30, -10))
##   hold     seconds a caption-less panel stays (default 3.2)
##   sfx      Audio.play_sfx name when the panel appears
##   music    Audio.play_music track when the panel appears
##   big_color colour of [EKRAN] text on this panel
## Result panels (<id>_redeem / <id>_fail) get MemoryData.redeem_lines / fail_lines appended
## to their last panel by memory.gd.

const P := "res://assets/panels/"

const PANELS := {
	&"intro": [
		{"img": P + "intro/01.png", "title": "Kalp monitörü", "fx": "none", "sfx": "heartbeat",
			"zoom": [1.12, 1.0], "pan": Vector2(0, 0),
			"lines": ["Bip... bip... bip...", "Sonra uzun, dümdüz bir ses."]},
		{"img": P + "intro/02.png", "title": "Yağmur", "fx": "rain", "sfx": "flatline",
			"lines": ["Yağmur. Kırık bir far.", "Islak asfaltta titreyen bir ışık..."]},
		{"img": P + "intro/03.png", "title": "Boşluk", "fx": "dust", "zoom": [1.0, 1.15],
			"pan": Vector2(0, -40),
			"lines": ["Ve sonra... hiçbir şey.", "Ağırlıksız. Sessiz. Karanlık."]},
	],

	# ---------------------------------------------------------------- 1. Kedi (8 yaş)
	&"cat_intro": [
		{"img": P + "cat/01.png", "title": "Arka sokak", "fx": "dust", "music": "cat",
			"lines": ["Akşam. Eski bir mahallenin arka sokağı.",
				"Sekiz yaşında bir çocuk topuyla oynuyor."]},
		{"img": P + "cat/02.png", "title": "Kedinin gözleri", "fx": "dust", "sfx": "meow_weak",
			"zoom": [1.15, 1.25], "pan": Vector2(0, 0),
			"lines": ["Köşede bir kedi. Çok aç.",
				"Miyavlıyor, çocuğun ayaklarına sürünüyor... ama çocuk umursamıyor."]},
	],
	&"cat_redeem": [
		{"img": P + "cat/redeem.png", "title": "Sıcak ışık", "fx": "spark", "sfx": "lap_milk"},
	],
	&"cat_fail": [
		{"img": P + "cat/fail.png", "title": "Boş sokak", "fx": "embers"},
	],

	# ---------------------------------------------------------------- 2. Mektup (16-17 yaş)
	&"letter_intro": [
		{"img": P + "letter/01.png", "title": "Mektup", "fx": "dust", "music": "letter",
			"lines": ["Bir lise sınıfı. Teneffüs.",
				"Utangaç bir kız, katlanmış pembe bir kâğıt uzatıyor."]},
		{"img": P + "letter/02.png", "title": "Yırtılan kâğıt", "fx": "snow", "sfx": "paper_tear",
			"zoom": [1.1, 1.22], "pan": Vector2(0, 0),
			"lines": ["16-17 yaşlarındaki hâlin, kendisinden hoşlanan kızın verdiği aşk mektubunu yırtıyor."]},
	],
	&"letter_redeem": [
		{"img": P + "letter/redeem.png", "title": "Birleşen mektup", "fx": "spark"},
	],
	&"letter_fail": [
		{"img": P + "letter/fail.png", "title": "Karanlık oda", "fx": "dust"},
	],

	# ---------------------------------------------------------------- 3. Telefon (25 yaş)
	&"call_intro": [
		{"img": P + "call/01.png", "title": "Bar", "fx": "dust", "music": "call",
			"lines": ["Karanlıkta loş, mor ve kırmızı ışıklı bir bar belirir, müzik boğuk geliyor.",
				"25 yaşındaki karakter bir masada iki arkadaşıyla oturuyor, ellerinde bardaklar, kahkaha atıyorlar."]},
		{"img": P + "call/02.png", "title": "Annem arıyor", "fx": "none", "sfx": "phone_vibrate",
			"zoom": [1.1, 1.2], "pan": Vector2(0, 0),
			"lines": ["Masadaki telefon titrer, ekranında \"Annem\" yazıyor.",
				"Genç karakter ekrana bakar, telefonu ters çevirir ve bardağını kaldırır."]},
	],
	&"call_redeem": [
		{"img": P + "call/redeem.png", "title": "Sokak lambası", "fx": "dust"},
	],
	&"call_fail": [
		{"img": P + "call/fail.png", "title": "Hastane koridoru", "fx": "dust", "big_color": Color(0.9, 0.85, 0.85)},
	],

	# ---------------------------------------------------------------- 4. Kaza (37 yaş)
	&"crash_intro": [
		{"img": P + "crash/01.png", "title": "Gece yolu", "fx": "rain", "music": "crash",
			"lines": ["Gece yolu. 37 yaşındasın, alkollüsün ve hız yapıyorsun.",
				"Eşin yanında oturuyor."]},
		{"img": P + "crash/02.png", "title": "Ağaç", "fx": "spark", "sfx": "car_crash",
			"zoom": [1.2, 1.0], "pan": Vector2(0, 0),
			"lines": ["Araba yoldan çıkıyor ve yandaki ağaca çarpıyor."]},
		{"img": P + "crash/03.png", "title": "Kaçış", "fx": "rain", "sfx": "truck_horn",
			"lines": ["Arabadan kendin çıkıyorsun... eşini içeride bırakıp yola atlıyorsun.",
				"Bir tır çarpıyor."]},
	],
	&"crash_redeem": [
		{"img": P + "crash/redeem.png", "title": "Yol kenarı", "fx": "rain"},
	],
	&"crash_fail": [
		{"img": P + "crash/fail.png", "title": "BENCİLSİN", "fx": "embers", "big_color": Color(0.95, 0.12, 0.1)},
	],

	# ---------------------------------------------------------------- endings (stills)
	&"end_heaven": [
		{"img": P + "end/heaven.png", "title": "Cennet", "fx": "spark", "zoom": [1.0, 1.1], "pan": Vector2(0, -50)},
	],
	&"end_hell": [
		{"img": P + "end/hell.png", "title": "Cehennem", "fx": "embers", "zoom": [1.1, 1.0], "pan": Vector2(0, 40)},
	],
	&"end_void": [
		{"img": P + "end/void.png", "title": "Hiçlik", "fx": "dust", "zoom": [1.0, 1.25], "pan": Vector2(0, 0)},
	],
}


static func get_panels(key: StringName) -> Array:
	return PANELS.get(key, [])


static func has(key: StringName) -> bool:
	return PANELS.has(key)
