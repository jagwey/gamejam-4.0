extends Control
## The choice moment ("an kaçıyor") — anti-aliased radial arc, pulsing vignette,
## clickable Gold [E] Müdahale Et & Ash [SPACE] Seyirci Kal cards.
## Keeps exact API for memory.gd & smoke_test.gd.

signal resolved(redeemed: bool)

enum Phase { HIDDEN, HINT, CHOICE }

const UI := preload("res://scripts/ui/ui_theme.gd")
const SPACE_GRACE := 1.2
const E_TEXT := "[E] Müdahale Et"
const SPACE_TEXT := "[SPACE] Seyirci Kal"

var phase: Phase = Phase.HIDDEN
var is_active := false
var early_redeemed := false

var _duration := 8.0
var _time_left := 0.0
var _grace_left := 0.0
var _beat_t := 0.0

var _hint_pill: PanelContainer
var _hint_label: Label
var _choice_root: Control
var _caption_label: Label
var _ring_ctrl: Control
var _e_card: Button
var _e_sub: Label
var _space_card: Button
var _space_sub: Label


func _ready() -> void:
	add_to_group("moment_timer")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_hide_all()


func _build_ui() -> void:
	# Subtle hint above dialog while last regret line reads
	_hint_pill = PanelContainer.new()
	_hint_pill.anchor_left = 0.5
	_hint_pill.anchor_right = 0.5
	_hint_pill.anchor_top = 1.0
	_hint_pill.anchor_bottom = 1.0
	_hint_pill.offset_left = -280.0
	_hint_pill.offset_top = -346.0
	_hint_pill.offset_right = 280.0
	_hint_pill.offset_bottom = -292.0
	_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_pill.add_theme_stylebox_override("panel", UI.make_ink_box(
		Color(0.06, 0.055, 0.09, 0.90), UI.GOLD_BRIGHT, 1, 24, 24, 10))
	add_child(_hint_pill)

	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_override("font", UI.sans_semibold())
	_hint_label.add_theme_font_size_override("font_size", 24)
	_hint_label.add_theme_color_override("font_color", UI.GOLD_BRIGHT)
	_hint_pill.add_child(_hint_label)

	# Full choice layout
	_choice_root = Control.new()
	_choice_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_choice_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_choice_root)

	_caption_label = Label.new()
	_caption_label.anchor_left = 0.5
	_caption_label.anchor_right = 0.5
	_caption_label.anchor_top = 1.0
	_caption_label.anchor_bottom = 1.0
	_caption_label.offset_left = -460.0
	_caption_label.offset_top = -336.0
	_caption_label.offset_right = 460.0
	_caption_label.offset_bottom = -286.0
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.add_theme_font_override("font", UI.serif_italic())
	_caption_label.add_theme_font_size_override("font_size", 32)
	_caption_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.78))
	_choice_root.add_child(_caption_label)

	# Smooth custom-drawn radial ring in center
	_ring_ctrl = Control.new()
	_ring_ctrl.anchor_left = 0.5
	_ring_ctrl.anchor_right = 0.5
	_ring_ctrl.anchor_top = 1.0
	_ring_ctrl.anchor_bottom = 1.0
	_ring_ctrl.offset_left = -76.0
	_ring_ctrl.offset_top = -258.0
	_ring_ctrl.offset_right = 76.0
	_ring_ctrl.offset_bottom = -106.0
	_ring_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring_ctrl.draw.connect(_draw_ring)
	_choice_root.add_child(_ring_ctrl)

	# Left clickable Gold Card: [E]
	_e_card = _make_card(-520.0, -140.0, UI.GOLD_BRIGHT, Color(0.10, 0.085, 0.05, 0.92))
	_e_card.pressed.connect(func():
		if phase == Phase.CHOICE:
			_finish(true))
	_choice_root.add_child(_e_card)
	var ev := _e_card.get_child(0) as VBoxContainer
	var et := Label.new()
	et.text = E_TEXT
	et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	et.add_theme_font_override("font", UI.sans_bold())
	et.add_theme_font_size_override("font_size", 28)
	et.add_theme_color_override("font_color", UI.GOLD_BRIGHT)
	ev.add_child(et)
	_e_sub = Label.new()
	_e_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_e_sub.add_theme_font_override("font", UI.sans())
	_e_sub.add_theme_font_size_override("font_size", 20)
	_e_sub.add_theme_color_override("font_color", UI.TEXT_IVORY)
	ev.add_child(_e_sub)

	# Right clickable Ash Card: [SPACE]
	_space_card = _make_card(140.0, 520.0, Color(0.60, 0.55, 0.65, 0.55), Color(0.06, 0.055, 0.085, 0.88))
	_space_card.pressed.connect(func():
		if phase == Phase.CHOICE and _grace_left <= 0.0:
			_finish(false))
	_choice_root.add_child(_space_card)
	var sv := _space_card.get_child(0) as VBoxContainer
	var st := Label.new()
	st.text = SPACE_TEXT
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_theme_font_override("font", UI.sans_bold())
	st.add_theme_font_size_override("font_size", 26)
	st.add_theme_color_override("font_color", Color(0.84, 0.82, 0.88))
	sv.add_child(st)
	_space_sub = Label.new()
	_space_sub.text = "Yürüyüp geç"
	_space_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_space_sub.add_theme_font_override("font", UI.sans())
	_space_sub.add_theme_font_size_override("font_size", 20)
	_space_sub.add_theme_color_override("font_color", UI.TEXT_MUTED)
	sv.add_child(_space_sub)


func _make_card(left_off: float, right_off: float, border: Color, bg: Color) -> Button:
	var b := Button.new()
	b.anchor_left = 0.5
	b.anchor_right = 0.5
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = left_off
	b.offset_top = -238.0
	b.offset_right = right_off
	b.offset_bottom = -124.0
	b.focus_mode = Control.FOCUS_NONE
	var norm := UI.make_ink_box(bg, border, 2, 14, 18, 12)
	var hov := UI.make_ink_box(bg.lightened(0.08), border.lightened(0.2), 2, 14, 18, 12)
	b.add_theme_stylebox_override("normal", norm)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", norm)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 4)
	b.add_child(vb)
	return b


func _draw_ring() -> void:
	var c := _ring_ctrl.size * 0.5
	var rad := 56.0
	var t := clampf(_time_left / maxf(_duration, 0.1), 0.0, 1.0)
	_ring_ctrl.draw_arc(c, rad, 0.0, TAU, 64, Color(0.95, 0.90, 0.80, 0.15), 7.0, true)
	var prog_col := Color(0.96, 0.84, 0.50).lerp(Color(0.92, 0.30, 0.25), 1.0 - t)
	if t > 0.005:
		_ring_ctrl.draw_arc(c, rad, -PI * 0.5, -PI * 0.5 + TAU * t, 64, prog_col, 8.0, true)
	# Center "E" key badge
	var f := UI.serif_bold()
	_ring_ctrl.draw_circle(c, 22.0, Color(0.96, 0.84, 0.50, 0.16))
	_ring_ctrl.draw_arc(c, 22.0, 0.0, TAU, 36, prog_col, 2.0, true)
	var s_size := f.get_string_size("E", HORIZONTAL_ALIGNMENT_CENTER, -1, 26)
	_ring_ctrl.draw_string(f, c + Vector2(-s_size.x * 0.5, s_size.y * 0.32), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UI.GOLD_BRIGHT)


func is_hint() -> bool:
	return phase == Phase.HINT


func is_space_locked() -> bool:
	return phase == Phase.CHOICE and _grace_left > 0.0


func show_hint(prompt: String) -> void:
	early_redeemed = false
	phase = Phase.HINT
	is_active = false
	_hide_all()
	_hint_label.text = "%s  —  %s" % [E_TEXT, prompt]
	_hint_pill.visible = true
	visible = true


func hide_hint() -> void:
	if phase == Phase.HINT:
		phase = Phase.HIDDEN
		_hide_all()


func start(duration: float, prompt: String) -> void:
	_duration = maxf(duration, 0.1)
	_time_left = _duration
	_grace_left = SPACE_GRACE
	_beat_t = 0.0
	phase = Phase.CHOICE
	is_active = true
	_hide_all()
	_caption_label.text = "%s... an kaçıyor." % prompt
	_e_sub.text = prompt
	_space_card.modulate = Color(1, 1, 1, 0.28)
	_choice_root.visible = true
	visible = true
	_ring_ctrl.queue_redraw()


func _hide_all() -> void:
	_hint_pill.visible = false
	_choice_root.visible = false
	visible = false
	var atm := get_node_or_null("/root/Atmosphere")
	if atm:
		atm.set_pulse(0.0)


func _process(delta: float) -> void:
	var pulse := 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.006)
	if phase == Phase.HINT:
		_hint_pill.modulate.a = pulse
		return
	if phase != Phase.CHOICE:
		return
	_grace_left = maxf(0.0, _grace_left - delta)
	_space_card.modulate.a = 0.28 if _grace_left > 0.0 else 0.95
	_time_left -= delta
	var t := clampf(_time_left / _duration, 0.0, 1.0)
	_caption_label.modulate.a = pulse
	_ring_ctrl.queue_redraw()

	_beat_t += delta
	var beat_interval := lerpf(1.1, 0.45, 1.0 - t)
	if _beat_t >= beat_interval:
		_beat_t = 0.0
		Audio.play_sfx("heartbeat", -14.0 + (1.0 - t) * 5.0, lerpf(0.9, 1.15, 1.0 - t))
	var atm := get_node_or_null("/root/Atmosphere")
	if atm:
		var heart := absf(sin(Time.get_ticks_msec() * 0.005)) * (0.14 + (1.0 - t) * 0.26)
		atm.set_pulse(heart, Color(0.95, 0.65, 0.30).lerp(Color(0.9, 0.25, 0.22), 1.0 - t))

	if _time_left <= 0.0:
		_finish(false)


func _unhandled_input(event: InputEvent) -> void:
	if phase == Phase.HIDDEN or event.is_echo():
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if phase == Phase.HINT:
			early_redeemed = true
			phase = Phase.HIDDEN
			_hide_all()
			resolved.emit(true)
			Dialog.abort()
		else:
			_finish(true)
	elif phase == Phase.CHOICE and event.is_action_pressed("skip_dialog"):
		get_viewport().set_input_as_handled()
		if _grace_left <= 0.0:
			_finish(false)


func _finish(redeemed: bool) -> void:
	phase = Phase.HIDDEN
	is_active = false
	_hide_all()
	resolved.emit(redeemed)
