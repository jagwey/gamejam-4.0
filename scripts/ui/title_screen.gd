extends Control
## Title screen: painted background (cover), logo, breeze particles, Başla / Çık.
## Başla -> fade to black -> scenes/main.tscn (intro panels + eye-opening run there).

const MAIN_SCENE := "res://scenes/main.tscn"
const BG_PATH := "res://assets/ui/title_bg.png"
const LOGO_PATH := "res://assets/ui/logo.png"
const BREEZE_TEX := preload("res://assets/fx/breeze_particle.png")

var _fade: ColorRect
var _starting := false
var start_button: Button
var quit_button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var base := ColorRect.new()
	base.color = Color(0.03, 0.03, 0.06)
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	var bg := TextureRect.new()
	bg.texture = _tex(BG_PATH)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var tw_bg := bg.create_tween().set_loops()
	tw_bg.tween_property(bg, "modulate", Color(1.05, 1.0, 0.95), 4.0).set_trans(Tween.TRANS_SINE)
	tw_bg.tween_property(bg, "modulate", Color(0.9, 0.9, 1.0), 4.0).set_trans(Tween.TRANS_SINE)
	add_child(_make_breeze())
	var logo := TextureRect.new()
	logo.texture = _tex(LOGO_PATH)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size = Vector2(1024, 384)
	logo.position = Vector2((1920 - 1024) * 0.5, 150)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	if logo.texture == null:
		var t := Label.new()
		t.text = "ESİNTİ"
		t.add_theme_font_size_override("font_size", 140)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.size = logo.size
		t.position = logo.position
		add_child(t)
	var box := VBoxContainer.new()
	box.position = Vector2(760, 640)
	box.size = Vector2(400, 220)
	box.add_theme_constant_override("separation", 22)
	add_child(box)
	start_button = _make_button("Başla")
	quit_button = _make_button("Çık")
	box.add_child(start_button)
	box.add_child(quit_button)
	start_button.pressed.connect(start_game)
	quit_button.pressed.connect(func(): get_tree().quit())
	var hint := Label.new()
	hint.text = "A/D: yürü   E: etkileşim   Boşluk: geç"
	hint.add_theme_font_size_override("font_size", 24)
	hint.modulate = Color(1, 1, 1, 0.6)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size = Vector2(1920, 40)
	hint.position = Vector2(0, 1010)
	add_child(hint)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 1.2)
	start_button.grab_focus.call_deferred()
	Audio.play_music("title", 1.5)


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _make_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(400, 84)
	b.add_theme_font_size_override("font_size", 44)
	b.focus_entered.connect(func(): Audio.play_sfx("ui_select", -10.0))
	return b


func _make_breeze() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = BREEZE_TEX
	p.amount = 60
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.position = Vector2(-60, 540)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(20, 520)
	p.direction = Vector2(1, -0.12)
	p.spread = 12.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 220.0
	p.initial_velocity_max = 380.0
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.8
	p.color = Color(0.85, 0.95, 1.0, 0.55)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	return p


func start_game() -> void:
	if _starting:
		return
	_starting = true
	Audio.play_sfx("ui_select")
	Audio.stop_music(1.2)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 1.0)
	await tw.finished
	get_tree().change_scene_to_file(MAIN_SCENE)
