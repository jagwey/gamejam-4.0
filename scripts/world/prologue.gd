extends CanvasLayer
## Undertale-inspired Crisp Literary Prologue (layer 16 — strictly above world & HUD).
## Pure #000000 backdrop, centered white-bordered One-Winged Hero frame,
## crisp typewriter narration (~4.5s total), instant skip via Space / Enter / E / Click.

signal finished

const UI := preload("res://scripts/ui/ui_theme.gd")
const HERO_PANEL_PATH := "res://assets/art/hero_one_wing.png"

const LINES := [
	"* Bir uğultu diner... geriye ne bir isim kalır, ne bir ağırlık.",
	"* Yalnızca karanlığın içinde kıpırdayan ince bir esinti.",
	"* Kapılar açılmayı bekliyor.",
]

var is_playing := false

var _root: Control
var _bg: ColorRect
var _frame: PanelContainer
var _line_lbl: Label
var _hint_lbl: Label
var _advance_req := false
var _grace := 0.0
var _typing := false
var _typed := 0.0
var _last_blip := -4


func _ready() -> void:
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.color = Color(0.0, 0.0, 0.0, 1.0)
	_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_bg.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			advance())
	_root.add_child(_bg)

	_frame = PanelContainer.new()
	_frame.anchor_left = 0.5
	_frame.anchor_right = 0.5
	_frame.offset_left = -355.0
	_frame.offset_right = 355.0
	_frame.offset_top = 122.0
	_frame.offset_bottom = 542.0
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_theme_stylebox_override("panel", UI.make_sketch_box(18, 18))
	_root.add_child(_frame)

	var fl := UI.make_flourish(320.0)
	fl.anchor_left = 0.5
	fl.anchor_right = 0.5
	fl.offset_left = -160.0
	fl.offset_right = 160.0
	fl.offset_top = 556.0
	fl.offset_bottom = 580.0
	_root.add_child(fl)

	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(HERO_PANEL_PATH):
		art.texture = load(HERO_PANEL_PATH) as Texture2D
	art.modulate = Color(0.94, 0.92, 0.90)
	_frame.add_child(art)

	_line_lbl = Label.new()
	_line_lbl.anchor_left = 0.5
	_line_lbl.anchor_right = 0.5
	_line_lbl.offset_left = -520.0
	_line_lbl.offset_right = 520.0
	_line_lbl.offset_top = 588.0
	_line_lbl.offset_bottom = 760.0
	_line_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_lbl.add_theme_font_override("font", UI.sans_semibold())
	_line_lbl.add_theme_font_size_override("font_size", 32)
	_line_lbl.add_theme_color_override("font_color", Color(0.97, 0.96, 0.94))
	_root.add_child(_line_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.text = "[Space / Enter / Tıkla] Devam"
	_hint_lbl.anchor_left = 1.0
	_hint_lbl.anchor_right = 1.0
	_hint_lbl.anchor_top = 1.0
	_hint_lbl.anchor_bottom = 1.0
	_hint_lbl.offset_left = -360.0
	_hint_lbl.offset_top = -68.0
	_hint_lbl.offset_right = -44.0
	_hint_lbl.offset_bottom = -28.0
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_lbl.add_theme_font_override("font", UI.sans_semibold())
	_hint_lbl.add_theme_font_size_override("font_size", 20)
	_hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 0.82))
	_root.add_child(_hint_lbl)


func play(_intro_eyes: CanvasLayer = null) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	is_playing = true
	visible = true
	_root.modulate.a = 1.0
	_frame.modulate.a = 0.0
	Audio.play_ambience("wind_loop", 1.2)
	create_tween().tween_property(_frame, "modulate:a", 1.0, 0.35)

	for i in LINES.size():
		_line_lbl.text = LINES[i]
		_line_lbl.visible_characters = 0
		_typed = 0.0
		_last_blip = -3
		_typing = true
		await _wait_line_or_advance(1.5)

	is_playing = false
	_typing = false
	_hint_lbl.visible = false
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	await tw.finished
	visible = false
	finished.emit()


func advance() -> void:
	if not is_playing or _grace > 0.0:
		return
	if _typing:
		_typing = false
		_line_lbl.visible_characters = -1
		_grace = 0.08
	else:
		_advance_req = true


func _wait_line_or_advance(hold_seconds: float) -> void:
	_advance_req = false
	_grace = 0.10
	var hold := 0.0
	while not _advance_req:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		_grace = maxf(0.0, _grace - dt)
		if _typing:
			_typed += dt * 46.0
			var cur := int(_typed)
			if cur >= _line_lbl.get_total_character_count():
				_typing = false
				_line_lbl.visible_characters = -1
			else:
				_line_lbl.visible_characters = cur
				if cur - _last_blip >= 3:
					_last_blip = cur
					Audio.play_voice_blip(0.95)
		else:
			hold += dt
			if hold >= hold_seconds:
				break
	_advance_req = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing or event.is_echo():
		return
	if event.is_action_pressed("skip_dialog") or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		advance()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		advance()
