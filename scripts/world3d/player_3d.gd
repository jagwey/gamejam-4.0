class_name Player3D
extends CharacterBody3D
## Floating Legless 2.5D Spirit Protagonist in Esinti v3.3.
## Features:
##   - 4 aligned live facial expressions (neutral, surprised, sad, angry) + moral ember glow
##   - Zero-roll straight 3D corridor camera (FOV 46) & zero-skew 2.5D room camera (FOV 34)
##   - Controllable 3D Esinti Wind Form ("Rüzgarı arkana al") with camera follow & shake

signal attacked
signal overhead_changed(active: bool)
signal wind_started
signal wind_ended
signal wind_hud_updated(active: bool, time_left: float, max_time: float, combo: int, is_gold: bool)

const HERO_SPIRIT_TEX := "res://assets/art/hero_spirit_cut.png"
const EXPR_TEXTURES := {
	&"neutral": "res://assets/art/hero_spirit_neutral.png",
	&"surprised": "res://assets/art/hero_spirit_surprised.png",
	&"sad": "res://assets/art/hero_spirit_sad.png",
	&"angry": "res://assets/art/hero_spirit_angry.png",
}
const CORRIDOR_HEIGHT_M := 2.42
const ROOM_HEIGHT_M := 2.48

const BASE_SPEED := 6.6
const ACCEL := 44.0
const ATTACK_COOLDOWN := 0.65

@export var attack_damage := 1

var camera: Camera3D
var hero_mesh: MeshInstance3D
var hero_mat: ShaderMaterial
var visual_root: Node3D
var wisp_trail_wisps: Array = []

var facing := 1
var speed_mult := 1.0
var in_room := false
var room_origin := Vector3.ZERO
var overhead_toggled := false
var overhead_active := false
var camera_override := false
var bounds_min := Vector2(-4.35, -85.5)
var bounds_max := Vector2(4.35, 5.5)

var current_expression: StringName = &"neutral"
var base_expression: StringName = &"neutral"
var wind_active := false
var active_wind: WindGust3D

var _lock_count := 0
var _t := 0.0
var _glide_sfx_cd := 0.0
var _wind_cd := 0.0
var _attack_timer := 0.0
var _expr_timer := 0.0
var _knock := Vector3.ZERO
var _fov_kick := 0.0
var _shake := 0.0
var _cur_flip := 1.0
var _cur_lean := 0.0
var _overhead_blend := 0.0
var _dust: CPUParticles3D
var _cam_pos := Vector3(0.0, 2.38, 7.2)
var _cam_look := Vector3(0.0, 1.48, -2.0)
var _wings_node: Node3D
var _expr_cache := {}


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.95
	col.shape = cap
	col.position = Vector3(0, 1.0, 0)
	add_child(col)

	_build_spirit_visual()
	_build_glide_motes()

	var hero_fill := OmniLight3D.new()
	hero_fill.light_color = Color(0.86, 0.90, 1.0)
	hero_fill.light_energy = 0.48
	hero_fill.omni_range = 3.8
	hero_fill.position = Vector3(0, 1.85, 0.9)
	add_child(hero_fill)

	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.current = true
	camera.fov = 46.0
	camera.near = 0.1
	camera.far = 190.0
	add_child(camera)

	if not GameState.memory_resolved.is_connected(_on_memory_resolved):
		GameState.memory_resolved.connect(_on_memory_resolved)
	sync_moral_state()
	snap_camera()


func _build_spirit_visual() -> void:
	visual_root = Node3D.new()
	visual_root.name = "HeroVisual"
	add_child(visual_root)

	for mood in EXPR_TEXTURES:
		var p: String = EXPR_TEXTURES[mood]
		if ResourceLoader.exists(p):
			_expr_cache[mood] = load(p) as Texture2D

	var tex: Texture2D = _expr_cache.get(&"neutral")
	if tex == null and ResourceLoader.exists(HERO_SPIRIT_TEX):
		tex = load(HERO_SPIRIT_TEX) as Texture2D

	var aspect := 284.0 / 746.0
	if tex and tex.get_height() > 0:
		aspect = float(tex.get_width()) / float(tex.get_height())

	hero_mesh = MeshInstance3D.new()
	hero_mesh.name = "SpiritQuad"
	var qm := QuadMesh.new()
	qm.size = Vector2(CORRIDOR_HEIGHT_M * aspect, CORRIDOR_HEIGHT_M)
	qm.center_offset = Vector3(0.0, CORRIDOR_HEIGHT_M * 0.5, 0.0)
	hero_mesh.mesh = qm
	hero_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	hero_mat = ShaderMaterial.new()
	hero_mat.shader = load("res://shaders/spirit_hero.gdshader") as Shader
	if tex:
		hero_mat.set_shader_parameter("hero_tex", tex)
	hero_mat.set_shader_parameter("flip_x", 1.0)
	hero_mat.set_shader_parameter("tail_sway", 1.0)
	hero_mat.set_shader_parameter("move_lean", 0.0)
	hero_mat.set_shader_parameter("overhead_blend", 0.0)
	hero_mat.set_shader_parameter("attack_flash", 0.0)
	hero_mat.set_shader_parameter("ember_warmth", 0.0)
	hero_mat.set_shader_parameter("wind_ghost_alpha", 1.0)
	hero_mesh.material_override = hero_mat
	hero_mesh.position.y = 0.18
	visual_root.add_child(hero_mesh)

	visual_root.add_child(MatLib3D.make_contact_shadow(0.95))


func _build_glide_motes() -> void:
	_dust = CPUParticles3D.new()
	_dust.position = Vector3(0, 0.25, 0)
	_dust.amount = 10
	_dust.lifetime = 0.65
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.24, 0.06, 0.18)
	_dust.direction = Vector3(0, 1, 0)
	_dust.spread = 38.0
	_dust.gravity = Vector3(0, 0.5, 0)
	_dust.initial_velocity_min = 0.22
	_dust.initial_velocity_max = 0.58
	var m := SphereMesh.new()
	m.radius = 0.026
	m.height = 0.052
	_dust.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.86, 0.92, 1.0, 0.36)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.84, 0.90, 1.0)
	mat.emission_energy_multiplier = 0.7
	_dust.material_override = mat
	_dust.emitting = false
	add_child(_dust)


func set_expression(mood: StringName, duration: float = 0.0) -> void:
	var m := mood if EXPR_TEXTURES.has(mood) else &"neutral"
	current_expression = m
	_expr_timer = maxf(0.0, duration)
	if hero_mat == null:
		return
	var tex: Texture2D = _expr_cache.get(m)
	if tex == null:
		var p: String = EXPR_TEXTURES.get(m, HERO_SPIRIT_TEX)
		if ResourceLoader.exists(p):
			tex = load(p) as Texture2D
			_expr_cache[m] = tex
	if tex:
		hero_mat.set_shader_parameter("hero_tex", tex)


func reset_expression() -> void:
	_expr_timer = 0.0
	set_expression(base_expression, 0.0)


func _on_memory_resolved(_id: StringName, _redeemed: bool) -> void:
	sync_moral_state()


func sync_moral_state() -> void:
	var diff := clampf(float(GameState.yellow_count - GameState.black_count) / 3.0, -1.0, 1.0)
	if hero_mat:
		hero_mat.set_shader_parameter("ember_warmth", diff)
	base_expression = &"sad" if GameState.black_count > GameState.yellow_count else &"neutral"
	if _expr_timer <= 0.0 and not wind_active and not Dialog.is_open:
		reset_expression()


func add_camera_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func lock() -> void:
	_lock_count += 1
	velocity = Vector3.ZERO
	cancel_wind()
	if _dust:
		_dust.emitting = false


func unlock() -> void:
	_lock_count = maxi(0, _lock_count - 1)


func is_locked() -> bool:
	return _lock_count > 0


func reset_limits() -> void:
	speed_mult = 1.0


func set_corridor_bounds() -> void:
	in_room = false
	room_origin = Vector3.ZERO
	bounds_min = Vector2(-4.35, -85.0)
	bounds_max = Vector2(4.35, 5.2)
	if visual_root:
		visual_root.scale = Vector3.ONE


func set_room_bounds(min_xz: Vector2, max_xz: Vector2, origin: Vector3 = Vector3(140.0, 0.0, 0.0)) -> void:
	in_room = true
	room_origin = origin
	bounds_min = min_xz
	bounds_max = max_xz
	overhead_toggled = false
	_sync_overhead_state()
	if visual_root:
		visual_root.scale = Vector3.ONE * (ROOM_HEIGHT_M / CORRIDOR_HEIGHT_M)


func snap_camera() -> void:
	if camera == null:
		return
	if in_room:
		var lx := clampf((global_position.x - room_origin.x) * 0.14, -0.75, 0.75)
		var lz := clampf((global_position.z - room_origin.z) * 0.16, -0.40, 0.40)
		_cam_pos = room_origin + Vector3(lx, 2.65, 11.2 + lz)
		_cam_look = room_origin + Vector3(lx, 2.65, -4.8)
		camera.global_position = _cam_pos
		camera.rotation_degrees = Vector3.ZERO
		camera.fov = 34.0
		return

	var norm_off := Vector3(0.0, 2.38, 5.45)
	var norm_look := Vector3(0.0, 1.48, -4.6)
	_cam_pos = global_position + norm_off
	_cam_look = global_position + norm_look
	camera.global_position = _cam_pos
	camera.look_at(_cam_look, Vector3.UP)
	camera.rotation_degrees.z = 0.0
	camera.fov = 46.0


func set_overhead_view(active: bool) -> void:
	overhead_toggled = active
	_sync_overhead_state()


func _sync_overhead_state() -> void:
	var hold_rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not is_locked() and not Dialog.is_open
	var next := overhead_toggled or hold_rmb
	if next != overhead_active:
		overhead_active = next
		overhead_changed.emit(overhead_active)


func knockback(impulse_xz: Vector2) -> void:
	_knock = Vector3(impulse_xz.x, 0.0, impulse_xz.y)


func add_spirit_wisp(is_gold: bool) -> Node3D:
	var orb := MatLib3D.make_spirit_orb(is_gold, 0.16)
	orb.position = global_position + Vector3(0, 1.6, 0.5)
	var container := get_parent() if get_parent() else self
	container.add_child(orb)
	wisp_trail_wisps.append(orb)
	return orb


func attach_heaven_wings() -> void:
	if _wings_node and is_instance_valid(_wings_node):
		return
	var w_path := "res://assets/player/wings_open.png"
	if ResourceLoader.exists(w_path):
		_wings_node = MatLib3D.make_sprite3d(w_path, Vector2(768, 512), 2.8, 5.0, false, false)
		_wings_node.name = "Wings"
		_wings_node.position = Vector3(0, 0.55, 0.15)
		add_child(_wings_node)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event is InputEventKey and event.pressed and (event.keycode == KEY_TAB or event.keycode == KEY_V):
		if not Dialog.is_open and not PauseMenu.is_open and not is_locked():
			get_viewport().set_input_as_handled()
			set_overhead_view(not overhead_toggled)
	elif event.is_action_pressed("attack") and not is_locked() and not Dialog.is_open and not PauseMenu.is_open:
		if not wind_active and _wind_cd <= 0.0:
			get_viewport().set_input_as_handled()
			attack()


func _physics_process(delta: float) -> void:
	_t += delta
	_glide_sfx_cd = maxf(0.0, _glide_sfx_cd - delta)
	_wind_cd = maxf(0.0, _wind_cd - delta)
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_fov_kick = lerpf(_fov_kick, 0.0, delta * 9.0)
	_shake = maxf(0.0, _shake - delta * 1.45)

	if _expr_timer > 0.0:
		_expr_timer = maxf(0.0, _expr_timer - delta)
		if _expr_timer <= 0.0 and not wind_active and not Dialog.is_open:
			reset_expression()

	_sync_overhead_state()

	var move_2d := Vector2.ZERO
	if not is_locked() and not Dialog.is_open and not PauseMenu.is_open and not wind_active:
		move_2d = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	var desired := Vector3(move_2d.x, 0.0, move_2d.y) * BASE_SPEED * speed_mult
	velocity = velocity.move_toward(desired + _knock, ACCEL * delta)
	velocity.y = 0.0
	_knock = _knock.move_toward(Vector3.ZERO, 24.0 * delta)
	move_and_slide()

	global_position.x = clampf(global_position.x, bounds_min.x, bounds_max.x)
	global_position.z = clampf(global_position.z, bounds_min.y, bounds_max.y)
	global_position.y = 0.0

	_animate_spirit(delta, move_2d)
	_update_wisps(delta)
	_update_camera(delta)


func _animate_spirit(delta: float, move_2d: Vector2) -> void:
	if hero_mesh == null or hero_mat == null:
		return
	if move_2d.x < -0.1:
		facing = -1
	elif move_2d.x > 0.1:
		facing = 1

	_cur_flip = -1.0 if facing < 0 else 1.0
	hero_mat.set_shader_parameter("flip_x", _cur_flip)

	var moving := move_2d.length() > 0.12 and not is_locked() and not wind_active
	if _dust:
		_dust.emitting = moving
	if moving and _glide_sfx_cd <= 0.0:
		_glide_sfx_cd = 0.62
		Audio.play_sfx("whisper", -24.0, randf_range(1.15, 1.35))

	var hover := 0.16 + sin(_t * 2.5) * 0.065
	if moving:
		hover += 0.06
	hero_mesh.position.y = lerpf(hero_mesh.position.y, hover, delta * 8.0)

	var want_lean := clampf(move_2d.length(), 0.0, 1.0) if moving else 0.0
	_cur_lean = lerpf(_cur_lean, want_lean, delta * 7.5)
	hero_mat.set_shader_parameter("move_lean", _cur_lean)
	hero_mat.set_shader_parameter("tail_sway", 1.0 + _cur_lean * 1.25)
	hero_mat.set_shader_parameter("overhead_blend", 0.0 if in_room else _overhead_blend)
	hero_mat.set_shader_parameter("attack_flash", clampf(_attack_timer / 0.34, 0.0, 1.0))

	if visual_root:
		visual_root.rotation_degrees.z = lerpf(visual_root.rotation_degrees.z, -move_2d.x * 6.0, delta * 9.0)


func _update_wisps(delta: float) -> void:
	for i in wisp_trail_wisps.size():
		var w = wisp_trail_wisps[i]
		if not is_instance_valid(w):
			continue
		var ang := _t * (1.3 if overhead_active else 0.9) + float(i) * TAU / maxf(1.0, float(wisp_trail_wisps.size()))
		var rad := 1.45 if overhead_active else 1.05
		var target := global_position + Vector3(cos(ang) * rad, 1.55 + sin(_t * 2.1 + i) * 0.18, sin(ang) * rad + 0.3)
		w.global_position = w.global_position.lerp(target, delta * 5.0)
		var sc := 1.45 if overhead_active else 0.95
		w.scale = w.scale.lerp(Vector3.ONE * sc, delta * 6.0)


func _update_camera(delta: float) -> void:
	if camera == null or camera_override:
		return

	var shake_off := Vector3.ZERO
	if _shake > 0.005:
		shake_off = Vector3(randf_range(-_shake, _shake), randf_range(-_shake, _shake), 0.0)

	if in_room:
		_overhead_blend = 0.0
		var anchor := active_wind.head_pos if (wind_active and is_instance_valid(active_wind)) else global_position
		var lx := clampf((anchor.x - room_origin.x) * 0.14, -0.75, 0.75)
		var lz := clampf((anchor.z - room_origin.z) * 0.16, -0.40, 0.40)
		var target_pos := room_origin + Vector3(lx, 2.65, 11.2 + lz)
		_cam_pos = _cam_pos.lerp(target_pos, delta * 7.5)
		camera.global_position = _cam_pos + shake_off
		camera.rotation_degrees = Vector3.ZERO
		camera.fov = 34.0 + _fov_kick * 0.35
		return

	_overhead_blend = lerpf(_overhead_blend, 1.0 if overhead_active else 0.0, delta * 5.5)

	var over_off := Vector3(0.0, 9.8, 8.6)
	var over_look := Vector3(0.0, 0.5, -4.8)
	var target_pos: Vector3
	var target_look: Vector3
	var target_fov: float

	if wind_active and is_instance_valid(active_wind):
		var w_off := Vector3(0.0, 2.65, 4.95).lerp(over_off, _overhead_blend)
		var w_look := Vector3(0.0, -0.15, -2.2).lerp(over_look, _overhead_blend)
		target_pos = active_wind.head_pos + w_off
		target_look = active_wind.head_pos + w_look
		target_fov = lerpf(52.0, 56.0, _overhead_blend) + _fov_kick
	else:
		var norm_off := Vector3(0.0, 2.38, 5.45)
		var norm_look := Vector3(0.0, 1.48, -4.6)
		target_pos = global_position + norm_off.lerp(over_off, _overhead_blend)
		target_look = global_position + norm_look.lerp(over_look, _overhead_blend)
		target_fov = lerpf(46.0, 52.0, _overhead_blend) + _fov_kick

	_cam_pos = _cam_pos.lerp(target_pos, delta * 8.2)
	_cam_look = _cam_look.lerp(target_look, delta * 9.5)
	camera.global_position = _cam_pos + shake_off
	camera.look_at(_cam_look, Vector3.UP)
	camera.rotation_degrees.z = 0.0
	camera.fov = target_fov


func attack() -> void:
	if wind_active or _wind_cd > 0.0 or is_locked() or Dialog.is_open or PauseMenu.is_open:
		return
	_attack_timer = 0.34
	_fov_kick = 3.5
	wind_active = true
	set_expression(&"angry", 0.0)
	if hero_mat:
		hero_mat.set_shader_parameter("wind_ghost_alpha", 0.34)
	if _dust:
		_dust.emitting = false

	active_wind = WindGust3D.new()
	var container := get_parent() if get_parent() else self
	container.add_child(active_wind)
	active_wind.state_updated.connect(_on_wind_state_updated)
	active_wind.finished.connect(_on_wind_finished)
	active_wind.launch(self, in_room, bounds_min, bounds_max)

	attacked.emit()
	wind_started.emit()


func cancel_wind() -> void:
	if active_wind and is_instance_valid(active_wind):
		active_wind.end_wind()
	else:
		_cleanup_wind_state(0.0)


func _on_wind_state_updated(tl: float, mt: float, combo: int, gold: bool) -> void:
	wind_hud_updated.emit(true, tl, mt, combo, gold)


func _on_wind_finished(_hits: int, _kills: int) -> void:
	_cleanup_wind_state(ATTACK_COOLDOWN)


func _cleanup_wind_state(cd: float) -> void:
	if not wind_active and active_wind == null:
		return
	wind_active = false
	active_wind = null
	_wind_cd = cd
	if hero_mat:
		hero_mat.set_shader_parameter("wind_ghost_alpha", 1.0)
	if not Dialog.is_open:
		reset_expression()
	wind_hud_updated.emit(false, 0.0, 1.0, 0, false)
	wind_ended.emit()
