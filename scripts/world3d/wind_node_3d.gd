class_name WindNode3D
extends Node3D
## Interactive Corridor Element touched by the Esinti guide (separate wind spirit, v3.5+):
##   - Lantern mode (group "wind_lanterns"): flares into warm gold sanctuary light when wind sweeps by
##   - Spark mode (group "spirit_sparks"): subtle golden spark blooming in Spirit-Sight; empowers Golden Esinti

var lit := false
var available := true

var _mode: StringName = &"none"
var _mat: StandardMaterial3D
var _base_col := Color(1.0, 0.88, 0.48)
var _light: OmniLight3D
var _orb: Node3D
var _overhead := false
var _respawn_t := 0.0
var _t := 0.0


func setup_lantern(mat: StandardMaterial3D, base_col: Color) -> void:
	_mode = &"lantern"
	_mat = mat
	_base_col = base_col
	lit = false
	if _mat:
		_mat.emission_enabled = true
		_mat.emission = base_col
		_mat.emission_energy_multiplier = 0.85
	add_to_group("wind_lanterns")


func ignite_by_wind() -> bool:
	if _mode != &"lantern" or lit:
		return false
	lit = true
	var warm := Color(1.0, 0.88, 0.46)
	if _mat:
		_mat.albedo_color = warm
		_mat.emission = warm
		_mat.emission_energy_multiplier = 2.85
	_light = OmniLight3D.new()
	_light.light_color = warm
	_light.light_energy = 2.2
	_light.omni_range = 8.5
	add_child(_light)
	return true


func setup_spark() -> void:
	_mode = &"spark"
	available = true
	_respawn_t = 0.0
	_orb = MatLib3D.make_spirit_orb(true, 0.18)
	_orb.scale = Vector3.ONE * 0.28
	add_child(_orb)
	add_to_group("spirit_sparks")


func set_overhead(on: bool) -> void:
	_overhead = on


func collect_by_wind() -> bool:
	if _mode != &"spark" or not available:
		return false
	available = false
	_respawn_t = 10.0
	return true


func _process(delta: float) -> void:
	_t += delta
	if _mode == &"lantern":
		if lit and _light and is_instance_valid(_light):
			_light.light_energy = 2.0 + sin(_t * 5.2) * 0.35
	elif _mode == &"spark":
		if not available:
			_respawn_t = maxf(0.0, _respawn_t - delta)
			if _respawn_t <= 0.0:
				available = true
		if _orb and is_instance_valid(_orb):
			var want_sc := 0.01
			if available:
				want_sc = 1.38 if _overhead else 0.28
			_orb.scale = _orb.scale.lerp(Vector3.ONE * want_sc, delta * 8.0)
			_orb.position.y = sin(_t * 2.4) * 0.14
