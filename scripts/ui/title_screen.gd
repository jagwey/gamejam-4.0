extends Control
## Live atmospheric 2D Title Screen for Esinti v2.0.
## Deep void gradient, drifting dust layers, golden breeze, glowing ajar memory door,
## breathing chibi protagonist, serif wide-tracked title & frameless typographic menu.

const UI := preload("res://scripts/ui/ui_theme.gd")
const Strip := preload("res://scripts/util/sprite_strip.gd")
const CreditsScript := preload("res://scripts/ui/credits.gd")

const MAIN_SCENE := "res://scenes/main.tscn"
const BREEZE_TEX := preload("res://assets/fx/breeze_particle.png")
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")
const SPECKS_FAR := "res://assets/env/specks_far.png"
const SPECKS_MID := "res://assets/env/specks_mid.png"
const HERO_IDLE := "res://assets/player/hero_idle.png"
const DOOR_TEX := "res://assets/env/door_cat.png"

var start_button: Button
var settings_button: Button
var credits_button: Button
var quit_button: Button

var _starting := false
var _fade: ColorRect
var _specks_a: Sprite2D
var _specks_b: Sprite2D
var _hero: AnimatedSprite2D
var _door_glow: Sprite2D
var _t := 0.0
var _credits_open := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_backdrop()
	_build_world_elements()
	_build_menu()

	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.02, 0.04, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 1.3).set_trans(Tween.TRANS_SINE)

	start_button.grab_focus.call_deferred()
	Audio.set_music_muffled(false, 0.2)
	Audio.play_music("title", 1.5)
	Audio.play_ambience("wind_loop", 1.8)


func _build_backdrop() -> void:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.02, 0.02, 0.045), Color(0.055, 0.055, 0.10)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 64
	gt.height = 64
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	var bg := TextureRect.new()
	bg.texture = gt
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var t_far := Strip.load_tex(SPECKS_FAR)
	if t_far:
		_specks_a = Sprite2D.new()
		_specks_a.texture = t_far
		_specks_a.position = Vector2(960, 540)
		_specks_a.modulate = Color(0.85, 0.88, 1.0, 0.35)
		add_child(_specks_a)

	var t_mid := Strip.load_tex(SPECKS_MID)
	if t_mid:
		_specks_b = Sprite2D.new()
		_specks_b.texture = t_mid
		_specks_b.position = Vector2(960, 540)
		_specks_b.modulate = Color(1.0, 0.92, 0.72, 0.25)
		add_child(_specks_b)

	# Ground mist line
	var floor_glow := Sprite2D.new()
	floor_glow.texture = GLOW_TEX
	floor_glow.position = Vector2(1020, 865)
	floor_glow.scale = Vector2(9.0, 1.3)
	floor_glow.modulate = Color(0.75, 0.82, 0.96, 0.12)
	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	floor_glow.material = add_m
	add_child(floor_glow)

	add_child(_make_breeze())


func _build_world_elements() -> void:
	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Distant glowing ajar memory door on the right
	_door_glow = Sprite2D.new()
	_door_glow.texture = GLOW_TEX
	_door_glow.position = Vector2(1430, 680)
	_door_glow.scale = Vector2(3.8, 4.6)
	_door_glow.modulate = Color(0.95, 0.76, 0.42, 0.28)
	_door_glow.material = add_m
	add_child(_door_glow)

	var d_tex := Strip.load_tex(DOOR_TEX)
	if d_tex:
		var door := Sprite2D.new()
		door.texture = d_tex
		door.position = Vector2(1430, 690)
		door.scale = Vector2(0.82, 0.82)
		door.modulate = Color(0.88, 0.84, 0.80, 0.92)
		add_child(door)

	# Chibi protagonist standing quietly on the breeze path
	var h_halo := Sprite2D.new()
	h_halo.texture = GLOW_TEX
	h_halo.position = Vector2(960, 745)
	h_halo.scale = Vector2(2.2, 2.4)
	h_halo.modulate = Color(0.66, 0.78, 0.91, 0.20)
	h_halo.material = add_m
	add_child(h_halo)

	_hero = Strip.make_sprite(HERO_IDLE, Vector2(256, 384), 4.0, true, 0.85)
	_hero.position = Vector2(960, 860)
	add_child(_hero)


func _build_menu() -> void:
	var header := VBoxContainer.new()
	header.position = Vector2(140, 130)
	header.size = Vector2(720, 220)
	header.add_theme_constant_override("separation", 14)
	add_child(header)

	var title_lbl := Label.new()
	title_lbl.text = "E S İ N T İ"
	title_lbl.add_theme_font_override("font", UI.serif_bold())
	title_lbl.add_theme_font_size_override("font_size", 104)
	title_lbl.add_theme_color_override("font_color", Color(0.96, 0.91, 0.82))
	header.add_child(title_lbl)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(260, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.color = Color(0.88, 0.75, 0.46, 0.65)
	header.add_child(rule)

	var sub := Label.new()
	sub.text = "Kanatlarını seçimlerin örer."
	sub.add_theme_font_override("font", UI.serif_italic())
	sub.add_theme_font_size_override("font_size", 28)
	sub.add_theme_color_override("font_color", Color(0.82, 0.78, 0.72, 0.86))
	header.add_child(sub)

	var box := VBoxContainer.new()
	box.position = Vector2(140, 440)
	box.size = Vector2(440, 320)
	box.add_theme_constant_override("separation", 12)
	add_child(box)

	start_button = _make_menu_button("Yolculuğa Başla")
	settings_button = _make_menu_button("Ayarlar")
	credits_button = _make_menu_button("Emeği Geçenler")
	quit_button = _make_menu_button("Çıkış")
	for b in [start_button, settings_button, credits_button, quit_button]:
		box.add_child(b)

	start_button.pressed.connect(start_game)
	settings_button.pressed.connect(func():
		var pm := get_node_or_null("/root/PauseMenu")
		if pm:
			pm.open_settings_only())
	credits_button.pressed.connect(_open_credits)
	quit_button.pressed.connect(func(): get_tree().quit())

	var hint := Label.new()
	hint.text = "WASD: Yürü   ·   E: Etkileşim   ·   Sol Tık / F: Esinti Dalgası   ·   Space: Devam"
	hint.add_theme_font_override("font", UI.sans())
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color(0.85, 0.82, 0.78, 0.48))
	hint.position = Vector2(140, 998)
	add_child(hint)


func _make_menu_button(label_text: String) -> Button:
	var b := Button.new()
	b.text = "  %s" % label_text
	b.set_meta("raw_label", label_text)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(390, 60)
	b.add_theme_font_override("font", UI.serif())
	b.add_theme_font_size_override("font_size", 34)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 8
	empty.content_margin_right = 16
	empty.content_margin_top = 8
	empty.content_margin_bottom = 8
	var hov := UI.make_ink_box(Color(0.10, 0.09, 0.15, 0.52), Color(0.88, 0.75, 0.46, 0.45), 1, 8, 18, 8)
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("focus", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_color_override("font_color", Color(0.86, 0.83, 0.78, 0.88))
	b.add_theme_color_override("font_hover_color", UI.GOLD_BRIGHT)
	b.add_theme_color_override("font_focus_color", UI.GOLD_BRIGHT)
	b.focus_entered.connect(func():
		b.text = "◆  %s" % label_text
		Audio.play_sfx("ui_select", -12.0))
	b.focus_exited.connect(func():
		b.text = "  %s" % label_text)
	b.mouse_entered.connect(func():
		b.grab_focus())
	return b


func _make_breeze() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = BREEZE_TEX
	p.amount = 65
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.position = Vector2(-60, 560)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(20, 500)
	p.direction = Vector2(1, -0.1)
	p.spread = 14.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 180.0
	p.initial_velocity_max = 320.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.75
	p.color = Color(0.95, 0.86, 0.62, 0.55)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	return p


func _process(delta: float) -> void:
	_t += delta
	if _specks_a:
		_specks_a.position.x = 960.0 + sin(_t * 0.14) * 38.0
	if _specks_b:
		_specks_b.position.x = 960.0 - sin(_t * 0.22) * 55.0
	if _hero:
		_hero.position.y = 860.0 + sin(_t * 1.8) * 4.0
	if _door_glow:
		_door_glow.modulate.a = 0.24 + sin(_t * 1.5) * 0.06


func _open_credits() -> void:
	if _credits_open or _starting:
		return
	_credits_open = true
	Audio.play_sfx("ui_select", -8.0)
	var credits: CanvasLayer = CreditsScript.new()
	credits.start_black = false
	add_child(credits)
	await credits.roll()
	credits.queue_free()
	_credits_open = false
	credits_button.grab_focus.call_deferred()


func start_game() -> void:
	if _starting:
		return
	_starting = true
	Audio.play_sfx("ui_select", -4.0)
	Audio.stop_music(1.2)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 1.0)
	await tw.finished
	get_tree().change_scene_to_file(MAIN_SCENE)
