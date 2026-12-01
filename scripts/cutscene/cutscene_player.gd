extends CanvasLayer
## Storybook cutscene player (autoload "Cutscene", layer 15). Data: res://data/cutscenes.gd.
##   await Cutscene.play(&"cat_intro")                      # panels + captions, Space advances
##   await Cutscene.play(&"cat_redeem", data.redeem_lines)  # extra captions on the last panel
##   await Cutscene.show_still(&"end_heaven")               # one panel stays open (endings)
##   Cutscene.close()
## Features: full-screen panels with Ken Burns pan/zoom, crossfade, cinematic letterbox,
## particle layer (dust/rain/spark/snow/embers), caption overlay with speaker tags and
## [EKRAN] big text. Captions auto-advance after a reading time; Space skips ahead.
## Missing panel image -> dark gradient + title (never crashes on missing art).

signal finished(key: StringName)

const Cutscenes := preload("res://data/cutscenes.gd")
const Strip := preload("res://scripts/util/sprite_strip.gd")
const DOT_TEX := preload("res://assets/fx/breeze_particle.png")
const SMOKE_TEX := preload("res://assets/fx/smoke_particle.png")

const SCREEN := Vector2(1920, 1080)
const BAR_H := 120.0
const FADE := 0.7
const INPUT_GRACE := 0.25
const GOLD := Color(1.0, 0.85, 0.45)

var is_playing := false
## Seconds per caption = clamp(BASE + chars * PER_CHAR, MIN, MAX).
var read_base := 2.4
var read_per_char := 0.05

var _root: Control
var _black: ColorRect
var _panel_a: TextureRect
var _panel_b: TextureRect
var _title: Label
var _bar_top: ColorRect
var _bar_bottom: ColorRect
var _particles: CPUParticles2D
var _caption: RichTextLabel
var _big: Label
var _hint: Label
var _front: TextureRect
var _kb_tween: Tween
var _advance_requested := false
var _accept_input := false
var _grace := 0.0
var _rain_tex: Texture2D
var _key: StringName = &""


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_set_visible(false)


# ------------------------------------------------------------------ public API
## Plays a panel sequence. Returns when the last caption/panel is done and the layer faded out
## (unless keep_open). extra_lines are appended to the last panel's captions.
func play(key: StringName, extra_lines: PackedStringArray = PackedStringArray(), keep_open: bool = false) -> void:
	var panels: Array = Cutscenes.get_panels(key)
	if panels.is_empty() and extra_lines.is_empty():
		push_warning("Cutscene '%s' has no panels" % key)
		return
	if is_playing:
		await finished
	is_playing = true
	_key = key
	_set_visible(true)
	await _open()
	for i in panels.size():
		var panel: Dictionary = panels[i]
		var lines: Array = Array(panel.get("lines", [])).duplicate()
		if i == panels.size() - 1:
			lines.append_array(Array(extra_lines))
		await _show_panel(panel, i == 0)
		await _play_captions(lines, panel)
	if panels.is_empty():  # only lines: keep the black backdrop
		await _play_captions(Array(extra_lines), {})
	if not keep_open:
		await close()
	is_playing = false
	finished.emit(key)


## Shows the first panel of `key` and leaves it open (no captions). Returns after fade-in.
func show_still(key: StringName) -> void:
	var panels: Array = Cutscenes.get_panels(key)
	_set_visible(true)
	_key = key
	await _open(false)
	if not panels.is_empty():
		await _show_panel(panels[0], true)


func close() -> void:
	_accept_input = false
	_caption.text = ""
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_root, "modulate:a", 0.0, FADE)
	tw.tween_property(_bar_top, "position:y", -BAR_H, FADE)
	tw.tween_property(_bar_bottom, "position:y", SCREEN.y, FADE)
	await tw.finished
	_particles.emitting = false
	if _kb_tween:
		_kb_tween.kill()
	_set_visible(false)


## Space / test hook: next caption (or next panel when none left).
func advance() -> void:
	if is_playing and _accept_input and _grace <= 0.0:
		_advance_requested = true


func panel_image_exists(key: StringName) -> bool:
	for p in Cutscenes.get_panels(key):
		if Strip.load_tex(p.get("img", "")) == null:
			return false
	return true


# ------------------------------------------------------------------ build
func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_black = _rect(Color.BLACK)
	_root.add_child(_black)
	_panel_a = _make_panel_rect()
	_panel_b = _make_panel_rect()
	_root.add_child(_panel_a)
	_root.add_child(_panel_b)
	_front = _panel_b
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 64)
	_title.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7, 0.55))
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_title)
	_particles = CPUParticles2D.new()
	_particles.emitting = false
	_particles.position = SCREEN * 0.5
	_root.add_child(_particles)
	_big = Label.new()
	_big.set_anchors_preset(Control.PRESET_FULL_RECT)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_big.add_theme_font_size_override("font_size", 150)
	_big.add_theme_constant_override("outline_size", 18)
	_big.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_big.modulate.a = 0.0
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_big)
	# letterbox bars live outside _root so they slide independently
	_bar_top = ColorRect.new()
	_bar_top.color = Color.BLACK
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_top.size = Vector2(SCREEN.x, BAR_H)
	_bar_top.position = Vector2(0, -BAR_H)
	add_child(_bar_top)
	_bar_bottom = ColorRect.new()
	_bar_bottom.color = Color.BLACK
	_bar_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_bottom.size = Vector2(SCREEN.x, BAR_H + 60.0)
	_bar_bottom.position = Vector2(0, SCREEN.y)
	add_child(_bar_bottom)
	_caption = RichTextLabel.new()
	_caption.bbcode_enabled = true
	_caption.fit_content = true
	_caption.scroll_active = false
	_caption.position = Vector2(220, SCREEN.y - BAR_H - 70)
	_caption.size = Vector2(SCREEN.x - 440, 170)
	_caption.add_theme_font_size_override("normal_font_size", 36)
	_caption.add_theme_constant_override("outline_size", 8)
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	_hint = Label.new()
	_hint.text = "[SPACE]"
	_hint.position = Vector2(SCREEN.x - 200, SCREEN.y - 64)
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	add_child(_hint)
	var img := Image.create(3, 28, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.85, 1.0, 0.55))
	_rain_tex = ImageTexture.create_from_image(img)


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _make_panel_rect() -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.size = SCREEN
	t.pivot_offset = SCREEN * 0.5
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate.a = 0.0
	return t


func _set_visible(v: bool) -> void:
	visible = v


# ------------------------------------------------------------------ flow
func _open(letterbox: bool = true) -> void:
	_root.modulate.a = 0.0
	_panel_a.modulate.a = 0.0
	_panel_b.modulate.a = 0.0
	_title.text = ""
	_big.modulate.a = 0.0
	_caption.text = ""
	_hint.visible = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_root, "modulate:a", 1.0, FADE * 0.6)
	if letterbox:
		tw.tween_property(_bar_top, "position:y", 0.0, FADE)
		tw.tween_property(_bar_bottom, "position:y", SCREEN.y - BAR_H, FADE)
	await tw.finished


func _show_panel(panel: Dictionary, first: bool) -> void:
	var back := _front
	_front = _panel_a if _front == _panel_b else _panel_b
	_root.move_child(_front, _root.get_child_count() - 1)
	_root.move_child(_title, _root.get_child_count() - 1)
	_root.move_child(_particles, _root.get_child_count() - 1)
	_root.move_child(_big, _root.get_child_count() - 1)
	var tex := Strip.load_tex(panel.get("img", ""))
	_title.text = ""
	if tex == null:
		_front.texture = _fallback_texture(panel)
		_title.text = String(panel.get("title", ""))
	else:
		_front.texture = tex
	# Ken Burns
	var zoom: Array = panel.get("zoom", [1.0, 1.08])
	var pan: Vector2 = panel.get("pan", Vector2(-30, -10))
	_front.scale = Vector2.ONE * float(zoom[0])
	_front.position = -pan * 0.5
	if _kb_tween:
		_kb_tween.kill()
	_kb_tween = create_tween().set_parallel(true)
	var dur := _estimate(panel) + 2.0
	_kb_tween.tween_property(_front, "scale", Vector2.ONE * float(zoom[1]), dur).set_trans(Tween.TRANS_SINE)
	_kb_tween.tween_property(_front, "position", pan * 0.5, dur).set_trans(Tween.TRANS_SINE)
	_set_fx(String(panel.get("fx", "none")))
	if panel.has("sfx"):
		Audio.play_sfx(panel["sfx"])
	if panel.has("music"):
		Audio.play_music(panel["music"])
	if not first:
		Audio.play_sfx("paper_flutter", -8.0)
	# crossfade
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_front, "modulate:a", 1.0, FADE)
	tw.tween_property(back, "modulate:a", 0.0, FADE)
	await tw.finished


func _estimate(panel: Dictionary) -> float:
	var total := 0.0
	for l in panel.get("lines", []):
		total += _read_time(String(l))
	return maxf(total, float(panel.get("hold", 3.2)))


func _read_time(line: String) -> float:
	return clampf(read_base + line.length() * read_per_char, 2.6, 8.0)


func _play_captions(lines: Array, panel: Dictionary) -> void:
	_accept_input = true
	_hint.visible = true
	if lines.is_empty():
		await _wait_or_advance(float(panel.get("hold", 3.2)))
	for raw in lines:
		var line := String(raw)
		if line.begins_with("[EFEKT]") or line.begins_with("[HUZME]"):
			continue  # world-side tags, handled by memory.gd
		if line.begins_with("[EKRAN]"):
			_caption.text = ""
			await _show_big(line.substr(7).strip_edges(), panel.get("big_color", Color(0.95, 0.92, 0.88)))
			continue
		_caption.text = _format(line)
		_caption.modulate.a = 0.0
		create_tween().tween_property(_caption, "modulate:a", 1.0, 0.25)
		await _wait_or_advance(_read_time(line))
	_caption.text = ""
	_hint.visible = false
	_accept_input = false


func _show_big(text: String, color: Color) -> void:
	_big.text = text
	_big.add_theme_color_override("font_color", color)
	Audio.play_sfx("black_wisp")
	var tw := create_tween()
	_big.scale = Vector2.ONE * 1.15
	_big.pivot_offset = SCREEN * 0.5
	tw.set_parallel(true)
	tw.tween_property(_big, "modulate:a", 1.0, 0.35)
	tw.tween_property(_big, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	await _wait_or_advance(3.0)
	tw = create_tween()
	tw.tween_property(_big, "modulate:a", 0.0, 0.5)
	await tw.finished


func _wait_or_advance(seconds: float) -> void:
	_advance_requested = false
	_grace = INPUT_GRACE
	var t := 0.0
	while t < seconds and not _advance_requested:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		_grace = maxf(0.0, _grace - dt)
	_advance_requested = false


## "[Konuşan] metin" -> gold speaker name + text.
func _format(line: String) -> String:
	if line.begins_with("["):
		var close_i := line.find("]")
		if close_i > 0:
			var who := line.substr(1, close_i - 1)
			var text := line.substr(close_i + 1).strip_edges()
			return "[center][color=#%s]%s[/color]\n%s[/center]" % [GOLD.to_html(false), who, text]
	return "[center][i]%s[/i][/center]" % line


func _unhandled_input(event: InputEvent) -> void:
	if is_playing and _accept_input and event.is_action_pressed("skip_dialog") and not event.is_echo():
		get_viewport().set_input_as_handled()
		advance()


# ------------------------------------------------------------------ helpers
func _fallback_texture(panel: Dictionary) -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.03, 0.05))
	g.set_color(1, Color(0.16, 0.12, 0.2))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 64
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	return gt


func _set_fx(kind: String) -> void:
	var p := _particles
	p.emitting = false
	p.material = null
	p.color_ramp = null
	p.position = SCREEN * 0.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = SCREEN * 0.5
	p.spread = 20.0
	p.gravity = Vector2.ZERO
	p.angle_min = 0.0
	p.angle_max = 0.0
	p.particle_flag_align_y = false
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	match kind:
		"dust":
			p.texture = DOT_TEX
			p.amount = 70
			p.lifetime = 8.0
			p.direction = Vector2(1, -0.3)
			p.spread = 60.0
			p.initial_velocity_min = 6.0
			p.initial_velocity_max = 22.0
			p.scale_amount_min = 0.15
			p.scale_amount_max = 0.45
			p.color = Color(1, 0.92, 0.75, 0.5)
		"rain":
			p.texture = _rain_tex
			p.amount = 260
			p.lifetime = 0.9
			p.position = Vector2(SCREEN.x * 0.5, -40)
			p.emission_rect_extents = Vector2(SCREEN.x * 0.65, 10)
			p.direction = Vector2(-0.25, 1)
			p.spread = 2.0
			p.initial_velocity_min = 1300.0
			p.initial_velocity_max = 1700.0
			p.particle_flag_align_y = true
			p.scale_amount_min = 0.6
			p.scale_amount_max = 1.2
			p.color = Color(0.75, 0.82, 1.0, 0.45)
		"spark":
			p.texture = DOT_TEX
			p.amount = 90
			p.lifetime = 3.5
			p.position = Vector2(SCREEN.x * 0.5, SCREEN.y + 20)
			p.emission_rect_extents = Vector2(SCREEN.x * 0.5, 20)
			p.direction = Vector2.UP
			p.spread = 25.0
			p.initial_velocity_min = 120.0
			p.initial_velocity_max = 320.0
			p.scale_amount_min = 0.2
			p.scale_amount_max = 0.6
			p.color = Color(1, 0.8, 0.35, 0.9)
			var add := CanvasItemMaterial.new()
			add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			p.material = add
		"snow":
			p.texture = DOT_TEX
			p.amount = 120
			p.lifetime = 9.0
			p.position = Vector2(SCREEN.x * 0.5, -20)
			p.emission_rect_extents = Vector2(SCREEN.x * 0.6, 10)
			p.direction = Vector2(0.2, 1)
			p.spread = 25.0
			p.initial_velocity_min = 60.0
			p.initial_velocity_max = 140.0
			p.scale_amount_min = 0.2
			p.scale_amount_max = 0.55
			p.color = Color(1, 1, 1, 0.7)
		"embers":
			p.texture = SMOKE_TEX
			p.amount = 50
			p.lifetime = 5.0
			p.position = Vector2(SCREEN.x * 0.5, SCREEN.y + 30)
			p.emission_rect_extents = Vector2(SCREEN.x * 0.5, 20)
			p.direction = Vector2.UP
			p.spread = 30.0
			p.initial_velocity_min = 40.0
			p.initial_velocity_max = 130.0
			p.scale_amount_min = 1.5
			p.scale_amount_max = 4.0
			p.color = Color(0.12, 0.04, 0.08, 0.75)
		_:
			return
	p.color_ramp = fade
	p.preprocess = p.lifetime * 0.5
	p.emitting = true
