extends Node2D
## One wisp (hüzme) in the trailing chain. Yellow = redeemed, black = failed.

const Strip := preload("res://scripts/util/sprite_strip.gd")
## S4 strips, 128x128 frames (older 48x48 single images still work).
const YELLOW_PATH := "res://assets/fx/wisp_yellow.png"
const BLACK_PATH := "res://assets/fx/wisp_black.png"
const FRAME := Vector2(128, 128)
const DISPLAY_SCALE := 0.42
const GLOW_TEX := preload("res://assets/fx/breeze_particle.png")
const SMOKE_TEX := preload("res://assets/fx/smoke_particle.png")

@export var follow_distance := 48.0
@export var follow_sharpness := 5.0

var is_yellow := true
## The node this link follows (player's WispAnchor or the previous wisp).
var follow_target: Node2D

var _t := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var particles: CPUParticles2D = $Particles


func setup(yellow: bool, target: Node2D) -> void:
	is_yellow = yellow
	follow_target = target
	_t = randf() * TAU


func _ready() -> void:
	Strip.set_strip(sprite, YELLOW_PATH if is_yellow else BLACK_PATH, FRAME, 8.0, true, DISPLAY_SCALE)
	sprite.offset = Vector2.ZERO
	if is_yellow:
		var glow_mat := CanvasItemMaterial.new()
		glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sprite.material = glow_mat
		particles.texture = GLOW_TEX
		particles.color = Color(1, 0.8, 0.3, 1)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		particles.material = add
	else:
		particles.texture = SMOKE_TEX
		particles.color = Color(0.35, 0.2, 0.45, 0.9)
		particles.scale_amount_max = 2.2
	particles.emitting = true


func _process(delta: float) -> void:
	_t += delta
	sprite.position = Vector2(cos(_t * 1.3) * 4.0, sin(_t * 2.1) * 6.0)
	if follow_target == null or not is_instance_valid(follow_target):
		return
	var tp := follow_target.global_position
	var away := global_position - tp
	var desired := tp + (away.normalized() if away.length() > 0.01 else Vector2.LEFT) * follow_distance
	global_position = global_position.lerp(desired, 1.0 - exp(-follow_sharpness * delta))
