extends Area2D
## Kötü ruh (ghost). Appears after a redeem because the player broke the archangel's
## "go straight" order. Drifts slowly toward the player, wobbles, semi-transparent.
## Left click (player.gd _apply_hits) hits it; HP hits dispel it (fade + small burst).
## Touch: player knockback + short dark screen flicker. No health / death system.
## Paused while dialogue is open or the player is locked (memories, endings).

## Team switch: when true, a touch also removes the player's last yellow wisp.
const STEALS_WISP_ON_TOUCH := false

const HP := 2
const SPEED := 75.0
const TOUCH_RADIUS := 48.0
const TOUCH_COOLDOWN := 1.2
const KNOCKBACK := 650.0
## Ghosts left this far behind fade away (they would never catch up).
const DESPAWN_DISTANCE := 1700.0
const ALPHA := 0.6
const Strip := preload("res://scripts/util/sprite_strip.gd")
## assets/enemies/ghost_float.png: S4, 256x320 frames.
const FLOAT_PATH := "res://assets/enemies/ghost_float.png"
const FLOAT_FRAME := Vector2(256, 320)
const DISPLAY_SCALE := 0.5

var target: Node2D

var _hp := HP
var _t := 0.0
var _touch_cd := 0.0
var _dying := false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var burst: CPUParticles2D = $Burst


func _ready() -> void:
	add_to_group("ghosts")
	_t = randf() * TAU
	var path := FLOAT_PATH if ResourceLoader.exists(FLOAT_PATH) else "res://assets/enemies/ghost.png"
	var frame := FLOAT_FRAME if path == FLOAT_PATH else Vector2(96, 128)
	Strip.set_strip(sprite, path, frame, 6.0, true, DISPLAY_SCALE if path == FLOAT_PATH else 1.0)
	sprite.offset = Vector2.ZERO  # centred on the hurtbox
	sprite.frame = randi() % maxi(1, sprite.sprite_frames.get_frame_count(&"default"))
	sprite.modulate.a = 0.0
	create_tween().tween_property(sprite, "modulate:a", ALPHA, 0.8)


func is_dispelled() -> bool:
	return _dying


func _paused() -> bool:
	if Dialog.is_open:
		return true
	return target != null and target.has_method("is_locked") and target.is_locked()


func _physics_process(delta: float) -> void:
	_t += delta
	sprite.position = Vector2(sin(_t * 1.7) * 10.0, -70.0 + sin(_t * 2.6) * 8.0)
	sprite.rotation = sin(_t * 1.3) * 0.08
	if _dying or target == null or not is_instance_valid(target) or _paused():
		return
	_touch_cd = maxf(0.0, _touch_cd - delta)
	var to_player := target.global_position - global_position
	var dist := to_player.length()
	if dist > DESPAWN_DISTANCE:
		_fade_out()
		return
	if dist > 1.0:
		global_position += to_player / dist * SPEED * delta
	sprite.flip_h = to_player.x < 0.0
	if dist < TOUCH_RADIUS and _touch_cd <= 0.0:
		_touch()


func _touch() -> void:
	_touch_cd = TOUCH_COOLDOWN
	var dir := (target.global_position - global_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	if target.has_method("knockback"):
		target.knockback(dir * KNOCKBACK)
	global_position -= dir * 60.0
	get_tree().call_group("screen_flash", "dark_flicker")
	if STEALS_WISP_ON_TOUCH:
		var trail := get_tree().get_first_node_in_group("wisp_trail")
		if trail and trail.remove_last_yellow():
			GameState.lose_yellow()


## ENEMY HOOK target (player.gd _apply_hits).
func take_hit(damage: int, from: Node) -> void:
	if _dying:
		return
	_hp -= damage
	Audio.play_sfx("ghost_moan", -6.0, randf_range(0.9, 1.2))
	var away := Vector2.RIGHT
	if from is Node2D:
		away = (global_position - (from as Node2D).global_position).normalized()
	global_position += away * 40.0
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(2, 2, 2, 1), 0.05)
	tw.tween_property(sprite, "modulate", Color(1, 1, 1, ALPHA), 0.15)
	if _hp <= 0:
		_dispel()


func _dispel() -> void:
	_dying = true
	set_deferred("monitorable", false)
	burst.emitting = true
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.35)
	tw.tween_interval(maxf(0.0, burst.lifetime - 0.35))
	tw.tween_callback(queue_free)


## Quiet removal (ending start / left far behind).
func _fade_out(seconds: float = 0.5) -> void:
	if _dying:
		return
	_dying = true
	set_deferred("monitorable", false)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, seconds)
	tw.tween_callback(queue_free)


func vanish() -> void:
	_fade_out(0.4)
