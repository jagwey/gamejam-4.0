extends Area2D
## Kötü ruh (conscience shadow). Appears after a redeemed door because the player
## defied the archangel's warning. Whispers soft spirit lines as it floats toward
## the player; peacefully dissolves into light & motes after 2 Esinti pulses.

const STEALS_WISP_ON_TOUCH := false

const HP := 2
const SPEED := 72.0
const TOUCH_RADIUS := 48.0
const TOUCH_COOLDOWN := 1.2
const KNOCKBACK := 620.0
const DESPAWN_DISTANCE := 1600.0
const ALPHA := 0.65
const Strip := preload("res://scripts/util/sprite_strip.gd")
const FLOAT_PATH := "res://assets/enemies/ghost_float.png"
const FLOAT_FRAME := Vector2(256, 320)
const DISPLAY_SCALE := 0.5

const WHISPER_LINES := [
	"Geçmiş değişmez...",
	"Çok geç kaldın...",
	"Neden durdun?",
	"Bırak gitsin...",
	"Hatırlamak neyi değiştirecek?",
]

var target: Node2D

var _hp := HP
var _t := 0.0
var _touch_cd := 0.0
var _whisper_cd := 2.4
var _dying := false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var burst: CPUParticles2D = $Burst


func _ready() -> void:
	add_to_group("ghosts")
	_t = randf() * TAU
	_whisper_cd = randf_range(1.6, 3.6)
	var path := FLOAT_PATH if ResourceLoader.exists(FLOAT_PATH) else "res://assets/enemies/ghost.png"
	var frame := FLOAT_FRAME if path == FLOAT_PATH else Vector2(96, 128)
	Strip.set_strip(sprite, path, frame, 6.0, true, DISPLAY_SCALE if path == FLOAT_PATH else 1.0)
	sprite.offset = Vector2.ZERO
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
	_whisper_cd -= delta
	var to_player := target.global_position - global_position
	var dist := to_player.length()
	if dist > DESPAWN_DISTANCE:
		_fade_out()
		return
	if _whisper_cd <= 0.0 and dist < 680.0:
		_whisper_cd = randf_range(4.2, 6.2)
		SpeechBubble.say(self, Vector2(0, -165),
			WHISPER_LINES[randi() % WHISPER_LINES.size()], SpeechBubble.Style.SPIRIT, 2.6)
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


func take_hit(damage: int, from: Node) -> void:
	if _dying:
		return
	_hp -= damage
	Audio.play_sfx("ghost_moan", -10.0, randf_range(0.92, 1.12))
	var away := Vector2.RIGHT
	if from is Node2D:
		away = (global_position - (from as Node2D).global_position).normalized()
	global_position += away * 44.0
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(1.6, 1.5, 1.8, 1), 0.08)
	tw.tween_property(sprite, "modulate", Color(1, 1, 1, ALPHA), 0.22)
	if _hp <= 0:
		_dispel()


func _dispel() -> void:
	_dying = true
	set_deferred("monitorable", false)
	burst.color = Color(0.88, 0.80, 0.96, 0.85)
	burst.emitting = true
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", Color(1.4, 1.3, 1.0, 0.0), 0.42)
	tw.tween_interval(maxf(0.0, burst.lifetime - 0.42))
	tw.tween_callback(queue_free)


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
