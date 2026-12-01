extends CanvasLayer
## Reusable dialogue box (autoload "Dialog").
## Usage:   await Dialog.play(PackedStringArray(["satır 1", "satır 2"]), "Konuşan")
## Space (skip_dialog) completes the typewriter, then advances. Nothing else advances it.
## A line may start with "[Konuşan] " to override the speaker for that line ("[] " = none).

signal finished

const CHARS_PER_SECOND := 45.0

@onready var box: Control = $Box
@onready var speaker_label: Label = $Box/Speaker
@onready var text_label: Label = $Box/Text
@onready var hint_label: Label = $Box/Hint

var is_open := false
var _lines: PackedStringArray = PackedStringArray()
var _index := -1
var _typing := false
var _typed := 0.0
var _default_speaker := ""


func _ready() -> void:
	box.visible = false


func play(lines: PackedStringArray, speaker: String = "") -> void:
	if is_open:
		await finished
	if lines.is_empty():
		return
	_lines = lines
	_index = -1
	_default_speaker = speaker
	is_open = true
	box.visible = true
	_show_next()
	await finished


## Space: finish typing, or go to the next line. Public so tests / cutscenes can drive it.
func advance() -> void:
	if not is_open:
		return
	if _typing:
		_typing = false
		text_label.visible_characters = -1
		hint_label.visible = true
	else:
		_show_next()


## Closes the box at once (e.g. E pressed while the [E] hint shows). Emits finished.
func abort() -> void:
	if is_open:
		_close()


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("skip_dialog") and not event.is_echo():
		get_viewport().set_input_as_handled()
		advance()


func _process(delta: float) -> void:
	if not _typing:
		return
	_typed += delta * CHARS_PER_SECOND
	var total := text_label.get_total_character_count()
	if int(_typed) >= total:
		_typing = false
		text_label.visible_characters = -1
		hint_label.visible = true
	else:
		text_label.visible_characters = int(_typed)


func _show_next() -> void:
	_index += 1
	if _index >= _lines.size():
		_close()
		return
	var line: String = _lines[_index]
	var speaker := _default_speaker
	if line.begins_with("["):
		var close := line.find("]")
		if close > 0:
			speaker = line.substr(1, close - 1)
			line = line.substr(close + 1).strip_edges()
	speaker_label.text = speaker
	speaker_label.visible = speaker != ""
	text_label.text = line
	text_label.visible_characters = 0
	_typed = 0.0
	_typing = true
	hint_label.visible = false


func _close() -> void:
	is_open = false
	_typing = false
	box.visible = false
	finished.emit()
