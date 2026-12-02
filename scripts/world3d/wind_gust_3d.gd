class_name WindGust3D
extends Node3D
## Controllable 3D Esinti Wind Form ("Rüzgarı arkana al").
## Streams as a glowing ImmediateMesh silk wind ribbon + core orb + wake particles.
## Steered smoothly via WASD or mouse cursor; slows ghosts (bullet-time),
## chains multi-enemy combo pass-throughs with hit-stop + camera shake + return motes,
## ignites corridor sanctuary lanterns, and empowers into Golden Esinti on Spirit-Sight sparks.

signal finished(total_hits: int, total_kills: int)
signal combo_changed(combo: int, is_gold: bool)
signal state_updated(time_left: float, max_time: float, combo: int, is_gold: bool)

const WIND_SHADER := preload("res://shaders/wind_ribbon.gdshader")
const WIND_BRUSH_PATH := "res://assets/fx/wind_brush.png"
const TRAIL_CAP := 28
const HIT_RADIUS := 1.75
const LANTERN_RADIUS := 2.60
const SPARK_RADIUS := 2.15

var owner_player: Node3D
var in_room := false
var bounds_min := Vector2(-4.4, -85.0)
var bounds_max := Vector2(4.4, 5.2)

var time_left := 2.6
var max_time := 3.6
var combo := 0
var kills := 0
var is_gold := false
var active := false
var head_pos := Vector3.ZERO
var velocity_xz := Vector3(0.0, 0.0, -1.0)
var hitstop_timer := 0.0

var _trail: Array[Vector3] = []
var _hit_cds := {}
var _t := 0.0
var _ending := false

var _imm: ImmediateMesh
var _ribbon_mi: MeshInstance3D
var _ribbon_mat: ShaderMaterial
var _head_orb: MeshInstance3D
var _head_mat: StandardMaterial3D
var _head_light: OmniLight3D
var _wake: CPUParticles3D
var _wake_mat: StandardMaterial3D


func _ready() -> void:
	_imm = ImmediateMesh.new()
	_ribbon_mi = MeshInstance3D.new()
	_ribbon_mi.name = "WindRibbon"
	_ribbon_mi.mesh = _imm
	_ribbon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_ribbon_mat = ShaderMaterial.new()
	_ribbon_mat.shader = WIND_SHADER
	if ResourceLoader.exists(WIND_BRUSH_PATH):
		_ribbon_mat.set_shader_parameter("brush_tex", load(WIND_BRUSH_PATH) as Texture2D)
	_ribbon_mat.set_shader_parameter("core_color", Color(0.86, 0.97, 1.0, 1.0))
	_ribbon_mat.set_shader_parameter("edge_color", Color(0.36, 0.80, 1.0, 1.0))
	_ribbon_mat.set_shader_parameter("flow_speed", 4.5)
	_ribbon_mat.set_shader_parameter("intensity", 2.1)
	_ribbon_mat.set_shader_parameter("fade_alpha", 1.0)
	_ribbon_mi.material_override = _ribbon_mat
	add_child(_ribbon_mi)

	_head_orb = MeshInstance3D.new()
	_head_orb.name = "WindCore"
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	_head_orb.mesh = sm
	_head_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head_mat = StandardMaterial3D.new()
	_head_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_head_mat.albedo_color = Color(0.86, 0.97, 1.0, 0.62)
	_head_mat.emission_enabled = true
	_head_mat.emission = Color(0.55, 0.88, 1.0)
	_head_mat.emission_energy_multiplier = 2.4
	_head_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_head_orb.material_override = _head_mat
	add_child(_head_orb)

	_head_light = OmniLight3D.new()
	_head_light.light_color = Color(0.55, 0.88, 1.0)
	_head_light.light_energy = 2.4
	_head_light.omni_range = 6.5
	add_child(_head_light)

	_wake = CPUParticles3D.new()
	_wake.name = "WindWake"
	_wake.amount = 24
	_wake.lifetime = 0.48
	_wake.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_wake.emission_sphere_radius = 0.22
	_wake.direction = Vector3(0.0, 0.3, 0.0)
	_wake.spread = 45.0
	_wake.gravity = Vector3.ZERO
	_wake.initial_velocity_min = 0.4
	_wake.initial_velocity_max = 1.2
	var pm := SphereMesh.new()
	pm.radius = 0.036
	pm.height = 0.072
	_wake.mesh = pm
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake_mat = StandardMaterial3D.new()
	_wake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wake_mat.albedo_color = Color(0.72, 0.94, 1.0, 0.85)
	_wake_mat.emission_enabled = true
	_wake_mat.emission = Color(0.52, 0.86, 1.0)
	_wake_mat.emission_energy_multiplier = 2.2
	_wake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wake.material_override = _wake_mat
	add_child(_wake)


func launch(p: Node3D, p_in_room: bool, b_min: Vector2, b_max: Vector2) -> void:
	owner_player = p
	in_room = p_in_room
	bounds_min = b_min
	bounds_max = b_max
	position = Vector3.ZERO

	time_left = 1.8 if in_room else 2.6
	max_time = 2.4 if in_room else 3.6
	combo = 0
	kills = 0
	is_gold = false
	active = true
	_ending = false
	hitstop_timer = 0.0
	_hit_cds.clear()

	var start_dir := Vector3(0.0, 0.0, -1.0)
	var kb := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if kb.length() > 0.12:
		start_dir = Vector3(kb.x, 0.0, kb.y).normalized()
	elif in_room:
		var f: int = int(p.get("facing")) if p and p.get("facing") != null else 1
		start_dir = Vector3(float(f), 0.0, 0.0)
	else:
		var mouse_dir := _sample_mouse_dir(p.global_position + Vector3(0.0, 1.15, -0.4))
		if mouse_dir.length_squared() > 0.01:
			start_dir = mouse_dir

	velocity_xz = start_dir
	head_pos = p.global_position + Vector3(start_dir.x * 0.45, 1.15, start_dir.z * 0.45)
	head_pos.x = clampf(head_pos.x, bounds_min.x, bounds_max.x)
	head_pos.z = clampf(head_pos.z, bounds_min.y, bounds_max.y)

	_trail.clear()
	for i in 7:
		_trail.append(head_pos - start_dir * (float(i) * 0.28))

	_sync_head_visuals()
	_rebuild_ribbon_mesh()
	Audio.play_sfx("wisp_chime", -9.0, 1.18)
	Audio.play_sfx("wing_flap", -10.0, 1.25)
	state_updated.emit(time_left, max_time, combo, is_gold)
	_check_interactions()


func sweep_to(world_pos: Vector3) -> void:
	var target := Vector3(
		clampf(world_pos.x, bounds_min.x, bounds_max.x),
		1.15,
		clampf(world_pos.z, bounds_min.y, bounds_max.y)
	)
	var delta_v := target - head_pos
	delta_v.y = 0.0
	if delta_v.length() > 0.05:
		velocity_xz = delta_v.normalized()
	head_pos = target
	_push_trail_point(head_pos)
	_sync_head_visuals()
	_rebuild_ribbon_mesh()
	_check_interactions()


func empower_gold() -> void:
	if is_gold:
		return
	is_gold = true
	if _ribbon_mat:
		_ribbon_mat.set_shader_parameter("core_color", Color(1.0, 0.96, 0.72, 1.0))
		_ribbon_mat.set_shader_parameter("edge_color", Color(1.0, 0.76, 0.24, 1.0))
		_ribbon_mat.set_shader_parameter("intensity", 2.55)
	if _head_mat:
		_head_mat.albedo_color = Color(1.0, 0.96, 0.70, 0.95)
		_head_mat.emission = Color(1.0, 0.84, 0.36)
		_head_mat.emission_energy_multiplier = 3.1
	if _head_light:
		_head_light.light_color = Color(1.0, 0.84, 0.38)
		_head_light.light_energy = 2.9
	if _wake_mat:
		_wake_mat.albedo_color = Color(1.0, 0.92, 0.56, 0.9)
		_wake_mat.emission = Color(1.0, 0.82, 0.36)
	combo_changed.emit(combo, true)


func end_wind() -> void:
	if _ending:
		return
	_ending = true
	active = false
	if _wake:
		_wake.emitting = false
	finished.emit(combo, kills)
	var tw := create_tween()
	if _ribbon_mat:
		tw.tween_method(func(a: float):
			if _ribbon_mat:
				_ribbon_mat.set_shader_parameter("fade_alpha", a),
			1.0, 0.0, 0.22)
	if _head_orb:
		tw.parallel().tween_property(_head_orb, "scale", Vector3.ONE * 0.05, 0.22)
	if _head_light:
		tw.parallel().tween_property(_head_light, "light_energy", 0.0, 0.22)
	tw.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	if not active:
		return
	if Dialog.is_open or PauseMenu.is_open or owner_player == null or not is_instance_valid(owner_player):
		end_wind()
		return

	for k in _hit_cds.keys():
		_hit_cds[k] = float(_hit_cds[k]) - delta
		if float(_hit_cds[k]) <= 0.0:
			_hit_cds.erase(k)

	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - delta)
		_sync_head_visuals()
		return

	var desired_dir := velocity_xz
	var kb := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if kb.length() > 0.10:
		desired_dir = Vector3(kb.x, 0.0, kb.y).normalized()
	else:
		var m_dir := _sample_mouse_dir(head_pos)
		if m_dir.length_squared() > 0.01:
			desired_dir = m_dir

	velocity_xz = velocity_xz.lerp(desired_dir, clampf(delta * 10.5, 0.0, 1.0))
	velocity_xz.y = 0.0
	if velocity_xz.length_squared() < 0.001:
		velocity_xz = Vector3(0.0, 0.0, -1.0)
	else:
		velocity_xz = velocity_xz.normalized()

	var speed := 11.2 if in_room else 14.2
	head_pos += velocity_xz * speed * delta
	head_pos.x = clampf(head_pos.x, bounds_min.x, bounds_max.x)
	head_pos.z = clampf(head_pos.z, bounds_min.y, bounds_max.y)
	head_pos.y = 1.15 + sin(_t * 6.5) * 0.22

	_push_trail_point(head_pos)
	_sync_head_visuals()
	_rebuild_ribbon_mesh()
	_check_interactions()

	time_left = maxf(0.0, time_left - delta)
	state_updated.emit(time_left, max_time, combo, is_gold)
	if time_left <= 0.0:
		end_wind()


func _sample_mouse_dir(from_pos: Vector3) -> Vector3:
	if DisplayServer.get_name() == "headless":
		return Vector3.ZERO
	var vp := get_viewport()
	if vp == null or owner_player == null:
		return Vector3.ZERO
	var cam: Camera3D = owner_player.get("camera") as Camera3D
	if cam == null:
		return Vector3.ZERO
	var mpos := vp.get_mouse_position()
	var vsize := vp.get_visible_rect().size
	if mpos.length_squared() < 4.0 or mpos.x < 0.0 or mpos.y < 0.0 or mpos.x > vsize.x or mpos.y > vsize.y:
		return Vector3.ZERO
	var origin := cam.project_ray_origin(mpos)
	var dir := cam.project_ray_normal(mpos)
	var plane := Plane(Vector3.UP, 1.15)
	var hit = plane.intersects_ray(origin, dir)
	if hit == null:
		return Vector3.ZERO
	var target: Vector3 = hit
	target.x = clampf(target.x, bounds_min.x - 1.5, bounds_max.x + 1.5)
	target.z = clampf(target.z, bounds_min.y - 1.5, bounds_max.y + 1.5)
	var delta_v := Vector3(target.x - from_pos.x, 0.0, target.z - from_pos.z)
	if delta_v.length() <= 0.65:
		return Vector3.ZERO
	return delta_v.normalized()


func _push_trail_point(pt: Vector3) -> void:
	if _trail.is_empty():
		_trail.append(pt)
		return
	if _trail[0].distance_squared_to(pt) >= 0.0064:
		_trail.insert(0, pt)
		while _trail.size() > TRAIL_CAP:
			_trail.pop_back()
	else:
		_trail[0] = pt


func _sync_head_visuals() -> void:
	if _head_orb:
		_head_orb.position = head_pos
		var pulse := 1.0 + sin(_t * 14.0) * 0.14
		_head_orb.scale = Vector3.ONE * pulse
	if _head_light:
		_head_light.position = head_pos
	if _wake:
		_wake.position = head_pos


func _rebuild_ribbon_mesh() -> void:
	if _imm == null:
		return
	_imm.clear_surfaces()
	if _trail.size() < 2:
		return

	_emit_ribbon_strip(false)
	_emit_ribbon_strip(true)


func _emit_ribbon_strip(vertical: bool) -> void:
	var valid_pts: Array[Vector3] = []
	for p in _trail:
		if valid_pts.is_empty() or valid_pts[-1].distance_squared_to(p) > 0.0004:
			valid_pts.append(p)
	if valid_pts.size() < 2:
		return

	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var count := valid_pts.size()
	for i in count:
		var u := float(i) / float(count - 1)
		var p := valid_pts[i]
		var tangent := (valid_pts[i] - valid_pts[i + 1]) if i < count - 1 else (valid_pts[i - 1] - valid_pts[i])
		tangent.y = 0.0
		if tangent.length_squared() < 0.0001:
			tangent = Vector3(0.0, 0.0, -1.0)
		else:
			tangent = tangent.normalized()
		var half_w := lerpf(0.68, 0.22, u)
		var side := Vector3(0.0, half_w * 0.76, 0.0) if vertical else tangent.cross(Vector3.UP).normalized() * half_w
		_imm.surface_set_uv(Vector2(u, 0.0))
		_imm.surface_add_vertex(p - side)
		_imm.surface_set_uv(Vector2(u, 1.0))
		_imm.surface_add_vertex(p + side)
	_imm.surface_end()


func _xz_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _check_interactions() -> void:
	var tree := get_tree()
	if tree == null:
		return

	# 1. Conscience Shadows (combo damage, hit-stop, camera shake, sparks & return motes)
	for g in tree.get_nodes_in_group("ghosts"):
		if not is_instance_valid(g) or g.get("_dying"):
			continue
		var gid := g.get_instance_id()
		if _hit_cds.has(gid):
			continue
		if _xz_dist(head_pos, g.global_position) <= HIT_RADIUS:
			_hit_cds[gid] = 0.34
			combo += 1
			var dmg := 2 if is_gold else 1
			if g.has_method("take_hit"):
				g.take_hit(dmg, self)
			var killed := bool(g.get("_dying")) or int(g.get("hp")) <= 0
			hitstop_timer = 0.035
			if owner_player and owner_player.has_method("add_camera_shake"):
				owner_player.add_camera_shake(0.22 if killed else 0.14)
			_spawn_spark_burst(g.global_position + Vector3(0.0, 1.1, 0.0), is_gold)
			Audio.play_sfx("wisp_chime", -7.0, 1.05 + minf(float(combo), 6.0) * 0.08)
			if killed:
				kills += 1
				time_left = minf(max_time, time_left + 0.65)
				_spawn_return_motes(g.global_position + Vector3(0.0, 1.15, 0.0))
			combo_changed.emit(combo, is_gold)

	# 2. Corridor Sanctuary Lanterns
	for lan in tree.get_nodes_in_group("wind_lanterns"):
		if not is_instance_valid(lan):
			continue
		if _xz_dist(head_pos, lan.global_position) <= LANTERN_RADIUS:
			if lan.has_method("ignite_by_wind") and lan.ignite_by_wind():
				time_left = minf(max_time, time_left + 0.35)
				_spawn_spark_burst(lan.global_position, true)
				Audio.play_sfx("wisp_chime", -11.0, 1.32)

	# 3. Hidden Spirit-Sight Golden Sparks
	for spk in tree.get_nodes_in_group("spirit_sparks"):
		if not is_instance_valid(spk):
			continue
		if _xz_dist(head_pos, spk.global_position) <= SPARK_RADIUS:
			if spk.has_method("collect_by_wind") and spk.collect_by_wind():
				empower_gold()
				time_left = minf(max_time, time_left + 0.85)
				_spawn_spark_burst(spk.global_position, true)
				Audio.play_sfx("choir_rise", -12.0, 1.35)


func _spawn_spark_burst(pos: Vector3, gold: bool) -> void:
	var host := get_parent() if get_parent() else self
	var burst := CPUParticles3D.new()
	burst.position = pos
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = 16
	burst.lifetime = 0.42
	burst.direction = Vector3(0.0, 1.0, 0.0)
	burst.spread = 180.0
	burst.gravity = Vector3(0.0, -1.6, 0.0)
	burst.initial_velocity_min = 2.4
	burst.initial_velocity_max = 5.2
	var sm := SphereMesh.new()
	sm.radius = 0.042
	sm.height = 0.084
	burst.mesh = sm
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var c := Color(1.0, 0.90, 0.46) if gold else Color(0.62, 0.92, 1.0)
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 2.6
	burst.material_override = mat
	burst.emitting = true
	host.add_child(burst)
	var tw := burst.create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(burst.queue_free)


func _spawn_return_motes(from_pos: Vector3) -> void:
	if owner_player == null or not is_instance_valid(owner_player):
		return
	var host := get_parent() if get_parent() else self
	for i in 3:
		var mote := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.075
		sm.height = 0.15
		mote.mesh = sm
		mote.position = from_pos + Vector3((i - 1) * 0.25, 0.1 * i, 0.0)
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var c := Color(1.0, 0.92, 0.54)
		mat.albedo_color = c
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = 2.8
		mote.material_override = mat
		host.add_child(mote)
		var target := owner_player.global_position + Vector3(0.0, 1.35, 0.0)
		var tw := mote.create_tween()
		tw.tween_property(mote, "position", target, 0.36 + float(i) * 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(mote.queue_free)
