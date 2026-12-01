extends CharacterBody2D
## Side view, beat'em-up depth lane: A/D walk, W/S move a little in depth.
## Left click = swing; hits ghosts (scripts/actors/ghost.gd) through the ENEMY HOOK below.

signal attacked

const Strip := preload("res://scripts/util/sprite_strip.gd")
const SPEED_X := 220.0
const SPEED_Y := 130.0
## Hero strips (docs/PLAN.md §5): frame size, shown at DISPLAY_SCALE.
const HERO_FRAME := Vector2(256, 384)
const ATTACK_FRAME := Vector2(384, 384)
const DISPLAY_SCALE := 0.5
## Walkable depth lane in world Y (feet position). Ground line is y = 0.
const LANE_TOP := 0.0
const LANE_BOTTOM := 140.0
const ATTACK_ACTIVE := 0.16
const ATTACK_COOLDOWN := 0.35
const HITBOX_REACH := 80.0

@export var attack_damage := 1

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hitbox: Area2D = $Hitbox
@onready var slash: Sprite2D = $Hitbox/Slash
@onready var wisp_anchor: Marker2D = $WispAnchor

var facing := 1
var _lock_count := 0
var _attack_cd := 0.0
var _t := 0.0
var _knock := Vector2.ZERO
## Ending cutscene: physics/input off, the ending tweens the player freely.
var cutscene := false
## Mini games: walk speed multiplier and horizontal walls (world x). INF = no wall.
var speed_mult := 1.0
var bounds_min_x := -INF
var bounds_max_x := INF
var _attacking := false


func _ready() -> void:
	add_to_group("player")
	hitbox.monitoring = false
	slash.visible = false
	_build_sprite()


## idle / walk / attack from the hero strips; frame counts come from the images.
func _build_sprite() -> void:
	var frames := SpriteFrames.new()
	var idle := Strip.load_tex("res://assets/player/hero_idle.png")
	if idle == null:
		idle = Strip.load_tex("res://assets/player/player.png")
	Strip.add_anim(frames, &"idle", idle, HERO_FRAME, 5.0)
	Strip.add_anim(frames, &"walk", Strip.load_tex("res://assets/player/hero_walk.png"), HERO_FRAME, 8.0)
	Strip.add_anim(frames, &"attack", Strip.load_tex("res://assets/player/hero_attack.png"), ATTACK_FRAME, 14.0, false)
	for anim in [&"walk", &"attack"]:
		if frames.get_frame_count(anim) == 0:
			for i in frames.get_frame_count(&"idle"):
				frames.add_frame(anim, frames.get_frame_texture(&"idle", i))
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	sprite.sprite_frames = frames
	sprite.centered = true
	if idle:
		sprite.offset = Vector2(0, -idle.get_height() * 0.5)
		sprite.scale = Vector2.ONE * Strip.native_scale(idle, HERO_FRAME) * DISPLAY_SCALE
	sprite.play(&"idle")
	sprite.animation_finished.connect(func() -> void:
		if sprite.animation == &"attack":
			_attacking = false)


func _anim(anim: StringName) -> void:
	if _attacking or sprite.animation == anim:
		return
	sprite.play(anim)


## Clears mini-game limits.
func reset_limits() -> void:
	speed_mult = 1.0
	bounds_min_x = -INF
	bounds_max_x = INF


## Locks are counted so dialogue + memory + cutscene can nest safely.
func lock() -> void:
	_lock_count += 1
	velocity = Vector2.ZERO


func unlock() -> void:
	_lock_count = maxi(0, _lock_count - 1)


func is_locked() -> bool:
	return _lock_count > 0


## Push the player away (ghost touch). Decays quickly.
func knockback(impulse: Vector2) -> void:
	_knock = impulse


func _physics_process(delta: float) -> void:
	_t += delta
	if cutscene:
		sprite.position.y = sin(_t * 2.0) * 2.0
		_anim(&"idle")
		return
	_attack_cd = maxf(0.0, _attack_cd - delta)
	var dir := Vector2.ZERO
	if not is_locked():
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if Input.is_action_just_pressed("attack") and _attack_cd <= 0.0:
			attack()
	velocity = Vector2(dir.x * SPEED_X, dir.y * SPEED_Y) * speed_mult + _knock
	_knock = _knock.move_toward(Vector2.ZERO, 2400.0 * delta)
	move_and_slide()
	position.y = clampf(position.y, LANE_TOP, LANE_BOTTOM)
	position.x = clampf(position.x, bounds_min_x, bounds_max_x)
	_anim(&"walk" if dir != Vector2.ZERO else &"idle")
	if dir.x != 0.0:
		_set_facing(1 if dir.x > 0.0 else -1)
	# ghostly float on top of the strip animation
	sprite.position.y = sin(_t * 2.0) * 3.0


func _set_facing(f: int) -> void:
	facing = f
	sprite.flip_h = f < 0
	hitbox.position.x = HITBOX_REACH * f
	slash.flip_h = f < 0
	wisp_anchor.position.x = -absf(wisp_anchor.position.x) * f


func attack() -> void:
	_attack_cd = ATTACK_COOLDOWN
	attacked.emit()
	_attacking = true
	sprite.play(&"attack")
	Audio.play_sfx("hit", -4.0, randf_range(0.9, 1.1))
	slash.visible = true
	slash.modulate.a = 1.0
	hitbox.set_deferred("monitoring", true)
	var tw := create_tween()
	tw.tween_property(slash, "modulate:a", 0.0, ATTACK_ACTIVE)
	# let the physics server register overlaps before querying
	await get_tree().physics_frame
	await get_tree().physics_frame
	_apply_hits()
	await tw.finished
	slash.visible = false
	hitbox.set_deferred("monitoring", false)


## ENEMY HOOK: anything on layer "enemy_hurtbox" (4) with take_hit(damage, from) gets hit.
## Example enemy: Area2D (collision_layer = 8) with
##     func take_hit(damage: int, from: Node) -> void: queue_free()
func _apply_hits() -> void:
	var targets: Array = hitbox.get_overlapping_areas()
	targets.append_array(hitbox.get_overlapping_bodies())
	for target in targets:
		if target.has_method("take_hit"):
			target.take_hit(attack_damage, self)
