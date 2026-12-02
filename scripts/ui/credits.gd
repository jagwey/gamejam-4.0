extends CanvasLayer
## End credits: real 5-person team in refined Lora + VT323 typography with responsive viewport anchoring.
## Preserves direct child VBoxContainer -> Label contract required by tools/smoke_test.gd.

signal rolled

const UI := preload("res://scripts/ui/ui_theme.gd")
const DURATION := 20.0
const ENTRIES := [
	["E S İ N T İ", 92, &"title"],
	["GameJam 4.0", 34, &"sub"],
	["", 34, &"space"],
	["—  Kodlama  —", 26, &"role"],
	["Ali Osman Sönmezgül", 42, &"name"],
	["Fatih Kaya", 42, &"name"],
	["", 18, &"space"],
	["—  Senaryo  —", 26, &"role"],
	["Mehmet Aydın Güzel", 42, &"name"],
	["", 18, &"space"],
	["—  Çizim  —", 26, &"role"],
	["Arda Berk Demiröz", 42, &"name"],
	["Zeynep Eda", 42, &"name"],
	["", 38, &"space"],
	["Oynadığın için teşekkürler.", 38, &"quote"],
	["Her seçim bir hüzme bıraktı.", 30, &"sub"],
	["", 24, &"space"],
	["Ses Efektleri (CC-BY): Kyster, alanmckinney, bone666138 (Freesound)", 24, &"attr"],
]

var start_black := false

var _box: VBoxContainer
var _bg: ColorRect
var _hint: Label
var _tween: Tween
var _done := false


func _ready() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bg = ColorRect.new()
	_bg.color = Color(0.045, 0.032, 0.038, 1.0 if start_black else 0.0)
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg)

	var vp := get_viewport()
	var vp_h := vp.get_visible_rect().size.y if vp else 1080.0
	if vp_h <= 0.0:
		vp_h = 1080.0

	_box = VBoxContainer.new()
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.offset_left = -560.0
	_box.offset_right = 560.0
	_box.position.y = vp_h + 24.0
	_box.add_theme_constant_override("separation", 20)
	add_child(_box)

	for e in ENTRIES:
		var l := Label.new()
		l.text = e[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var kind: StringName = e[2]
		match kind:
			&"title":
				l.add_theme_font_override("font", UI.serif_bold())
				l.add_theme_color_override("font_color", UI.GOLD_BRIGHT)
			&"quote":
				l.add_theme_font_override("font", UI.serif_italic())
				l.add_theme_color_override("font_color", UI.TEXT_IVORY)
			&"role":
				l.add_theme_font_override("font", UI.serif_italic())
				l.add_theme_color_override("font_color", Color(0.88, 0.76, 0.48, 0.88))
			&"name":
				l.add_theme_font_override("font", UI.serif_bold())
				l.add_theme_color_override("font_color", UI.TEXT_IVORY)
			&"sub", &"attr":
				l.add_theme_font_override("font", UI.vt323())
				l.add_theme_color_override("font_color", UI.TEXT_MUTED)
			_:
				l.add_theme_font_override("font", UI.sans())
				l.add_theme_color_override("font_color", UI.TEXT_MUTED)
		l.add_theme_font_size_override("font_size", e[1])
		_box.add_child(l)

	_hint = Label.new()
	_hint.text = "[SPACE] Geç"
	_hint.anchor_left = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_right = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -240.0
	_hint.offset_top = -56.0
	_hint.offset_right = -32.0
	_hint.offset_bottom = -20.0
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_override("font", UI.vt323())
	_hint.add_theme_font_size_override("font_size", 26)
	_hint.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74, 0.58))
	add_child(_hint)


func roll() -> void:
	if _bg.color.a < 0.96:
		var fade := create_tween()
		fade.tween_property(_bg, "color:a", 0.96, 0.9)
		await fade.finished
	if _done:
		return
	_tween = create_tween()
	_tween.tween_property(_box, "position:y", -_box.get_combined_minimum_size().y - 100.0, DURATION)
	_tween.finished.connect(_finish)
	await rolled


func _finish() -> void:
	if _done:
		return
	_done = true
	if _tween:
		_tween.kill()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_box, "modulate:a", 0.0, 0.5)
	tw.tween_property(_hint, "modulate:a", 0.0, 0.4)
	tw.tween_property(_bg, "color:a", 0.0, 0.5)
	await tw.finished
	rolled.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _done and ((event.is_action_pressed("skip_dialog") or event.is_action_pressed("pause")) and not event.is_echo()):
		get_viewport().set_input_as_handled()
		_finish()
