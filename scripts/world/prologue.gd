extends CanvasLayer
## v3.5 Opening cinematic (layer 16 — strictly above world & HUD).
## Six ink panels with Ken Burns pan/zoom + crossfades (~41 s), then the
## existing IntroEyes "gözler açılır" blink before the corridor unlocks.
## Each panel first looks for res://assets/panels/intro/0N.png (designer art);
## if missing it is composed from canon assets (hero_spirit_*, hero_one_wing_cut,
## hero_master_cut, wings_open, assets/fx/*) over a procedural void/fog backdrop.
## Tap Space / Enter / E / Click = next panel · hold Space / Enter / E / ESC = skip.

signal finished

const UI := preload("res://scripts/ui/ui_theme.gd")
const EYES_SCENE := "res://scenes/ui/intro_eyes.tscn"
const PANEL_DIR := "res://assets/panels/intro/%02d.png"
const SCREEN := Vector2(1920, 1080)
const HOLD_TO_SKIP := 0.85

## v3.6.2: team override (res://assets/art/wings_open.png) wins when present.
const WingArt := preload("res://scripts/ui/wing_art.gd")
const P_SPIRIT := "res://assets/art/hero_spirit_cut.png"
const P_SAD := "res://assets/art/hero_spirit_sad.png"
const P_SURPRISED := "res://assets/art/hero_spirit_surprised.png"
const P_ONE_WING := "res://assets/art/hero_one_wing_cut.png"
const P_MASTER := "res://assets/style/hero_master_cut.png"
const P_GLOW := "res://assets/fx/glow_soft.png"
const P_FEATHER := "res://assets/ui/feather_ash.png"
const P_FEATHER_GOLD := "res://assets/ui/feather_gold.png"
const P_MOTE := "res://assets/fx/breeze_particle.png"

const PANELS := [
	{"text": "Bir zamanlar her ruhun bir çift kanadı vardı.", "dur": 6.5,
		"zoom": [1.0, 1.08], "pan": [Vector2(0, 18), Vector2(0, -12)], "tint": Color(0.30, 0.24, 0.14), "fog": 0.25},
	{"text": "Ama yaptıkların… ve yapmadıkların, tüylerini birer birer kopardı.", "dur": 7.0,
		"zoom": [1.10, 1.0], "pan": [Vector2(-30, 0), Vector2(24, 8)], "tint": Color(0.22, 0.08, 0.08), "fog": 0.45},
	{"text": "Kanatlarım kırıldı. Ne yukarı çıkabildim, ne aşağı düştüm.", "dur": 7.0,
		"zoom": [1.0, 1.12], "pan": [Vector2(0, -40), Vector2(0, 30)], "tint": Color(0.10, 0.08, 0.14), "fog": 0.55},
	{"text": "Arafta kaldım. Adım bile yok artık.", "dur": 6.5,
		"zoom": [1.16, 1.02], "pan": [Vector2(0, 0), Vector2(0, 0)], "tint": Color(0.14, 0.14, 0.16), "fog": 0.95},
	{"text": "Sonra bir esinti geldi… Beni bir yere çağırıyordu.", "dur": 7.5,
		"zoom": [1.0, 1.07], "pan": [Vector2(40, 0), Vector2(-30, -6)], "tint": Color(0.20, 0.17, 0.08), "fog": 0.6},
	{"text": "Kanatlarını yeniden tasarla. Rüzgârı arkana al.", "dur": 7.0,
		"zoom": [1.06, 1.0], "pan": [Vector2(0, 26), Vector2(0, 0)], "tint": Color(0.32, 0.25, 0.10), "fog": 0.3},
]

## v3.5: the hero cut-outs end in a flat, cropped ghost tail; fade their bottom
## edge out with alpha so no hard white/cream box shows on dark panels.
const HERO_ART := [P_SPIRIT, P_SAD, P_SURPRISED, P_ONE_WING, P_MASTER]
const TAIL_FADE_SHADER := """
shader_type canvas_item;
uniform float fade_from = 0.76;
uniform float fade_to = 0.96;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.a *= 1.0 - smoothstep(fade_from, fade_to, UV.y);
	COLOR = c;
}
"""
var _tail_fade_shader: Shader

const VOID_SHADER := """
shader_type canvas_item;
uniform vec3 tint = vec3(0.2, 0.16, 0.1);
uniform float fog = 0.4;
uniform float t = 0.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float a = 0.5; float s = 0.0; for (int k = 0; k < 5; k++){ s += a*n(p); p *= 2.03; a *= 0.5; } return s; }
void fragment(){
	vec2 uv = UV; vec2 q = uv * vec2(1.78, 1.0);
	float f = fbm(q * 2.2 + vec2(t * 0.035, -t * 0.02));
	float f2 = fbm(q * 4.5 - vec2(t * 0.05, 0.0));
	vec3 col = tint * (0.35 + 0.9 * (1.0 - length(uv - vec2(0.5, 0.46)) * 1.2));
	col += vec3(0.55, 0.52, 0.50) * fog * smoothstep(0.35, 0.95, f) * 0.55;
	col += vec3(0.40, 0.38, 0.42) * fog * smoothstep(0.55, 1.0, f2) * 0.25;
	vec2 g = floor(uv * vec2(260.0, 146.0));
	float st = step(0.9975, h(g)) * (0.5 + 0.5 * sin(t * 1.7 + h(g + 3.0) * 30.0));
	col += vec3(1.0, 0.95, 0.82) * st * (1.0 - fog * 0.7);
	float vig = smoothstep(0.95, 0.25, length((uv - 0.5) * vec2(1.25, 1.0)));
	COLOR = vec4(col * vig, 1.0);
}
"""

var is_playing := false
var panel_idx := -1

var _root: Control
var _bg: ColorRect
var _bg_mat: ShaderMaterial
var _stage: Control
var _feathers: CPUParticles2D
var _caption: Label
var _flourish: TextureRect
var _hint_lbl: Label
var _skip_bar: ProgressBar
var _fade: ColorRect
var _advance_req := false
var _skip_req := false
var _grace := 0.0
var _hold := 0.0
var _t := 0.0
var _beams: Array[Line2D] = []
var _beam_origin := Vector2.ZERO
var _beam_target := Vector2.ZERO
var _kb: Tween


func _ready() -> void:
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			advance())
	add_child(_root)

	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color.BLACK
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(black)

	# Ken Burns stage: background + composed panel art move together.
	_stage = Control.new()
	_stage.size = SCREEN
	_stage.pivot_offset = SCREEN * 0.5
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)

	_bg = ColorRect.new()
	_bg.position = -SCREEN * 0.06
	_bg.size = SCREEN * 1.12
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = VOID_SHADER
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = sh
	_bg.material = _bg_mat
	_stage.add_child(_bg)

	_feathers = CPUParticles2D.new()
	_feathers.texture = _tex(P_FEATHER)
	_feathers.position = Vector2(SCREEN.x * 0.5, -60.0)
	_feathers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_feathers.emission_rect_extents = Vector2(SCREEN.x * 0.55, 10.0)
	_feathers.amount = 26
	_feathers.lifetime = 9.0
	_feathers.preprocess = 6.0
	_feathers.direction = Vector2(0.15, 1.0)
	_feathers.spread = 18.0
	_feathers.gravity = Vector2(0, 22)
	_feathers.initial_velocity_min = 60.0
	_feathers.initial_velocity_max = 130.0
	_feathers.angular_velocity_min = -70.0
	_feathers.angular_velocity_max = 70.0
	_feathers.angle_min = -180.0
	_feathers.angle_max = 180.0
	_feathers.scale_amount_min = 0.22
	_feathers.scale_amount_max = 0.42
	_feathers.color = Color(0.92, 0.88, 0.80, 0.72)
	_root.add_child(_feathers)

	var band := TextureRect.new()
	band.texture = _tex("res://assets/fx/glow_soft.png")
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.position = Vector2(160, 830)
	band.size = Vector2(1600, 250)
	band.modulate = Color(0, 0, 0, 0.82)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(band)

	_caption = Label.new()
	_caption.position = Vector2(210, 866)
	_caption.size = Vector2(1500, 130)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.add_theme_font_override("font", UI.serif_italic())
	_caption.add_theme_font_size_override("font_size", 46)
	_caption.add_theme_color_override("font_color", Color(0.97, 0.93, 0.84))
	_caption.add_theme_color_override("font_outline_color", Color(0.141, 0.094, 0.086, 0.95))
	_caption.add_theme_constant_override("outline_size", 10)
	_caption.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_caption.add_theme_constant_override("shadow_offset_y", 3)
	_root.add_child(_caption)

	_flourish = UI.make_flourish(360.0)
	_flourish.position = Vector2(780, 1000)
	_flourish.size = Vector2(360, 24)
	_root.add_child(_flourish)

	_hint_lbl = Label.new()
	_hint_lbl.text = "Basılı tut: Space / Enter / E / ESC  ·  Geç"
	_hint_lbl.position = Vector2(1300, 1030)
	_hint_lbl.size = Vector2(580, 34)
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_lbl.add_theme_font_override("font", UI.vt323())
	_hint_lbl.add_theme_font_size_override("font_size", 26)
	_hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 0.62))
	_root.add_child(_hint_lbl)

	_skip_bar = ProgressBar.new()
	_skip_bar.show_percentage = false
	_skip_bar.position = Vector2(1580, 1066)
	_skip_bar.size = Vector2(300, 6)
	_skip_bar.max_value = 1.0
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(1, 1, 1, 0.08)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(1.0, 0.86, 0.46, 0.9)
	_skip_bar.add_theme_stylebox_override("background", bg_sb)
	_skip_bar.add_theme_stylebox_override("fill", fill_sb)
	_skip_bar.modulate.a = 0.0
	_root.add_child(_skip_bar)

	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)


func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


# ------------------------------------------------------------------ playback
func play(_intro_eyes: CanvasLayer = null) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	is_playing = true
	visible = true
	_root.modulate.a = 1.0
	_fade.modulate.a = 1.0
	_skip_req = false
	_hold = 0.0
	Audio.play_music("prologue", 1.1)
	Audio.play_ambience("wind_loop", 1.2)

	for i in PANELS.size():
		if _skip_req:
			break
		_show_panel(i)
		var fin := create_tween()
		fin.tween_property(_fade, "modulate:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
		await _wait_panel(float(PANELS[i]["dur"]))
		if _skip_req:
			break
		var fout := create_tween()
		fout.tween_property(_fade, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
		await _wait_tween(fout)

	# hand over to the existing "eyes open" blink, then the corridor
	Audio.stop_music(1.1)
	_fade.modulate.a = 1.0
	_skip_bar.modulate.a = 0.0
	if _kb:
		_kb.kill()
	var eyes: CanvasLayer = null
	if ResourceLoader.exists(EYES_SCENE):
		eyes = (load(EYES_SCENE) as PackedScene).instantiate()
		eyes.layer = layer + 1
		eyes.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(eyes)
	visible = true
	_root.visible = false
	if eyes:
		await eyes.play()
		eyes.queue_free()
	_root.visible = true
	_clear_stage()
	is_playing = false
	visible = false
	finished.emit()


func advance() -> void:
	if not is_playing or _grace > 0.0:
		return
	_advance_req = true


func skip_all() -> void:
	if is_playing:
		_skip_req = true
		_advance_req = true


func _wait_panel(hold_seconds: float) -> void:
	_advance_req = false
	_grace = 0.45
	var hold := 0.0
	while not _advance_req and hold < hold_seconds:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		_grace = maxf(0.0, _grace - dt)
		hold += dt
	_advance_req = false


func _wait_tween(tw: Tween) -> void:
	while tw.is_valid() and tw.is_running() and not _skip_req:
		await get_tree().process_frame


func _process(delta: float) -> void:
	if not is_playing:
		return
	_t += delta
	_bg_mat.set_shader_parameter("t", _t)
	_update_beams()
	# hold-to-skip
	var held := Input.is_action_pressed("skip_dialog") or Input.is_action_pressed("ui_accept") \
		or Input.is_action_pressed("interact") or Input.is_action_pressed("pause")
	if held and _root.visible:
		_hold += delta
		_skip_bar.modulate.a = minf(1.0, _skip_bar.modulate.a + delta * 6.0)
		if _hold >= HOLD_TO_SKIP:
			skip_all()
	else:
		_hold = maxf(0.0, _hold - delta * 2.0)
		_skip_bar.modulate.a = maxf(0.0, _skip_bar.modulate.a - delta * 3.0)
	_skip_bar.value = clampf(_hold / HOLD_TO_SKIP, 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing or event.is_echo():
		return
	# ESC must not open the pause menu while the opening plays (hold = skip)
	if event.is_action("pause"):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_released("skip_dialog") or event.is_action_released("ui_accept") or event.is_action_released("interact"):
		get_viewport().set_input_as_handled()
		if _hold < 0.3:
			advance()
	elif event.is_action_pressed("skip_dialog") or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ panels
func _clear_stage() -> void:
	for c in _stage.get_children():
		if c != _bg:
			c.queue_free()
	_beams.clear()


func _show_panel(i: int) -> void:
	panel_idx = i
	_clear_stage()
	var p: Dictionary = PANELS[i]
	_caption.text = p["text"]
	_caption.visible_ratio = 0.0
	create_tween().tween_property(_caption, "visible_ratio", 1.0, 1.6).set_delay(0.5)
	var tint: Color = p["tint"]
	_bg_mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	_bg_mat.set_shader_parameter("fog", float(p["fog"]))
	_feathers.texture = _tex(P_FEATHER)
	_feathers.amount = 26
	_feathers.gravity = Vector2(0, 22)
	_feathers.color = Color(0.92, 0.88, 0.80, 0.72)

	var custom := PANEL_DIR % (i + 1)
	if ResourceLoader.exists(custom):
		var full := TextureRect.new()
		full.texture = load(custom) as Texture2D
		full.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		full.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		full.size = SCREEN
		full.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(full)
		_feathers.emitting = false
	else:
		_feathers.emitting = true
		match i:
			0: _compose_wings_whole()
			1: _compose_plucked()
			2: _compose_fall()
			3: _compose_limbo()
			4: _compose_esinti()
			_: _compose_redesign()

	# Ken Burns
	var z: Array = p["zoom"]
	var pan: Array = p["pan"]
	_stage.scale = Vector2.ONE * float(z[0])
	_stage.position = pan[0]
	if _kb:
		_kb.kill()
	_kb = create_tween().set_parallel(true)
	var d := float(p["dur"]) + 1.6
	_kb.tween_property(_stage, "scale", Vector2.ONE * float(z[1]), d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_kb.tween_property(_stage, "position", pan[1], d).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Adds a centred texture: `center` is in 1920x1080 stage space, `h` its height.
func _img(path: String, center: Vector2, h: float, tint := Color.WHITE, additive := false, region := Rect2()) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _tex(path)
	if tr.texture and region.has_area():
		var at := AtlasTexture.new()
		at.atlas = tr.texture
		at.region = region
		tr.texture = at
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var aspect := 1.0
	if tr.texture:
		aspect = float(tr.texture.get_width()) / float(tr.texture.get_height())
	tr.size = Vector2(h * aspect, h)
	tr.position = center - tr.size * 0.5
	tr.pivot_offset = tr.size * 0.5
	tr.modulate = tint
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		tr.material = m
	elif path in HERO_ART:
		if _tail_fade_shader == null:
			_tail_fade_shader = Shader.new()
			_tail_fade_shader.code = TAIL_FADE_SHADER
		var fm := ShaderMaterial.new()
		fm.shader = _tail_fade_shader
		tr.material = fm
	_stage.add_child(tr)
	return tr


## v3.6.2: v3.6.1 wing group, same size/shape, only moved down so its roots sit on
## the shoulder-blade line, drawn behind the hero. Team override wins when present.
func _wings_behind(hero: TextureRect, tint: Color) -> TextureRect:
	return WingArt.place_behind(hero, WingArt.HERO_SPIRIT_SHOULDER, 760.0, tint)


func _compose_wings_whole() -> void:
	_img(P_GLOW, Vector2(960, 470), 900, Color(1.0, 0.84, 0.50, 0.55), true)
	var hero := _img(P_SPIRIT, Vector2(960, 520), 560)
	var w := _wings_behind(hero, Color(1.0, 0.97, 0.90))
	var tw := w.create_tween().set_loops(4)
	tw.tween_property(w, "scale", Vector2(1.04, 0.98), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(w, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)
	_feathers.texture = _tex(P_FEATHER_GOLD)
	_feathers.amount = 10
	_feathers.color = Color(1.0, 0.92, 0.70, 0.5)


func _compose_plucked() -> void:
	_img(P_GLOW, Vector2(960, 470), 820, Color(0.85, 0.30, 0.22, 0.30), true)
	var hero := _img(P_SAD, Vector2(960, 520), 560)
	var w := _wings_behind(hero, Color(0.92, 0.86, 0.80, 1.0))
	var tw := w.create_tween()
	tw.tween_property(w, "modulate", Color(0.45, 0.36, 0.34, 0.18), 6.0).set_delay(0.6)
	_feathers.amount = 60
	_feathers.gravity = Vector2(0, 40)
	_feathers.color = Color(0.86, 0.80, 0.72, 0.85)


func _compose_fall() -> void:
	for k in 9:
		var ln := Line2D.new()
		var x := 380.0 + 140.0 * float(k) + randf_range(-30, 30)
		ln.points = PackedVector2Array([Vector2(x, 0), Vector2(x, randf_range(160, 360))])
		ln.width = randf_range(2.0, 4.0)
		ln.default_color = Color(0.9, 0.88, 0.95, 0.16)
		_stage.add_child(ln)
		var lt := ln.create_tween().set_loops()
		ln.position.y = randf_range(0, 1080)
		lt.tween_property(ln, "position:y", -400.0, randf_range(0.5, 0.9)).from(1100.0)
	var hero := _img(P_ONE_WING, Vector2(960, 300), 520)
	hero.rotation_degrees = -8.0
	var tw := hero.create_tween().set_parallel(true)
	tw.tween_property(hero, "position:y", hero.position.y + 360.0, 7.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(hero, "rotation_degrees", 26.0, 7.5).set_trans(Tween.TRANS_SINE)
	# feathers rise past the falling spirit
	_feathers.amount = 34
	_feathers.gravity = Vector2(0, -160)
	_feathers.color = Color(0.88, 0.84, 0.78, 0.6)


func _compose_limbo() -> void:
	_img(P_GLOW, Vector2(960, 560), 520, Color(0.55, 0.58, 0.66, 0.20), true)
	var hero := _img(P_SAD, Vector2(960, 560), 300, Color(0.62, 0.62, 0.68, 0.92))
	var tw := hero.create_tween().set_loops(4)
	tw.tween_property(hero, "position:y", hero.position.y - 10.0, 0.85).set_trans(Tween.TRANS_SINE)
	tw.tween_property(hero, "position:y", hero.position.y, 0.85).set_trans(Tween.TRANS_SINE)
	# the empty name plate: ink strokes that never become letters
	var plate := Label.new()
	plate.text = "_ _ _ _ _"
	plate.position = Vector2(760, 740)
	plate.size = Vector2(400, 60)
	plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_theme_font_override("font", UI.serif_italic())
	plate.add_theme_font_size_override("font_size", 40)
	plate.add_theme_color_override("font_color", Color(0.78, 0.76, 0.74, 0.0))
	_stage.add_child(plate)
	var pt := plate.create_tween()
	pt.tween_property(plate, "theme_override_colors/font_color", Color(0.78, 0.76, 0.74, 0.55), 1.2).set_delay(1.5)
	pt.tween_property(plate, "theme_override_colors/font_color", Color(0.78, 0.76, 0.74, 0.0), 2.0).set_delay(1.0)
	_feathers.amount = 6
	_feathers.gravity = Vector2(0, 6)
	_feathers.color = Color(0.7, 0.7, 0.74, 0.35)


func _compose_esinti() -> void:
	_img(P_GLOW, Vector2(1380, 360), 700, Color(1.0, 0.88, 0.52, 0.45), true)
	_img(P_SURPRISED, Vector2(720, 560), 520)
	_make_beam(Vector2(2050, 180), Vector2(760, 470))
	_feathers.texture = _tex(P_MOTE)
	_feathers.amount = 22
	_feathers.gravity = Vector2(-30, 0)
	_feathers.color = Color(1.0, 0.92, 0.62, 0.55)


func _compose_redesign() -> void:
	_img(P_GLOW, Vector2(960, 470), 1000, Color(1.0, 0.86, 0.50, 0.50), true)
	# v3.6.2: no blurry additive ghost wing behind the team's drawing. Only a real
	# team wing drawing (override path) may appear here, fading in properly.
	_make_beam(Vector2(-120, 900), Vector2(760, 560), 0.9)
	var hero := _img(P_MASTER, Vector2(960, 560), 600)
	if WingArt.has_open():
		var wo := WingArt.place_behind(hero, WingArt.HERO_MASTER_SHOULDER, 760.0, Color(1, 1, 1, 0.0))
		wo.create_tween().tween_property(wo, "modulate:a", 1.0, 3.0).set_delay(1.2)
	_feathers.texture = _tex(P_FEATHER_GOLD)
	_feathers.amount = 16
	_feathers.gravity = Vector2(0, -26)
	_feathers.color = Color(1.0, 0.90, 0.62, 0.6)


## Esinti as a separate yellow/white wind beam: a few additive ribbons that
## snake from `from` toward `to`, animated in _update_beams().
func _make_beam(from: Vector2, to: Vector2, strength := 1.0) -> void:
	_beam_origin = from
	_beam_target = to
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var widths := [90.0, 46.0, 18.0]
	var cols := [Color(0.92, 0.66, 0.18, 0.22), Color(0.98, 0.80, 0.34, 0.26), Color(1.0, 0.94, 0.72, 0.42)]
	for k in 3:
		var ln := Line2D.new()
		ln.width = widths[k]
		var c: Color = cols[k]
		c.a *= strength
		ln.default_color = c
		ln.material = add
		ln.joint_mode = Line2D.LINE_JOINT_ROUND
		ln.begin_cap_mode = Line2D.LINE_CAP_ROUND
		ln.end_cap_mode = Line2D.LINE_CAP_ROUND
		var wc := Curve.new()
		wc.add_point(Vector2(0.0, 0.15))
		wc.add_point(Vector2(0.45, 1.0))
		wc.add_point(Vector2(1.0, 0.0))
		ln.width_curve = wc
		var gr := Gradient.new()
		# Line2D ignores default_color once a gradient is set: tint the gradient itself.
		gr.set_color(0, Color(c.r, c.g, c.b, 0.0))
		gr.set_color(1, Color(c.r, c.g, c.b, 0.0))
		gr.add_point(0.25, c)
		gr.add_point(0.8, c)
		ln.gradient = gr
		_stage.add_child(ln)
		_beams.append(ln)
	_update_beams()


func _update_beams() -> void:
	if _beams.is_empty():
		return
	var n := 36
	var dir := _beam_target - _beam_origin
	var nrm := Vector2(-dir.y, dir.x).normalized()
	for k in _beams.size():
		var ln: Line2D = _beams[k]
		if not is_instance_valid(ln):
			continue
		var pts := PackedVector2Array()
		for j in n:
			var u := float(j) / float(n - 1)
			var base := _beam_origin + dir * u
			# a lazy swirl that curls around the spirit near the end
			var wave := sin(u * 7.5 - _t * 2.6 + float(k) * 0.7) * 70.0 * (0.4 + u)
			var curl := Vector2(cos(_t * 1.8 + u * 9.0), sin(_t * 1.8 + u * 9.0)) * 90.0 * smoothstep(0.7, 1.0, u)
			pts.append(base + nrm * wave + curl)
		ln.points = pts
