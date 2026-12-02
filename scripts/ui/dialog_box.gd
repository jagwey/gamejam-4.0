extends CanvasLayer
## Parchment & Espresso-Ink DialogBox (autoload "Dialog", layer 10/12).
## Supports:
##   await Dialog.play(lines, default_speaker)
##   var idx: int = await Dialog.ask_choice(question, options, speaker, time_limit, option_moods)
## Features parchment 9-patch cards, #4A3F3B espresso ink, VT323 dialogue / Lora narrator & headers,
## RubikGlitch trauma lines, responsive width clamping, portrait bounce, and staggered choices.

signal finished
signal choice_made(index: int)

const UI := preload("res://scripts/ui/ui_theme.gd")
const CHARS_PER_SECOND := 52.0
const BOX_TOP_OPEN := -248.0
const BOX_BOTTOM_OPEN := -32.0
const GLITCH_SPEAKERS := ["Karanlık", "Hayalet", "Kaza"]

const PORTRAITS := {
	"Ruh": "res://assets/portraits/hero_neutral.png",
	"Baş Melek": "res://assets/npc/archangel_portrait.png",
	"Çocuk": "res://assets/portraits/child.png",
	"Çocukluk": "res://assets/portraits/child.png",
	"Kedi": "res://assets/portraits/cat.png",
	"Börek": "res://assets/portraits/cat.png",
	"Kız": "res://assets/portraits/girl.png",
	"Genç": "res://assets/portraits/teen.png",
	"Lise Hâlin": "res://assets/portraits/teen.png",
	"On Yedi Yaş": "res://assets/portraits/teen.png",
	"25 Yaş": "res://assets/portraits/young.png",
	"Genç Adam": "res://assets/portraits/young.png",
	"Yirmi Beş Yaş": "res://assets/portraits/young.png",
	"Otuz Yedi Yaş": "res://assets/portraits/hero_sad.png",
	"Eşin": "res://assets/portraits/wife.png",
}

const HERO_EXPR_PORTRAITS := {
	&"neutral": "res://assets/portraits/hero_neutral.png",
	&"surprised": "res://assets/portraits/hero_surprised.png",
	&"sad": "res://assets/portraits/hero_sad.png",
	&"angry": "res://assets/portraits/hero_angry.png",
}

const SPEAKER_COLORS := {
	"Ruh": Color(0.145, 0.275, 0.420),
	"Baş Melek": Color(0.549, 0.369, 0.078),
	"Anne": Color(0.494, 0.196, 0.271),
	"Eşin": Color(0.494, 0.196, 0.271),
	"Kız": Color(0.494, 0.196, 0.271),
	"Çocuk": Color(0.353, 0.212, 0.157),
	"Çocukluk": Color(0.353, 0.212, 0.157),
	"Genç": Color(0.353, 0.212, 0.157),
	"Lise Hâlin": Color(0.353, 0.212, 0.157),
	"On Yedi Yaş": Color(0.353, 0.212, 0.157),
	"25 Yaş": Color(0.353, 0.212, 0.157),
	"Genç Adam": Color(0.353, 0.212, 0.157),
	"Yirmi Beş Yaş": Color(0.353, 0.212, 0.157),
	"Otuz Yedi Yaş": Color(0.353, 0.212, 0.157),
	"Kedi": Color(0.588, 0.294, 0.094),
	"Börek": Color(0.588, 0.294, 0.094),
	"Anlatıcı": UI.INK_TEXT,
	"Karanlık": UI.TRAUMA_CRIMSON,
	"Hayalet": UI.TRAUMA_CRIMSON,
	"Kaza": UI.TRAUMA_CRIMSON,
}

const VOICE_PITCH := {
	"Baş Melek": 0.78,
	"Ruh": 0.95,
	"Çocuk": 1.25,
	"Çocukluk": 1.22,
	"Kedi": 1.38,
	"Börek": 1.38,
	"Kız": 1.18,
	"Genç": 1.08,
	"Lise Hâlin": 1.08,
	"On Yedi Yaş": 1.08,
	"25 Yaş": 1.0,
	"Genç Adam": 1.0,
	"Yirmi Beş Yaş": 1.0,
	"Otuz Yedi Yaş": 0.94,
	"Anne": 1.05,
	"Eşin": 1.08,
	"Anlatıcı": 0.96,
	"Karanlık": 0.72,
	"Hayalet": 0.75,
	"Kaza": 0.70,
}

var is_open := false
var is_choosing := false

var _box: PanelContainer
var _portrait_wrap: PanelContainer
var _portrait: TextureRect
var _speaker_label: Label
var _text_label: Label
var _hint_label: Label
var _choice_panel: PanelContainer
var _choice_box: VBoxContainer
var _choice_buttons: Array[Button] = []
var _choice_timer_bar: ProgressBar
var _choice_time_left := 0.0
var _choice_time_total := 0.0
## v3.6: true when the last timed choice ran out (player froze / clicked into the void).
var last_choice_timed_out := false
## v3.6.1: optional direct key → option map for a choice (e.g. {"interact": 0, "skip_dialog": 1}).
## Mapped keys ignore the first KEY_PICK_GRACE s so a SPACE mashed through the lines above can't pick.
const KEY_PICK_GRACE := 0.6
var _choice_key_picks: Dictionary = {}
var _choice_elapsed := 0.0
var _selected_choice := 0

var _lines: PackedStringArray = PackedStringArray()
var _index := -1
var _typing := false
var _typed := 0.0
var _last_blip_char := -10
var _default_speaker := ""
var _current_speaker := ""
var _portrait_cache := {}
var _t := 0.0
var _hero_mood: StringName = &"neutral"
var _explicit_mood := false
var _choice_moods: Array = []

var _box_tween: Tween
var _portrait_tween: Tween
var _choice_panel_tween: Tween
var _last_portrait_key := ""
var _choice_btn_width := 720.0


func _ready() -> void:
	layer = 12
	_build_ui()
	_layout_responsive()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_layout_responsive):
		vp.size_changed.connect(_layout_responsive)
	_box.visible = false
	_choice_panel.visible = false


func _build_ui() -> void:
	_box = PanelContainer.new()
	_box.name = "Box"
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = -610.0
	_box.offset_top = BOX_TOP_OPEN
	_box.offset_right = 610.0
	_box.offset_bottom = BOX_BOTTOM_OPEN
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_gui_click_advance())
	_box.add_theme_stylebox_override("panel", UI.make_parchment_box(38, 24))
	add_child(_box)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 24)
	_box.add_child(hbox)

	_portrait_wrap = PanelContainer.new()
	_portrait_wrap.custom_minimum_size = Vector2(162, 162)
	_portrait_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait_wrap.add_theme_stylebox_override("panel", UI.make_parchment_box(12, 12))
	hbox.add_child(_portrait_wrap)

	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.custom_minimum_size = Vector2(138, 138)
	_portrait.pivot_offset = Vector2(69, 69)
	_portrait_wrap.add_child(_portrait)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	hbox.add_child(right)

	_speaker_label = Label.new()
	_speaker_label.name = "Speaker"
	_speaker_label.add_theme_font_override("font", UI.serif_bold())
	_speaker_label.add_theme_font_size_override("font_size", 24)
	_speaker_label.add_theme_color_override("font_color", UI.INK_TEXT)
	right.add_child(_speaker_label)

	_text_label = Label.new()
	_text_label.name = "Text"
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_apply_text_style("Ruh", false)
	right.add_child(_text_label)

	_hint_label = Label.new()
	_hint_label.name = "Hint"
	_hint_label.text = "[Space / Tıkla] Devam"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.add_theme_font_override("font", UI.vt323())
	_hint_label.add_theme_font_size_override("font_size", 22)
	_hint_label.add_theme_color_override("font_color", UI.GOLD_INK)
	right.add_child(_hint_label)

	_choice_panel = PanelContainer.new()
	_choice_panel.name = "ChoicePanel"
	_choice_panel.anchor_left = 0.5
	_choice_panel.anchor_right = 0.5
	_choice_panel.anchor_top = 1.0
	_choice_panel.anchor_bottom = 1.0
	_choice_panel.offset_left = -420.0
	_choice_panel.offset_top = -548.0
	_choice_panel.offset_right = 420.0
	_choice_panel.offset_bottom = -264.0
	_choice_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_choice_panel.add_theme_stylebox_override("panel", UI.make_parchment_box(30, 22))
	add_child(_choice_panel)

	var cwrap := VBoxContainer.new()
	cwrap.add_theme_constant_override("separation", 10)
	_choice_panel.add_child(cwrap)

	_choice_box = VBoxContainer.new()
	_choice_box.name = "Choices"
	_choice_box.add_theme_constant_override("separation", 6)
	cwrap.add_child(_choice_box)

	_choice_timer_bar = ProgressBar.new()
	_choice_timer_bar.custom_minimum_size = Vector2(0, 12)
	_choice_timer_bar.max_value = 1.0
	_choice_timer_bar.value = 1.0
	_choice_timer_bar.show_percentage = false
	_choice_timer_bar.visible = false
	UI.style_gauge(_choice_timer_bar, UI.GOLD_INK)
	cwrap.add_child(_choice_timer_bar)


func _layout_responsive() -> void:
	if _box == null or _choice_panel == null:
		return
	var vp := get_viewport()
	var vp_w := vp.get_visible_rect().size.x if vp else 1920.0
	if vp_w <= 0.0:
		vp_w = 1920.0
	var box_w := minf(1220.0, maxf(680.0, vp_w - 80.0))
	_box.offset_left = -box_w * 0.5
	_box.offset_right = box_w * 0.5

	var choice_w := minf(840.0, maxf(540.0, vp_w - 120.0))
	_choice_panel.offset_left = -choice_w * 0.5
	_choice_panel.offset_right = choice_w * 0.5
	_choice_btn_width = maxf(440.0, choice_w - 84.0)
	for b in _choice_buttons:
		if is_instance_valid(b):
			b.custom_minimum_size = Vector2(_choice_btn_width, 48.0)


func _apply_text_style(speaker: String, is_glitch: bool) -> void:
	if _text_label == null:
		return
	if is_glitch:
		_text_label.add_theme_font_override("font", UI.glitch())
		_text_label.add_theme_font_size_override("font_size", 28)
		_text_label.add_theme_color_override("font_color", UI.TRAUMA_CRIMSON)
	elif speaker == "":
		_text_label.add_theme_font_override("font", UI.serif_italic())
		_text_label.add_theme_font_size_override("font_size", 25)
		_text_label.add_theme_color_override("font_color", Color(0.36, 0.31, 0.29, 0.96))
	else:
		_text_label.add_theme_font_override("font", UI.vt323())
		_text_label.add_theme_font_size_override("font_size", 34)
		_text_label.add_theme_color_override("font_color", UI.INK_TEXT)


func _animate_box_open() -> void:
	if _box_tween:
		_box_tween.kill()
	_box.visible = true
	_box.modulate.a = 0.0
	_box.offset_top = BOX_TOP_OPEN + 22.0
	_box.offset_bottom = BOX_BOTTOM_OPEN + 22.0
	_box_tween = create_tween().set_parallel(true)
	_box_tween.tween_property(_box, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)
	_box_tween.tween_property(_box, "offset_top", BOX_TOP_OPEN, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_box_tween.tween_property(_box, "offset_bottom", BOX_BOTTOM_OPEN, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _bounce_portrait(key: String) -> void:
	if _portrait == null or key == _last_portrait_key:
		return
	_last_portrait_key = key
	if _portrait_tween:
		_portrait_tween.kill()
	_portrait.pivot_offset = _portrait.custom_minimum_size * 0.5
	_portrait.scale = Vector2(1.06, 1.06)
	_portrait_tween = create_tween()
	_portrait_tween.tween_property(_portrait, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_hero_mood(mood: StringName, explicit: bool = true) -> void:
	var m := mood if HERO_EXPR_PORTRAITS.has(mood) else &"neutral"
	_hero_mood = m
	_explicit_mood = explicit
	if _current_speaker == "Ruh":
		var p_path := String(HERO_EXPR_PORTRAITS.get(m, PORTRAITS["Ruh"]))
		var tex := _load_portrait(p_path)
		if tex:
			_portrait.texture = tex
			_portrait_wrap.visible = true
			_bounce_portrait("Ruh|" + p_path)
	var tree := get_tree()
	if tree:
		var p := tree.get_first_node_in_group("player")
		if p and p.has_method("set_expression"):
			p.set_expression(m, 0.0)


func _reset_player_mood() -> void:
	_hero_mood = &"neutral"
	_explicit_mood = false
	_choice_moods.clear()
	_last_portrait_key = ""
	var tree := get_tree()
	if tree:
		var p := tree.get_first_node_in_group("player")
		if p and p.has_method("reset_expression"):
			p.reset_expression()


func play(lines: PackedStringArray, speaker: String = "") -> void:
	if is_open:
		await finished
	if lines.is_empty():
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_lines = lines
	_index = -1
	_default_speaker = speaker
	_last_portrait_key = ""
	is_open = true
	is_choosing = false
	_choice_panel.visible = false
	_layout_responsive()
	_animate_box_open()
	_show_next()
	await finished


func ask_choice(question: String, options: Array, speaker: String = "", time_limit: float = 0.0, option_moods: Array = [], key_picks: Dictionary = {}) -> int:
	if is_open:
		await finished
	if options.is_empty():
		return 0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	is_open = true
	is_choosing = true
	_default_speaker = speaker
	_last_portrait_key = ""
	_choice_moods = option_moods.duplicate()
	if _choice_moods.is_empty() and options.size() >= 2:
		for i in options.size():
			_choice_moods.append(&"sad" if i == options.size() - 1 else &"angry")

	_layout_responsive()
	_apply_speaker_header(speaker)
	_apply_text_style(speaker, speaker in GLITCH_SPEAKERS)
	_text_label.text = "* " + question if not question.begins_with("*") else question
	_text_label.visible_characters = -1
	_typing = false
	_hint_label.visible = false
	_animate_box_open()

	last_choice_timed_out = false
	_choice_key_picks = key_picks.duplicate()
	_choice_time_total = time_limit
	_choice_time_left = time_limit
	_choice_elapsed = 0.0
	_choice_timer_bar.visible = time_limit > 0.0
	_choice_timer_bar.value = 1.0
	_choice_timer_bar.modulate = Color.WHITE
	UI.style_gauge(_choice_timer_bar, UI.GOLD_INK)

	for c in _choice_box.get_children():
		c.queue_free()
	_choice_buttons.clear()
	_selected_choice = 0

	var n_norm := StyleBoxEmpty.new()
	var n_hov := UI.make_parchment_hover(24, 8)

	for i in options.size():
		var label_txt := String(options[i])
		var btn := Button.new()
		btn.text = ("   " + label_txt)
		btn.set_meta("raw_label", label_txt)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(_choice_btn_width, 48.0)
		btn.add_theme_font_override("font", UI.vt323())
		btn.add_theme_font_size_override("font_size", 30)
		btn.add_theme_stylebox_override("normal", n_norm)
		btn.add_theme_stylebox_override("hover", n_hov)
		btn.add_theme_stylebox_override("focus", n_hov)
		btn.add_theme_stylebox_override("pressed", n_hov)
		btn.add_theme_color_override("font_color", UI.INK_TEXT)
		btn.add_theme_color_override("font_hover_color", UI.INK_DEEP_LINE)
		btn.add_theme_color_override("font_focus_color", UI.INK_DEEP_LINE)
		btn.add_theme_color_override("font_pressed_color", UI.INK_DEEP_LINE)
		btn.modulate.a = 0.0
		var idx := i
		btn.pressed.connect(func(): pick_choice(idx))
		btn.focus_entered.connect(func():
			_selected_choice = idx
			_refresh_choice_cursors()
			Audio.play_sfx("ui_select", -14.0))
		btn.mouse_entered.connect(func(): btn.grab_focus())
		_choice_box.add_child(btn)
		_choice_buttons.append(btn)

		var btw := btn.create_tween()
		btw.tween_interval(float(i) * 0.05)
		btw.tween_property(btn, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)

	_refresh_choice_cursors()
	if _choice_panel_tween:
		_choice_panel_tween.kill()
	_choice_panel.visible = true
	_choice_panel.modulate.a = 0.0
	_choice_panel_tween = create_tween()
	_choice_panel_tween.tween_property(_choice_panel, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)
	_choice_buttons[0].grab_focus.call_deferred()
	Audio.set_music_duck(true, 0.45)
	var chosen: int = await choice_made
	return chosen


func select_choice(idx: int) -> void:
	if not is_choosing or _choice_buttons.is_empty():
		return
	_selected_choice = clampi(idx, 0, _choice_buttons.size() - 1)
	_choice_buttons[_selected_choice].grab_focus()
	_refresh_choice_cursors()


func _refresh_choice_cursors() -> void:
	for i in _choice_buttons.size():
		var b := _choice_buttons[i]
		if not is_instance_valid(b):
			continue
		var raw := String(b.get_meta("raw_label", b.text))
		b.text = ("✦  " + raw) if i == _selected_choice else ("   " + raw)
	if is_choosing and _selected_choice >= 0 and _selected_choice < _choice_moods.size():
		set_hero_mood(_choice_moods[_selected_choice], true)


func pick_choice(index: int) -> void:
	if not is_choosing:
		return
	is_choosing = false
	is_open = false
	_choice_time_total = 0.0
	if _box_tween:
		_box_tween.kill()
	if _choice_panel_tween:
		_choice_panel_tween.kill()
	_choice_panel.visible = false
	_box.visible = false
	_reset_player_mood()
	Audio.set_music_duck(false, 0.45)
	Audio.play_sfx("ui_select", -6.0)
	# finished first: a line played right after the choice (await ask_choice → play) must not
	# be "finished" by this choice's own signal (v3.6.1 fix: the save shout overlapped the minigame).
	finished.emit()
	choice_made.emit(index)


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


## Silently closes the box WITHOUT resuming awaiting coroutines (used on scene exit,
## e.g. pause menu → title). Pending awaits on finished/choice_made are dropped.
func hard_reset() -> void:
	for sig in [finished, choice_made]:
		for c in sig.get_connections():
			sig.disconnect(c.callable)
	is_choosing = false
	is_open = false
	_typing = false
	_choice_time_total = 0.0
	if _box_tween:
		_box_tween.kill()
	if _choice_panel_tween:
		_choice_panel_tween.kill()
	_choice_panel.visible = false
	_box.visible = false
	_lines = PackedStringArray()
	_index = -1
	Audio.set_music_duck(false, 0.2)


## Key-mapped choices are read here, before the GUI: otherwise the focused option button would
## swallow SPACE (a default ui_accept key) and press itself.
func _input(event: InputEvent) -> void:
	if not (is_open and is_choosing) or _choice_key_picks.is_empty() or event.is_echo():
		return
	for act in _choice_key_picks:
		if event.is_action_pressed(String(act)):
			get_viewport().set_input_as_handled()
			if _choice_elapsed >= KEY_PICK_GRACE:
				pick_choice(clampi(int(_choice_key_picks[act]), 0, _choice_buttons.size() - 1))
			return


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if is_choosing:
		if event.is_echo():
			return
		if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
			get_viewport().set_input_as_handled()
			_move_choice(-1)
		elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
			get_viewport().set_input_as_handled()
			_move_choice(1)
		elif event.is_action_pressed("interact") or event.is_action_pressed("skip_dialog") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			if _choice_time_total <= 0.0 or _choice_elapsed >= 0.45:
				pick_choice(_selected_choice)
		return

	if (event.is_action_pressed("skip_dialog") or event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")) and not event.is_echo():
		get_viewport().set_input_as_handled()
		advance()


func _move_choice(dir: int) -> void:
	if _choice_buttons.is_empty():
		return
	_selected_choice = posmod(_selected_choice + dir, _choice_buttons.size())
	_choice_buttons[_selected_choice].grab_focus()
	_refresh_choice_cursors()


func _gui_click_advance() -> void:
	if is_open and not is_choosing:
		advance()


func _process(delta: float) -> void:
	_t += delta
	if is_choosing:
		_choice_elapsed += delta
	if is_choosing and _choice_time_total > 0.0:
		_choice_time_left = maxf(0.0, _choice_time_left - delta)
		var ratio := _choice_time_left / _choice_time_total
		_choice_timer_bar.value = ratio
		if ratio < 0.32:
			_choice_timer_bar.modulate = Color(1.0, 0.68, 0.65)
			UI.style_gauge(_choice_timer_bar, UI.TRAUMA_CRIMSON)
		if _choice_time_left <= 0.0:
			last_choice_timed_out = true
			pick_choice(maxi(0, _choice_buttons.size() - 1))
			return

	if _hint_label.visible:
		_hint_label.modulate.a = 0.68 + 0.30 * sin(_t * 4.0)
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
	var is_glitch := false

	if line.begins_with("[GLITCH]"):
		is_glitch = true
		line = line.substr(8).strip_edges()

	if line.begins_with("["):
		var close := line.find("]")
		if close > 0:
			var tag := line.substr(1, close - 1)
			line = line.substr(close + 1).strip_edges()
			if tag == "GLITCH":
				is_glitch = true
			else:
				speaker = tag

	if line.begins_with("[GLITCH]"):
		is_glitch = true
		line = line.substr(8).strip_edges()

	var mood_override: StringName = &""
	var colon := speaker.find(":")
	if colon > 0:
		mood_override = StringName(speaker.substr(colon + 1).strip_edges().to_lower())
		speaker = speaker.substr(0, colon).strip_edges()

	if speaker in GLITCH_SPEAKERS:
		is_glitch = true

	if mood_override != &"":
		set_hero_mood(mood_override, true)
	elif speaker == "Ruh" and not _explicit_mood:
		var low := line.to_lower()
		if "hayır" in low or "yeter" in low or "!" in low:
			set_hero_mood(&"angry", false)
		elif "?" in low or "kaza" in low or "çarp" in low or "şok" in low:
			set_hero_mood(&"surprised", false)
		elif "pişman" in low or "keşke" in low or "öldü" in low or "yalnız" in low or "soğuk" in low or "silik" in low or "karanlık" in low:
			set_hero_mood(&"sad", false)
		else:
			set_hero_mood(&"neutral", false)

	_apply_speaker_header(speaker)
	_apply_text_style(speaker, is_glitch)
	if line != "" and not line.begins_with("*") and not line.begins_with("\""):
		line = "* " + line
	_text_label.text = line
	_text_label.visible_characters = 0
	_typed = 0.0
	_last_blip_char = -3
	_typing = true
	_hint_label.visible = false


func _load_portrait(p_path: String) -> Texture2D:
	if p_path == "":
		return null
	if not _portrait_cache.has(p_path) and ResourceLoader.exists(p_path):
		_portrait_cache[p_path] = load(p_path) as Texture2D
	return _portrait_cache.get(p_path)


func _apply_speaker_header(speaker: String) -> void:
	_current_speaker = speaker
	_speaker_label.text = speaker
	_speaker_label.visible = speaker != ""
	var col: Color = SPEAKER_COLORS.get(speaker, UI.INK_TEXT)
	_speaker_label.add_theme_color_override("font_color", col)
	var p_path: String = String(HERO_EXPR_PORTRAITS.get(_hero_mood, PORTRAITS["Ruh"])) if speaker == "Ruh" else String(PORTRAITS.get(speaker, ""))
	var tex := _load_portrait(p_path)
	if tex:
		_portrait.texture = tex
		_portrait_wrap.visible = true
		_bounce_portrait(speaker + "|" + p_path)
		return
	_portrait_wrap.visible = false
	_last_portrait_key = speaker


func _close() -> void:
	is_open = false
	_typing = false
	if _box_tween:
		_box_tween.kill()
	_box.visible = false
	_reset_player_mood()
	finished.emit()
