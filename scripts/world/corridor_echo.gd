class_name CorridorEcho
extends Node2D
## Interactive Corridor Echo point along the Anılar Koridoru.
## Shows an ambient glowing prop + floating [E] pill; inspecting softly zooms
## the camera, plays optional SFX, and opens intimate reflection lines.
## Supports conditional variants driven by a previous memory's resolution.

signal inspected_echo(echo_id: StringName)

const Strip := preload("res://scripts/util/sprite_strip.gd")
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")

@export var echo_id: StringName = &""
@export var prompt_text: String = "İncele"
@export var prop_path: String = ""
@export var glow_color: Color = Color(0.68, 0.80, 0.96, 0.42)
@export var lines: PackedStringArray = PackedStringArray()
@export var conditional_memory_id: StringName = &""
@export var alt_fail_lines: PackedStringArray = PackedStringArray()
@export var alt_fail_glow: Color = Color(0.48, 0.28, 0.62, 0.45)
@export var sfx_name: String = "whisper"
@export var prop_scale: float = 0.65

var inspected := false

var _glow: Sprite2D
var _prop: Sprite2D
var _prompt: InteractPrompt
var _player_in: Node2D
var _busy := false
var _t := 0.0
var _trace_mode := 0  # 0 = normal prop, 1 = golden pawprints, 2 = smoky scratch marks


func _ready() -> void:
	z_index = -4
	_glow = Sprite2D.new()
	_glow.texture = GLOW_TEX
	_glow.position = Vector2(0, -68)
	_glow.scale = Vector2(1.5, 1.3)
	_glow.modulate = glow_color
	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add_m
	add_child(_glow)

	if prop_path != "":
		var tex := Strip.load_tex(prop_path)
		if tex:
			_prop = Sprite2D.new()
			_prop.texture = tex
			_prop.scale = Vector2.ONE * prop_scale
			_prop.position = Vector2(0, -tex.get_height() * prop_scale * 0.46)
			add_child(_prop)
	else:
		_trace_mode = 1

	_prompt = InteractPrompt.new(prompt_text)
	_prompt.position = Vector2(0, -185 if _prop else -115)
	add_child(_prompt)

	var area := Area2D.new()
	area.collision_layer = 2
	area.monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(240, 260)
	shape.shape = rect
	area.add_child(shape)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	add_child(area)

	if conditional_memory_id != &"":
		GameState.memory_resolved.connect(_on_memory_resolved)
		_refresh_conditional()


func _on_memory_resolved(mem_id: StringName, _redeemed: bool) -> void:
	if mem_id == conditional_memory_id:
		_refresh_conditional()


func _refresh_conditional() -> void:
	if conditional_memory_id == &"":
		return
	var has := GameState.is_resolved(conditional_memory_id)
	var good: bool = GameState.memory_results.get(conditional_memory_id, true)
	if has and not good:
		_glow.modulate = alt_fail_glow
		if _prop == null:
			_trace_mode = 2
	else:
		_glow.modulate = glow_color
		if _prop == null:
			_trace_mode = 1
	queue_redraw()


func _draw() -> void:
	if _trace_mode == 1:
		# Subtle warm golden pawprints leading right along the floor
		var col := Color(0.96, 0.80, 0.42, 0.65)
		for i in 4:
			var px := -75.0 + i * 48.0
			var py := 38.0 + (-10.0 if i % 2 == 0 else 10.0)
			draw_circle(Vector2(px, py), 6.0, col)
			for t_off in [Vector2(-6, -8), Vector2(0, -10), Vector2(6, -8)]:
				draw_circle(Vector2(px, py) + t_off, 2.5, col)
	elif _trace_mode == 2:
		# Dark smoky scratch marks on the floor
		var col := Color(0.45, 0.25, 0.58, 0.72)
		for s in [-14.0, 0.0, 14.0]:
			draw_line(Vector2(-48, 30 + s), Vector2(48, 42 + s), col, 3.0, true)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in = body


func _on_body_exited(body: Node2D) -> void:
	if body == _player_in:
		_player_in = null
		_prompt.set_active(false)


func _process(delta: float) -> void:
	_t += delta
	_glow.scale = Vector2.ONE * (1.45 + sin(_t * 1.8) * 0.12)
	var can_show: bool = (
		_player_in != null
		and not _busy
		and not Dialog.is_open
		and not (_player_in.has_method("is_locked") and _player_in.is_locked())
	)
	_prompt.set_active(can_show)


func _unhandled_input(event: InputEvent) -> void:
	if _busy or _player_in == null or Dialog.is_open:
		return
	if _player_in.has_method("is_locked") and _player_in.is_locked():
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		interact_now(_player_in)


func interact_now(player: Node2D = null) -> void:
	if _busy:
		return
	_busy = true
	_prompt.set_active(false)
	var target_p := player if player else get_tree().get_first_node_in_group("player")
	if target_p and target_p.has_method("lock"):
		target_p.lock()

	var use_lines := lines
	if conditional_memory_id != &"" and GameState.is_resolved(conditional_memory_id):
		if not GameState.memory_results.get(conditional_memory_id, true) and not alt_fail_lines.is_empty():
			use_lines = alt_fail_lines

	get_tree().call_group("camera_focus", "set_focus", global_position.x)
	get_tree().call_group("camera_focus", "set_camera_zoom", Vector2(1.08, 1.08), 0.5)
	if sfx_name != "":
		Audio.play_sfx(sfx_name, -8.0)

	await Dialog.play(use_lines, "Ruh")

	get_tree().call_group("camera_focus", "set_camera_zoom", Vector2.ONE, 0.5)
	get_tree().call_group("camera_focus", "clear_focus")
	inspected = true
	if target_p and target_p.has_method("unlock"):
		target_p.unlock()
	_busy = false
	inspected_echo.emit(echo_id)
