extends CanvasLayer
## End credits: black screen, names scroll up (~18 s). Space (skip_dialog) skips.
##   await credits.roll()

signal rolled

const DURATION := 18.0
const ENTRIES := [
	["ESİNTİ", 96],
	["GameJam 4.0", 40],
	["", 30],
	["Ekip", 34],
	["Ekip Üyesi 1", 44],
	["Ekip Üyesi 2", 44],
	["Ekip Üyesi 3", 44],
	["Ekip Üyesi 4", 44],
	["", 30],
	["Oynadığın için teşekkürler.", 40],
	["Her seçim bir hüzme bıraktı.", 32],
	["", 20],
	["Ses Efektleri (CC-BY): Kyster, alanmckinney, bone666138 (Freesound)", 22],
]

var start_black := false

var _box: VBoxContainer
var _bg: ColorRect
var _tween: Tween
var _done := false


func _ready() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bg = ColorRect.new()
	_bg.color = Color(0, 0, 0, 1.0 if start_black else 0.0)
	_bg.size = Vector2(1920, 1080)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_box = VBoxContainer.new()
	_box.position = Vector2(360, 1100)
	_box.size = Vector2(1200, 0)
	_box.add_theme_constant_override("separation", 26)
	add_child(_box)
	for e in ENTRIES:
		var l := Label.new()
		l.text = e[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(1200, 0)
		l.add_theme_font_size_override("font_size", e[1])
		l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75) if e[1] >= 90 else Color(0.9, 0.9, 0.95))
		_box.add_child(l)


func roll() -> void:
	if _bg.color.a < 1.0:
		var fade := create_tween()
		fade.tween_property(_bg, "color:a", 1.0, 1.0)
		await fade.finished
	if _done:
		return
	_tween = create_tween()
	_tween.tween_property(_box, "position:y", -_box.get_combined_minimum_size().y - 80.0, DURATION)
	_tween.finished.connect(_finish)
	await rolled


func _finish() -> void:
	if _done:
		return
	_done = true
	if _tween:
		_tween.kill()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_box, "modulate:a", 0.0, 0.6)
	tw.tween_property(_bg, "color:a", 0.0, 0.6)
	await tw.finished
	rolled.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _done and event.is_action_pressed("skip_dialog") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_finish()
