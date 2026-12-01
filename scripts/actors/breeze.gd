extends Node2D
## The glowing breeze ("esinti"). Leads the player to the right, never goes back,
## waits when the player lags behind, never passes max_x.

@export var lead_distance := 430.0
@export var speed := 280.0
@export var float_height := 22.0

## Main moves this forward as the story unlocks (archangel first, then the path end).
var max_x := INF
var target: Node2D

var _active := false
var _base_y := 0.0
var _t := 0.0

@onready var particles: CPUParticles2D = $Particles


func _ready() -> void:
	visible = false
	particles.emitting = false


func appear(at: Vector2, follow: Node2D) -> void:
	global_position = at
	_base_y = at.y
	target = follow
	visible = true
	modulate.a = 0.0
	particles.emitting = true
	_active = true
	create_tween().tween_property(self, "modulate:a", 1.0, 1.2)


func _process(delta: float) -> void:
	if not _active or target == null:
		return
	_t += delta
	var desired := minf(target.global_position.x + lead_distance, max_x)
	if desired > global_position.x:
		global_position.x = move_toward(global_position.x, desired, speed * delta)
	global_position.y = _base_y + sin(_t * 1.7) * float_height
