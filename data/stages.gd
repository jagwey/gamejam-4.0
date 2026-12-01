extends RefCounted
## Live Memory Room & Door configurations (played by memory.gd).
## Walk lane inside rooms: y -10..150 (feet), camera focuses on (memory.x, -150).

const M := "res://assets/memories/"
const E := "res://assets/env/"
const ACTOR_SCALE := 0.5

const STAGES := {
	&"cat": {
		"bg": M + "cat/bg.png",
		"door_tex": E + "door_cat.png",
		"door_title": "I · Sekiz Yaş",
		"door_color": Color(0.95, 0.72, 0.42, 0.48),
		"mood_tint": Color(1.06, 0.96, 0.88, 1.0),
		"music": "cat",
		"weather": "dust",
		"minigame": "res://scripts/minigames/minigame_cat.gd",
		"focal_pos": Vector2(310, 70),
		"focal_prompt": "Yaklaş",
		"inspect_spots": [
			{"pos": Vector2(-560, 60), "prompt": "Saksılara Bak",
				"lines": ["Apartmanın kapısında annemin suladığı küpe çiçekleri... O yaz yağmur yağmamıştı."]},
			{"pos": Vector2(-120, 45), "prompt": "Eski Topa Bak",
				"lines": ["Çizgileri silinmiş kırmızı bir lastik top. O gün tek düşündüğüm akşama kadar oynamaktı."]},
			{"pos": Vector2(180, 15), "prompt": "Çöp Kutusuna Bak",
				"lines": ["Kapağı aralık, içi boş. Yalnızca akşam serinliği sinmiş sokak taşlarına."]},
		],
		"ambient_bubbles": [
			["child", "Bir gol daha... hava kararmadan!", true, -175.0],
			["cat", "Miyav... miyav...", true, -105.0],
		],
		"actors": {
			"child": {"tex": M + "cat/child_idle.png", "frame": Vector2(256, 320), "pos": Vector2(-150, 40), "fps": 5.0},
			"cat": {"tex": M + "cat/cat_hungry.png", "frame": Vector2(192, 160), "pos": Vector2(420, 70), "fps": 4.0, "flip": true},
		},
		"redeemed": {
			"cat": {"tex": M + "cat/cat_eating.png", "frame": Vector2(192, 160), "pos": Vector2(420, 70), "fps": 5.0, "flip": true},
		},
		"failed": {
			"cat": {"tex": M + "cat/cat_dead.png", "frame": Vector2(192, 128), "pos": Vector2(420, 70), "fps": 1.0, "flip": true},
		},
	},
	&"letter": {
		"bg": M + "letter/bg.png",
		"door_tex": E + "door_letter.png",
		"door_title": "II · On Yedi Yaş",
		"door_color": Color(0.65, 0.80, 0.96, 0.45),
		"mood_tint": Color(0.90, 0.95, 1.06, 1.0),
		"music": "letter",
		"weather": "rain",
		"minigame": "res://scripts/minigames/minigame_letter.gd",
		"focal_pos": Vector2(20, 55),
		"focal_prompt": "Yaklaş",
		"inspect_spots": [
			{"pos": Vector2(-620, 30), "prompt": "Pencereye Bak",
				"lines": ["Teneffüs zili çalmış, camlarda ince bir yağmur buğusu. Dışarıdaki dünya ne kadar uzaktı."]},
			{"pos": Vector2(-170, 50), "prompt": "Sıraya Bak",
				"lines": ["Çizilmiş ahşap sıra. Herkesin gözünün içine bakıp kendimi korumaya çalıştığım yıllar."]},
			{"pos": Vector2(540, 20), "prompt": "Panoya Bak",
				"lines": ["İsimler, nöbet listeleri, küçük duyurular... Ama kimse birbirinin kalbinden geçeni yazmazdı."]},
		],
		"ambient_bubbles": [
			["girl", "Bunu... sadece senin okumanı istemiştim.", true, -205.0],
			["teen", "Ciddi misin? Herkesin önünde mi?", true, -205.0],
		],
		"actors": {
			"teen": {"tex": M + "letter/teen_tear.png", "frame": Vector2(256, 384), "pos": Vector2(-170, 50), "fps": 4.0},
			"girl": {"tex": M + "letter/girl_idle.png", "frame": Vector2(256, 384), "pos": Vector2(210, 50), "fps": 4.0, "flip": true},
		},
		"redeemed": {
			"teen": {"tex": M + "letter/teen_idle.png", "frame": Vector2(256, 384), "pos": Vector2(-170, 50), "fps": 4.0},
			"letter": {"tex": M + "letter/letter.png", "frame": Vector2(256, 192), "pos": Vector2(20, -10), "scale": 0.65},
		},
		"failed": {
			"teen": {"tex": M + "letter/teen_idle.png", "frame": Vector2(256, 384), "pos": Vector2(-170, 50), "fps": 4.0},
			"girl": {"tex": M + "letter/girl_cry.png", "frame": Vector2(256, 384), "pos": Vector2(210, 50), "fps": 4.0, "flip": true},
		},
	},
	&"call": {
		"bg": M + "call/bg.png",
		"door_tex": E + "door_call.png",
		"door_title": "III · Yirmi Beş Yaş",
		"door_color": Color(0.84, 0.38, 0.62, 0.50),
		"mood_tint": Color(1.04, 0.88, 1.02, 1.0),
		"music": "call",
		"weather": "haze",
		"minigame": "res://scripts/minigames/minigame_call.gd",
		"focal_pos": Vector2(560, 60),
		"focal_prompt": "Masaya Yaklaş",
		"inspect_spots": [
			{"pos": Vector2(-520, 75), "prompt": "Masaya Bak",
				"lines": ["Yarım kalmış buzlu bardaklar. Gürültü arttıkça kendi sesimi duymamak daha kolay geliyordu."]},
			{"pos": Vector2(-60, 20), "prompt": "Kapıya Bak",
				"lines": ["Dışarıda serin gece var ama içeri giren bir daha dışarıyı düşünmüyor."]},
			{"pos": Vector2(250, 35), "prompt": "Bar Tezgâhına Bak",
				"lines": ["Boğuk bir bas ritmi, neon ışıkların gölgesinde kaybolan saatler..."]},
		],
		"ambient_bubbles": [
			["friend_a", "Doldur bakalım, gece yeni başlıyor!", true, -205.0],
			["young", "Bir tane daha! Kim arıyor ki bu saatte...", true, -205.0],
			["friend_b", "Boş ver telefonu, keyfine bak!", true, -205.0],
		],
		"actors": {
			"friend_a": {"tex": M + "call/friend_a.png", "frame": Vector2(256, 384), "pos": Vector2(300, 40), "fps": 4.0, "flip": true},
			"young": {"tex": M + "call/young_laugh.png", "frame": Vector2(320, 384), "pos": Vector2(560, 50), "fps": 5.0, "flip": true},
			"friend_b": {"tex": M + "call/friend_b.png", "frame": Vector2(256, 384), "pos": Vector2(800, 40), "fps": 4.0, "flip": true},
			"phone": {"tex": M + "call/phone.png", "frame": Vector2(128, 128), "pos": Vector2(690, 20), "fps": 6.0, "indices": [1, 3], "scale": 0.55, "z": 1},
		},
		"redeemed": {
			"young": {"tex": M + "call/young_phone.png", "frame": Vector2(320, 384), "pos": Vector2(560, 50), "fps": 3.0, "flip": true},
			"phone": null,
		},
		"failed": {
			"phone": {"tex": M + "call/phone.png", "frame": Vector2(128, 128), "pos": Vector2(690, 20), "fps": 1.0, "indices": [2], "scale": 0.55, "z": 1},
		},
	},
	&"crash": {
		"bg": M + "crash/bg.png",
		"door_tex": E + "door_crash.png",
		"door_title": "IV · Otuz Yedi Yaş",
		"door_color": Color(0.92, 0.56, 0.34, 0.48),
		"mood_tint": Color(0.88, 0.92, 1.05, 1.0),
		"music": "crash",
		"weather": "storm",
		"minigame": "res://scripts/minigames/minigame_crash.gd",
		"focal_pos": Vector2(190, 65),
		"focal_prompt": "Enkaza Yaklaş",
		"inspect_spots": [
			{"pos": Vector2(-580, 60), "prompt": "Asfalta Bak",
				"lines": ["Yağmurda uzayan keskin lastik izleri. Hız yaptıkça her şeyin yetişeceğini sanırdım."]},
			{"pos": Vector2(-210, 50), "prompt": "Kırık Şişeye Bak",
				"lines": ["Cam kırıkları far ışığında parlıyor. Annemin gecesinden beri elimi hiç bırakmayan o ağırlık."]},
			{"pos": Vector2(690, 50), "prompt": "Ağaca Bak",
				"lines": ["Gövdesi yarılmış yaşlı ağaç. Her şey bir saniyede durmuştu... ben hariç."]},
		],
		"ambient_bubbles": [
			["man", "Nefes alamıyorum... çıkmalıyım buradan...", true, -205.0],
		],
		"actors": {
			"car": {"tex": M + "crash/car_crashed.png", "frame": Vector2(640, 384), "pos": Vector2(380, 60), "fps": 6.0},
			"wife": {"tex": M + "crash/wife_trapped.png", "frame": Vector2(256, 256), "pos": Vector2(360, -20), "fps": 3.0, "scale": 0.42, "z": 1},
			"man": {"tex": M + "crash/man_stumble.png", "frame": Vector2(256, 384), "pos": Vector2(-60, 60), "fps": 5.0, "flip": true},
		},
		"redeemed": {
			"wife": {"tex": M + "crash/wife_stand.png", "frame": Vector2(256, 384), "pos": Vector2(-650, 60), "fps": 4.0},
			"man": null,
		},
		"failed": {
			"man": null,
		},
	},
}


static func get_stage(id: StringName) -> Dictionary:
	return STAGES.get(id, {})
