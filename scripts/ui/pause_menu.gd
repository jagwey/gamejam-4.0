extends CanvasLayer
## ESC Pause & Settings overlay (autoload "PauseMenu", layer 25).
## Can also be opened in settings-only mode from the Title Screen.
## Styled in warm parchment & #4A3F3B espresso ink with VT323 controls/buttons.

const UI := preload("res://scripts/ui/ui_theme.gd")

var is_open := false

var _backdrop: ColorRect
var _panel: PanelContainer
var _title_lbl: Label
var _resume_btn: Button
var _fullscreen_btn: Button
var _title_return_btn: Button
var _sliders := {}
var _settings_only := false
var _open_tween: Tween


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _build() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.055, 0.038, 0.042, 0.78)
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(620, 0)
	_panel.add_theme_stylebox_override("panel", UI.make_parchment_box(42, 32))
	_panel.resized.connect(func():
		_panel.pivot_offset = _panel.size * 0.5)
	center.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_panel.add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.text = "DURAKLATILDI"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", UI.serif_bold())
	_title_lbl.add_theme_font_size_override("font_size", 36)
	_title_lbl.add_theme_color_override("font_color", UI.INK_DEEP_LINE)
	vbox.add_child(_title_lbl)

	vbox.add_child(UI.make_flourish(340.0, Color(0.45, 0.33, 0.18, 0.72)))

	for item in [[&"Music", "Müzik"], [&"SFX", "Ses Efektleri"], [&"Ambience", "Ortam"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var lbl := Label.new()
		lbl.text = item[1]
		lbl.custom_minimum_size = Vector2(165, 0)
		lbl.add_theme_font_override("font", UI.vt323())
		lbl.add_theme_font_size_override("font_size", 28)
		lbl.add_theme_color_override("font_color", UI.INK_TEXT)
		row.add_child(lbl)

		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.custom_minimum_size = Vector2(240, 28)
		var bus_name: StringName = item[0]
		sl.value_changed.connect(func(v: float):
			Audio.set_bus_linear(bus_name, v))
		row.add_child(sl)
		_sliders[bus_name] = sl
		vbox.add_child(row)

	_fullscreen_btn = _style_pause_btn(Button.new())
	_fullscreen_btn.pressed.connect(_toggle_fullscreen)
	vbox.add_child(_fullscreen_btn)

	var controls := Label.new()
	controls.text = "WASD: Yürü   ·   E: Etkileşim   ·   TAB / Sağ Tık: Ruh Görüşü\nF / Sol Tık: Esinti'yi Çağır   ·   tekrar bas: Geri Çağır"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_override("font", UI.vt323())
	controls.add_theme_font_size_override("font_size", 26)
	controls.add_theme_color_override("font_color", UI.INK_MUTED)
	vbox.add_child(controls)

	_resume_btn = _style_pause_btn(Button.new())
	_resume_btn.text = "Devam Et"
	_resume_btn.pressed.connect(close)
	vbox.add_child(_resume_btn)

	_title_return_btn = _style_pause_btn(Button.new())
	_title_return_btn.text = "Ana Menüye Dön"
	_title_return_btn.pressed.connect(_return_to_title)
	vbox.add_child(_title_return_btn)


func _style_pause_btn(b: Button) -> Button:
	var empty := StyleBoxEmpty.new()
	var hov := UI.make_parchment_hover(24, 8)
	b.add_theme_font_override("font", UI.vt323())
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("focus", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_color_override("font_color", UI.INK_TEXT)
	b.add_theme_color_override("font_hover_color", UI.INK_DEEP_LINE)
	b.add_theme_color_override("font_focus_color", UI.INK_DEEP_LINE)
	b.add_theme_color_override("font_pressed_color", UI.INK_DEEP_LINE)
	return b


func open_pause() -> void:
	if is_open or _in_title():
		return
	_settings_only = false
	_title_lbl.text = "DURAKLATILDI"
	_resume_btn.text = "Devam Et"
	_title_return_btn.visible = true
	_open_common(true)


func open_settings_only() -> void:
	if is_open:
		return
	_settings_only = true
	_title_lbl.text = "AYARLAR"
	_resume_btn.text = "Kapat"
	_title_return_btn.visible = false
	_open_common(false)


func _open_common(pause_tree: bool) -> void:
	is_open = true
	for b in _sliders:
		_sliders[b].value = Audio.get_bus_linear(b)
	_sync_fullscreen_label()
	visible = true
	if pause_tree:
		get_tree().paused = true
	if _open_tween:
		_open_tween.kill()
	_backdrop.modulate.a = 0.0
	_panel.modulate.a = 0.0
	_panel.pivot_offset = _panel.size * 0.5 if _panel.size.x > 0.0 else Vector2(310.0, 210.0)
	_panel.scale = Vector2(0.94, 0.94)
	_open_tween = create_tween().set_parallel(true)
	_open_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_open_tween.tween_property(_backdrop, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)
	_open_tween.tween_property(_panel, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
	_open_tween.tween_property(_panel, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Audio.play_sfx("ui_select", -8.0)
	_resume_btn.grab_focus.call_deferred()


func close() -> void:
	if not is_open:
		return
	is_open = false
	if _open_tween:
		_open_tween.kill()
	visible = false
	Audio.save_settings()
	if not _settings_only:
		get_tree().paused = false
	Audio.play_sfx("ui_select", -10.0)


func _toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cur := DisplayServer.window_get_mode()
	var next := DisplayServer.WINDOW_MODE_WINDOWED if (
		cur == DisplayServer.WINDOW_MODE_FULLSCREEN or cur == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	) else DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(next)
	_sync_fullscreen_label()
	Audio.save_settings()


func _sync_fullscreen_label() -> void:
	var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN \
		or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	_fullscreen_btn.text = "Ekran Modu: Tam Ekran" if fs else "Ekran Modu: Pencere"


var _returning := false


func _return_to_title() -> void:
	if _returning:
		return
	_returning = true
	# 1) Unpause + hide menu immediately (no tweens left running on a paused tree).
	if _open_tween:
		_open_tween.kill()
	is_open = false
	visible = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.save_settings()
	Audio.play_sfx("ui_select", -10.0)
	# 2) Silence everything that belongs to the run.
	Audio.set_music_muffled(false, 0.1)
	Audio.set_music_duck(false, 0.1)
	Audio.set_tension(0.0, 0.1)
	Audio.stop_ambience(0.3)
	Audio.stop_music(0.3)
	# 3) Drop dialogs/cutscenes WITHOUT resuming the gameplay coroutines
	#    (abort() would resume them and they would open the next lines over the title).
	Dialog.hard_reset()
	if Cutscene.is_playing:
		Cutscene.close()
	Atmosphere.set_pulse(0.0)
	Atmosphere.reset_mood(0.05)
	Atmosphere.fade_in(0.05)
	GameState.reset()
	var err := get_tree().change_scene_to_file("res://scenes/title.tscn")
	if err != OK:
		push_error("PauseMenu: title scene change failed (%d)" % err)
	# 4) After the old scene is gone, make sure nothing re-opened a dialog.
	await get_tree().process_frame
	await get_tree().process_frame
	Dialog.hard_reset()
	if Cutscene.is_playing:
		Cutscene.close()
	get_tree().paused = false
	_returning = false


func _focus_buttons() -> Array[Control]:
	var out: Array[Control] = []
	for c in [_sliders.get(&"Music"), _sliders.get(&"SFX"), _sliders.get(&"Ambience"), _fullscreen_btn, _resume_btn, _title_return_btn]:
		if c != null and (c as Control).visible:
			out.append(c)
	return out


func _step_focus(dir: int) -> void:
	var list := _focus_buttons()
	if list.is_empty():
		return
	var cur := get_viewport().gui_get_focus_owner()
	var idx := list.find(cur)
	idx = 0 if idx < 0 else posmod(idx + dir, list.size())
	list[idx].grab_focus()
	Audio.play_sfx("ui_select", -14.0)


func _in_title() -> bool:
	var cur := get_tree().current_scene
	return cur != null and cur.name == "Title"


func _unhandled_input(event: InputEvent) -> void:
	if is_open and not event.is_action_pressed("pause"):
		# Keyboard/WASD navigation + E/Space/Enter activation inside the menu.
		if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
			get_viewport().set_input_as_handled()
			_step_focus(-1)
			return
		if event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
			get_viewport().set_input_as_handled()
			_step_focus(1)
			return
		var focus := get_viewport().gui_get_focus_owner()
		if focus is HSlider and (event.is_action_pressed("move_left") or event.is_action_pressed("move_right")):
			get_viewport().set_input_as_handled()
			var sl := focus as HSlider
			sl.value += sl.step * (-1.0 if event.is_action_pressed("move_left") else 1.0)
			return
		if (event.is_action_pressed("interact") or event.is_action_pressed("skip_dialog") or event.is_action_pressed("ui_accept")) and not event.is_echo():
			get_viewport().set_input_as_handled()
			if focus is Button and (focus as Button).visible:
				(focus as Button).pressed.emit()
			return
	if event.is_action_pressed("pause") and not event.is_echo():
		if is_open:
			get_viewport().set_input_as_handled()
			close()
		elif not _in_title():
			get_viewport().set_input_as_handled()
			open_pause()
