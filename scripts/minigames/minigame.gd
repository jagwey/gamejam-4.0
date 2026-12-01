extends Node2D
## Base for the redeem mini games (docs/PLAN.md §3). Added as a child of the memory, so
## positions are relative to the memory. Cannot be lost, only takes effort.
##   await minigame.run(player, memory)
## Subclasses override _setup() / _tick(delta) / _on_interact() and call finish().
## Each subclass exposes its targets (positions, objects) so tools/smoke_test.gd can drive it.

signal done

const Strip := preload("res://scripts/util/sprite_strip.gd")
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")
## Interaction distance for E (px, world).
const REACH := 110.0

var player: Node2D
var memory: Node2D
var finished := false
var hud: CanvasLayer
var hint: Label
var bar: ProgressBar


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
	tw.tween_property(hud.get_child(0), "modulate:a", 0.0, 0.4)
	await tw.finished
	hud.queue_free()
	done.emit()


func set_hint(text: String) -> void:
	if hint:
		hint.text = text


## Player position relative to the memory.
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


# ------------------------------------------------------------------ overridables
func _setup() -> void:
	pass


func _tick(_delta: float) -> void:
	pass


func _on_interact() -> void:
	pass


# ------------------------------------------------------------------ helpers
func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 6
	add_child(hud)
	var box := VBoxContainer.new()
	box.position = Vector2(560, 60)
	box.size = Vector2(800, 120)
	box.add_theme_constant_override("separation", 10)
	hud.add_child(box)
	hint = Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 38)
	hint.add_theme_constant_override("outline_size", 8)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hint.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	box.add_child(hint)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(800, 22)
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.visible = false
	box.add_child(bar)


## Soft additive glow marker (search spots, targets).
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


## Short "pop" label above a world position.
func pop_text(text: String, local_pos: Vector2, color: Color = Color(1, 1, 1, 0.9)) -> void:
	var l := Label.new()
	l.text = text
	l.position = local_pos + Vector2(-200, -40)
	l.size = Vector2(400, 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_color_override("font_color", color)
	l.z_index = 5
	add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 60.0, 1.4)
	tw.tween_property(l, "modulate:a", 0.0, 1.4).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)
