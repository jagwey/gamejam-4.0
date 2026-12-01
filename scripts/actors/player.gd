extends CharacterBody2D
## Side view, beat'em-up depth lane: A/D walk, W/S move in depth.
## Left click / F = Esinti Dalgası (peaceful golden-ice light ripple that gently
## dissolves conscience shadows through the ENEMY HOOK below).

signal attacked

const Strip := preload("res://scripts/util/sprite_strip.gd")
const PULSE_SHADER := preload("res://assets/shaders/pulse_ring.gdshader")
const DOT_TEX := preload("res://assets/fx/breeze_particle.png")

const SPEED_X := 225.0
const SPEED_Y := 135.0
const ACCEL := 1900.0
const HERO_FRAME := Vector2(256, 384)
const ATTACK_FRAME := Vector2(384, 384)
const DISPLAY_SCALE := 0.5
const LANE_TOP := -10.0
const LANE_BOTTOM := 148.0
const ATTACK_ACTIVE := 0.24
const ATTACK_COOLDOWN := 0.42
const HITBOX_REACH := 55.0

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
var cutscene := false
var speed_mult := 1.0
var bounds_min_x := -INF
var bounds_max_x := INF
var _attacking := false
var _step_dust: CPUParticles2D


func _ready() -> void:
	add_to_group("player")
	hitbox.monitoring = false
	slash.visible = false
	_build_sprite()
	_build_step_dust()


func _build_sprite() -> void:
	var frames := SpriteFrames.new()
	var idle := Strip.load_tex("res://assets/player/hero_idle.png")
	if idle == null:
		idle = Strip.load_tex("res://assets/player/player.png")
	Strip.add_anim(frames, &"idle", idle, HERO_FRAME, 5.0)
	Strip.add_anim(frames, &"walk", Strip.load_tex("res://assets/player/hero_walk.png"), HERO_FRAME, 8.0)
	Strip.add_anim(frames, &"attack", Strip.load_tex("res://assets/player/hero_attack.png"), ATTACK_FRAME, 11.0, false)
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


func _build_step_dust() -> void:
	_step_dust = CPUParticles2D.new()
	_step_dust.texture = DOT_TEX
	_step_dust.position = Vector2(0, 2)
	_step_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_step_dust.emission_rect_extents = Vector2(14, 4)
	_step_dust.amount = 14
	_step_dust.lifetime = 0.75
	_step_dust.direction = Vector2(0, -1)
	_step_dust.spread = 45.0
	_step_dust.gravity = Vector2(0, -18)
	_step_dust.initial_velocity_min = 12.0
	_step_dust.initial_velocity_max = 32.0
	_step_dust.scale_amount_min = 0.10
	_step_dust.scale_amount_max = 0.24
	_step_dust.color = Color(0.78, 0.86, 0.96, 0.42)
	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_step_dust.material = add_m
	_step_dust.emitting = false
	add_child(_step_dust)


func _anim(anim: StringName) -> void:
	if _attacking or sprite.animation == anim:
		return
	sprite.play(anim)


func reset_limits() -> void:
	speed_mult = 1.0
	bounds_min_x = -INF
	bounds_max_x = INF


func lock() -> void:
	_lock_count += 1
	velocity = Vector2.ZERO
	if _step_dust:
		_step_dust.emitting = false


func unlock() -> void:
	_lock_count = maxi(0, _lock_count - 1)


func is_locked() -> bool:
	return _lock_count > 0


func knockback(impulse: Vector2) -> void:
	_knock = impulse


func _physics_process(delta: float) -> void:
	_t += delta
	if cutscene:
		sprite.position.y = sin(_t * 2.0) * 2.0
		if _step_dust:
			_step_dust.emitting = false
		_anim(&"idle")
		return
	_attack_cd = maxf(0.0, _attack_cd - delta)
	var dir := Vector2.ZERO
	if not is_locked():
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if Input.is_action_just_pressed("attack") and _attack_cd <= 0.0:
			attack()
	var desired := Vector2(dir.x * SPEED_X, dir.y * SPEED_Y) * speed_mult
	velocity = velocity.move_toward(desired + _knock, ACCEL * delta)
	_knock = _knock.move_toward(Vector2.ZERO, 2400.0 * delta)
	move_and_slide()
	position.y = clampf(position.y, LANE_TOP, LANE_BOTTOM)
	position.x = clampf(position.x, bounds_min_x, bounds_max_x)

	var moving := dir != Vector2.ZERO and not is_locked()
	if _step_dust:
		_step_dust.emitting = moving
	_anim(&"walk" if moving else &"idle")
	if dir.x != 0.0:
		_set_facing(1 if dir.x > 0.0 else -1)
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
	Audio.play_sfx("wisp_chime", -12.0, randf_range(1.12, 1.25))
	_spawn_pulse_ripple()

	hitbox.set_deferred("monitoring", true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_apply_hits()
	await get_tree().create_timer(ATTACK_ACTIVE).timeout
	hitbox.set_deferred("monitoring", false)


func _spawn_pulse_ripple() -> void:
	var r := ColorRect.new()
	r.size = Vector2(360, 360)
	r.position = Vector2(facing * 26.0 - 180.0, -88.0 - 180.0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.z_index = 4
	var mat := ShaderMaterial.new()
	mat.shader = PULSE_SHADER
	mat.set_shader_parameter("progress", 0.0)
	r.material = mat
	add_child(r)
	var tw := r.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.46) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(r.queue_free)


func _apply_hits() -> void:
	var targets: Array = hitbox.get_overlapping_areas()
	targets.append_array(hitbox.get_overlapping_bodies())
	for target in targets:
		if target.has_method("take_hit"):
			target.take_hit(attack_damage, self)
