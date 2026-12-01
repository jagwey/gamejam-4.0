class_name MirrorPool
extends Node2D
## Calm reflective black-water pool placed just before the EndTrigger (x = 14050).
## Reflects the protagonist and reveals faint golden wings (yellow > black)
## or dark coiled threads (black > yellow) rippling beneath the surface.

const WATER_SHADER := preload("res://assets/shaders/water_reflect.gdshader")
const HERO_TEX := preload("res://assets/player/hero_idle.png")
const WINGS_TEX := preload("res://assets/player/wings_open.png")
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")

const POOL_W := 780.0
const POOL_H := 130.0

var triggered := false

var _water: ColorRect
var _hero_ref: Sprite2D
var _wing_ref: Sprite2D
var _player: Node2D
var _t := 0.0


func _ready() -> void:
	z_index = -6

	var glow := Sprite2D.new()
	glow.texture = GLOW_TEX
	glow.position = Vector2(0, 80)
	glow.scale = Vector2(4.2, 0.9)
	glow.modulate = Color(0.70, 0.78, 0.92, 0.16)
	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add_m
	add_child(glow)

	_water = ColorRect.new()
	_water.size = Vector2(POOL_W, POOL_H)
	_water.position = Vector2(-POOL_W * 0.5, 22.0)
	_water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	_water.material = mat
	add_child(_water)

	# Flipped ghostly wing reflection behind hero reflection
	_wing_ref = Sprite2D.new()
	_wing_ref.texture = WINGS_TEX
	_wing_ref.hframes = 4
	_wing_ref.frame = 3
	_wing_ref.flip_v = true
	_wing_ref.scale = Vector2(0.24, 0.14)
	_wing_ref.position = Vector2(0, 82)
	_wing_ref.modulate = Color(0.95, 0.82, 0.45, 0.0)
	add_child(_wing_ref)

	# Flipped hero reflection
	_hero_ref = Sprite2D.new()
	_hero_ref.texture = HERO_TEX
	_hero_ref.hframes = 4
	_hero_ref.frame = 0
	_hero_ref.flip_v = true
	_hero_ref.scale = Vector2(0.48, 0.24)
	_hero_ref.position = Vector2(0, 82)
	_hero_ref.modulate = Color(0.75, 0.82, 0.94, 0.0)
	add_child(_hero_ref)

	var area := Area2D.new()
	area.collision_layer = 2
	area.monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(POOL_W * 0.85, 240)
	shape.shape = rect
	area.add_child(shape)
	area.body_entered.connect(_on_body_entered)
	add_child(area)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_player = body
	if not triggered:
		triggered = true
		SpeechBubble.say(body, Vector2(0, -210),
			"Suda gördüğüm şey... benim yaptıklarım mı?", SpeechBubble.Style.SPIRIT, 4.0)
		Audio.play_sfx("wisp_chime" if GameState.yellow_count >= GameState.black_count else "whisper", -10.0)


func _process(delta: float) -> void:
	_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	var dx := _player.global_position.x - global_position.x
	var inside := absf(dx) < POOL_W * 0.42
	var target_a := 0.28 if inside else 0.0
	_hero_ref.position.x = clampf(dx, -POOL_W * 0.36, POOL_W * 0.36)
	_hero_ref.position.y = 84.0 + sin(_t * 3.0) * 2.0
	_hero_ref.modulate.a = lerpf(_hero_ref.modulate.a, target_a, delta * 5.0)
	if _player.get("facing") != null:
		_hero_ref.flip_h = _player.facing < 0

	_wing_ref.position.x = _hero_ref.position.x
	_wing_ref.position.y = 80.0 + sin(_t * 2.4) * 2.5
	var end := GameState.get_ending()
	if inside and end == &"heaven":
		_wing_ref.modulate = Color(0.96, 0.82, 0.46, lerpf(_wing_ref.modulate.a, 0.28, delta * 4.0))
	elif inside and end == &"hell":
		_wing_ref.modulate = Color(0.32, 0.16, 0.42, lerpf(_wing_ref.modulate.a, 0.28, delta * 4.0))
	else:
		_wing_ref.modulate.a = lerpf(_wing_ref.modulate.a, 0.0, delta * 4.0)
	queue_redraw()


func _draw() -> void:
	if not triggered or GameState.black_count <= GameState.yellow_count:
		return
	# Subtle dark coiled threads beneath the water when regrets outweigh light
	var col := Color(0.30, 0.16, 0.42, 0.38)
	var cx := _hero_ref.position.x
	for k in 3:
		var pts := PackedVector2Array()
		for s in 10:
			var t := s / 9.0
			pts.append(Vector2(cx + (k - 1) * 18.0 + sin(t * 6.0 + _t * 2.0 + k) * 9.0, 48.0 + t * 88.0))
		draw_polyline(pts, col, 2.2, true)
