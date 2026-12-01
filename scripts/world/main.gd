extends Node2D
## Main scene flow:
## Literary Prologue -> Eyes open -> Echo 1 -> Breeze -> Archangel Q&A ->
## Anılar Koridoru (4 Symbolic Doors + 5 Interactive Echoes) -> MirrorPool -> Living Ending.

signal intro_finished

const UI := preload("res://scripts/ui/ui_theme.gd")
const PrologueScript := preload("res://scripts/world/prologue.gd")
const FeatherHUDScript := preload("res://scripts/ui/feather_hud.gd")
const CorridorEchoScript := preload("res://scripts/world/corridor_echo.gd")
const MirrorPoolScript := preload("res://scripts/world/mirror_pool.gd")

const CAMERA_Y := -150.0
const END_X := 14800.0

@export var skip_intro := false

@onready var player: CharacterBody2D = $Entities/Player
@onready var archangel: Node2D = $Entities/Archangel
@onready var breeze: Node2D = $Breeze
@onready var wisp_trail: Node2D = $WispTrail
@onready var camera: Camera2D = $Camera
@onready var intro: CanvasLayer = $IntroEyes
@onready var flash_rect: ColorRect = $HUD/Flash
@onready var big_bg: ColorRect = $HUD/BigBG
@onready var big_text: Label = $HUD/BigText
@onready var ghost_spawner: Node = $GhostSpawner
@onready var ending: Node = $Ending
@onready var end_trigger: Area2D = $EndTrigger

var prologue: CanvasLayer
var echoes_root: Node2D
var mirror_pool: Node2D

var _ended := false
var _focus_x := NAN
var _zoom_tween: Tween


func _ready() -> void:
	add_to_group("screen_flash")
	add_to_group("screen_text")
	add_to_group("camera_focus")

	big_text.add_theme_font_override("font", UI.serif_bold())
	big_text.add_theme_constant_override("outline_size", 14)
	big_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.88))

	var fhud := FeatherHUDScript.new()
	fhud.name = "FeatherHUD"
	$HUD.add_child(fhud)

	_build_corridor_points()

	wisp_trail.anchor = player.get_node("WispAnchor")
	ghost_spawner.player = player
	ghost_spawner.container = $Entities
	ending.main = self
	ending.player = player
	archangel.talked.connect(_on_archangel_talked)
	end_trigger.body_entered.connect(_on_end_reached)

	camera.global_position = Vector2(player.global_position.x, CAMERA_Y)
	camera.zoom = Vector2.ONE
	camera.reset_smoothing()

	prologue = PrologueScript.new()
	prologue.name = "Prologue"
	add_child(prologue)

	player.lock()
	if skip_intro:
		intro.visible = false
	else:
		await prologue.play(intro)
		SpeechBubble.say(player, Vector2(0, -210),
			"Neredeyim... hava ne kadar sessiz.", SpeechBubble.Style.SPIRIT, 3.8)
	player.unlock()
	Audio.set_music_muffled(false, 0.3)
	Audio.play_music("void", 2.0)
	Audio.play_ambience("wind_loop", 2.0)
	breeze.max_x = archangel.global_position.x - 220.0
	breeze.appear(player.global_position + Vector2(240, -140), player)
	intro_finished.emit()


func _build_corridor_points() -> void:
	echoes_root = Node2D.new()
	echoes_root.name = "CorridorEchoes"
	add_child(echoes_root)

	var specs := [
		{
			"id": &"photo", "x": 680.0, "prompt": "Fotoğrafa Bak",
			"prop": "res://assets/env/echo_photo.png",
			"glow": Color(0.66, 0.78, 0.91, 0.45), "sfx": "paper_flutter",
			"lines": PackedStringArray([
				"Çerçevesi çatlamış eski bir fotoğraf. Üç kişi yan yana gülümsüyor.",
				"Ortadaki çocuğun yüzü mürekkeple silinmiş... ama o bakış benim.",
				"Adım neydi? Dilimin ucuna bile gelmiyor...",
			]),
		},
		{
			"id": &"cat_trace", "x": 5000.0, "prompt": "İzi İncele",
			"prop": "",
			"glow": Color(0.95, 0.80, 0.42, 0.42), "sfx": "meow_weak",
			"cond": &"cat",
			"lines": PackedStringArray([
				"Karanlık zeminin üstünde ılık, altın renkli küçük pati izleri parlıyor.",
				"Bazen küçük bir merhamet bile insanın ardında yürümeye devam edermiş.",
			]),
			"fail_lines": PackedStringArray([
				"Karanlıkta soğuk bir tırmık izi ve ince bir is kokusu kalmış.",
				"Başını çevirmek bir saniye sürer... ama sessizliği yıllarca sürer.",
			]),
		},
		{
			"id": &"locker", "x": 5950.0, "prompt": "Dolabı Aç",
			"prop": "res://assets/env/echo_locker.png",
			"glow": Color(0.68, 0.80, 0.95, 0.42), "sfx": "paper_flutter",
			"lines": PackedStringArray([
				"Lise dolabımın köşesinde yarım kalmış eski bir defter duruyor.",
				"\"Kimse gerçek yüzünü görmesin\" yazmışım... \"Gülen tarafta kalırsan kimse canını yakamaz.\"",
				"Alay edilmekten o kadar korkuyordum ki, ilk kıran hep ben oldum.",
			]),
		},
		{
			"id": &"phonebooth", "x": 8900.0, "prompt": "Mesajları Dinle",
			"prop": "res://assets/env/echo_phonebooth.png",
			"glow": Color(0.95, 0.72, 0.36, 0.48), "sfx": "phone_vibrate",
			"lines": PackedStringArray([
				"Ahizeden iki eski sesli mesaj sızıyor...",
				"[Anne] Oğlum... işin varsa bölme. Sadece bu akşam sesini duyayım demiştim. Müsait olunca ara olur mu?",
				"[Eşin] Dışarıda yağmur bastırdı hayatım. Yolda acele etme, yavaş gel... Seni bekliyorum.",
				"İki ses de aynı geceye açılıyor gibi. İçimde tuhaf bir sızı var.",
			]),
		},
		{
			"id": &"watch", "x": 11850.0, "prompt": "Saate Bak",
			"prop": "res://assets/env/echo_watch.png",
			"glow": Color(0.62, 0.74, 0.90, 0.45), "sfx": "glass_clink",
			"lines": PackedStringArray([
				"Islak taşın üstünde camı çatlamış bir kol saati. Akrep ile yelkovan 01:42'de donmuş.",
				"Uzakta yağmur kokusu ve ince bir fren sesi yankılanıyor.",
				"Son kapı bu olmalı...",
			]),
		},
	]

	for s in specs:
		var e: Node2D = CorridorEchoScript.new()
		e.name = "Echo_%s" % String(s["id"])
		e.echo_id = s["id"]
		e.prompt_text = s["prompt"]
		e.prop_path = s["prop"]
		e.glow_color = s["glow"]
		e.sfx_name = s["sfx"]
		e.lines = s["lines"]
		if s.has("cond"):
			e.conditional_memory_id = s["cond"]
			e.alt_fail_lines = s["fail_lines"]
		e.position = Vector2(float(s["x"]), 20.0)
		echoes_root.add_child(e)

	mirror_pool = MirrorPoolScript.new()
	mirror_pool.name = "MirrorPool"
	mirror_pool.position = Vector2(14050.0, 0.0)
	add_child(mirror_pool)


func _process(_delta: float) -> void:
	var x := player.global_position.x if is_nan(_focus_x) else _focus_x
	camera.global_position = Vector2(x, CAMERA_Y)


func set_focus(x: float) -> void:
	_focus_x = x


func clear_focus() -> void:
	_focus_x = NAN
	set_camera_zoom(Vector2.ONE, 0.5)


func set_camera_zoom(target: Vector2, duration: float = 0.6) -> void:
	if _zoom_tween:
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	_zoom_tween.tween_property(camera, "zoom", target, maxf(0.05, duration)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func set_corridor_visible(on: bool, active_memory: Node2D = null) -> void:
	for p in ["Background", "PathDressing", "Breeze", "Entities/Archangel", "CorridorEchoes", "MirrorPool"]:
		var n := get_node_or_null(p)
		if n:
			n.visible = on
	for m in $Memories.get_children():
		if m != active_memory:
			m.visible = on


func _on_archangel_talked() -> void:
	breeze.max_x = END_X + 200.0


func flash(color: Color = Color.WHITE) -> void:
	flash_rect.color = color
	flash_rect.color.a = 1.0
	create_tween().tween_property(flash_rect, "color:a", 0.0, 1.4).set_ease(Tween.EASE_IN)


func dark_flicker() -> void:
	flash_rect.color = Color(0, 0, 0, 0.72)
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.1, 0.07)
	tw.tween_property(flash_rect, "color:a", 0.55, 0.06)
	tw.tween_property(flash_rect, "color:a", 0.0, 0.3)


func show_big_text(text: String, seconds: float = 2.4, text_color: Color = Color(0.95, 0.90, 0.88)) -> void:
	big_text.text = text
	big_text.add_theme_color_override("font_color", text_color)
	big_text.modulate.a = 0.0
	big_bg.modulate.a = 0.0
	big_text.visible = true
	big_bg.visible = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(big_text, "modulate:a", 1.0, 0.25)
	tw.tween_property(big_bg, "modulate:a", 1.0, 0.25)
	await tw.finished
	await get_tree().create_timer(seconds).timeout
	tw = create_tween().set_parallel(true)
	tw.tween_property(big_text, "modulate:a", 0.0, 0.4)
	tw.tween_property(big_bg, "modulate:a", 0.0, 0.4)
	await tw.finished
	big_text.visible = false
	big_bg.visible = false


func _on_end_reached(body: Node2D) -> void:
	if _ended or not body.is_in_group("player"):
		return
	_ended = true
	print("END reached: yellow=%d black=%d results=%s" % [
		GameState.yellow_count, GameState.black_count, GameState.memory_results])
	ending.play()
