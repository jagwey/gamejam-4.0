extends CanvasLayer
## End credits: real 5-person team from user's screenshot in refined UITheme serif/sans typography.
##   await credits.roll()

signal rolled

const UI := preload("res://scripts/ui/ui_theme.gd")
const DURATION := 20.0
const ENTRIES := [
	["E S İ N T İ", 92, &"title"],
	["GameJam 4.0", 34, &"sub"],
	["", 34, &"space"],
	["—  Kodlama  —", 26, &"role"],
	["OSMAN", 44, &"name"],
	["FATİH", 44, &"name"],
	["", 18, &"space"],
	["—  Senaryo  —", 26, &"role"],
	["AYDIN", 44, &"name"],
	["", 18, &"space"],
	["—  Çizim  —", 26, &"role"],
	["ARDA", 44, &"name"],
	["EDA", 44, &"name"],
	["", 38, &"space"],
	["Oynadığın için teşekkürler.", 38, &"quote"],
	["Her seçim bir hüzme bıraktı.", 28, &"sub"],
	["", 24, &"space"],
	["Ses Efektleri (CC-BY): Kyster, alanmckinney, bone666138 (Freesound)", 20, &"attr"],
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
	_bg.color = Color(0.015, 0.015, 0.025, 1.0 if start_black else 0.0)
	_bg.size = Vector2(1920, 1080)
	_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg)

	_box = VBoxContainer.new()
	_box.position = Vector2(360, 1100)
	_box.size = Vector2(1200, 0)
	_box.add_theme_constant_override("separation", 20)
	add_child(_box)

	for e in ENTRIES:
		var l := Label.new()
		l.text = e[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(1200, 0)
		var kind: StringName = e[2]
		match kind:
			&"title", &"quote":
				l.add_theme_font_override("font", UI.serif_bold() if kind == &"title" else UI.serif_italic())
				l.add_theme_color_override("font_color", UI.GOLD_BRIGHT if kind == &"title" else UI.TEXT_IVORY)
			&"role":
				l.add_theme_font_override("font", UI.serif_italic())
				l.add_theme_color_override("font_color", Color(0.86, 0.74, 0.46, 0.85))
			&"name":
				l.add_theme_font_override("font", UI.sans_bold())
				l.add_theme_color_override("font_color", UI.TEXT_IVORY)
			_:
				l.add_theme_font_override("font", UI.sans())
				l.add_theme_color_override("font_color", UI.TEXT_MUTED)
		l.add_theme_font_size_override("font_size", e[1])
		_box.add_child(l)

	_hint = Label.new()
	_hint.text = "[SPACE] Geç"
	_hint.position = Vector2(1680, 1015)
	_hint.size = Vector2(200, 36)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_override("font", UI.sans())
	_hint.add_theme_font_size_override("font_size", 20)
	_hint.add_theme_color_override("font_color", Color(0.90, 0.86, 0.78, 0.42))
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
