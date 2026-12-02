extends Control
## Resimsel 2D Ana Menü — Esinti v3.6.4:
##   - %100 ekibin gerçek çizimleri (hero_spirit_cut.png, ending_heaven_cut.png,
##     mini_spirit_gold/blue.png, wind_brush.png, feather_gold.png) + ressamvari 2D arka plan.
##   - Eski kutu 3D koridor, sahte ters yansıma ve beyaz parşömen fırça barı kaldırıldı.
##   - Asimetrik düzen: sol editorial başlık & çerçevesiz dikey menü, sağ-merkez kanon Ruh + Esinti.

const UI := preload("res://scripts/ui/ui_theme.gd")
const CreditsScript := preload("res://scripts/ui/credits.gd")

const MAIN_SCENE := "res://scenes/world3d/main_3d.tscn"
const HERO_SPIRIT_PATH := "res://assets/art/hero_spirit_cut.png"
const HEAVEN_SIL_PATH := "res://assets/art/ending_heaven_cut.png"
const WIND_BRUSH_PATH := "res://assets/fx/wind_brush.png"
const FEATHER_GOLD_PATH := "res://assets/ui/feather_gold.png"
const SPIRIT_GOLD_PATH := "res://assets/fx/mini_spirit_gold.png"
const SPIRIT_BLUE_PATH := "res://assets/fx/mini_spirit_blue.png"
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")

const WIND_SHADER := """
shader_type canvas_item;
uniform float time = 0.0;
uniform float speed = 0.055;
uniform float amp = 0.035;
uniform vec4 tint : source_color = vec4(1.0, 0.92, 0.72, 0.24);
void fragment() {
	float sway = sin(UV.x * 7.5 - time * 1.4) * amp;
	vec2 uv = vec2(fract(UV.x * 1.35 - time * speed), clamp(UV.y + sway, 0.02, 0.98));
	float mask = smoothstep(0.08, 0.85, texture(TEXTURE, uv).r);
	float edge_x = smoothstep(0.0, 0.22, UV.x) * (1.0 - smoothstep(0.75, 1.0, UV.x));
	float edge_y = sin(clamp(UV.y, 0.0, 1.0) * 3.14159);
	COLOR = vec4(tint.rgb, mask * edge_x * edge_y * tint.a);
}
"""

## Keeps only the bright glowing silhouette body of ending_heaven_cut, removing its outer gray halo.
const SILHOUETTE_GLOW_SHADER := """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float lum = max(c.r, max(c.g, c.b));
	float body = smoothstep(0.45, 0.80, lum);
	COLOR = vec4(c.rgb, c.a * body);
}
"""

var start_button: Button
var settings_button: Button
var credits_button: Button
var quit_button: Button

var _starting := false
var _credits_open := false
var _t := 0.0
var _mouse_nx := 0.0
var _mouse_ny := 0.0

var _fade: ColorRect
var _bg_layer: Control
var _arch_layer: Control
var _rays_layer: Control
var _dust_layer: Control
var _vig_layer: Control

var _wind_back: TextureRect
var _wind_back_mat: ShaderMaterial
var _wind_front: TextureRect
var _wind_front_mat: ShaderMaterial
var _tail_mist: TextureRect
var _wing_echo: TextureRect
var _hero_art: TextureRect
var _esinti_orb: TextureRect
var _esinti_atlas: AtlasTexture
var _esinti_glow: TextureRect
var _blue_wisps: Array = []

var _title_lbl: Label
var _title_rule: Control
var _sub_lbl: Label
var _menu_box: Control
var _menu_btns: Array[Button] = []
var _btn_tweens: Dictionary = {}
var _feather_cursor: TextureRect
var _feather_glow: TextureRect
var _feather_tween: Tween
var _hint_lbl: Label
var _ver_lbl: Label

var _stars: Array = []
var _rays: Array = []
var _dust: Array = []
var _hero_center := Vector2(1280.0, 500.0)
var _hero_size := Vector2(280.0, 580.0)
var _wing_center := Vector2(1280.0, 480.0)
var _wing_size := Vector2(640.0, 500.0)
var _menu_left := 160.0
var _menu_top := 420.0
var _btn_step := 58.0
var _focused_idx := 0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_init_seeds()
	_build_backdrop()
	_build_centerpiece()
	_build_menu()
	_layout_responsive()

	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_layout_responsive):
		vp.size_changed.connect(_layout_responsive)

	_fade = ColorRect.new()
	_fade.color = Color(0.035, 0.030, 0.048, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)

	_play_entrance_stagger()
	start_button.grab_focus.call_deferred()
	Audio.set_music_muffled(false, 0.2)
	Audio.set_music_duck(false, 0.2)
	Audio.set_tension(0.0, 0.2)
	Audio.play_music("title", 1.2)
	Audio.play_ambience("wind_loop", 1.5)


func _init_seeds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202
	for i in 48:
		_stars.append({
			"x": rng.randf(),
			"y": rng.randf_range(0.03, 0.56),
			"r": rng.randf_range(0.9, 2.0),
			"a": rng.randf_range(0.18, 0.65),
			"spd": rng.randf_range(0.8, 2.2),
			"ph": rng.randf() * TAU,
			"warm": (i % 3 == 0),
		})
	for i in 6:
		_rays.append({
			"ang": lerpf(-0.46, 0.44, float(i) / 5.0) + rng.randf_range(-0.04, 0.04),
			"w": rng.randf_range(0.04, 0.095),
			"a": rng.randf_range(0.025, 0.058),
			"spd": rng.randf_range(0.35, 0.65),
			"ph": rng.randf() * TAU,
		})
	for i in 26:
		_dust.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(1.6, 4.2),
			"vx": rng.randf_range(0.008, 0.022),
			"vy": rng.randf_range(-0.012, -0.002),
			"a": rng.randf_range(0.16, 0.52),
			"ph": rng.randf() * TAU,
			"gold": (i % 5 != 0),
		})


func _build_backdrop() -> void:
	_bg_layer = _make_draw_layer(_draw_bg, false)
	var add_bg := CanvasItemMaterial.new()
	add_bg.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var dusk_glow := TextureRect.new()
	dusk_glow.name = "DuskGlow"
	dusk_glow.texture = GLOW_TEX
	dusk_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dusk_glow.stretch_mode = TextureRect.STRETCH_SCALE
	dusk_glow.anchor_left = 0.30
	dusk_glow.anchor_right = 1.05
	dusk_glow.anchor_top = 0.05
	dusk_glow.anchor_bottom = 0.98
	dusk_glow.modulate = Color(0.75, 0.52, 0.34, 0.22)
	dusk_glow.material = add_bg
	dusk_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dusk_glow)

	_arch_layer = _make_draw_layer(_draw_arches, false)
	_rays_layer = _make_draw_layer(_draw_rays, true)

	var wind_tex := UI.tex(WIND_BRUSH_PATH)
	if wind_tex:
		var sh := Shader.new()
		sh.code = WIND_SHADER
		_wind_back_mat = ShaderMaterial.new()
		_wind_back_mat.shader = sh
		_wind_back_mat.set_shader_parameter("speed", 0.042)
		_wind_back_mat.set_shader_parameter("amp", 0.032)
		_wind_back_mat.set_shader_parameter("tint", Color(0.80, 0.88, 1.0, 0.28))
		_wind_back = TextureRect.new()
		_wind_back.texture = wind_tex
		_wind_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_wind_back.stretch_mode = TextureRect.STRETCH_SCALE
		_wind_back.material = _wind_back_mat
		_wind_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_wind_back)


func _build_centerpiece() -> void:
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_tail_mist = TextureRect.new()
	_tail_mist.texture = GLOW_TEX
	_tail_mist.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tail_mist.stretch_mode = TextureRect.STRETCH_SCALE
	_tail_mist.modulate = Color(0.56, 0.70, 0.92, 0.24)
	_tail_mist.material = add_mat
	_tail_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tail_mist)

	var sil_tex := UI.tex(HEAVEN_SIL_PATH)
	if sil_tex:
		_wing_echo = TextureRect.new()
		_wing_echo.texture = sil_tex
		_wing_echo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_wing_echo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_wing_echo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = SILHOUETTE_GLOW_SHADER
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_wing_echo.material = sm
		_wing_echo.modulate = Color(0.72, 0.88, 0.96, 0.18)
		add_child(_wing_echo)

	var hero_tex := UI.tex(HERO_SPIRIT_PATH)
	if hero_tex:
		_hero_art = TextureRect.new()
		_hero_art.texture = hero_tex
		_hero_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_hero_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_hero_art)

	var wind_tex := UI.tex(WIND_BRUSH_PATH)
	if wind_tex:
		var sh2 := Shader.new()
		sh2.code = WIND_SHADER
		_wind_front_mat = ShaderMaterial.new()
		_wind_front_mat.shader = sh2
		_wind_front_mat.set_shader_parameter("speed", 0.068)
		_wind_front_mat.set_shader_parameter("amp", 0.045)
		_wind_front_mat.set_shader_parameter("tint", Color(1.0, 0.90, 0.62, 0.34))
		_wind_front = TextureRect.new()
		_wind_front.texture = wind_tex
		_wind_front.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_wind_front.stretch_mode = TextureRect.STRETCH_SCALE
		_wind_front.material = _wind_front_mat
		_wind_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_wind_front)

	var g_tex := UI.tex(SPIRIT_GOLD_PATH)
	if g_tex:
		_esinti_glow = TextureRect.new()
		_esinti_glow.texture = GLOW_TEX
		_esinti_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_esinti_glow.stretch_mode = TextureRect.STRETCH_SCALE
		_esinti_glow.material = add_mat
		_esinti_glow.modulate = Color(1.0, 0.82, 0.40, 0.34)
		_esinti_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_esinti_glow)

		var fw := float(g_tex.get_width()) / 4.0
		_esinti_atlas = AtlasTexture.new()
		_esinti_atlas.atlas = g_tex
		_esinti_atlas.region = Rect2(0, 0, fw, float(g_tex.get_height()))
		_esinti_orb = TextureRect.new()
		_esinti_orb.texture = _esinti_atlas
		_esinti_orb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_esinti_orb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_esinti_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_esinti_orb)

	var b_tex := UI.tex(SPIRIT_BLUE_PATH)
	if b_tex:
		var bw := float(b_tex.get_width()) / 4.0
		var bh := float(b_tex.get_height())
		for spec in [
			{"rx": 0.50, "ry": 0.34, "h": 34.0, "a": 0.42, "ph": 0.4},
			{"rx": 0.84, "ry": 0.62, "h": 28.0, "a": 0.36, "ph": 2.3},
		]:
			var at := AtlasTexture.new()
			at.atlas = b_tex
			at.region = Rect2(0, 0, bw, bh)
			var tr := TextureRect.new()
			tr.texture = at
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.modulate = Color(0.86, 0.94, 1.0, float(spec["a"]))
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(tr)
			_blue_wisps.append({"node": tr, "atlas": at, "fw": bw, "fh": bh, "spec": spec})

	_dust_layer = _make_draw_layer(_draw_dust, true)
	_vig_layer = _make_draw_layer(_draw_vignette, false)


func _build_menu() -> void:
	_title_lbl = Label.new()
	_title_lbl.text = "E S İ N T İ"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_lbl.add_theme_font_override("font", UI.serif_bold())
	_title_lbl.add_theme_font_size_override("font_size", 82)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.89))
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.85))
	_title_lbl.add_theme_constant_override("shadow_offset_y", 4)
	_title_lbl.add_theme_constant_override("shadow_offset_x", 2)
	add_child(_title_lbl)

	_title_rule = Control.new()
	_title_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_rule.draw.connect(_draw_title_rule)
	add_child(_title_rule)

	_sub_lbl = Label.new()
	_sub_lbl.text = "Kanatlarını seçimlerin örer."
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_sub_lbl.add_theme_font_override("font", UI.serif_italic())
	_sub_lbl.add_theme_font_size_override("font_size", 24)
	_sub_lbl.add_theme_color_override("font_color", Color(0.89, 0.85, 0.78, 0.82))
	_sub_lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.02, 0.04, 0.75))
	_sub_lbl.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_sub_lbl)

	_menu_box = Control.new()
	_menu_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_box)

	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_feather_glow = TextureRect.new()
	_feather_glow.texture = GLOW_TEX
	_feather_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_feather_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_feather_glow.size = Vector2(56, 56)
	_feather_glow.material = add_m
	_feather_glow.modulate = Color(1.0, 0.84, 0.44, 0.30)
	_feather_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_box.add_child(_feather_glow)

	_feather_cursor = TextureRect.new()
	_feather_cursor.texture = UI.tex(FEATHER_GOLD_PATH)
	_feather_cursor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_feather_cursor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_feather_cursor.size = Vector2(26, 26)
	_feather_cursor.pivot_offset = Vector2(13, 13)
	_feather_cursor.rotation_degrees = -22.0
	_feather_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_box.add_child(_feather_cursor)

	start_button = _make_menu_button("BAŞLA", 0)
	settings_button = _make_menu_button("AYARLAR", 1)
	credits_button = _make_menu_button("EKİP", 2)
	quit_button = _make_menu_button("ÇIKIŞ", 3)
	_menu_btns = [start_button, settings_button, credits_button, quit_button]
	for b in _menu_btns:
		_menu_box.add_child(b)

	start_button.pressed.connect(start_game)
	settings_button.pressed.connect(func():
		var pm := get_node_or_null("/root/PauseMenu")
		if pm:
			pm.open_settings_only())
	credits_button.pressed.connect(_open_credits)
	quit_button.pressed.connect(func(): get_tree().quit())

	_hint_lbl = Label.new()
	_hint_lbl.text = "WASD / Oklar: Seç   ·   E / Space / Enter: Onayla   ·   ESC: Duraklat"
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hint_lbl.add_theme_font_override("font", UI.serif())
	_hint_lbl.add_theme_font_size_override("font_size", 18)
	_hint_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.74, 0.48))
	add_child(_hint_lbl)

	_ver_lbl = Label.new()
	var ver_str := "3.6.3"
	_ver_lbl.text = "v" + ver_str
	_ver_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ver_lbl.add_theme_font_override("font", UI.serif_italic())
	_ver_lbl.add_theme_font_size_override("font_size", 18)
	_ver_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.74, 0.36))
	add_child(_ver_lbl)


func _make_menu_button(label_text: String, idx: int) -> Button:
	var b := Button.new()
	b.text = label_text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(280, 48)
	b.add_theme_font_override("font", UI.serif_bold())
	b.add_theme_font_size_override("font_size", 32)
	var empty := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", empty)
	b.add_theme_stylebox_override("focus", empty)
	b.add_theme_stylebox_override("pressed", empty)
	var unfocused_col := Color(0.85, 0.81, 0.75, 0.68)
	var focused_col := Color(1.0, 0.94, 0.76, 1.0)
	b.add_theme_color_override("font_color", unfocused_col)
	b.add_theme_color_override("font_hover_color", focused_col)
	b.add_theme_color_override("font_focus_color", focused_col)
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.86, 0.52, 1.0))
	b.focus_entered.connect(func():
		_focused_idx = idx
		_animate_btn_shift(b, 42.0)
		_move_feather_to(idx)
		Audio.play_sfx("ui_select", -12.0))
	b.focus_exited.connect(func():
		_animate_btn_shift(b, 26.0))
	b.mouse_entered.connect(func():
		b.grab_focus())
	return b


func _animate_btn_shift(b: Button, target_x: float) -> void:
	if _btn_tweens.has(b) and is_instance_valid(_btn_tweens[b]):
		(_btn_tweens[b] as Tween).kill()
	var tw := create_tween()
	tw.tween_property(b, "position:x", target_x, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_btn_tweens[b] = tw


func _move_feather_to(idx: int) -> void:
	if _feather_cursor == null or _feather_glow == null:
		return
	var target_y := float(idx) * _btn_step + (_btn_step - 26.0) * 0.25
	if _feather_tween:
		_feather_tween.kill()
	_feather_tween = create_tween().set_parallel(true)
	_feather_tween.tween_property(_feather_cursor, "position:y", target_y, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_feather_tween.tween_property(_feather_glow, "position:y", target_y - 15.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _make_draw_layer(cb: Callable, additive: bool) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		c.material = m
	c.draw.connect(cb.bind(c))
	add_child(c)
	return c


func _draw_bg(c: Control) -> void:
	var sz := c.size
	var y_mid := sz.y * 0.56
	var top_col := Color(0.039, 0.035, 0.063)
	var mid_col := Color(0.086, 0.070, 0.125)
	var bot_col := Color(0.047, 0.038, 0.068)
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(sz.x, 0), Vector2(sz.x, y_mid), Vector2(0, y_mid)]),
		PackedColorArray([top_col, top_col, mid_col, mid_col]))
	c.draw_polygon(PackedVector2Array([Vector2(0, y_mid), Vector2(sz.x, y_mid), Vector2(sz.x, sz.y), Vector2(0, sz.y)]),
		PackedColorArray([mid_col, Color(0.11, 0.085, 0.135), Color(0.075, 0.055, 0.085), bot_col]))

	for s in _stars:
		var tw := 0.55 + 0.45 * sin(_t * float(s["spd"]) + float(s["ph"]))
		var col := Color(1.0, 0.94, 0.78, float(s["a"]) * tw) if bool(s["warm"]) else Color(0.84, 0.90, 1.0, float(s["a"]) * tw)
		c.draw_circle(Vector2(float(s["x"]) * sz.x, float(s["y"]) * sz.y), float(s["r"]), col)


func _draw_arches(c: Control) -> void:
	var sz := c.size
	var ac := Vector2(sz.x * 0.67, sz.y * 0.52)
	var par := Vector2(_mouse_nx * 8.0, _mouse_ny * 5.0)
	var arch_c := ac + par * 0.45

	# Soft nested Gothic archway silhouettes receding into mist on the right side
	for k in [
		{"w": sz.x * 0.22, "h": sz.y * 0.44, "col": Color(0.055, 0.045, 0.082, 0.55), "thick": 22.0},
		{"w": sz.x * 0.145, "h": sz.y * 0.34, "col": Color(0.048, 0.039, 0.072, 0.48), "thick": 14.0},
		{"w": sz.x * 0.085, "h": sz.y * 0.24, "col": Color(0.042, 0.035, 0.064, 0.42), "thick": 9.0},
	]:
		var hw := float(k["w"])
		var hh := float(k["h"])
		var base_y := ac.y + sz.y * 0.34
		var spring_y := base_y - hh * 0.66
		var apex := Vector2(arch_c.x, spring_y - hh * 0.48)
		var pts := PackedVector2Array()
		pts.append(Vector2(arch_c.x - hw, base_y))
		pts.append(Vector2(arch_c.x - hw, spring_y))
		for s in 10:
			var u := float(s + 1) / 10.0
			var lp := Vector2(arch_c.x - hw, spring_y).lerp(Vector2(arch_c.x - hw * 0.65, apex.y + hh * 0.14), u)
			pts.append(lp.lerp(apex, u * 0.72))
		pts.append(apex)
		for s in 10:
			var u := float(s + 1) / 10.0
			var rp := apex.lerp(Vector2(arch_c.x + hw * 0.65, apex.y + hh * 0.14), u)
			pts.append(rp.lerp(Vector2(arch_c.x + hw, spring_y), u * 0.72))
		pts.append(Vector2(arch_c.x + hw, spring_y))
		pts.append(Vector2(arch_c.x + hw, base_y))
		c.draw_polyline(pts, k["col"], float(k["thick"]), true)

	# Faint horizon mist softly dissolving bottom third into shadow
	var ym := sz.y * 0.64
	c.draw_polygon(PackedVector2Array([Vector2(0, ym), Vector2(sz.x, ym), Vector2(sz.x, sz.y), Vector2(0, sz.y)]),
		PackedColorArray([Color(0.06, 0.05, 0.09, 0.0), Color(0.06, 0.05, 0.09, 0.0),
			Color(0.035, 0.030, 0.055, 0.85), Color(0.030, 0.025, 0.048, 0.90)]))


func _draw_rays(c: Control) -> void:
	var sz := c.size
	var apex := Vector2(sz.x * 0.71 + sin(_t * 0.12) * 32.0, -sz.y * 0.25)
	var turn := sin(_t * 0.10) * 0.04
	for r in _rays:
		var ang: float = float(r["ang"]) + turn
		var half: float = r["w"]
		var breath := 0.72 + 0.28 * sin(_t * float(r["spd"]) + float(r["ph"]))
		var a: float = float(r["a"]) * breath
		var ln := sz.y * 1.48
		var dir := Vector2(sin(ang), cos(ang))
		var side := Vector2(dir.y, -dir.x)
		var far := apex + dir * ln
		var lft := far + side * ln * half
		var rgt := far - side * ln * half
		var col := Color(1.0, 0.90, 0.68, a)
		var mid := Color(1.0, 0.90, 0.68, a * 0.34)
		var clr := Color(1.0, 0.90, 0.68, 0.0)
		c.draw_polygon(PackedVector2Array([apex, lft, far]), PackedColorArray([col, clr, mid]))
		c.draw_polygon(PackedVector2Array([apex, far, rgt]), PackedColorArray([col, mid, clr]))


func _draw_dust(c: Control) -> void:
	var sz := c.size
	for d in _dust:
		var px := fmod(float(d["x"]) + _t * float(d["vx"]), 1.0) * sz.x
		var py := fmod(float(d["y"]) + _t * float(d["vy"]) + 10.0, 1.0) * sz.y
		var a := float(d["a"]) * (0.65 + 0.35 * sin(_t * 1.8 + float(d["ph"])))
		var col := Color(1.0, 0.90, 0.58, a) if bool(d["gold"]) else Color(0.86, 0.94, 1.0, a * 0.85)
		c.draw_circle(Vector2(px, py), float(d["r"]), col)


func _draw_vignette(c: Control) -> void:
	var sz := c.size
	# Subtle left-column backing gradient so the frameless serif typography always reads crisp
	var lw := sz.x * 0.44
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(lw, 0), Vector2(lw, sz.y), Vector2(0, sz.y)]),
		PackedColorArray([Color(0.025, 0.022, 0.042, 0.56), Color(0.025, 0.022, 0.042, 0.0),
			Color(0.025, 0.022, 0.042, 0.0), Color(0.025, 0.022, 0.042, 0.62)]))


func _draw_title_rule() -> void:
	if _title_rule == null:
		return
	var w := _title_rule.size.x
	var h := _title_rule.size.y * 0.5
	var c0 := Color(0.95, 0.82, 0.48, 0.72)
	var c1 := Color(0.95, 0.82, 0.48, 0.0)
	_title_rule.draw_polygon(PackedVector2Array([
		Vector2(0.0, h - 1.2), Vector2(w * 0.65, h - 0.8), Vector2(w, h),
		Vector2(w * 0.65, h + 0.8), Vector2(0.0, h + 1.2)
	]), PackedColorArray([c0, Color(0.95, 0.82, 0.48, 0.35), c1, Color(0.95, 0.82, 0.48, 0.35), c0]))


func _layout_responsive() -> void:
	var vp := get_viewport()
	var sz := vp.get_visible_rect().size if vp else Vector2(1920.0, 1080.0)
	if sz.x <= 0.0 or sz.y <= 0.0:
		sz = Vector2(1920.0, 1080.0)
	var w := sz.x
	var h := sz.y

	_menu_left = clampf(w * 0.095, 72.0, 185.0)
	var title_top := clampf(h * 0.16, 95.0, 190.0)
	var title_fs := clampi(int(h * 0.086), 54, 92)

	if _title_lbl:
		_title_lbl.position = Vector2(_menu_left, title_top)
		_title_lbl.size = Vector2(w * 0.44, float(title_fs) * 1.35)
		_title_lbl.add_theme_font_size_override("font_size", title_fs)

	if _title_rule:
		_title_rule.position = Vector2(_menu_left + 2.0, title_top + float(title_fs) * 1.22)
		_title_rule.size = Vector2(clampf(w * 0.22, 220.0, 380.0), 8.0)
		_title_rule.queue_redraw()

	var sub_fs := clampi(int(h * 0.025), 18, 26)
	if _sub_lbl:
		_sub_lbl.position = Vector2(_menu_left + 2.0, title_top + float(title_fs) * 1.38)
		_sub_lbl.size = Vector2(w * 0.42, 42.0)
		_sub_lbl.add_theme_font_size_override("font_size", sub_fs)

	_menu_top = clampf(h * 0.44, title_top + float(title_fs) * 2.15, h * 0.54)
	_btn_step = clampf(h * 0.062, 44.0, 64.0)
	var btn_fs := clampi(int(h * 0.034), 24, 34)
	if _menu_box:
		_menu_box.position = Vector2(_menu_left, _menu_top)
		_menu_box.size = Vector2(360.0, _btn_step * 4.2)
	for i in _menu_btns.size():
		var b := _menu_btns[i]
		b.add_theme_font_size_override("font_size", btn_fs)
		b.size = Vector2(300.0, _btn_step * 0.88)
		b.position = Vector2(42.0 if i == _focused_idx else 26.0, float(i) * _btn_step)
	if _feather_cursor:
		_feather_cursor.position.x = 0.0
		_feather_glow.position.x = -15.0
		_move_feather_to(_focused_idx)

	if _hint_lbl:
		var hfs := clampi(int(h * 0.018), 15, 19)
		_hint_lbl.add_theme_font_size_override("font_size", hfs)
		_hint_lbl.position = Vector2(_menu_left, h - clampf(h * 0.085, 52.0, 88.0))
		_hint_lbl.size = Vector2(w * 0.72, 34.0)

	if _ver_lbl:
		_ver_lbl.add_theme_font_size_override("font_size", clampi(int(h * 0.018), 15, 19))
		_ver_lbl.position = Vector2(w - 220.0, h - clampf(h * 0.085, 52.0, 88.0))
		_ver_lbl.size = Vector2(160.0, 34.0)

	# Right-center canon ghost hero + wing echo composition
	_hero_center = Vector2(w * 0.68, h * 0.52)
	var hero_h := clampf(h * 0.56, 360.0, 620.0)
	var hero_aspect := 240.0 / 685.0
	if _hero_art and _hero_art.texture:
		hero_aspect = float(_hero_art.texture.get_width()) / float(maxi(1, _hero_art.texture.get_height()))
	_hero_size = Vector2(hero_h * hero_aspect, hero_h)

	if _hero_art:
		_hero_art.size = _hero_size
		_hero_art.position = _hero_center - _hero_size * 0.5
		_hero_art.pivot_offset = _hero_size * 0.5

	var wing_h := hero_h * 0.88
	var wing_aspect := 1.28
	if _wing_echo and _wing_echo.texture:
		wing_aspect = float(_wing_echo.texture.get_width()) / float(maxi(1, _wing_echo.texture.get_height()))
	_wing_size = Vector2(wing_h * wing_aspect, wing_h)
	_wing_center = _hero_center + Vector2(0.0, -hero_h * 0.02)
	if _wing_echo:
		_wing_echo.size = _wing_size
		_wing_echo.position = _wing_center - _wing_size * 0.5
		_wing_echo.pivot_offset = _wing_size * 0.5

	if _tail_mist:
		var mw := hero_h * 0.95
		var mh := hero_h * 0.55
		_tail_mist.size = Vector2(mw, mh)
		_tail_mist.position = Vector2(_hero_center.x - mw * 0.5, _hero_center.y + hero_h * 0.22 - mh * 0.5)

	if _wind_back:
		_wind_back.size = Vector2(w * 0.62, hero_h * 0.56)
		_wind_back.position = Vector2(w * 0.34, _hero_center.y - hero_h * 0.26)
	if _wind_front:
		_wind_front.size = Vector2(w * 0.52, hero_h * 0.40)
		_wind_front.position = Vector2(w * 0.42, _hero_center.y + hero_h * 0.04)


func _play_entrance_stagger() -> void:
	for spec in [
		[_title_lbl, 0.06, 0.50],
		[_title_rule, 0.16, 0.42],
		[_sub_lbl, 0.24, 0.45],
		[_menu_box, 0.34, 0.45],
		[_hint_lbl, 0.48, 0.45],
		[_ver_lbl, 0.48, 0.45],
		[_hero_art, 0.18, 0.55],
	]:
		var ctrl := spec[0] as Control
		if ctrl == null:
			continue
		ctrl.modulate.a = 0.0
		var tw := ctrl.create_tween()
		tw.tween_interval(float(spec[1]))
		tw.tween_property(ctrl, "modulate:a", 1.0, float(spec[2])).set_trans(Tween.TRANS_SINE)

	if _wing_echo:
		_wing_echo.modulate.a = 0.0
		var wtw := _wing_echo.create_tween()
		wtw.tween_interval(0.28)
		wtw.tween_property(_wing_echo, "modulate:a", 0.18, 0.70).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_t += delta
	var vp := get_viewport()
	if vp:
		var vsz := vp.get_visible_rect().size
		if vsz.x > 0.0 and vsz.y > 0.0:
			var mp := vp.get_mouse_position()
			var tx := clampf((mp.x / vsz.x - 0.5) * 2.0, -1.0, 1.0)
			var ty := clampf((mp.y / vsz.y - 0.5) * 2.0, -1.0, 1.0)
			_mouse_nx = lerpf(_mouse_nx, tx, delta * 3.5)
			_mouse_ny = lerpf(_mouse_ny, ty, delta * 3.5)

	if _bg_layer:
		_bg_layer.queue_redraw()
	if _arch_layer:
		_arch_layer.queue_redraw()
	if _rays_layer:
		_rays_layer.queue_redraw()
	if _dust_layer:
		_dust_layer.queue_redraw()

	if _wind_back_mat:
		_wind_back_mat.set_shader_parameter("time", _t)
	if _wind_front_mat:
		_wind_front_mat.set_shader_parameter("time", _t)

	var bob := sin(_t * 1.45) * 8.0
	var par := Vector2(_mouse_nx * 7.0, _mouse_ny * 5.0)
	if _hero_art:
		_hero_art.position = _hero_center - _hero_size * 0.5 + Vector2(par.x, bob + par.y)

	if _wing_echo:
		var w_sc := 1.0 + sin(_t * 0.9) * 0.025
		_wing_echo.scale = Vector2(w_sc, w_sc)
		_wing_echo.position = _wing_center - _wing_size * 0.5 + Vector2(par.x * 0.75, bob * 0.7 + par.y * 0.75)
		_wing_echo.modulate.a = 0.15 + sin(_t * 1.1) * 0.04

	if _esinti_orb and _esinti_atlas:
		var gtex := _esinti_atlas.atlas
		if gtex:
			var fw := float(gtex.get_width()) / 4.0
			var f_idx := int(_t * 6.0) % 4
			_esinti_atlas.region = Rect2(fw * float(f_idx), 0, fw, float(gtex.get_height()))
		var osz := Vector2(42.0, 52.0)
		_esinti_orb.size = osz
		var opos := _hero_center + Vector2(-_hero_size.x * 0.68 + sin(_t * 1.2) * 14.0,
			-_hero_size.y * 0.10 + cos(_t * 1.7) * 11.0 + bob * 0.6) + par * 1.15
		_esinti_orb.position = opos - osz * 0.5
		if _esinti_glow:
			_esinti_glow.size = Vector2(128.0, 128.0)
			_esinti_glow.position = opos - Vector2(64.0, 64.0)

	if not _blue_wisps.is_empty():
		var sz := get_viewport().get_visible_rect().size if get_viewport() else Vector2(1920, 1080)
		for bw in _blue_wisps:
			var sp: Dictionary = bw["spec"]
			var ph := float(sp["ph"])
			var tr := bw["node"] as TextureRect
			var at := bw["atlas"] as AtlasTexture
			var idx := int(_t * 5.0 + ph) % 4
			at.region = Rect2(float(bw["fw"]) * float(idx), 0, float(bw["fw"]), float(bw["fh"]))
			var wh := float(sp["h"])
			var wsz := Vector2(wh * 0.8, wh)
			tr.size = wsz
			var base := Vector2(sz.x * float(sp["rx"]), sz.y * float(sp["ry"]))
			tr.position = base - wsz * 0.5 + Vector2(sin(_t * 0.9 + ph) * 14.0, cos(_t * 1.3 + ph) * 10.0) + par * 0.5

	if _feather_cursor:
		_feather_cursor.rotation_degrees = -22.0 + sin(_t * 2.3) * 4.0


func _unhandled_input(event: InputEvent) -> void:
	if _credits_open or _starting or event.is_echo():
		return
	if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up") \
			or event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		_step_focus(-1)
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down") \
			or event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_step_focus(1)
	elif event.is_action_pressed("interact") or event.is_action_pressed("skip_dialog") or event.is_action_pressed("ui_accept"):
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button and focused in _menu_btns:
			get_viewport().set_input_as_handled()
			focused.emit_signal("pressed")


func _step_focus(delta_idx: int) -> void:
	var cur := 0
	var focused := get_viewport().gui_get_focus_owner()
	for i in _menu_btns.size():
		if _menu_btns[i] == focused:
			cur = i
			break
	var nxt := posmod(cur + delta_idx, _menu_btns.size())
	_menu_btns[nxt].grab_focus()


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
	Audio.stop_music(0.5)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.3)
	await tw.finished
	get_tree().change_scene_to_file(MAIN_SCENE)
