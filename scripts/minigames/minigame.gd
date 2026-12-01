extends Node2D
## Base for the redeem mini-games. Added as a child of the memory room.
## Styled with UITheme ink pill & progress bar + floating serif subtitle helper.

signal done

const Strip := preload("res://scripts/util/sprite_strip.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")
const REACH := 110.0

var player: Node2D
var memory: Node2D
var finished := false
var hud: CanvasLayer
var hint: Label
var bar: ProgressBar

var _pill: PanelContainer
var _sub_label: Label
var _sub_tween: Tween


func run(p: Node2D, m: Node2D) -> void:
	player = p
	memory = m
	_build_hud()
	_setup()
	await done


func finish() -> void:
	if finished:
		return
	finished = true
	set_process(false)
	var tw := create_tween()
	tw.tween_property(_pill, "modulate:a", 0.0, 0.35)
	await tw.finished
	hud.queue_free()
	done.emit()


func set_hint(text: String) -> void:
	if hint:
		hint.text = text


func sub_note(text: String, duration: float = 2.8) -> void:
	if _sub_label == null:
		return
	if _sub_tween:
		_sub_tween.kill()
	_sub_label.text = text
	_sub_label.modulate.a = 0.0
	_sub_label.visible = true
	_sub_tween = create_tween()
	_sub_tween.tween_property(_sub_label, "modulate:a", 1.0, 0.35)
	_sub_tween.tween_interval(duration)
	_sub_tween.tween_property(_sub_label, "modulate:a", 0.0, 0.45)
	_sub_tween.tween_callback(func(): _sub_label.visible = false)


func player_local() -> Vector2:
	return to_local(player.global_position)


func near(local_pos: Vector2, reach: float = REACH) -> bool:
	return player_local().distance_to(local_pos) <= reach


func _process(delta: float) -> void:
	if not finished and player:
		_tick(delta)


func _unhandled_input(event: InputEvent) -> void:
	if finished or player == null:
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_on_interact()


func _setup() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _on_interact() -> void:
	pass


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 6
	add_child(hud)

	_pill = PanelContainer.new()
	_pill.anchor_left = 0.5
	_pill.anchor_right = 0.5
	_pill.offset_left = -430.0
	_pill.offset_top = 38.0
	_pill.offset_right = 430.0
	_pill.offset_bottom = 148.0
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_theme_stylebox_override("panel", UI.make_ink_box(
		Color(0.055, 0.05, 0.085, 0.90), UI.GOLD_SOFT, 1, 14, 24, 14))
	hud.add_child(_pill)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.add_child(box)

	hint = Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_override("font", UI.serif())
	hint.add_theme_font_size_override("font_size", 28)
	hint.add_theme_color_override("font_color", UI.GOLD_BRIGHT)
	box.add_child(hint)

	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(780, 14)
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.visible = false
	box.add_child(bar)

	_sub_label = Label.new()
	_sub_label.anchor_left = 0.5
	_sub_label.anchor_right = 0.5
	_sub_label.anchor_top = 1.0
	_sub_label.anchor_bottom = 1.0
	_sub_label.offset_left = -540.0
	_sub_label.offset_top = -170.0
	_sub_label.offset_right = 540.0
	_sub_label.offset_bottom = -90.0
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_label.add_theme_font_override("font", UI.serif_italic())
	_sub_label.add_theme_font_size_override("font_size", 32)
	_sub_label.add_theme_constant_override("outline_size", 8)
	_sub_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.88))
	_sub_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.78))
	_sub_label.visible = false
	hud.add_child(_sub_label)


func make_glow(pos: Vector2, color: Color, size: float = 1.0) -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = GLOW_TEX
	g.position = pos
	g.scale = Vector2.ONE * size
	g.modulate = color
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = mat
	g.z_index = 1
	add_child(g)
	var tw := g.create_tween().set_loops()
	tw.tween_property(g, "modulate:a", color.a * 0.4, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(g, "modulate:a", color.a, 0.8).set_trans(Tween.TRANS_SINE)
	return g


func make_sprite(path: String, frame: Vector2, pos: Vector2, scale_mult: float = 0.5,
		fps: float = 5.0, indices: Array = []) -> AnimatedSprite2D:
	var s := Strip.make_sprite(path, frame, fps, true, scale_mult, indices)
	s.position = pos
	s.z_index = 2
	add_child(s)
	return s


func pop_text(text: String, local_pos: Vector2, color: Color = Color(1, 1, 1, 0.9)) -> void:
	var l := Label.new()
	l.text = text
	l.position = local_pos + Vector2(-200, -40)
	l.size = Vector2(400, 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", UI.sans_semibold())
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_color_override("font_color", color)
	l.z_index = 5
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 55.0, 1.3)
	tw.tween_property(l, "modulate:a", 0.0, 1.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)
