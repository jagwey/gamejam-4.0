class_name FeatherHUD
extends Control
## Parchment & Espresso-Ink HUD for Esinti ("Parşömen & #4A3F3B Mürekkep + VT323 / Lora").
## Legible across both dark obsidian corridors and bright sunlit 3D memory rooms:
##   Top-left: Translucent parchment pill with parchment_seal ESC badge + Lora "Menü"
##   Top-center: Compact parchment brush objective + flourish + Esinti Wind gauge / Spirit-Sight cue
##   Top-right: Translucent parchment pill with 4 curved wing feathers + VT323 counter
##   Bottom-center: Parchment brush banner + parchment_seal [E] + VT323 prompt with pop transition
##   Bottom-left: Translucent parchment pill with VT323 controls legend

const UI := preload("res://scripts/ui/ui_theme.gd")
const DEFAULT_CONTROLS := "WASD: Yürü  ·  E: Etkileşim  ·  F / Sol Tık: Esinti'yi Çağır  ·  TAB / Sağ Tık: Ruh Görüşü"
const WIND_CONTROLS := "ESİNTİ YOLDA — Sen yürümeye devam et  ·  F / Sol Tık: Geri Çağır"

const FEATHER_EMPTY := "res://assets/ui/feather_empty.png"
const FEATHER_GOLD := "res://assets/ui/feather_gold.png"
const FEATHER_ASH := "res://assets/ui/feather_ash.png"

var _menu_pill: PanelContainer
var _menu_btn: Button
var _menu_lbl: Label
var _obj_panel: PanelContainer
var _obj_box: VBoxContainer
var _obj_lbl: Label
var _obj_allowed := true
var _obj_text := ""
var _wind_panel: PanelContainer
var _wind_box: VBoxContainer
var _wind_lbl: Label
var _wind_bar: ProgressBar
var _over_panel: PanelContainer
var _over_lbl: Label
var _prompt_panel: PanelContainer
var _prompt_seal: Control
var _prompt_lbl: Label
var _wing_panel: PanelContainer
var _wing_wrap: VBoxContainer
var _feathers: Array[TextureRect] = []
var _count_lbl: Label
var _crosshair: Control
var _controls_pill: PanelContainer
var _controls_lbl: Label
var show_crosshair := false
var _t := 0.0
var _last_prompt := ""
var _prompt_tween: Tween

# v3.6 health: ink-drawn "ruh kıvılcımı" hearts under the feather fan + red hurt vignette
const HURT_SHADER := """
shader_type canvas_item;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 c = UV - vec2(0.5);
	c.x *= 1.6;
	float d = length(c);
	float v = smoothstep(0.32, 0.95, d);
	COLOR = vec4(0.62, 0.06, 0.05, v * amount * 0.78 + amount * 0.10);
}
"""
var _hp_panel: PanelContainer
var _hp_slots: Array[Control] = []
var _hp_lbl: Label
var _hp := 4
var _hp_max := 4
var _hurt_rect: ColorRect
var _hurt_mat: ShaderMaterial
var _hurt_a := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sync_full_rect()
	if get_viewport():
		get_viewport().size_changed.connect(_sync_full_rect)
	var gs := get_node_or_null("/root/GameState")
	if gs and gs.has_signal("memory_resolved"):
		gs.memory_resolved.connect(func(id: StringName, _r: bool): _refresh_counts(id))
	_build()
	_refresh_counts()


func _sync_full_rect() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO


func _make_key_seal(key_txt: String, box_size: float = 34.0, font_sz: int = 18) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(box_size, box_size)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture = UI.tex(UI.TEX_PARCHMENT_SEAL)
	if bg.texture == null:
		bg.texture = UI.tex(UI.TEX_KEY_SEAL)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bg)

	var lbl := Label.new()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.text = key_txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", UI.vt323())
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", UI.INK_DEEP_LINE)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(lbl)
	return wrap


func _build() -> void:
	# Top-left: Translucent parchment pill + parchment_seal ESC + Lora "Menü"
	_menu_pill = PanelContainer.new()
	_menu_pill.offset_left = 20.0
	_menu_pill.offset_top = 16.0
	_menu_pill.offset_right = 158.0
	_menu_pill.offset_bottom = 58.0
	_menu_pill.add_theme_stylebox_override("panel", UI.make_wash_pill(14, 5, 0.88))
	add_child(_menu_pill)

	_menu_btn = Button.new()
	_menu_btn.text = ""
	_menu_btn.custom_minimum_size = Vector2(104, 32)
	_menu_btn.focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	_menu_btn.add_theme_stylebox_override("normal", empty)
	_menu_btn.add_theme_stylebox_override("hover", empty)
	_menu_btn.add_theme_stylebox_override("pressed", empty)
	_menu_btn.add_theme_stylebox_override("focus", empty)
	_menu_btn.pressed.connect(func():
		var pm := get_node_or_null("/root/PauseMenu")
		if pm:
			pm.open_pause())
	_menu_btn.mouse_entered.connect(func():
		if _menu_lbl:
			_menu_lbl.add_theme_color_override("font_color", UI.INK_DEEP_LINE))
	_menu_btn.mouse_exited.connect(func():
		if _menu_lbl:
			_menu_lbl.add_theme_color_override("font_color", UI.INK_TEXT))
	_menu_pill.add_child(_menu_btn)

	var mh := HBoxContainer.new()
	mh.set_anchors_preset(Control.PRESET_FULL_RECT)
	mh.alignment = BoxContainer.ALIGNMENT_CENTER
	mh.add_theme_constant_override("separation", 8)
	mh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_btn.add_child(mh)
	mh.add_child(_make_key_seal("ESC", 30.0, 18))

	_menu_lbl = Label.new()
	_menu_lbl.text = "Menü"
	_menu_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_menu_lbl.add_theme_font_override("font", UI.serif_bold())
	_menu_lbl.add_theme_font_size_override("font_size", 20)
	_menu_lbl.add_theme_color_override("font_color", UI.INK_TEXT)
	_menu_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mh.add_child(_menu_lbl)

	# Top-center: Compact parchment-brush objective + calligraphic flourish
	_obj_panel = PanelContainer.new()
	_obj_panel.anchor_left = 0.5
	_obj_panel.anchor_right = 0.5
	_obj_panel.offset_left = -290.0
	_obj_panel.offset_right = 290.0
	_obj_panel.offset_top = 14.0
	_obj_panel.offset_bottom = 78.0
	_obj_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_panel.add_theme_stylebox_override("panel", UI.make_parchment_brush(44, 8))
	_obj_panel.visible = false
	add_child(_obj_panel)

	_obj_box = VBoxContainer.new()
	_obj_box.add_theme_constant_override("separation", 2)
	_obj_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_panel.add_child(_obj_box)

	_obj_lbl = Label.new()
	_obj_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_obj_lbl.add_theme_font_override("font", UI.serif_bold())
	_obj_lbl.add_theme_font_size_override("font_size", 22)
	_obj_lbl.add_theme_color_override("font_color", UI.INK_TEXT)
	_obj_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_box.add_child(_obj_lbl)
	_obj_box.add_child(UI.make_flourish(260.0, Color(0.45, 0.33, 0.18, 0.72)))

	# Top-center: Esinti guide pill (yolda / geri çağır) + VT323 header + gauge
	_wind_panel = PanelContainer.new()
	_wind_panel.anchor_left = 0.5
	_wind_panel.anchor_right = 0.5
	_wind_panel.offset_left = -185.0
	_wind_panel.offset_right = 185.0
	_wind_panel.offset_top = 86.0
	_wind_panel.offset_bottom = 144.0
	_wind_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wind_panel.add_theme_stylebox_override("panel", UI.make_wash_pill(18, 7, 0.88))
	_wind_panel.visible = false
	add_child(_wind_panel)

	_wind_box = VBoxContainer.new()
	_wind_box.add_theme_constant_override("separation", 4)
	_wind_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wind_panel.add_child(_wind_box)

	_wind_lbl = Label.new()
	_wind_lbl.text = "Esinti Yolda"
	_wind_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wind_lbl.add_theme_font_override("font", UI.vt323())
	_wind_lbl.add_theme_font_size_override("font_size", 24)
	_wind_lbl.add_theme_color_override("font_color", Color(0.145, 0.275, 0.420))
	_wind_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wind_box.add_child(_wind_lbl)

	_wind_bar = ProgressBar.new()
	_wind_bar.custom_minimum_size = Vector2(310, 14)
	_wind_bar.max_value = 1.0
	_wind_bar.value = 1.0
	_wind_bar.show_percentage = false
	UI.style_gauge(_wind_bar, Color(0.28, 0.68, 0.88, 0.96))
	_wind_box.add_child(_wind_bar)

	# Spirit-Sight parchment pill cue (zero overlap)
	_over_panel = PanelContainer.new()
	_over_panel.anchor_left = 0.5
	_over_panel.anchor_right = 0.5
	_over_panel.offset_left = -165.0
	_over_panel.offset_right = 165.0
	_over_panel.offset_top = 86.0
	_over_panel.offset_bottom = 122.0
	_over_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over_panel.add_theme_stylebox_override("panel", UI.make_wash_pill(16, 4, 0.86))
	_over_panel.visible = false
	add_child(_over_panel)

	_over_lbl = Label.new()
	_over_lbl.text = "~ Ruh Görüşü · TAB ~"
	_over_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over_lbl.add_theme_font_override("font", UI.serif_italic())
	_over_lbl.add_theme_font_size_override("font_size", 18)
	_over_lbl.add_theme_color_override("font_color", Color(0.145, 0.275, 0.420))
	_over_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over_panel.add_child(_over_lbl)

	# Top-right: 4 Curved Hand-Drawn Wing Feathers inside translucent parchment pill
	_wing_panel = PanelContainer.new()
	_wing_panel.anchor_left = 1.0
	_wing_panel.anchor_right = 1.0
	_wing_panel.offset_left = -224.0
	_wing_panel.offset_right = -20.0
	_wing_panel.offset_top = 14.0
	_wing_panel.offset_bottom = 104.0
	_wing_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wing_panel.add_theme_stylebox_override("panel", UI.make_wash_pill(16, 6, 0.88))
	add_child(_wing_panel)

	_wing_wrap = VBoxContainer.new()
	_wing_wrap.add_theme_constant_override("separation", 2)
	_wing_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wing_panel.add_child(_wing_wrap)

	var f_row := HBoxContainer.new()
	f_row.alignment = BoxContainer.ALIGNMENT_END
	f_row.add_theme_constant_override("separation", 4)
	f_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wing_wrap.add_child(f_row)

	var fan_angles := [-14.0, -5.0, 5.0, 14.0]
	for i in 4:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(38, 52)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f_row.add_child(slot)

		var tr := TextureRect.new()
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.texture = UI.tex(FEATHER_EMPTY)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.pivot_offset = Vector2(19, 32)
		tr.rotation_degrees = fan_angles[i]
		tr.position.y = absf(float(i) - 1.5) * 3.0
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(tr)
		_feathers.append(tr)

	_count_lbl = Label.new()
	_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count_lbl.add_theme_font_override("font", UI.vt323())
	_count_lbl.add_theme_font_size_override("font_size", 22)
	_count_lbl.add_theme_color_override("font_color", UI.INK_TEXT)
	_count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wing_wrap.add_child(_count_lbl)

	_build_health()

	_crosshair = Control.new()
	_crosshair.anchor_left = 0.5
	_crosshair.anchor_right = 0.5
	_crosshair.anchor_top = 0.5
	_crosshair.anchor_bottom = 0.5
	_crosshair.offset_left = -10.0
	_crosshair.offset_right = 10.0
	_crosshair.offset_top = -10.0
	_crosshair.offset_bottom = 10.0
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(func():
		_crosshair.draw_circle(Vector2(10, 10), 2.5, Color(0.97, 0.95, 0.90, 0.65)))
	add_child(_crosshair)

	# Bottom-center: Parchment Brush Ribbon + parchment_seal [E] + VT323 prompt
	_prompt_panel = PanelContainer.new()
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_top = 1.0
	_prompt_panel.anchor_bottom = 1.0
	_prompt_panel.offset_left = -295.0
	_prompt_panel.offset_right = 295.0
	_prompt_panel.offset_top = -116.0
	_prompt_panel.offset_bottom = -54.0
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_theme_stylebox_override("panel", UI.make_parchment_brush(52, 10))
	_prompt_panel.visible = false
	add_child(_prompt_panel)

	var ph := HBoxContainer.new()
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	ph.add_theme_constant_override("separation", 12)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(ph)

	_prompt_seal = _make_key_seal("E", 34.0, 20)
	ph.add_child(_prompt_seal)

	_prompt_lbl = Label.new()
	_prompt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_override("font", UI.vt323())
	_prompt_lbl.add_theme_font_size_override("font_size", 28)
	_prompt_lbl.add_theme_color_override("font_color", UI.INK_TEXT)
	_prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(_prompt_lbl)

	# Bottom-left: Translucent parchment pill controls legend in VT323
	_controls_pill = PanelContainer.new()
	_controls_pill.anchor_top = 1.0
	_controls_pill.anchor_bottom = 1.0
	_controls_pill.offset_left = 20.0
	_controls_pill.offset_right = 760.0
	_controls_pill.offset_top = -46.0
	_controls_pill.offset_bottom = -12.0
	_controls_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls_pill.add_theme_stylebox_override("panel", UI.make_wash_pill(14, 4, 0.84))
	add_child(_controls_pill)

	_controls_lbl = Label.new()
	_controls_lbl.text = DEFAULT_CONTROLS
	_controls_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_controls_lbl.add_theme_font_override("font", UI.vt323())
	_controls_lbl.add_theme_font_size_override("font_size", 21)
	_controls_lbl.add_theme_color_override("font_color", UI.INK_TEXT)
	_controls_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls_pill.add_child(_controls_lbl)


func _build_health() -> void:
	_hurt_rect = ColorRect.new()
	_hurt_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = HURT_SHADER
	_hurt_mat = ShaderMaterial.new()
	_hurt_mat.shader = sh
	_hurt_rect.material = _hurt_mat
	_hurt_rect.visible = false
	add_child(_hurt_rect)
	move_child(_hurt_rect, 0)

	_hp_panel = PanelContainer.new()
	_hp_panel.name = "HealthPanel"
	_hp_panel.anchor_left = 1.0
	_hp_panel.anchor_right = 1.0
	_hp_panel.offset_left = -224.0
	_hp_panel.offset_right = -20.0
	_hp_panel.offset_top = 110.0
	_hp_panel.offset_bottom = 150.0
	_hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_panel.add_theme_stylebox_override("panel", UI.make_wash_pill(14, 4, 0.88))
	add_child(_hp_panel)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_panel.add_child(row)

	_hp_lbl = Label.new()
	_hp_lbl.text = "Ruh"
	_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_lbl.add_theme_font_override("font", UI.serif_italic())
	_hp_lbl.add_theme_font_size_override("font_size", 19)
	_hp_lbl.add_theme_color_override("font_color", UI.INK_TEXT)
	_hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_hp_lbl)

	for i in 5:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(30, 28)
		slot.pivot_offset = Vector2(15, 14)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.draw.connect(_draw_heart.bind(slot, i))
		row.add_child(slot)
		_hp_slots.append(slot)
	set_health(_hp, _hp_max)


static func _heart_points(center: Vector2, sc: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 28:
		var t := TAU * float(k) / 28.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		pts.append(center + Vector2(x, -y) * sc)
	return pts


func _draw_heart(slot: Control, i: int) -> void:
	if i >= _hp_max:
		return
	var c := Vector2(15, 15)
	var pts := _heart_points(c, 0.78)
	var full := i < _hp
	if full:
		slot.draw_colored_polygon(pts, Color(0.80, 0.22, 0.17, 1.0))
		# warm gold spark highlight (feather-spark look)
		slot.draw_colored_polygon(_heart_points(c + Vector2(-3.0, -3.2), 0.30), Color(1.0, 0.86, 0.52, 0.85))
	else:
		slot.draw_colored_polygon(pts, Color(0.55, 0.47, 0.42, 0.28))
	var outline := pts.duplicate()
	outline.append(pts[0])
	slot.draw_polyline(outline, UI.INK_DEEP_LINE, 2.2, true)


func set_health(hp: int, max_hp: int) -> void:
	var lost := hp < _hp
	var prev := _hp
	_hp = clampi(hp, 0, max_hp)
	_hp_max = max_hp
	for i in _hp_slots.size():
		var sl := _hp_slots[i]
		sl.visible = i < _hp_max
		sl.queue_redraw()
		if lost and i >= _hp and i < prev:
			sl.scale = Vector2(1.45, 1.45)
			sl.create_tween().tween_property(sl, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif not lost and hp > prev and i < _hp:
			sl.scale = Vector2(0.6, 0.6)
			sl.create_tween().tween_property(sl, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func get_health_shown() -> int:
	return _hp


func flash_damage() -> void:
	_hurt_a = 1.0
	if _hurt_rect:
		_hurt_rect.visible = true
	if _hp_panel:
		var tw := _hp_panel.create_tween()
		tw.tween_method(func(v: float):
			var dx := sin(v * TAU * 4.0) * 7.0 * (1.0 - v)
			_hp_panel.offset_left = -224.0 + dx
			_hp_panel.offset_right = -20.0 + dx, 0.0, 1.0, 0.32)


func set_prompt(text: String) -> void:
	if _prompt_panel == null:
		return
	if text == "":
		_last_prompt = ""
		if _prompt_tween:
			_prompt_tween.kill()
		_prompt_panel.visible = false
		return

	var clean := text
	var has_e := clean.begins_with("[E] ") or clean.begins_with("[E]")
	if clean.begins_with("[E] "):
		clean = clean.substr(4)
	elif clean.begins_with("[E]"):
		clean = clean.substr(3).strip_edges()
	if _prompt_seal:
		_prompt_seal.visible = has_e
	_prompt_lbl.text = clean

	if text != _last_prompt:
		_last_prompt = text
		if _prompt_tween:
			_prompt_tween.kill()
		_prompt_panel.visible = true
		_prompt_panel.modulate.a = 0.0
		_prompt_panel.offset_top = -102.0
		_prompt_panel.offset_bottom = -40.0
		_prompt_tween = create_tween().set_parallel(true)
		_prompt_tween.tween_property(_prompt_panel, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)
		_prompt_tween.tween_property(_prompt_panel, "offset_top", -116.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_prompt_tween.tween_property(_prompt_panel, "offset_bottom", -54.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_prompt_panel.visible = true


func set_objective(text: String) -> void:
	_obj_text = text
	if _obj_panel == null:
		return
	if _obj_lbl.text != text:
		_obj_lbl.text = text
	_obj_panel.visible = (_obj_allowed and _obj_text != "")
	_sync_badge_positions()


func set_objective_visible(show: bool) -> void:
	_obj_allowed = show
	if _obj_panel:
		_obj_panel.visible = (_obj_allowed and _obj_text != "")
	_sync_badge_positions()


func set_overhead_indicator(active: bool) -> void:
	if _over_panel:
		_over_panel.visible = active
		_sync_badge_positions()


func set_wind_status(active: bool, time_left: float, max_time: float, combo: int, is_gold: bool) -> void:
	if _wind_panel == null:
		return
	_wind_panel.visible = active
	if active:
		var prefix := "Altın Esinti" if is_gold else "Esinti Yolda"
		_wind_lbl.text = ("%s · Kombo x%d" % [prefix, combo]) if combo > 0 else prefix
		var txt_col := UI.GOLD_INK if is_gold else Color(0.145, 0.275, 0.420)
		var bar_col := Color(0.92, 0.72, 0.24, 0.96) if is_gold else Color(0.28, 0.68, 0.88, 0.96)
		_wind_lbl.add_theme_color_override("font_color", txt_col)
		UI.style_gauge(_wind_bar, bar_col)
		_wind_bar.value = clampf(time_left / maxf(0.1, max_time), 0.0, 1.0)
		if _controls_lbl:
			_controls_lbl.text = WIND_CONTROLS
	elif _controls_lbl:
		_controls_lbl.text = DEFAULT_CONTROLS
	_sync_badge_positions()


func _sync_badge_positions() -> void:
	if _wind_panel == null or _over_panel == null:
		return
	var base_y := 86.0 if _obj_allowed else 120.0
	_wind_panel.offset_top = base_y
	_wind_panel.offset_bottom = base_y + 58.0
	if _wind_panel.visible:
		_over_panel.offset_top = base_y + 66.0
		_over_panel.offset_bottom = base_y + 102.0
	else:
		_over_panel.offset_top = base_y
		_over_panel.offset_bottom = base_y + 36.0


func _refresh_counts(pop_id: StringName = &"") -> void:
	var gs := get_node_or_null("/root/GameState")
	var results: Dictionary = gs.get("memory_results") if gs else {}
	var slots := [&"cat", &"letter", &"call", &"crash"]
	for i in _feathers.size():
		var f := _feathers[i]
		if not is_instance_valid(f):
			continue
		if results.has(slots[i]):
			var good: bool = results[slots[i]]
			f.texture = UI.tex(FEATHER_GOLD if good else FEATHER_ASH)
			f.modulate = Color.WHITE
			if slots[i] == pop_id:
				f.scale = Vector2(1.28, 1.28)
				var tw := f.create_tween()
				tw.tween_property(f, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			f.texture = UI.tex(FEATHER_EMPTY)
			f.modulate = Color(0.58, 0.50, 0.44, 0.72)
	if _count_lbl:
		_count_lbl.text = "%d / 4 Anı" % results.size()


func _process(delta: float) -> void:
	_t += delta
	if _hurt_a > 0.0:
		_hurt_a = maxf(0.0, _hurt_a - delta * 1.6)
		if _hurt_mat:
			_hurt_mat.set_shader_parameter("amount", _hurt_a)
		if _hurt_rect:
			_hurt_rect.visible = _hurt_a > 0.0
	# low-health heartbeat glow on the last spark
	if _hp == 1 and _hp_slots.size() > 0:
		var s0 := _hp_slots[0]
		var pulse := 1.0 + maxf(0.0, sin(_t * 6.5)) * 0.16
		s0.scale = Vector2(pulse, pulse)
	var d := get_node_or_null("/root/Dialog")
	var pm := get_node_or_null("/root/PauseMenu")
	var ui_busy: bool = bool((d and d.get("is_open")) or (pm and pm.get("is_open")))
	if _crosshair:
		_crosshair.visible = not (ui_busy or not show_crosshair)
	if _prompt_panel and ui_busy:
		_prompt_panel.visible = false
	if _controls_pill:
		_controls_pill.visible = not ui_busy
	var fan_angles := [-14.0, -5.0, 5.0, 14.0]
	for i in _feathers.size():
		var f := _feathers[i]
		if is_instance_valid(f):
			f.rotation_degrees = fan_angles[i] + sin(_t * 1.4 + float(i) * 0.65) * 2.2
