extends CanvasLayer
## Overhauled obsidian-ink DialogBox (autoload "Dialog", layer 10).
## Supports:
##   await Dialog.play(lines, default_speaker)
##   var idx: int = await Dialog.ask_choice(question, options, speaker)
## Left chibi portrait frame auto-maps speaker names; soft typewriter voice blips;
## breathing diamond cursor; choice support for Archangel & Echoes.

signal finished
signal choice_made(index: int)

const UI := preload("res://scripts/ui/ui_theme.gd")
const CHARS_PER_SECOND := 42.0

const PORTRAITS := {
	"Ruh": "res://assets/portraits/hero.png",
	"Baş Melek": "res://assets/npc/archangel_portrait.png",
	"Çocuk": "res://assets/portraits/child.png",
	"Kedi": "res://assets/portraits/cat.png",
	"Kız": "res://assets/portraits/girl.png",
	"Genç": "res://assets/portraits/teen.png",
	"Lise Hâlin": "res://assets/portraits/teen.png",
	"25 Yaş": "res://assets/portraits/young.png",
	"Genç Adam": "res://assets/portraits/young.png",
	"Eşin": "res://assets/portraits/wife.png",
}

const SPEAKER_COLORS := {
	"Ruh": Color(0.66, 0.78, 0.91),
	"Baş Melek": Color(0.95, 0.84, 0.54),
	"Anne": Color(0.92, 0.76, 0.66),
	"Eşin": Color(0.92, 0.76, 0.66),
	"Kız": Color(0.92, 0.76, 0.68),
	"Kedi": Color(0.86, 0.80, 0.70),
}

const VOICE_PITCH := {
	"Baş Melek": 0.78,
	"Ruh": 0.95,
	"Çocuk": 1.25,
	"Kedi": 1.38,
	"Kız": 1.18,
	"Anne": 1.05,
	"Eşin": 1.08,
}

var is_open := false
var is_choosing := false

var _box: PanelContainer
var _inner_border: Panel
var _portrait_wrap: PanelContainer
var _portrait: TextureRect
var _speaker_label: Label
var _text_label: Label
var _hint_label: Label
var _choice_box: VBoxContainer
var _choice_buttons: Array[Button] = []

var _lines: PackedStringArray = PackedStringArray()
var _index := -1
var _typing := false
var _typed := 0.0
var _last_blip_char := -10
var _default_speaker := ""
var _current_speaker := ""
var _portrait_cache := {}
var _t := 0.0


func _ready() -> void:
	_build_ui()
	_box.visible = false
	_choice_box.visible = false


func _build_ui() -> void:
	_box = PanelContainer.new()
	_box.name = "Box"
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = -640.0
	_box.offset_top = -274.0
	_box.offset_right = 640.0
	_box.offset_bottom = -42.0
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.add_theme_stylebox_override("panel", UI.make_ink_box(
		Color(0.05, 0.048, 0.078, 0.94), Color(0.86, 0.74, 0.46, 0.62), 2, 14, 24, 18))
	add_child(_box)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)
	_box.add_child(hbox)

	_portrait_wrap = PanelContainer.new()
	_portrait_wrap.custom_minimum_size = Vector2(168, 168)
	_portrait_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_wrap.add_theme_stylebox_override("panel", UI.make_ink_box(
		Color(0.08, 0.075, 0.12, 0.85), Color(0.86, 0.74, 0.46, 0.35), 1, 12, 8, 8))
	hbox.add_child(_portrait_wrap)

	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.custom_minimum_size = Vector2(150, 150)
	_portrait_wrap.add_child(_portrait)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	hbox.add_child(right)

	_speaker_label = Label.new()
	_speaker_label.name = "Speaker"
	_speaker_label.add_theme_font_override("font", UI.serif_bold())
	_speaker_label.add_theme_font_size_override("font_size", 28)
	right.add_child(_speaker_label)

	_text_label = Label.new()
	_text_label.name = "Text"
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.add_theme_font_override("font", UI.sans())
	_text_label.add_theme_font_size_override("font_size", 30)
	_text_label.add_theme_color_override("font_color", UI.TEXT_IVORY)
	right.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.name = "Hint"
	_hint_label.text = "◆  [Space]"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.add_theme_font_override("font", UI.sans_semibold())
	_hint_label.add_theme_font_size_override("font_size", 18)
	_hint_label.add_theme_color_override("font_color", Color(0.95, 0.84, 0.54, 0.72))
	right.add_child(_hint_label)

	_choice_box = VBoxContainer.new()
	_choice_box.name = "Choices"
	_choice_box.anchor_left = 0.5
	_choice_box.anchor_right = 0.5
	_choice_box.anchor_top = 1.0
	_choice_box.anchor_bottom = 1.0
	_choice_box.offset_left = -360.0
	_choice_box.offset_top = -520.0
	_choice_box.offset_right = 360.0
	_choice_box.offset_bottom = -292.0
	_choice_box.alignment = BoxContainer.ALIGNMENT_END
	_choice_box.add_theme_constant_override("separation", 12)
	add_child(_choice_box)


func play(lines: PackedStringArray, speaker: String = "") -> void:
	if is_open:
		await finished
	if lines.is_empty():
		return
	_lines = lines
	_index = -1
	_default_speaker = speaker
	is_open = true
	is_choosing = false
	_choice_box.visible = false
	_box.visible = true
	_box.modulate.a = 0.0
	create_tween().tween_property(_box, "modulate:a", 1.0, 0.18)
	_show_next()
	await finished


func ask_choice(question: String, options: Array, speaker: String = "") -> int:
	if is_open:
		await finished
	if options.is_empty():
		return 0
	is_open = true
	is_choosing = true
	_default_speaker = speaker
	_apply_speaker_header(speaker)
	_text_label.text = question
	_text_label.visible_characters = -1
	_typing = false
	_hint_label.visible = false
	_box.visible = true
	_box.modulate.a = 1.0

	for c in _choice_box.get_children():
		c.queue_free()
	_choice_buttons.clear()
	for i in options.size():
		var btn := Button.new()
		btn.text = "◆  %s" % String(options[i])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(680, 56)
		btn.add_theme_font_override("font", UI.sans_semibold())
		btn.add_theme_font_size_override("font_size", 24)
		var idx := i
		btn.pressed.connect(func(): pick_choice(idx))
		btn.focus_entered.connect(func(): Audio.play_sfx("ui_select", -14.0))
		_choice_box.add_child(btn)
		_choice_buttons.append(btn)
	_choice_box.visible = true
	_choice_buttons[0].grab_focus.call_deferred()
	var chosen: int = await choice_made
	return chosen


func pick_choice(index: int) -> void:
	if not is_choosing:
		return
	is_choosing = false
	is_open = false
	_choice_box.visible = false
	_box.visible = false
	Audio.play_sfx("ui_select", -6.0)
	choice_made.emit(index)
	finished.emit()


func advance() -> void:
	if not is_open or is_choosing:
		return
	if _typing:
		_typing = false
		_text_label.visible_characters = -1
		_hint_label.visible = true
	else:
		_show_next()


func abort() -> void:
	if is_choosing:
		pick_choice(0)
	elif is_open:
		_close()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or is_choosing:
		return
	if event.is_action_pressed("skip_dialog") and not event.is_echo():
		get_viewport().set_input_as_handled()
		advance()


func _gui_click_advance() -> void:
	if is_open and not is_choosing:
		advance()


func _process(delta: float) -> void:
	_t += delta
	if _hint_label.visible:
		_hint_label.modulate.a = 0.55 + 0.40 * sin(_t * 3.8)
	if not _typing:
		return
	_typed += delta * CHARS_PER_SECOND
	var cur := int(_typed)
	var total := _text_label.get_total_character_count()
	if cur >= total:
		_typing = false
		_text_label.visible_characters = -1
		_hint_label.visible = true
	else:
		_text_label.visible_characters = cur
		if cur - _last_blip_char >= 3:
			_last_blip_char = cur
			Audio.play_voice_blip(float(VOICE_PITCH.get(_current_speaker, 1.0)))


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
	_apply_speaker_header(speaker)
	_text_label.text = line
	_text_label.visible_characters = 0
	_typed = 0.0
	_last_blip_char = -3
	_typing = true
	_hint_label.visible = false


func _apply_speaker_header(speaker: String) -> void:
	_current_speaker = speaker
	_speaker_label.text = speaker
	_speaker_label.visible = speaker != ""
	var col: Color = SPEAKER_COLORS.get(speaker, UI.TEXT_IVORY)
	_speaker_label.add_theme_color_override("font_color", col)
	var p_path: String = PORTRAITS.get(speaker, "")
	if p_path != "":
		if not _portrait_cache.has(p_path) and ResourceLoader.exists(p_path):
			_portrait_cache[p_path] = load(p_path) as Texture2D
		var tex: Texture2D = _portrait_cache.get(p_path)
		if tex:
			_portrait.texture = tex
			_portrait_wrap.visible = true
			return
	_portrait_wrap.visible = false


func _close() -> void:
	is_open = false
	_typing = false
	_box.visible = false
	finished.emit()
