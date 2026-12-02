class_name WindGust3D
extends Node3D
## Esinti guide spirit ("Rüzgârı arkana al") — separate wind entity that leads and sweeps.
## Streams as a Catmull-Rom painted silk wind ribbon + counter-rotating WindVortex artwork + tumbling leaf wake.
## Conflict-free keyboard/mouse steering with capped angular turn rate & gentle target magnetism,
## manual recall release, corridor lantern/spark interaction, and active memory_room_3d notifications.

signal finished(total_hits: int, total_kills: int)
signal combo_changed(combo: int, is_gold: bool)
signal state_updated(time_left: float, max_time: float, combo: int, is_gold: bool)
## v3.5 guide mode: Esinti is a separate yellow/white wind entity, no longer the player's form.
signal dispatch_finished(total_hits: int, total_kills: int)

const WIND_SHADER := preload("res://shaders/wind_ribbon.gdshader")
const WIND_BRUSH_PATH := "res://assets/fx/wind_brush.png"
const WIND_VORTEX_PATH := "res://assets/fx/wind_vortex.png"
const WIND_LEAF_GREEN_PATH := "res://assets/fx/wind_leaf_green.png"
const WIND_LEAF_AMBER_PATH := "res://assets/fx/wind_leaf_amber.png"
const INK_MOTE_PATH := "res://assets/fx/ink_mote.png"
const INK_SPARK_STAR_PATH := "res://assets/fx/ink_spark_star.png"

const TRAIL_CAP := 28
const HIT_RADIUS := 1.75
const LANTERN_RADIUS := 2.60
const SPARK_RADIUS := 2.15
const MAX_TURN_RATE := 5.4
const MAGNET_RADIUS := 4.0
const MAGNET_MAX_DEG := 14.0

var owner_player: Node3D
var in_room := false
var bounds_min := Vector2(-4.4, -85.0)
var bounds_max := Vector2(4.4, 5.2)

var time_left := 3.3
var max_time := 4.6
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
var _steer_mode: StringName = &"mouse"
var _last_mouse_pos := Vector2(-1.0, -1.0)

var _imm: ImmediateMesh
var _ribbon_mi: MeshInstance3D
var _ribbon_mat: ShaderMaterial
var _vortex_root: Node3D
var _vortex_outer: Sprite3D
var _vortex_inner: Sprite3D
var _head_light: OmniLight3D
var _wake_emitters: Array[CPUParticles3D] = []
var _wake_motes_mat: StandardMaterial3D

# --- v3.5 guide-mode state ---
const GUIDE_SEEK_RADIUS := 8.5
const GUIDE_LEAD := 2.6
## keep-out radius around the player: Esinti never overlaps the spirit.
const GUIDE_MIN_SEP := 1.7
const GUIDE_TRAIL_IDLE := 9
const GUIDE_TRAIL_DISPATCH := 16
const GUIDE_CORE := Color(1.0, 0.97, 0.86, 1.0)
const GUIDE_EDGE := Color(0.98, 0.84, 0.40, 1.0)
const GUIDE_LIGHT := Color(1.0, 0.90, 0.62)
var guide_mode := false
var dispatching := false
var guide_goal := Vector3.INF
var _returning := false
var _dispatch_t := 0.0
var _beckon := 0.0


func _ready() -> void:
	_imm = ImmediateMesh.new()
	_ribbon_mi = MeshInstance3D.new()
	_ribbon_mi.name = "WindRibbon"
	_ribbon_mi.mesh = _imm
	_ribbon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_ribbon_mat = ShaderMaterial.new()
	_ribbon_mat.shader = WIND_SHADER
	var brush_tex := MatLib3D._tex(WIND_BRUSH_PATH)
	if brush_tex:
		_ribbon_mat.set_shader_parameter("brush_tex", brush_tex)
	_ribbon_mat.set_shader_parameter("core_color", Color(0.957, 0.937, 0.902, 1.0))
	_ribbon_mat.set_shader_parameter("edge_color", Color(0.588, 0.753, 0.847, 1.0))
	_ribbon_mat.set_shader_parameter("ink_color", Color(0.141, 0.094, 0.086, 1.0))
	_ribbon_mat.set_shader_parameter("flow_speed", 3.6)
	_ribbon_mat.set_shader_parameter("intensity", 1.08)
	_ribbon_mat.set_shader_parameter("fade_alpha", 1.0)
	_ribbon_mi.material_override = _ribbon_mat
	add_child(_ribbon_mi)

	_build_vortex_head()

	_head_light = OmniLight3D.new()
	_head_light.light_color = Color(0.62, 0.86, 1.0)
	_head_light.light_energy = 1.85
	_head_light.omni_range = 6.2
	add_child(_head_light)

	_build_wake_emitters()


func _build_vortex_head() -> void:
	_vortex_root = Node3D.new()
	_vortex_root.name = "WindVortex"
	add_child(_vortex_root)

	var vortex_tex := MatLib3D._tex(WIND_VORTEX_PATH)

	_vortex_outer = Sprite3D.new()
	_vortex_outer.name = "VortexOuter"
	if vortex_tex:
		_vortex_outer.texture = vortex_tex
	_vortex_outer.pixel_size = 0.0022
	_vortex_outer.centered = true
	_vortex_outer.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_vortex_outer.shaded = false
	_vortex_outer.double_sided = true
	_vortex_outer.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_vortex_outer.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_vortex_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vortex_outer.render_priority = 2
	_vortex_outer.modulate = Color(0.88, 0.96, 1.0, 0.92)
	_vortex_root.add_child(_vortex_outer)

	_vortex_inner = Sprite3D.new()
	_vortex_inner.name = "VortexInner"
	if vortex_tex:
		_vortex_inner.texture = vortex_tex
	_vortex_inner.pixel_size = 0.00145
	_vortex_inner.centered = true
	_vortex_inner.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_vortex_inner.shaded = false
	_vortex_inner.double_sided = true
	_vortex_inner.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_vortex_inner.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_vortex_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vortex_inner.render_priority = 3
	_vortex_inner.position = Vector3(0.0, 0.0, -0.02)
	_vortex_inner.modulate = Color(0.96, 0.99, 1.0, 0.88)
	_vortex_root.add_child(_vortex_inner)


func _make_wake_emitter(e_name: String, tex_path: String, quad_size: Vector2, tint: Color,
		amount: int, lifetime: float, ang_vel: float) -> CPUParticles3D:
	var em := CPUParticles3D.new()
	em.name = e_name
	em.amount = amount
	em.lifetime = lifetime
	em.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	em.emission_sphere_radius = 0.24
	em.direction = Vector3(0.0, 0.28, 0.0)
	em.spread = 52.0
	em.gravity = Vector3(0.0, -0.18, 0.0)
	em.initial_velocity_min = 0.45
	em.initial_velocity_max = 1.35
	em.angle_max = 360.0
	em.angular_velocity_min = -ang_vel
	em.angular_velocity_max = ang_vel
	var qm := QuadMesh.new()
	qm.size = quad_size
	em.mesh = qm
	em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	em.material_override = MatLib3D.make_ink_particle_mat(tex_path, tint)
	add_child(em)
	return em


func _build_wake_emitters() -> void:
	var green_leaves := _make_wake_emitter(
		"WindLeavesGreen", WIND_LEAF_GREEN_PATH, Vector2(0.18, 0.18),
		Color(0.94, 0.98, 0.92, 0.92), 10, 0.68, 180.0
	)
	var amber_leaves := _make_wake_emitter(
		"WindLeavesAmber", WIND_LEAF_AMBER_PATH, Vector2(0.16, 0.16),
		Color(0.98, 0.92, 0.82, 0.90), 8, 0.64, 180.0
	)
	var ink_motes := _make_wake_emitter(
		"WindInkMotes", INK_MOTE_PATH, Vector2(0.11, 0.11),
		Color(0.80, 0.94, 1.0, 0.82), 16, 0.48, 160.0
	)
	_wake_motes_mat = ink_motes.material_override as StandardMaterial3D
	_wake_emitters = [green_leaves, amber_leaves, ink_motes]


func launch(p: Node3D, p_in_room: bool, b_min: Vector2, b_max: Vector2) -> void:
	owner_player = p
	in_room = p_in_room
	bounds_min = b_min
	bounds_max = b_max
	position = Vector3.ZERO

	time_left = 2.4 if in_room else 3.3
	max_time = 3.2 if in_room else 4.6
	combo = 0
	kills = 0
	is_gold = false
	active = true
	_ending = false
	hitstop_timer = 0.0
	_hit_cds.clear()

	var vp := get_viewport()
	if vp and DisplayServer.get_name() != "headless":
		_last_mouse_pos = vp.get_mouse_position()
	else:
		_last_mouse_pos = Vector2(-1.0, -1.0)

	var start_dir := Vector3(0.0, 0.0, -1.0)
	var kb := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if kb.length() > 0.12:
		_steer_mode = &"keyboard"
		start_dir = Vector3(kb.x, 0.0, kb.y).normalized()
	else:
		_steer_mode = &"mouse"
		if in_room:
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
		_ribbon_mat.set_shader_parameter("core_color", Color(1.0, 0.95, 0.78, 1.0))
		_ribbon_mat.set_shader_parameter("edge_color", Color(0.96, 0.74, 0.28, 1.0))
		_ribbon_mat.set_shader_parameter("intensity", 1.18)
	if _vortex_outer:
		_vortex_outer.modulate = Color(1.0, 0.92, 0.62, 0.96)
	if _vortex_inner:
		_vortex_inner.modulate = Color(1.0, 0.98, 0.80, 0.95)
	if _head_light:
		_head_light.light_color = Color(1.0, 0.84, 0.38)
		_head_light.light_energy = 2.4
	if _wake_motes_mat:
		_wake_motes_mat.albedo_color = Color(1.0, 0.92, 0.56, 0.92)
	combo_changed.emit(combo, true)


func release_wind() -> void:
	if guide_mode:
		recall()
		return
	if _ending or not active:
		return
	Audio.play_sfx("wing_flap", -12.0, 1.4)
	_spawn_spark_burst(head_pos, is_gold)
	end_wind()


func end_wind() -> void:
	if guide_mode:
		if dispatching:
			_finish_dispatch()
		return
	if _ending:
		return
	_ending = true
	active = false
	for em in _wake_emitters:
		if em and is_instance_valid(em):
			em.emitting = false
	finished.emit(combo, kills)
	var tw := create_tween()
	if _ribbon_mat:
		tw.tween_method(func(a: float):
			if _ribbon_mat:
				_ribbon_mat.set_shader_parameter("fade_alpha", a),
			1.0, 0.0, 0.22)
	if _vortex_root:
		tw.parallel().tween_property(_vortex_root, "scale", Vector3.ONE * 0.05, 0.22)
	if _vortex_outer:
		tw.parallel().tween_property(_vortex_outer, "modulate:a", 0.0, 0.22)
	if _vortex_inner:
		tw.parallel().tween_property(_vortex_inner, "modulate:a", 0.0, 0.22)
	if _head_light:
		tw.parallel().tween_property(_head_light, "light_energy", 0.0, 0.22)
	tw.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	if guide_mode:
		_guide_process(delta)
		return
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
	var vp := get_viewport()
	var has_mouse := (vp != null and DisplayServer.get_name() != "headless")
	var mpos := vp.get_mouse_position() if has_mouse else Vector2(-1.0, -1.0)

	if kb.length() > 0.10:
		_steer_mode = &"keyboard"
		desired_dir = Vector3(kb.x, 0.0, kb.y).normalized()
		if has_mouse:
			_last_mouse_pos = mpos
	else:
		if has_mouse and _steer_mode != &"mouse":
			if _last_mouse_pos.x < 0.0 or mpos.distance_to(_last_mouse_pos) > 4.0:
				_steer_mode = &"mouse"
		if _steer_mode == &"mouse":
			if has_mouse:
				_last_mouse_pos = mpos
			var m_dir := _sample_mouse_dir(head_pos)
			if m_dir.length_squared() > 0.01:
				desired_dir = m_dir

	desired_dir = _apply_target_magnetism(desired_dir)

	var cur_ang := atan2(velocity_xz.x, velocity_xz.z)
	var tgt_ang := atan2(desired_dir.x, desired_dir.z)
	var ang_diff := wrapf(tgt_ang - cur_ang, -PI, PI)
	var max_step := MAX_TURN_RATE * delta
	var new_ang := cur_ang + clampf(ang_diff, -max_step, max_step)
	velocity_xz = Vector3(sin(new_ang), 0.0, cos(new_ang)).normalized()

	var speed := 7.2 if in_room else 9.0
	head_pos += velocity_xz * speed * delta
	head_pos.x = clampf(head_pos.x, bounds_min.x, bounds_max.x)
	head_pos.z = clampf(head_pos.z, bounds_min.y, bounds_max.y)
	head_pos.y = 1.15 + sin(_t * 6.0) * 0.18

	_push_trail_point(head_pos)
	_sync_head_visuals()
	_rebuild_ribbon_mesh()
	_check_interactions()

	time_left = maxf(0.0, time_left - delta)
	state_updated.emit(time_left, max_time, combo, is_gold)
	if time_left <= 0.0:
		end_wind()


func _collect_magnet_targets() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var tree := get_tree()
	if tree == null:
		return pts

	for g in tree.get_nodes_in_group("ghosts"):
		if is_instance_valid(g) and g is Node3D and not g.get("_dying") and not _hit_cds.has(g.get_instance_id()):
			pts.append((g as Node3D).global_position)

	for lan in tree.get_nodes_in_group("wind_lanterns"):
		if is_instance_valid(lan) and lan is Node3D and not bool(lan.get("lit")):
			pts.append((lan as Node3D).global_position)

	for spk in tree.get_nodes_in_group("spirit_sparks"):
		if is_instance_valid(spk) and spk is Node3D and bool(spk.get("available")):
			pts.append((spk as Node3D).global_position)

	if in_room:
		var rooms := tree.get_nodes_in_group("memory_room_3d")
		if rooms.is_empty() and get_parent():
			var fallback_rm := get_parent().get_node_or_null("MemoryRoom3D")
			if fallback_rm:
				rooms.append(fallback_rm)
		for rm in rooms:
			if not is_instance_valid(rm) or not bool(rm.get("in_minigame")):
				continue
			var pieces = rm.get("mg_letter_pieces")
			if pieces is Array:
				for item in pieces:
					if item is Dictionary and item.has("pos"):
						pts.append(item["pos"] as Vector3)
			var crowd = rm.get("mg_crowd_nodes")
			if crowd is Array:
				for cr in crowd:
					if is_instance_valid(cr) and cr is Node3D and not cr.get_meta("wind_pushed", false):
						pts.append((cr as Node3D).global_position)
	return pts


func _apply_target_magnetism(desired_dir: Vector3) -> Vector3:
	var best_dir := Vector3.ZERO
	var best_dist := MAGNET_RADIUS
	for tpos in _collect_magnet_targets():
		var to_t := Vector3(tpos.x - head_pos.x, 0.0, tpos.z - head_pos.z)
		var d := to_t.length()
		if d < 0.25 or d > best_dist:
			continue
		var dir := to_t / d
		if velocity_xz.dot(dir) <= 0.35:
			continue
		best_dist = d
		best_dir = dir

	if best_dir == Vector3.ZERO or desired_dir.dot(best_dir) < 0.30:
		return desired_dir

	var d_ang := atan2(desired_dir.x, desired_dir.z)
	var m_ang := atan2(best_dir.x, best_dir.z)
	var diff := wrapf(m_ang - d_ang, -PI, PI)
	var max_mag := deg_to_rad(MAGNET_MAX_DEG) * clampf(1.0 - best_dist / (MAGNET_RADIUS + 0.2), 0.35, 1.0)
	var final_ang := d_ang + clampf(diff, -max_mag, max_mag)
	return Vector3(sin(final_ang), 0.0, cos(final_ang)).normalized()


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
	if _trail[0].distance_squared_to(pt) >= 0.0081:
		_trail.insert(0, pt)
		var cap := TRAIL_CAP
		if guide_mode:
			cap = GUIDE_TRAIL_DISPATCH if dispatching else GUIDE_TRAIL_IDLE
		while _trail.size() > cap:
			_trail.pop_back()
	else:
		_trail[0] = pt


func _sync_head_visuals() -> void:
	if _vortex_root:
		_vortex_root.position = head_pos
		var pulse := 1.0 + sin(_t * 10.5) * 0.09
		if guide_mode and not dispatching:
			pulse *= 0.62
		_vortex_root.scale = Vector3.ONE * pulse
		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp else null
		if _vortex_root.is_inside_tree() and cam and is_instance_valid(cam):
			var to_cam := cam.global_position - _vortex_root.global_position
			if to_cam.length_squared() > 0.01:
				var up := Vector3.UP if absf(to_cam.normalized().dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
				_vortex_root.look_at(cam.global_position, up)
	if _vortex_outer:
		_vortex_outer.rotation.z = _t * 5.8
	if _vortex_inner:
		_vortex_inner.rotation.z = -_t * 4.1
	if _head_light:
		_head_light.position = head_pos
	for em in _wake_emitters:
		if em and is_instance_valid(em):
			em.position = head_pos


func _rebuild_ribbon_mesh() -> void:
	if _imm == null:
		return
	_imm.clear_surfaces()
	if _trail.size() < 2:
		return

	var smooth_pts := _sample_catmull_rom_trail()
	if smooth_pts.size() < 2:
		return

	_emit_ribbon_strip(smooth_pts, false)
	_emit_ribbon_strip(smooth_pts, true)


func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1) +
		(-p0 + p2) * t +
		(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
		(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _sample_catmull_rom_trail() -> Array[Vector3]:
	var valid_pts: Array[Vector3] = []
	for p in _trail:
		if valid_pts.is_empty() or valid_pts[-1].distance_squared_to(p) > 0.0004:
			valid_pts.append(p)
	var n := valid_pts.size()
	if n < 2:
		return valid_pts

	var smooth: Array[Vector3] = []
	const SUBDIVS := 3
	for i in range(n - 1):
		var p0 := valid_pts[maxi(0, i - 1)]
		var p1 := valid_pts[i]
		var p2 := valid_pts[i + 1]
		var p3 := valid_pts[mini(n - 1, i + 2)]
		for s in SUBDIVS:
			var t := float(s) / float(SUBDIVS)
			smooth.append(_catmull_rom(p0, p1, p2, p3, t))
	smooth.append(valid_pts[n - 1])
	return smooth


func _emit_ribbon_strip(pts: Array[Vector3], vertical: bool) -> void:
	var count := pts.size()
	if count < 2:
		return

	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in count:
		var u := float(i) / float(count - 1)
		var p := pts[i]
		var tangent := (pts[i] - pts[i + 1]) if i < count - 1 else (pts[i - 1] - pts[i])
		tangent.y = 0.0
		if tangent.length_squared() < 0.0001:
			tangent = Vector3(0.0, 0.0, -1.0)
		else:
			tangent = tangent.normalized()
		var half_w := lerpf(0.66, 0.20, u)
		if guide_mode:
			half_w *= 0.82 if dispatching else 0.52
		var side: Vector3
		if vertical:
			side = Vector3(0.0, half_w * 0.72, 0.0)
		else:
			var cross_v := tangent.cross(Vector3.UP)
			if cross_v.length_squared() < 0.0001:
				cross_v = Vector3.RIGHT
			side = cross_v.normalized() * half_w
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

	# 4. Active 3D Memory Rooms (e.g., wind gusts blowing leaves/curtains/minigames)
	tree.call_group("memory_room_3d", "on_wind_gust", head_pos, velocity_xz)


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
	burst.angle_max = 360.0
	burst.angular_velocity_min = -180.0
	burst.angular_velocity_max = 180.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.18, 0.18)
	burst.mesh = qm
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := Color(1.0, 0.90, 0.46, 0.96) if gold else Color(0.68, 0.92, 1.0, 0.94)
	burst.material_override = MatLib3D.make_ink_particle_mat(INK_SPARK_STAR_PATH, c)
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
		var qm := QuadMesh.new()
		qm.size = Vector2(0.22, 0.22)
		mote.mesh = qm
		mote.position = from_pos + Vector3((i - 1) * 0.25, 0.1 * float(i), 0.0)
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := MatLib3D.make_ink_particle_mat(INK_SPARK_STAR_PATH, Color(1.0, 0.92, 0.54, 0.95))
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mote.material_override = mat
		host.add_child(mote)
		var target := owner_player.global_position + Vector3(0.0, 1.35, 0.0)
		var tw := mote.create_tween()
		tw.tween_property(mote, "position", target, 0.36 + float(i) * 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(mote.queue_free)


# =====================================================================
# v3.5 — Esinti as a separate guide entity (yellow/white wind beam).
# Floats ahead toward the next objective, waits for the player, beckons
# when they stray, and on call (F / Sol Tık / E) flies out on autopilot
# to push shadows, wake lanterns/sparks and stir memory-room minigames,
# then returns to the player's side.
# =====================================================================
func start_guide(p: Node3D) -> void:
	owner_player = p
	guide_mode = true
	active = true
	_ending = false
	dispatching = false
	_sync_bounds_from_owner()
	head_pos = p.global_position + Vector3(1.1, 1.55, -2.2)
	_trail.clear()
	for i in 6:
		_trail.append(head_pos + Vector3(0.0, 0.0, 0.16 * float(i)))
	_apply_guide_look(false)
	_sync_head_visuals()
	_rebuild_ribbon_mesh()


func dispatch() -> bool:
	if not guide_mode or dispatching or owner_player == null or not is_instance_valid(owner_player):
		return false
	_sync_bounds_from_owner()
	dispatching = true
	_returning = false
	_dispatch_t = 0.0
	combo = 0
	kills = 0
	is_gold = false
	hitstop_timer = 0.0
	_hit_cds.clear()
	max_time = 3.6 if in_room else 4.6
	time_left = 3.0 if in_room else 3.6
	_apply_guide_look(true)
	Audio.play_sfx("wisp_chime", -9.0, 1.18)
	Audio.play_sfx("wing_flap", -11.0, 1.3)
	state_updated.emit(time_left, max_time, combo, is_gold)
	return true


func recall() -> void:
	if dispatching:
		_returning = true


func despawn() -> void:
	guide_mode = false
	dispatching = false
	queue_free()


func _sync_bounds_from_owner() -> void:
	if owner_player == null or not is_instance_valid(owner_player):
		return
	in_room = bool(owner_player.get("in_room"))
	var bmin = owner_player.get("bounds_min")
	var bmax = owner_player.get("bounds_max")
	if bmin is Vector2 and bmax is Vector2:
		bounds_min = bmin
		bounds_max = bmax


func _apply_guide_look(dispatch_on: bool) -> void:
	if not dispatch_on:
		is_gold = false
	if _ribbon_mat:
		_ribbon_mat.set_shader_parameter("core_color", GUIDE_CORE)
		_ribbon_mat.set_shader_parameter("edge_color", GUIDE_EDGE)
		_ribbon_mat.set_shader_parameter("intensity", 1.0 if dispatch_on else 0.56)
		_ribbon_mat.set_shader_parameter("fade_alpha", 0.9 if dispatch_on else 0.55)
	if _vortex_outer:
		_vortex_outer.modulate = Color(1.0, 0.93, 0.72, 0.90 if dispatch_on else 0.62)
	if _vortex_inner:
		_vortex_inner.modulate = Color(1.0, 0.97, 0.84, 0.88 if dispatch_on else 0.60)
	if _head_light:
		_head_light.light_color = GUIDE_LIGHT
		_head_light.light_energy = 1.8 if dispatch_on else 0.8
		_head_light.omni_range = 5.6 if dispatch_on else 3.6
	if _wake_motes_mat:
		_wake_motes_mat.albedo_color = Color(1.0, 0.94, 0.70, 0.86)
	for i in _wake_emitters.size():
		var em := _wake_emitters[i]
		if em and is_instance_valid(em):
			# idle: only the soft motes drift; leaves tumble only while she works
			em.emitting = dispatch_on or i == _wake_emitters.size() - 1


func _finish_dispatch() -> void:
	if not dispatching:
		return
	dispatching = false
	_returning = false
	_apply_guide_look(false)
	state_updated.emit(0.0, max_time, combo, false)
	dispatch_finished.emit(combo, kills)


func _guide_process(delta: float) -> void:
	if owner_player == null or not is_instance_valid(owner_player):
		return
	_sync_bounds_from_owner()
	var pp := owner_player.global_position
	if _xz_dist(head_pos, pp) > 16.0:
		# player teleported (room enter / exit): re-join at their shoulder
		if dispatching:
			_finish_dispatch()
		head_pos = pp + Vector3(1.1, 1.55, -2.2)
		_trail.clear()
		_trail.append(head_pos)
	var paused := Dialog.is_open or PauseMenu.is_open
	if dispatching and not paused:
		_guide_dispatch_step(delta, pp)
	elif not paused:
		_guide_idle_step(delta, pp)
	_push_trail_point(head_pos)
	_sync_head_visuals()
	_rebuild_ribbon_mesh()


func _guide_idle_step(delta: float, pp: Vector3) -> void:
	# v3.5: a separate being — she drifts 1.7–3 m AHEAD of the spirit toward the
	# goal, a little off to the side, and never sits on top of the player.
	var anchor := pp + Vector3(1.0, 0.0, -2.2)
	var beckoning := false
	if guide_goal != Vector3.INF:
		var to_goal := Vector3(guide_goal.x - pp.x, 0.0, guide_goal.z - pp.z)
		var dg := to_goal.length()
		if dg > 0.7:
			var lead_dir := to_goal / dg
			var side_dir := Vector3(-lead_dir.z, 0.0, lead_dir.x)
			if side_dir.x < 0.0:
				side_dir = -side_dir
			var lead := clampf(dg - 0.5, 2.2, GUIDE_LEAD + 0.4)
			anchor = pp + lead_dir * lead + side_dir * 0.95
			var vel = owner_player.get("velocity")
			if vel is Vector3:
				var v2 := Vector3(vel.x, 0.0, vel.z)
				if v2.length() > 1.0 and v2.normalized().dot(lead_dir) < -0.35:
					beckoning = true
					anchor = pp + lead_dir * 2.0 + side_dir * 0.5
	_beckon = move_toward(_beckon, 1.0 if beckoning else 0.0, delta * 2.5)
	var swirl := Vector3(cos(_t * 2.3) * 0.42, 0.0, sin(_t * 2.3) * 0.30)
	var target := anchor + swirl
	target.x = clampf(target.x, bounds_min.x - 0.4, bounds_max.x + 0.4)
	target.z = clampf(target.z, bounds_min.y - 0.4, bounds_max.y + 0.4)
	target.y = 1.55 + sin(_t * 3.1) * 0.16 + _beckon * 0.25
	var prev := head_pos
	head_pos = head_pos.lerp(target, clampf(delta * (3.2 + _beckon * 2.2), 0.0, 1.0))
	# keep-out: push her back out if the spirit walks into her
	var sep := Vector3(head_pos.x - pp.x, 0.0, head_pos.z - pp.z)
	if sep.length() < GUIDE_MIN_SEP:
		var dir := sep.normalized() if sep.length() > 0.05 else Vector3(0.6, 0.0, -0.8).normalized()
		var fixed := pp + dir * GUIDE_MIN_SEP
		head_pos.x = fixed.x
		head_pos.z = fixed.z
	# short wake: while idle the old tail reels in behind her instead of lingering
	var k := clampf(delta * 2.6, 0.0, 1.0)
	for i in range(1, _trail.size()):
		_trail[i] = _trail[i].lerp(_trail[i - 1], k)
	var mv := Vector3(head_pos.x - prev.x, 0.0, head_pos.z - prev.z)
	if mv.length() > 0.001:
		velocity_xz = mv.normalized()
	if _head_light:
		_head_light.light_energy = 0.8 + _beckon * 0.7 + sin(_t * 4.0) * 0.1


func _nearest_guide_target(pp: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	var seek := 14.0 if in_room else GUIDE_SEEK_RADIUS
	for tpos in _collect_magnet_targets():
		if _xz_dist(tpos, pp) > seek:
			continue
		var d := _xz_dist(tpos, head_pos)
		if d < best_d:
			best_d = d
			best = tpos
	return best


func _guide_dispatch_step(delta: float, pp: Vector3) -> void:
	_dispatch_t += delta
	for k in _hit_cds.keys():
		_hit_cds[k] = float(_hit_cds[k]) - delta
		if float(_hit_cds[k]) <= 0.0:
			_hit_cds.erase(k)
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - delta)
		return
	var dest := Vector3.INF
	if not _returning and time_left > 0.0:
		dest = _nearest_guide_target(pp)
		if dest == Vector3.INF and _dispatch_t > 0.45:
			_returning = true
	if time_left <= 0.0:
		_returning = true
	if _returning or dest == Vector3.INF:
		dest = pp + Vector3(1.1, 0.0, -2.0)
	var to := Vector3(dest.x - head_pos.x, 0.0, dest.z - head_pos.z)
	if to.length() > 0.05:
		var cur_ang := atan2(velocity_xz.x, velocity_xz.z)
		var tgt_ang := atan2(to.x, to.z)
		var step := clampf(wrapf(tgt_ang - cur_ang, -PI, PI), -12.0 * delta, 12.0 * delta)
		velocity_xz = Vector3(sin(cur_ang + step), 0.0, cos(cur_ang + step)).normalized()
	var speed := (7.6 if in_room else 9.6) * (1.15 if _returning else 1.0)
	head_pos += velocity_xz * minf(speed * delta, to.length() + 0.3)
	head_pos.x = clampf(head_pos.x, bounds_min.x, bounds_max.x)
	head_pos.z = clampf(head_pos.z, bounds_min.y, bounds_max.y)
	head_pos.y = lerpf(head_pos.y, 1.15 + sin(_t * 6.0) * 0.18, clampf(delta * 8.0, 0.0, 1.0))
	if not _returning:
		_check_interactions()
	time_left = maxf(0.0, time_left - delta)
	state_updated.emit(time_left, max_time, combo, is_gold)
	if (_returning and to.length() < 1.0) or _dispatch_t > 9.0:
		_finish_dispatch()
