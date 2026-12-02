class_name FeatherHUD
extends Control
## Hand-Inked Minimalist HUD for Esinti v3.3 ("Mürekkep & Altın Esinti").
## Zero generic dark boxes:
##   Top-left: Hand-inked ESC seal + floating Lora serif "Menü"
##   Top-center: Floating serif objective + calligraphic flourish + Esinti Wind gauge / Spirit-Sight cue
##   Top-right: 4 hand-drawn curved wing feathers (empty outline / radiant gold / charred ash)
##   Bottom-center: Frayed watercolor brush-wash banner + [E] key seal
##   Bottom-left: Quiet floating serif/sans controls legend

const UI := preload("res://scripts/ui/ui_theme.gd")
const DEFAULT_CONTROLS := "WASD: Yürü  ·  E: Etkileşim  ·  Sol Tık / F: Esinti  ·  TAB / Sağ Tık: Ruh Görüşü"
const WIND_CONTROLS := "ESİNTİ AKTİF — Fare / WASD ile Yönlendir  ·  Hayaletlerin, Fenerlerin ve Kıvılcımların İçinden Geç"

const FEATHER_EMPTY := "res://assets/ui/feather_empty.png"
const FEATHER_GOLD := "res://assets/ui/feather_gold.png"
const FEATHER_ASH := "res://assets/ui/feather_ash.png"

var _menu_btn: Button
var _menu_lbl: Label
var _obj_box: VBoxContainer
var _obj_lbl: Label
var _wind_box: VBoxContainer
var _wind_lbl: Label
var _wind_bar: ProgressBar
var _over_lbl: Label
var _prompt_panel: PanelContainer
var _prompt_seal: Control
var _prompt_lbl: Label
var _wing_wrap: VBoxContainer
var _feathers: Array[TextureRect] = []
var _count_lbl: Label
var _crosshair: Control
var _controls_lbl: Label
var show_crosshair := false
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sync_full_rect()
	if get_viewport():
		get_viewport().size_changed.connect(_sync_full_rect)
	GameState.memory_resolved.connect(func(_id: StringName, _r: bool): _refresh_counts())
	_build()
	_refresh_counts()


func _sync_full_rect() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO


func _make_key_seal(key_txt: String, box_size: float = 34.0, font_sz: int = 15) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(box_size, box_size)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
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
	lbl.add_theme_font_override("font", UI.sans_bold())
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", Color(0.99, 0.90, 0.58))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(lbl)
	return wrap


func _build() -> void:
	# Top-left: Boxless inked ESC seal + "Menü"
	_menu_btn = Button.new()
	_menu_btn.text = ""
	_menu_btn.offset_left = 24.0
	_menu_btn.offset_top = 20.0
	_menu_btn.offset_right = 158.0
	_menu_btn.offset_bottom = 62.0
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
			_menu_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48)))
	_menu_btn.mouse_exited.connect(func():
		if _menu_lbl:
			_menu_lbl.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86, 0.90)))
	add_child(_menu_btn)

	var mh := HBoxContainer.new()
	mh.set_anchors_preset(Control.PRESET_FULL_RECT)
	mh.add_theme_constant_override("separation", 10)
	mh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_btn.add_child(mh)
	mh.add_child(_make_key_seal("ESC", 36.0, 12))

	_menu_lbl = Label.new()
	_menu_lbl.text = "Menü"
	_menu_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_menu_lbl.add_theme_font_override("font", UI.serif_bold())
	_menu_lbl.add_theme_font_size_override("font_size", 21)
	_menu_lbl.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86, 0.90))
	_menu_lbl.add_theme_constant_override("outline_size", 6)
	_menu_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.92))
	_menu_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mh.add_child(_menu_lbl)

	# Top-center: Floating poetic serif objective + hand-inked calligraphic flourish
	_obj_box = VBoxContainer.new()
	_obj_box.anchor_left = 0.5
	_obj_box.anchor_right = 0.5
	_obj_box.offset_left = -260.0
	_obj_box.offset_right = 260.0
	_obj_box.offset_top = 18.0
	_obj_box.offset_bottom = 72.0
	_obj_box.add_theme_constant_override("separation", 1)
	_obj_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_box.visible = false
	add_child(_obj_box)

	_obj_lbl = Label.new()
	_obj_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_obj_lbl.add_theme_font_override("font", UI.serif_bold())
	_obj_lbl.add_theme_font_size_override("font_size", 24)
	_obj_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88))
	_obj_lbl.add_theme_constant_override("outline_size", 7)
	_obj_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.94))
	_obj_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_obj_box.add_child(_obj_lbl)
	_obj_box.add_child(UI.make_flourish(280.0))

	# Top-center: Floating Esinti Wind Form label + slim inked gauge
	_wind_box = VBoxContainer.new()
	_wind_box.anchor_left = 0.5
	_wind_box.anchor_right = 0.5
	_wind_box.offset_left = -170.0
	_wind_box.offset_right = 170.0
	_wind_box.offset_top = 74.0
	_wind_box.offset_bottom = 122.0
	_wind_box.add_theme_constant_override("separation", 4)
	_wind_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wind_box.visible = false
	add_child(_wind_box)

	_wind_lbl = Label.new()
	_wind_lbl.text = "Esinti Formu"
	_wind_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wind_lbl.add_theme_font_override("font", UI.serif_bold())
	_wind_lbl.add_theme_font_size_override("font_size", 19)
	_wind_lbl.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_wind_lbl.add_theme_constant_override("outline_size", 6)
	_wind_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.94))
	_wind_box.add_child(_wind_lbl)

	_wind_bar = ProgressBar.new()
	_wind_bar.custom_minimum_size = Vector2(320, 14)
	_wind_bar.max_value = 1.0
	_wind_bar.value = 1.0
	_wind_bar.show_percentage = false
	UI.style_gauge(_wind_bar, Color(0.55, 0.90, 1.0, 0.96))
	_wind_box.add_child(_wind_bar)

	# Spirit-Sight floating italic cue (zero overlap)
	_over_lbl = Label.new()
	_over_lbl.text = "~ Ruh Görüşü · TAB ~"
	_over_lbl.anchor_left = 0.5
	_over_lbl.anchor_right = 0.5
	_over_lbl.offset_left = -210.0
	_over_lbl.offset_right = 210.0
	_over_lbl.offset_top = 74.0
	_over_lbl.offset_bottom = 104.0
	_over_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over_lbl.add_theme_font_override("font", UI.serif_italic())
	_over_lbl.add_theme_font_size_override("font_size", 19)
	_over_lbl.add_theme_color_override("font_color", Color(0.74, 0.92, 1.0))
	_over_lbl.add_theme_constant_override("outline_size", 6)
	_over_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.94))
	_over_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over_lbl.visible = false
	add_child(_over_lbl)

	# Top-right: 4 Curved Hand-Drawn Wing Feathers (NO dark box!)
	_wing_wrap = VBoxContainer.new()
	_wing_wrap.anchor_left = 1.0
	_wing_wrap.anchor_right = 1.0
	_wing_wrap.offset_left = -240.0
	_wing_wrap.offset_right = -24.0
	_wing_wrap.offset_top = 16.0
	_wing_wrap.offset_bottom = 98.0
	_wing_wrap.add_theme_constant_override("separation", 2)
	_wing_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wing_wrap)

	var f_row := HBoxContainer.new()
	f_row.alignment = BoxContainer.ALIGNMENT_END
	f_row.add_theme_constant_override("separation", 4)
	f_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wing_wrap.add_child(f_row)

	var fan_angles := [-14.0, -5.0, 5.0, 14.0]
	for i in 4:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(38, 54)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f_row.add_child(slot)

		var tr := TextureRect.new()
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.texture = UI.tex(FEATHER_EMPTY)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.pivot_offset = Vector2(19, 46)
		tr.rotation_degrees = fan_angles[i]
		tr.position.y = absf(float(i) - 1.5) * 3.0
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(tr)
		_feathers.append(tr)

	_count_lbl = Label.new()
	_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count_lbl.add_theme_font_override("font", UI.serif_italic())
	_count_lbl.add_theme_font_size_override("font_size", 16)
	_count_lbl.add_theme_color_override("font_color", Color(0.95, 0.91, 0.83, 0.92))
	_count_lbl.add_theme_constant_override("outline_size", 5)
	_count_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.94))
	_count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wing_wrap.add_child(_count_lbl)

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

	# Bottom-center: Painterly Watercolor Ink-Brush Banner + Inked [E] Key Seal
	_prompt_panel = PanelContainer.new()
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_top = 1.0
	_prompt_panel.anchor_bottom = 1.0
	_prompt_panel.offset_left = -265.0
	_prompt_panel.offset_right = 265.0
	_prompt_panel.offset_top = -114.0
	_prompt_panel.offset_bottom = -52.0
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_theme_stylebox_override("panel", UI.make_brush_box(52, 10))
	_prompt_panel.visible = false
	add_child(_prompt_panel)

	var ph := HBoxContainer.new()
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	ph.add_theme_constant_override("separation", 12)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(ph)

	_prompt_seal = _make_key_seal("E", 34.0, 16)
	ph.add_child(_prompt_seal)

	_prompt_lbl = Label.new()
	_prompt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_override("font", UI.serif_bold())
	_prompt_lbl.add_theme_font_size_override("font_size", 22)
	_prompt_lbl.add_theme_color_override("font_color", Color(0.99, 0.91, 0.62))
	_prompt_lbl.add_theme_constant_override("outline_size", 4)
	_prompt_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.92))
	_prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(_prompt_lbl)

	# Bottom-left: Whisper-quiet floating controls legend (NO box!)
	_controls_lbl = Label.new()
	_controls_lbl.text = DEFAULT_CONTROLS
	_controls_lbl.anchor_top = 1.0
	_controls_lbl.anchor_bottom = 1.0
	_controls_lbl.offset_left = 26.0
	_controls_lbl.offset_right = 980.0
	_controls_lbl.offset_top = -36.0
	_controls_lbl.offset_bottom = -12.0
	_controls_lbl.add_theme_font_override("font", UI.sans_semibold())
	_controls_lbl.add_theme_font_size_override("font_size", 14)
	_controls_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86, 0.78))
	_controls_lbl.add_theme_constant_override("outline_size", 5)
	_controls_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.025, 0.05, 0.92))
	_controls_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_controls_lbl)


func set_prompt(text: String) -> void:
	if _prompt_panel == null:
		return
	if text == "":
		_prompt_panel.visible = false
	else:
		var clean := text
		var has_e := clean.begins_with("[E] ") or clean.begins_with("[E]")
		if clean.begins_with("[E] "):
			clean = clean.substr(4)
		elif clean.begins_with("[E]"):
			clean = clean.substr(3).strip_edges()
		if _prompt_seal:
			_prompt_seal.visible = has_e
		_prompt_lbl.text = clean
		_prompt_panel.visible = true


func set_objective(text: String) -> void:
	if _obj_box == null:
		return
	if text == "":
		_obj_box.visible = false
	else:
		_obj_lbl.text = text
		_obj_box.visible = true


func set_overhead_indicator(active: bool) -> void:
	if _over_lbl:
		_over_lbl.visible = active
		_sync_badge_positions()


func set_wind_status(active: bool, time_left: float, max_time: float, combo: int, is_gold: bool) -> void:
	if _wind_box == null:
		return
	_wind_box.visible = active
	if active:
		var prefix := "Altın Esinti" if is_gold else "Esinti Formu"
		_wind_lbl.text = ("%s · Kombo x%d" % [prefix, combo]) if combo > 0 else prefix
		var col := Color(1.0, 0.86, 0.38) if is_gold else Color(0.55, 0.90, 1.0)
		_wind_lbl.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.35))
		UI.style_gauge(_wind_bar, Color(col.r, col.g, col.b, 0.96))
		_wind_bar.value = clampf(time_left / maxf(0.1, max_time), 0.0, 1.0)
		if _controls_lbl:
			_controls_lbl.text = WIND_CONTROLS
	elif _controls_lbl:
		_controls_lbl.text = DEFAULT_CONTROLS
	_sync_badge_positions()


func _sync_badge_positions() -> void:
	if _over_lbl == null:
		return
	if _wind_box and _wind_box.visible:
		_over_lbl.offset_top = 128.0
		_over_lbl.offset_bottom = 158.0
	else:
		_over_lbl.offset_top = 74.0
		_over_lbl.offset_bottom = 104.0


func _refresh_counts() -> void:
	var slots := [&"cat", &"letter", &"call", &"crash"]
	for i in _feathers.size():
		var f := _feathers[i]
		if not is_instance_valid(f):
			continue
		if GameState.memory_results.has(slots[i]):
			var good: bool = GameState.memory_results[slots[i]]
			f.texture = UI.tex(FEATHER_GOLD if good else FEATHER_ASH)
			f.modulate = Color.WHITE
		else:
			f.texture = UI.tex(FEATHER_EMPTY)
			f.modulate = Color(1, 1, 1, 0.94)
	if _count_lbl:
		_count_lbl.text = "%d / 4 Anı" % GameState.memory_results.size()


func _process(delta: float) -> void:
	_t += delta
	var ui_busy := Dialog.is_open or PauseMenu.is_open
	if _crosshair:
		_crosshair.visible = not (ui_busy or not show_crosshair)
	if _prompt_panel and ui_busy:
		_prompt_panel.visible = false
	if _controls_lbl:
		_controls_lbl.visible = not ui_busy
	var fan_angles := [-14.0, -5.0, 5.0, 14.0]
	for i in _feathers.size():
		var f := _feathers[i]
		if is_instance_valid(f):
			f.rotation_degrees = fan_angles[i] + sin(_t * 1.4 + float(i) * 0.65) * 2.2
