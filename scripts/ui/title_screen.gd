extends Control
## Living 3D + Hand-Drawn Title Screen for Esinti v3.2:
##   - Background: Live animated 3D Celestial Sanctuary Vista (SubViewport with Starry Sky shader,
##     Gothic vaulted corridor arches, golden light shaft & drifting Yellow/Blue Spirit Wisps)
##   - Centerpiece: Team's One-Winged Hero artwork floating over a subtle translucent reflection
##   - Menu: Crisp Undertale white-bordered horizontal bar (BAŞLA / AYARLAR / EKİP / ÇIKIŞ)

const UI := preload("res://scripts/ui/ui_theme.gd")
const CreditsScript := preload("res://scripts/ui/credits.gd")

const MAIN_SCENE := "res://scenes/world3d/main_3d.tscn"
const HERO_CUT_PATH := "res://assets/art/hero_one_wing_cut.png"
const BREEZE_TEX := preload("res://assets/fx/breeze_particle.png")
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")

var start_button: Button
var settings_button: Button
var credits_button: Button
var quit_button: Button

var _starting := false
var _fade: ColorRect
var _hero_art: TextureRect
var _hero_reflect: TextureRect
var _halo: TextureRect
var _vista_cam: Camera3D
var _vista_spirits: Array = []
var _hero_base_y := 248.0
var _t := 0.0
var _credits_open := false
var _menu_btns: Array[Button] = []


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_live_3d_backdrop()
	_build_centerpiece()
	_build_menu()

	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.02, 0.04, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.25).set_trans(Tween.TRANS_SINE)

	start_button.grab_focus.call_deferred()
	Audio.set_music_muffled(false, 0.2)
	Audio.play_music("title", 1.2)
	Audio.play_ambience("wind_loop", 1.5)


func _build_live_3d_backdrop() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_2X
	vp.size = Vector2i(1280, 720)
	svc.add_child(vp)

	var scene3d := Node3D.new()
	vp.add_child(scene3d)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/starry_sky.gdshader") as Shader
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.26, 0.34, 0.56)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.045, 0.068, 0.165)
	env.fog_density = 0.022
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.16
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	scene3d.add_child(we)

	var floor_m := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(11.4, 0.3, 52.0)
	floor_m.mesh = fm
	floor_m.position = Vector3(0, -0.15, -22.0)
	floor_m.material_override = MatLib3D.corridor_floor_mat()
	scene3d.add_child(floor_m)

	var carpet := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(2.8, 0.02, 50.0)
	carpet.mesh = cm
	carpet.position = Vector3(0, 0.012, -22.0)
	carpet.material_override = MatLib3D.corridor_carpet_mat()
	scene3d.add_child(carpet)

	var stone := MatLib3D.stone_arch_mat()
	var iron := MatLib3D.dark_iron_mat()
	for i in 6:
		var zp := -3.5 - float(i) * 7.2
		for sx in [-4.8, 4.8]:
			var col := MatLib3D.make_ink_box(Vector3(0.68, 5.2, 0.68), stone, 0.0)
			col.position = Vector3(sx, 2.6, zp)
			scene3d.add_child(col)
			var lan := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.22, 0.30, 0.22)
			lan.mesh = lm
			lan.position = Vector3(sx * 0.88, 2.35, zp)
			var lc := Color(1.0, 0.86, 0.46) if (i % 2 == 0) else Color(0.50, 0.82, 1.0)
			lan.material_override = MatLib3D.stylized_mat("t_lan_%d_%s" % [i, sx], "", lc, Vector3.ONE, 0.2, 0.0, lc, 1.8)
			scene3d.add_child(lan)
		# Gothic angled rib arch
		var l_rib := MatLib3D.make_ink_box(Vector3(5.2, 0.42, 0.64), stone, 0.0)
		l_rib.position = Vector3(-2.4, 5.75, zp)
		l_rib.rotation_degrees.z = 16.0
		scene3d.add_child(l_rib)
		var r_rib := MatLib3D.make_ink_box(Vector3(5.2, 0.42, 0.64), stone, 0.0)
		r_rib.position = Vector3(2.4, 5.75, zp)
		r_rib.rotation_degrees.z = -16.0
		scene3d.add_child(r_rib)
		var key := MatLib3D.make_ink_box(Vector3(0.75, 0.65, 0.72), iron, 0.0)
		key.position = Vector3(0, 6.42, zp)
		scene3d.add_child(key)

	# Cathedral golden sanctuary ray + omni depth light
	var ray := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 1.0
	rm.bottom_radius = 2.8
	rm.height = 6.5
	ray.mesh = rm
	ray.position = Vector3(0, 3.2, -16.0)
	ray.material_override = MatLib3D.make_light_shaft_mat(Color(1.0, 0.88, 0.56), 0.11)
	scene3d.add_child(ray)

	var ol := OmniLight3D.new()
	ol.position = Vector3(0, 4.2, -15.5)
	ol.light_color = Color(0.74, 0.85, 1.0)
	ol.light_energy = 2.4
	ol.omni_range = 28.0
	scene3d.add_child(ol)

	for i in 8:
		var sp := MatLib3D.make_spirit_orb(i % 2 == 0, 0.16)
		var base := Vector3(-2.8 if i % 2 == 0 else 2.8, 1.3 + (i % 3) * 0.45, -5.5 - float(i) * 3.8)
		sp.position = base
		scene3d.add_child(sp)
		_vista_spirits.append({"node": sp, "base": base, "ph": float(i) * 0.9})

	_vista_cam = Camera3D.new()
	_vista_cam.fov = 56.0
	scene3d.add_child(_vista_cam)
	_vista_cam.look_at_from_position(Vector3(0.0, 2.35, 1.5), Vector3(0.0, 2.05, -18.0), Vector3.UP)

	# Vignette overlay keeping typography & one-wing hero hyper-legible
	var vig := ColorRect.new()
	vig.color = Color(0.015, 0.018, 0.040, 0.42)
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)

	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo = TextureRect.new()
	_halo.texture = GLOW_TEX
	_halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_halo.stretch_mode = TextureRect.STRETCH_SCALE
	_halo.position = Vector2(560, 175)
	_halo.size = Vector2(800, 620)
	_halo.modulate = Color(0.50, 0.72, 1.0, 0.24)
	_halo.material = add_m
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_halo)

	add_child(_make_breeze())


func _build_centerpiece() -> void:
	var title_lbl := Label.new()
	title_lbl.text = "E S İ N T İ"
	title_lbl.anchor_left = 0.5
	title_lbl.anchor_right = 0.5
	title_lbl.offset_left = -460.0
	title_lbl.offset_right = 460.0
	title_lbl.offset_top = 42.0
	title_lbl.offset_bottom = 156.0
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", UI.serif_bold())
	title_lbl.add_theme_font_size_override("font_size", 96)
	title_lbl.add_theme_constant_override("outline_size", 8)
	title_lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.04, 0.9))
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	add_child(title_lbl)

	var fl := UI.make_flourish(360.0)
	fl.anchor_left = 0.5
	fl.anchor_right = 0.5
	fl.offset_left = -180.0
	fl.offset_right = 180.0
	fl.offset_top = 152.0
	fl.offset_bottom = 176.0
	add_child(fl)

	var sub := Label.new()
	sub.text = "Kanatlarını seçimlerin örer."
	sub.anchor_left = 0.5
	sub.anchor_right = 0.5
	sub.offset_left = -360.0
	sub.offset_right = 360.0
	sub.offset_top = 182.0
	sub.offset_bottom = 228.0
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", UI.serif_italic())
	sub.add_theme_font_size_override("font_size", 27)
	sub.add_theme_constant_override("outline_size", 6)
	sub.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.04, 0.9))
	sub.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96, 0.92))
	add_child(sub)

	if ResourceLoader.exists(HERO_CUT_PATH):
		var hero_tex := load(HERO_CUT_PATH) as Texture2D

		# Soft mirror reflection underneath hero feet on obsidian corridor vista
		_hero_reflect = TextureRect.new()
		_hero_reflect.texture = hero_tex
		_hero_reflect.flip_v = true
		_hero_reflect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_hero_reflect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hero_reflect.anchor_left = 0.5
		_hero_reflect.anchor_right = 0.5
		_hero_reflect.offset_left = -245.0
		_hero_reflect.offset_right = 205.0
		_hero_reflect.offset_top = _hero_base_y + 440.0
		_hero_reflect.offset_bottom = _hero_base_y + 720.0
		_hero_reflect.modulate = Color(0.65, 0.80, 1.0, 0.16)
		_hero_reflect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_hero_reflect)

		_hero_art = TextureRect.new()
		_hero_art.texture = hero_tex
		_hero_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_hero_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_hero_art.anchor_left = 0.5
		_hero_art.anchor_right = 0.5
		_hero_art.offset_left = -250.0
		_hero_art.offset_right = 210.0
		_hero_art.offset_top = _hero_base_y
		_hero_art.offset_bottom = _hero_base_y + 470.0
		_hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_hero_art)


func _build_menu() -> void:
	var bar := PanelContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -450.0
	bar.offset_right = 450.0
	bar.offset_top = -222.0
	bar.offset_bottom = -126.0
	bar.add_theme_stylebox_override("panel", UI.make_brush_box(52, 14, Color(0.96, 0.96, 1.0, 0.92)))
	add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 34)
	bar.add_child(hbox)

	start_button = _make_menu_button("BAŞLA")
	settings_button = _make_menu_button("AYARLAR")
	credits_button = _make_menu_button("EKİP")
	quit_button = _make_menu_button("ÇIKIŞ")
	_menu_btns = [start_button, settings_button, credits_button, quit_button]
	for b in _menu_btns:
		hbox.add_child(b)

	start_button.pressed.connect(start_game)
	settings_button.pressed.connect(func():
		var pm := get_node_or_null("/root/PauseMenu")
		if pm:
			pm.open_settings_only())
	credits_button.pressed.connect(_open_credits)
	quit_button.pressed.connect(func(): get_tree().quit())

	var hint := Label.new()
	hint.text = "WASD: Yürü   ·   E: Etkileşim   ·   Sol Tık / F: Esinti   ·   TAB / Sağ Tık: Ruh Görüşü"
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -520.0
	hint.offset_right = 520.0
	hint.offset_top = -82.0
	hint.offset_bottom = -44.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_override("font", UI.sans_semibold())
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(0.84, 0.87, 0.94, 0.82))
	add_child(hint)


func _make_menu_button(label_text: String) -> Button:
	var b := Button.new()
	b.text = "   %s" % label_text
	b.set_meta("raw_label", label_text)
	b.custom_minimum_size = Vector2(165, 52)
	b.add_theme_font_override("font", UI.serif_bold())
	b.add_theme_font_size_override("font_size", 30)
	var empty := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", empty)
	b.add_theme_stylebox_override("focus", empty)
	b.add_theme_stylebox_override("pressed", empty)
	b.add_theme_color_override("font_color", Color(0.94, 0.91, 0.85, 0.88))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.48))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.88, 0.48))
	b.focus_entered.connect(func():
		b.text = "✦ %s" % label_text
		Audio.play_sfx("ui_select", -12.0))
	b.focus_exited.connect(func():
		b.text = "   %s" % label_text)
	b.mouse_entered.connect(func():
		b.grab_focus())
	return b


func _make_breeze() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = BREEZE_TEX
	p.amount = 55
	p.lifetime = 8.0
	p.preprocess = 6.0
	p.position = Vector2(960, 540)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(920, 480)
	p.direction = Vector2(0.8, -0.35)
	p.spread = 28.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 65.0
	p.scale_amount_min = 0.16
	p.scale_amount_max = 0.45
	p.color = Color(0.95, 0.86, 0.62, 0.45)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	return p


func _process(delta: float) -> void:
	_t += delta
	if _hero_art:
		var bob := sin(_t * 1.7) * 7.0
		_hero_art.offset_top = _hero_base_y + bob
		_hero_art.offset_bottom = _hero_base_y + 470.0 + bob
		if _hero_reflect:
			_hero_reflect.offset_top = _hero_base_y + 440.0 - bob * 0.5
			_hero_reflect.offset_bottom = _hero_base_y + 720.0 - bob * 0.5
	if _halo:
		_halo.modulate.a = 0.22 + sin(_t * 1.3) * 0.05
	if _vista_cam:
		_vista_cam.position.x = sin(_t * 0.28) * 0.55
		_vista_cam.position.y = 2.35 + sin(_t * 0.42) * 0.12
		_vista_cam.look_at(Vector3(sin(_t * 0.18) * 0.35, 2.05, -18.0), Vector3.UP)
	for s in _vista_spirits:
		var n: Node3D = s["node"]
		var base: Vector3 = s["base"]
		var ph: float = s["ph"]
		if is_instance_valid(n):
			n.position = base + Vector3(sin(_t * 0.85 + ph) * 0.45, sin(_t * 1.3 + ph) * 0.25, cos(_t * 0.7 + ph) * 0.45)


func _unhandled_input(event: InputEvent) -> void:
	if _credits_open or _starting or event.is_echo():
		return
	if event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		_step_focus(-1)
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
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
