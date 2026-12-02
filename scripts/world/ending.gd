extends Node
## Pure choreographed in-engine endings (NO placeholder cutscene still images!).
##   heaven (yellow > black): glow white -> wings unfold -> wisps blow upward -> warm cloud ascent -> quote
##   hell   (black > yellow): black wisps weave into rope -> tightens -> crimson abyss descent -> quote
##   void   (equal):          world gently extinguishes -> tiny silhouette in infinite dark -> quote
## Followed by: "Onun bir adı yoktu." + 10s #000000 mirror epilogue -> real team credits -> [R] / [M].

signal finished(kind: StringName)

const UI := preload("res://scripts/ui/ui_theme.gd")
const WINGS_TEX := preload("res://assets/player/wings.png")
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")
const BREEZE_TEX := preload("res://assets/fx/breeze_particle.png")
const SMOKE_TEX := preload("res://assets/fx/smoke_particle.png")
const ROPE_TEX := preload("res://assets/fx/rope.png")
const Strip := preload("res://scripts/util/sprite_strip.gd")
const CreditsScript := preload("res://scripts/ui/credits.gd")
const WINGS_OPEN_PATH := "res://assets/player/wings_open.png"
const WINGS_OPEN_FRAME := Vector2(768, 512)
const MUSIC := {&"heaven": "heaven", &"hell": "hell", &"void": "emptiness"}

const QUOTES := {
	&"heaven": "Önemli olan günahların değil; onlardan vazgeçip doğru yolu bulabilmektir.",
	&"hell": "Vazgeçmediğin her günah, seni aşağı çeken bir düğüm oldu.",
	&"void": "Ne yükselecek kadar hafif, ne düşecek kadar ağır...",
}
const RESTART_TEXT := "[R] Yeniden Başla   ·   [M] Ana Menü"
const EPILOGUE_TEXT := "Onun bir adı yoktu."
## v3.6: second card, same typography + fade, right after the first one.
const EPILOGUE_TEXT_2 := "Çünkü o, hepimizin içindeki iyiyi ve kötüyü simgeliyordu."
const EPILOGUE_CARDS := [EPILOGUE_TEXT, EPILOGUE_TEXT_2]
var epilogue_cards_shown: PackedStringArray = []
var epilogue_line := ""
const ROPE_BOTTOM_Y := 1600.0

var kind: StringName = &""
var is_playing := false
var can_restart := false
var epilogue_seconds := 10.0
var epilogue_shown := false

var main: Node2D
var player: Node2D

var _layer: CanvasLayer
var _overlay: ColorRect
var _light: TextureRect
var _clouds: Control
var _quote: Label
var _restart: Label
var _rope: Line2D
var _rope_smoke: CPUParticles2D
var _rope_slack := 140.0
var _top: CanvasLayer
var _epilogue_layer: CanvasLayer
var _epilogue_bg: ColorRect
var credits_enabled := true


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 8
	add_child(_layer)

	_light = TextureRect.new()
	_light.texture = GLOW_TEX
	_light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_light.stretch_mode = TextureRect.STRETCH_SCALE
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.modulate = Color(1, 1, 1, 0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_layer.add_child(_light)

	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.color = Color(1, 1, 1, 0)
	_layer.add_child(_overlay)

	_clouds = Control.new()
	_clouds.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clouds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clouds.modulate.a = 0.0
	_layer.add_child(_clouds)

	_top = CanvasLayer.new()
	_top.layer = 16
	add_child(_top)

	_quote = _make_label(44, true)
	_quote.offset_top = -140.0
	_quote.offset_bottom = 60.0
	_quote.add_theme_constant_override("outline_size", 8)
	_quote.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	_top.add_child(_quote)

	_restart = _make_label(26, false)
	_restart.offset_top = 140.0
	_restart.offset_bottom = 190.0
	_restart.text = RESTART_TEXT
	_top.add_child(_restart)


func _make_label(size: int, serif_it: bool) -> Label:
	var l := Label.new()
	l.anchor_left = 0.5
	l.anchor_right = 0.5
	l.anchor_top = 0.5
	l.anchor_bottom = 0.5
	l.offset_left = -740.0
	l.offset_right = 740.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UI.serif_italic() if serif_it else UI.sans_semibold())
	l.add_theme_font_size_override("font_size", size)
	l.modulate = Color(1, 1, 1, 0)
	l.visible = false
	return l


func quote_text() -> String:
	return _quote.text


func restart_visible() -> bool:
	return can_restart and _restart.visible


func play(forced_kind: StringName = &"") -> void:
	if is_playing:
		return
	is_playing = true
	kind = forced_kind if forced_kind != &"" else GameState.get_ending()
	print("ENDING: %s (yellow=%d black=%d)" % [kind, GameState.yellow_count, GameState.black_count])
	get_tree().call_group("ghost_spawner", "clear_all")
	player.lock()
	player.cutscene = true
	Audio.set_music_muffled(false, 0.4)
	Audio.play_music(MUSIC.get(kind, "emptiness"), 2.0)
	await _wait(0.6)
	match kind:
		&"heaven":
			await _heaven()
		&"hell":
			await _hell()
		_:
			await _void()
	await _show_quote(QUOTES.get(kind, QUOTES[&"void"]))
	await _wait(3.0)
	await _play_epilogue()
	if credits_enabled:
		var credits: CanvasLayer = CreditsScript.new()
		credits.start_black = true
		add_child(credits)
		_quote.modulate.a = 0.0
		_clear_epilogue()
		Audio.play_music("credits", 2.0)
		await credits.roll()
		credits.queue_free()
		_quote.modulate.a = 1.0
	else:
		await _fade_out_epilogue()
	_show_restart()
	finished.emit(kind)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _trail() -> Node:
	return get_tree().get_first_node_in_group("wisp_trail")


# ---------------------------------------------------------------- heaven
func _heaven() -> void:
	var sprite: CanvasItem = player.get_node("Sprite")
	var halo := Sprite2D.new()
	halo.texture = GLOW_TEX
	halo.position = Vector2(0, -80)
	halo.scale = Vector2.ZERO
	halo.z_index = -1
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = add
	player.add_child(halo)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(sprite, "modulate", Color(2.6, 2.5, 2.2), 1.2)
	tw.tween_property(halo, "scale", Vector2(2.4, 2.4), 1.2)
	await tw.finished

	_overlay.color = Color(1.0, 0.98, 0.92, 0.0)
	tw = create_tween()
	tw.tween_property(_overlay, "color:a", 1.0, 0.85)
	await tw.finished

	var wings: Node2D
	var wings_scale := Vector2.ONE
	if Strip.load_tex(WINGS_OPEN_PATH):
		var ws := Strip.make_sprite(WINGS_OPEN_PATH, WINGS_OPEN_FRAME, 5.0, false, 0.42)
		ws.offset = Vector2.ZERO
		wings_scale = ws.scale
		wings = ws
	else:
		var w2 := Sprite2D.new()
		w2.texture = WINGS_TEX
		wings = w2
	wings.name = "Wings"
	wings.position = Vector2(0, -96)
	wings.scale = wings_scale * Vector2(0.15, 0.45)
	wings.z_index = -1
	player.add_child(wings)
	await _wait(0.45)

	tw = create_tween().set_parallel(true)
	tw.tween_property(_overlay, "color:a", 0.0, 1.3)
	tw.tween_property(sprite, "modulate", Color(1.2, 1.2, 1.1), 1.3)
	tw.tween_property(halo, "scale", Vector2(1.4, 1.4), 1.3)
	tw.tween_property(halo, "modulate:a", 0.55, 1.3)
	tw.tween_property(wings, "scale", wings_scale, 1.1).set_delay(0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished

	var yellows: Array[Node2D] = []
	var trail := _trail()
	if trail:
		yellows = trail.get_wisps(true)
	tw = create_tween().set_parallel(true)
	for i in yellows.size():
		var w := yellows[i]
		w.follow_target = null
		var slot := player.global_position + Vector2((i - (yellows.size() - 1) / 2.0) * 46.0, 26.0)
		tw.tween_property(w, "global_position", slot, 1.0).set_trans(Tween.TRANS_SINE)
	if yellows.is_empty():
		tw.tween_interval(0.5)
	await tw.finished
	for w in yellows:
		w.reparent(player)

	var updraft := _make_updraft()
	player.add_child(updraft)
	updraft.emitting = true
	await _wait(0.9)

	_light.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_light.offset_left = -960.0
	_light.offset_right = 960.0
	_light.offset_top = -650.0
	_light.offset_bottom = 560.0
	_light.modulate = Color(1.0, 0.88, 0.60, 0.0)
	_populate_heaven_backdrop()

	tw = create_tween().set_parallel(true)
	tw.tween_property(_light, "modulate:a", 1.0, 2.4)
	tw.tween_property(player, "global_position:y", player.global_position.y - 1450.0, 3.4) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished

	_overlay.color = Color(0.98, 0.94, 0.84, 0.0)
	tw = create_tween().set_parallel(true)
	tw.tween_property(_overlay, "color:a", 1.0, 1.4)
	tw.tween_property(_clouds, "modulate:a", 0.9, 1.6)
	await tw.finished
	_quote.add_theme_color_override("font_color", Color(0.24, 0.18, 0.12))
	_restart.add_theme_color_override("font_color", Color(0.30, 0.23, 0.16))


func _populate_heaven_backdrop() -> void:
	for pos in [Vector2(280, 780), Vector2(960, 860), Vector2(1620, 740), Vector2(600, 260), Vector2(1380, 300)]:
		var c := TextureRect.new()
		c.texture = GLOW_TEX
		c.position = pos - Vector2(360, 180)
		c.size = Vector2(720, 360)
		c.modulate = Color(1.0, 0.92, 0.72, 0.35)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_clouds.add_child(c)


func _make_updraft() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = BREEZE_TEX
	p.amount = 75
	p.lifetime = 1.3
	p.position = Vector2(0, 30)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(90, 8)
	p.direction = Vector2.UP
	p.spread = 18.0
	p.gravity = Vector2(0, -160)
	p.initial_velocity_min = 220.0
	p.initial_velocity_max = 380.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	p.color = Color(1, 0.85, 0.45, 0.9)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add
	return p


# ---------------------------------------------------------------- hell
func _hell() -> void:
	_light.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_light.offset_left = -1100.0
	_light.offset_right = 1100.0
	_light.offset_top = -420.0
	_light.offset_bottom = 520.0
	_light.modulate = Color(0.85, 0.14, 0.08, 0.0)
	create_tween().tween_property(_light, "modulate:a", 0.85, 2.0)

	_rope = Line2D.new()
	_rope.texture = ROPE_TEX
	_rope.texture_mode = Line2D.LINE_TEXTURE_TILE
	_rope.width = 0.0
	_rope.default_color = Color(0.35, 0.22, 0.4)
	_rope.z_index = 3
	_rope.joint_mode = Line2D.LINE_JOINT_ROUND
	main.add_child(_rope)

	_rope_smoke = CPUParticles2D.new()
	_rope_smoke.texture = SMOKE_TEX
	_rope_smoke.amount = 60
	_rope_smoke.lifetime = 1.6
	_rope_smoke.local_coords = false
	_rope_smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rope_smoke.emission_rect_extents = Vector2(14, 650)
	_rope_smoke.gravity = Vector2(0, -30)
	_rope_smoke.initial_velocity_min = 5.0
	_rope_smoke.initial_velocity_max = 25.0
	_rope_smoke.spread = 180.0
	_rope_smoke.scale_amount_min = 1.0
	_rope_smoke.scale_amount_max = 2.4
	_rope_smoke.color = Color(0.1, 0.05, 0.12, 0.7)
	_rope_smoke.z_index = 3
	main.add_child(_rope_smoke)
	_update_rope()

	var blacks: Array[Node2D] = []
	var trail := _trail()
	if trail:
		blacks = trail.get_wisps(false)
	var tw := create_tween().set_parallel(true)
	for i in blacks.size():
		var w := blacks[i]
		w.follow_target = null
		var t := float(i + 1) / float(blacks.size() + 1)
		tw.tween_property(w, "global_position", _rope_point(t), 1.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_rope, "width", 18.0, 1.2)
	await tw.finished

	_rope_smoke.emitting = true
	tw = create_tween().set_parallel(true)
	for w in blacks:
		tw.tween_property(w, "modulate:a", 0.0, 0.8)
	tw.tween_interval(0.4)
	await tw.finished

	tw = create_tween()
	tw.tween_property(self, "_rope_slack", 0.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tw.finished
	await _shake(player.get_node("Sprite"), 0.35)

	tw = create_tween()
	tw.tween_property(player, "global_position:y", player.global_position.y + 1300.0, 2.2) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished

	_overlay.color = Color(0.06, 0.015, 0.03, 0.0)
	tw = create_tween()
	tw.tween_property(_overlay, "color:a", 1.0, 1.5)
	await tw.finished
	_quote.add_theme_color_override("font_color", Color(0.95, 0.74, 0.68))
	_restart.add_theme_color_override("font_color", Color(0.86, 0.72, 0.68))


func _rope_point(t: float) -> Vector2:
	var top := player.global_position + Vector2(0, -60)
	var bottom := Vector2(player.global_position.x + 30.0, ROPE_BOTTOM_Y)
	var p := top.lerp(bottom, t)
	p.x += sin(t * PI) * _rope_slack + sin(t * 9.0 + Time.get_ticks_msec() * 0.004) * _rope_slack * 0.12
	return p


func _update_rope() -> void:
	if _rope == null or player == null:
		return
	var pts := PackedVector2Array()
	for i in 25:
		pts.append(_rope_point(i / 24.0))
	_rope.points = pts
	if _rope_smoke:
		_rope_smoke.global_position = _rope_point(0.5)


func _process(_delta: float) -> void:
	if _rope:
		_update_rope()


func _shake(node: Node2D, seconds: float) -> void:
	var base := node.position
	var tw := create_tween()
	var steps := 7
	for i in steps:
		tw.tween_property(node, "position", base + Vector2(randf_range(-6, 6), randf_range(-4, 4)), seconds / steps)
	tw.tween_property(node, "position", base, 0.05)
	await tw.finished


# ---------------------------------------------------------------- void
func _void() -> void:
	var fades: Array[CanvasItem] = []
	for path in ["Breeze", "WispTrail", "Background", "Memories", "Entities/Archangel", "CorridorEchoes", "MirrorPool"]:
		var n := main.get_node_or_null(path)
		if n is CanvasItem:
			fades.append(n)
	var tw := create_tween().set_parallel(true)
	for n in fades:
		tw.tween_property(n, "modulate:a", 0.0, 2.5)
	await tw.finished
	await _wait(1.1)

	var sprite: CanvasItem = player.get_node("Sprite")
	tw = create_tween().set_parallel(true)
	tw.tween_property(player, "scale", Vector2(0.06, 0.06), 4.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(sprite, "modulate", Color(0.8, 0.82, 0.9, 0.82), 4.2)
	await tw.finished
	await _wait(0.8)
	_quote.add_theme_color_override("font_color", Color(0.84, 0.84, 0.88))
	_restart.add_theme_color_override("font_color", Color(0.74, 0.74, 0.80))


# ---------------------------------------------------------------- epilogue + quote + restart
func _play_epilogue() -> void:
	_epilogue_layer = CanvasLayer.new()
	_epilogue_layer.name = "EpilogueLayer"
	_epilogue_layer.layer = 22
	add_child(_epilogue_layer)
	_epilogue_bg = ColorRect.new()
	_epilogue_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_epilogue_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_epilogue_bg.color = Color(0.0, 0.0, 0.0, 0.0)
	_epilogue_layer.add_child(_epilogue_bg)
	Audio.stop_music(1.2)
	Audio.stop_ambience(1.2)
	var tw := create_tween()
	tw.tween_property(_epilogue_bg, "color:a", 1.0, 1.2)
	await tw.finished

	for card_text in EPILOGUE_CARDS:
		var lbl := Label.new()
		lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = card_text
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_override("font", UI.serif_italic())
		lbl.add_theme_font_size_override("font_size", 32)
		lbl.add_theme_color_override("font_color", Color(0.84, 0.84, 0.86))
		lbl.modulate.a = 0.0
		_epilogue_layer.add_child(lbl)
		epilogue_line = card_text
		epilogue_cards_shown.append(card_text)
		tw = create_tween()
		tw.tween_property(lbl, "modulate:a", 1.0, 1.0)
		await tw.finished
		await _wait(2.2)
		tw = create_tween()
		tw.tween_property(lbl, "modulate:a", 0.0, 1.0)
		await tw.finished
		lbl.queue_free()
	epilogue_line = ""
	epilogue_shown = true
	if epilogue_seconds > 0.0:
		await _wait(epilogue_seconds)


func _fade_out_epilogue() -> void:
	if _epilogue_bg and is_instance_valid(_epilogue_bg):
		var tw := create_tween()
		tw.tween_property(_epilogue_bg, "color:a", 0.0, 0.8)
		await tw.finished
	_clear_epilogue()


func _clear_epilogue() -> void:
	if _epilogue_layer and is_instance_valid(_epilogue_layer):
		if _epilogue_layer.get_parent():
			_epilogue_layer.get_parent().remove_child(_epilogue_layer)
		_epilogue_layer.queue_free()
	_epilogue_layer = null
	_epilogue_bg = null


func _show_quote(text: String) -> void:
	_quote.text = text
	_quote.visible = true
	var tw := create_tween()
	tw.tween_property(_quote, "modulate:a", 1.0, 2.0)
	await tw.finished


func _show_restart() -> void:
	_restart.visible = true
	can_restart = true
	var tw := create_tween()
	tw.tween_property(_restart, "modulate:a", 0.82, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not can_restart or event.is_echo():
		return
	if event.is_action_pressed("restart"):
		get_viewport().set_input_as_handled()
		restart()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		_to_title()


func restart() -> void:
	can_restart = false
	_clear_epilogue()
	Audio.stop_music(0.4)
	Audio.stop_ambience(0.4)
	GameState.reset()
	get_tree().reload_current_scene()


func _to_title() -> void:
	can_restart = false
	_clear_epilogue()
	Audio.stop_music(0.4)
	Audio.stop_ambience(0.4)
	GameState.reset()
	get_tree().change_scene_to_file("res://scenes/title.tscn")
