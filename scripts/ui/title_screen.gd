extends Control
## Living 3D + Hand-Drawn Title Screen for Esinti:
##   - Background: Live animated 3D Celestial Sanctuary Vista (Starry Sky shader,
##     Gothic vaulted arches, warm charcoal-plum dusk fog, golden light shaft,
##     and 4-frame animated Yellow/Blue Spirit Wisps via MatLib3D.animate_spirit_orbs)
##   - Centerpiece: One-Winged Hero floating over reflection + ink_mote breeze particles
##   - Menu: Parchment brush bar (parchment_brush.png) with VT323 #4A3F3B buttons + scale pulse
##   - Responsive anchor layout balanced on both 1280x720 and 1920x1080 viewports

const UI := preload("res://scripts/ui/ui_theme.gd")
const CreditsScript := preload("res://scripts/ui/credits.gd")

const MAIN_SCENE := "res://scenes/world3d/main_3d.tscn"
const HERO_CUT_PATH := "res://assets/art/hero_one_wing_cut.png"
const MOTE_PATH := "res://assets/fx/ink_mote.png"
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")

var start_button: Button
var settings_button: Button
var credits_button: Button
var quit_button: Button

var _starting := false
var _fade: ColorRect
var _title_lbl: Label
var _flourish: TextureRect
var _sub_lbl: Label
var _hero_art: TextureRect
var _hero_reflect: TextureRect
var _halo: TextureRect
var _menu_bar: PanelContainer
var _menu_hbox: HBoxContainer
var _hint_lbl: Label
var _breeze: CPUParticles2D
var _vista_cam: Camera3D
var _vista_spirits: Array = []
var _hero_base_y := 248.0
var _hero_height := 470.0
var _t := 0.0
var _credits_open := false
var _menu_btns: Array[Button] = []


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_live_3d_backdrop()
	_build_centerpiece()
	_build_menu()
	_layout_responsive()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_layout_responsive):
		vp.size_changed.connect(_layout_responsive)

	_fade = ColorRect.new()
	_fade.color = Color(0.055, 0.038, 0.042, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.30).set_trans(Tween.TRANS_SINE)

	_play_entrance_stagger()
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
	env.ambient_light_color = Color(0.28, 0.28, 0.42)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.08, 0.07, 0.11)
	env.fog_density = 0.022
	env.glow_enabled = true
	env.glow_intensity = 0.16
	env.glow_bloom = 0.04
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
			lan.material_override = MatLib3D.stylized_mat("t_lan_%d_%s" % [i, sx], "", lc, Vector3.ONE, 0.2, 0.0, lc, 1.5)
			scene3d.add_child(lan)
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
	ol.light_color = Color(0.78, 0.84, 1.0)
	ol.light_energy = 2.2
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

	var vig := ColorRect.new()
	vig.color = Color(0.045, 0.032, 0.048, 0.40)
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)

	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo = TextureRect.new()
	_halo.texture = GLOW_TEX
	_halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_halo.stretch_mode = TextureRect.STRETCH_SCALE
	_halo.anchor_left = 0.5
	_halo.anchor_right = 0.5
	_halo.anchor_top = 0.5
	_halo.anchor_bottom = 0.5
	_halo.modulate = Color(0.62, 0.76, 1.0, 0.22)
	_halo.material = add_m
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_halo)

	_breeze = _make_breeze()
	add_child(_breeze)


func _build_centerpiece() -> void:
	_title_lbl = Label.new()
	_title_lbl.text = "E S İ N T İ"
	_title_lbl.anchor_left = 0.5
	_title_lbl.anchor_right = 0.5
	_title_lbl.offset_left = -460.0
	_title_lbl.offset_right = 460.0
	_title_lbl.offset_top = 42.0
	_title_lbl.offset_bottom = 156.0
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", UI.serif_bold())
	_title_lbl.add_theme_font_size_override("font_size", 96)
	_title_lbl.add_theme_constant_override("outline_size", 8)
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.025, 0.035, 0.90))
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.89))
	add_child(_title_lbl)

	_flourish = UI.make_flourish(360.0)
	_flourish.anchor_left = 0.5
	_flourish.anchor_right = 0.5
	_flourish.offset_left = -180.0
	_flourish.offset_right = 180.0
	_flourish.offset_top = 152.0
	_flourish.offset_bottom = 176.0
	add_child(_flourish)

	_sub_lbl = Label.new()
	_sub_lbl.text = "Kanatlarını seçimlerin örer."
	_sub_lbl.anchor_left = 0.5
	_sub_lbl.anchor_right = 0.5
	_sub_lbl.offset_left = -360.0
	_sub_lbl.offset_right = 360.0
	_sub_lbl.offset_top = 182.0
	_sub_lbl.offset_bottom = 228.0
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.add_theme_font_override("font", UI.serif_italic())
	_sub_lbl.add_theme_font_size_override("font_size", 27)
	_sub_lbl.add_theme_constant_override("outline_size", 6)
	_sub_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.025, 0.035, 0.90))
	_sub_lbl.add_theme_color_override("font_color", Color(0.91, 0.88, 0.82, 0.94))
	add_child(_sub_lbl)

	if ResourceLoader.exists(HERO_CUT_PATH):
		var hero_tex := load(HERO_CUT_PATH) as Texture2D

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
		_hero_reflect.modulate = Color(0.72, 0.80, 0.98, 0.16)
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
		_hero_art.offset_bottom = _hero_base_y + _hero_height
		_hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_hero_art)


func _build_menu() -> void:
	_menu_bar = PanelContainer.new()
	_menu_bar.anchor_left = 0.5
	_menu_bar.anchor_right = 0.5
	_menu_bar.anchor_top = 1.0
	_menu_bar.anchor_bottom = 1.0
	_menu_bar.offset_left = -450.0
	_menu_bar.offset_right = 450.0
	_menu_bar.offset_top = -222.0
	_menu_bar.offset_bottom = -126.0
	_menu_bar.add_theme_stylebox_override("panel", UI.make_parchment_brush(52, 12))
	add_child(_menu_bar)

	_menu_hbox = HBoxContainer.new()
	_menu_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_hbox.add_theme_constant_override("separation", 30)
	_menu_bar.add_child(_menu_hbox)

	start_button = _make_menu_button("BAŞLA")
	settings_button = _make_menu_button("AYARLAR")
	credits_button = _make_menu_button("EKİP")
	quit_button = _make_menu_button("ÇIKIŞ")
	_menu_btns = [start_button, settings_button, credits_button, quit_button]
	for b in _menu_btns:
		_menu_hbox.add_child(b)

	start_button.pressed.connect(start_game)
	settings_button.pressed.connect(func():
		var pm := get_node_or_null("/root/PauseMenu")
		if pm:
			pm.open_settings_only())
	credits_button.pressed.connect(_open_credits)
	quit_button.pressed.connect(func(): get_tree().quit())

	_hint_lbl = Label.new()
	_hint_lbl.text = "WASD: Yürü   ·   E: Etkileşim   ·   F / Sol Tık: Esinti'yi Çağır   ·   TAB / Sağ Tık: Ruh Görüşü"
	_hint_lbl.anchor_left = 0.5
	_hint_lbl.anchor_right = 0.5
	_hint_lbl.anchor_top = 1.0
	_hint_lbl.anchor_bottom = 1.0
	_hint_lbl.offset_left = -520.0
	_hint_lbl.offset_right = 520.0
	_hint_lbl.offset_top = -82.0
	_hint_lbl.offset_bottom = -42.0
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_override("font", UI.vt323())
	_hint_lbl.add_theme_font_size_override("font_size", 24)
	_hint_lbl.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82, 0.86))
	_hint_lbl.add_theme_constant_override("outline_size", 4)
	_hint_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.025, 0.035, 0.85))
	add_child(_hint_lbl)


func _make_menu_button(label_text: String) -> Button:
	var b := Button.new()
	b.text = "   %s" % label_text
	b.set_meta("raw_label", label_text)
	b.custom_minimum_size = Vector2(155, 52)
	b.add_theme_font_override("font", UI.vt323())
	b.add_theme_font_size_override("font_size", 34)
	var empty := StyleBoxEmpty.new()
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", empty)
	b.add_theme_stylebox_override("focus", empty)
	b.add_theme_stylebox_override("pressed", empty)
	b.add_theme_color_override("font_color", UI.INK_TEXT)
	b.add_theme_color_override("font_hover_color", UI.INK_DEEP_LINE)
	b.add_theme_color_override("font_focus_color", UI.INK_DEEP_LINE)
	b.add_theme_color_override("font_pressed_color", UI.INK_DEEP_LINE)
	b.resized.connect(func():
		b.pivot_offset = b.size * 0.5)
	b.focus_entered.connect(func():
		b.text = "✦ %s" % label_text
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.06, 1.06), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Audio.play_sfx("ui_select", -12.0))
	b.focus_exited.connect(func():
		b.text = "   %s" % label_text
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE))
	b.mouse_entered.connect(func():
		b.grab_focus())
	return b


func _make_breeze() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = UI.tex(MOTE_PATH)
	p.amount = 48
	p.lifetime = 8.5
	p.preprocess = 6.0
	p.position = Vector2(640, 360)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(660, 380)
	p.direction = Vector2(0.8, -0.35)
	p.spread = 28.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 65.0
	p.scale_amount_min = 0.24
	p.scale_amount_max = 0.58
	p.color = Color(0.98, 0.88, 0.66, 0.62)
	return p


func _layout_responsive() -> void:
	var vp := get_viewport()
	var vp_sz := vp.get_visible_rect().size if vp else Vector2(1920.0, 1080.0)
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		vp_sz = Vector2(1920.0, 1080.0)
	var vp_w := vp_sz.x
	var vp_h := vp_sz.y

	if _title_lbl:
		var tw_w := minf(920.0, vp_w - 80.0)
		_title_lbl.offset_left = -tw_w * 0.5
		_title_lbl.offset_right = tw_w * 0.5
		_title_lbl.offset_top = vp_h * 0.04
		_title_lbl.offset_bottom = vp_h * 0.148
		_title_lbl.add_theme_font_size_override("font_size", clampi(int(vp_h * 0.088), 58, 96))

	if _flourish:
		var fl_w := clampf(vp_w * 0.24, 240.0, 380.0)
		_flourish.offset_left = -fl_w * 0.5
		_flourish.offset_right = fl_w * 0.5
		_flourish.offset_top = vp_h * 0.142
		_flourish.offset_bottom = vp_h * 0.168

	if _sub_lbl:
		var sub_w := minf(760.0, vp_w - 100.0)
		_sub_lbl.offset_left = -sub_w * 0.5
		_sub_lbl.offset_right = sub_w * 0.5
		_sub_lbl.offset_top = vp_h * 0.172
		_sub_lbl.offset_bottom = vp_h * 0.218
		_sub_lbl.add_theme_font_size_override("font_size", clampi(int(vp_h * 0.025), 20, 27))

	var bar_top_off := -clampf(vp_h * 0.205, 166.0, 222.0)
	var bar_bot_off := -clampf(vp_h * 0.115, 86.0, 126.0)
	if _menu_bar:
		var bar_w := minf(900.0, maxf(640.0, vp_w - 80.0))
		_menu_bar.offset_left = -bar_w * 0.5
		_menu_bar.offset_right = bar_w * 0.5
		_menu_bar.offset_top = bar_top_off
		_menu_bar.offset_bottom = bar_bot_off
	if _menu_hbox:
		_menu_hbox.add_theme_constant_override("separation", clampi(int(vp_w * 0.018), 16, 34))

	if _hint_lbl:
		var hint_w := minf(1040.0, vp_w - 60.0)
		_hint_lbl.offset_left = -hint_w * 0.5
		_hint_lbl.offset_right = hint_w * 0.5
		_hint_lbl.offset_top = -clampf(vp_h * 0.072, 56.0, 80.0)
		_hint_lbl.offset_bottom = -20.0

	var menu_top_y := vp_h + bar_top_off
	_hero_base_y = vp_h * 0.226
	_hero_height = clampf(menu_top_y - _hero_base_y - 16.0, 240.0, 470.0)
	var hero_w := _hero_height * 0.96
	if _hero_art:
		_hero_art.offset_left = -hero_w * 0.5 - 16.0
		_hero_art.offset_right = hero_w * 0.5 - 16.0
		_hero_art.offset_top = _hero_base_y
		_hero_art.offset_bottom = _hero_base_y + _hero_height
		_hero_art.pivot_offset = Vector2(hero_w * 0.5, _hero_height * 0.5)
	if _hero_reflect:
		_hero_reflect.offset_left = -hero_w * 0.5 - 16.0
		_hero_reflect.offset_right = hero_w * 0.5 - 16.0
		_hero_reflect.offset_top = _hero_base_y + _hero_height - 26.0
		_hero_reflect.offset_bottom = _hero_base_y + _hero_height * 1.56

	if _halo:
		var halo_w := clampf(vp_w * 0.48, 520.0, 800.0)
		var halo_h := clampf(vp_h * 0.56, 380.0, 620.0)
		var cy := (_hero_base_y + _hero_height * 0.5) - vp_h * 0.5
		_halo.offset_left = -halo_w * 0.5
		_halo.offset_right = halo_w * 0.5
		_halo.offset_top = cy - halo_h * 0.5
		_halo.offset_bottom = cy + halo_h * 0.5

	if _breeze:
		_breeze.position = vp_sz * 0.5
		_breeze.emission_rect_extents = vp_sz * 0.52


func _play_entrance_stagger() -> void:
	var items: Array = [
		[_title_lbl, 0.04, 0.45],
		[_flourish, 0.14, 0.40],
		[_sub_lbl, 0.22, 0.42],
		[_hero_art, 0.30, 0.50],
		[_menu_bar, 0.42, 0.45],
		[_hint_lbl, 0.54, 0.40],
	]
	for spec in items:
		var ctrl := spec[0] as Control
		if ctrl == null:
			continue
		ctrl.modulate.a = 0.0
		var tw := ctrl.create_tween()
		tw.tween_interval(float(spec[1]))
		tw.tween_property(ctrl, "modulate:a", 1.0, float(spec[2])).set_trans(Tween.TRANS_SINE)

	if _hero_reflect:
		_hero_reflect.modulate.a = 0.0
		var rtw := _hero_reflect.create_tween()
		rtw.tween_interval(0.32)
		rtw.tween_property(_hero_reflect, "modulate:a", 0.16, 0.55).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_t += delta
	MatLib3D.animate_spirit_orbs(get_tree(), _t)
	if _hero_art:
		var bob := sin(_t * 1.7) * 7.0
		_hero_art.offset_top = _hero_base_y + bob
		_hero_art.offset_bottom = _hero_base_y + _hero_height + bob
		if _hero_reflect:
			_hero_reflect.offset_top = _hero_base_y + _hero_height - 26.0 - bob * 0.5
			_hero_reflect.offset_bottom = _hero_base_y + _hero_height * 1.56 - bob * 0.5
	if _halo:
		_halo.modulate.a = 0.20 + sin(_t * 1.3) * 0.05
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
