class_name Player3D
extends CharacterBody3D
## v3.4 Floating Legless 3D Cel-Shaded Spirit Protagonist in Esinti.
## Features:
##   - Real 3D chibi rig (big head, 360° hair, jacket, shirt + tie, arms) with #241816 ink hull outline
##   - Swaying 3D ghost tail: the lower body fades out like a spirit (spirit_tail.gdshader)
##   - Team's 4 hand-drawn expressions projected as a face decal on the head (hero_face_*.png)
##   - Anti-climb flat-bottom CylinderShape3D + FLOATING motion mode clamped to Y = 0
##   - High ~44° 3/4 top-down camera (GTA / Hades) in corridor AND rooms + automatic occluder cutaway
##   - Controllable 3D Esinti Wind Form with manual release (LMB / F / Space / RMB)

signal attacked
signal overhead_changed(active: bool)
signal wind_started
signal wind_ended
signal wind_hud_updated(active: bool, time_left: float, max_time: float, combo: int, is_gold: bool)

const HERO_SPIRIT_TEX := "res://assets/art/hero_face_neutral.png"
const EXPR_TEXTURES := {
	&"neutral": "res://assets/art/hero_face_neutral.png",
	&"surprised": "res://assets/art/hero_face_surprised.png",
	&"sad": "res://assets/art/hero_face_sad.png",
	&"angry": "res://assets/art/hero_face_angry.png",
	&"peek": "res://assets/art/hero_face_peek.png",
}
const CORRIDOR_HEIGHT_M := 2.42
const ROOM_HEIGHT_M := 2.42

const INK := Color(0.141, 0.094, 0.086, 1.0) # #241816 espresso ink
const SKIN := Color(0.93, 0.78, 0.69)
const HAIR := Color(0.28, 0.27, 0.29)
const JACKET := Color(0.37, 0.355, 0.35)
const TIE := Color(0.25, 0.22, 0.48)
const SHIRT := Color(0.96, 0.94, 0.91)

## High 3/4 camera: pitch ~44° down, camera distance from the look anchor.
const CAM_PITCH_DEG := 44.0
const CAM_DIST_CORRIDOR := 12.6
const CAM_DIST_ROOM := 11.4
const CAM_OVERHEAD_PITCH_DEG := 64.0
const CAM_DIST_OVERHEAD := 15.5
const CAM_LOOK_H := 0.95

const BASE_SPEED := 6.6
const ACCEL := 44.0
const ATTACK_COOLDOWN := 0.65

@export var attack_damage := 1

var camera: Camera3D
var hero_mesh: MeshInstance3D   # head mesh, carries the face decal
var hero_mat: ShaderMaterial    # head material (face_tex = current expression)
var visual_root: Node3D
var body_pivot: Node3D
var head_pivot: Node3D
var tail_mesh: MeshInstance3D
var tail_mat: ShaderMaterial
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
var _wind_launch_grace := 0.0
var _attack_timer := 0.0
var _expr_timer := 0.0
var _expr_pop := 0.0
var _knock := Vector3.ZERO
var _fov_kick := 0.0
var _shake := 0.0
var _cur_lean := 0.0
var _overhead_blend := 0.0
var _is_peeking := false
var _peek_tween: Tween
var _dust: CPUParticles3D
var _cam_pos := Vector3(0.0, 9.0, 9.0)
var _cam_look := Vector3(0.0, 0.95, 0.0)
var _wings_node: Node3D
var _expr_cache := {}
var _body_mats: Array[ShaderMaterial] = []
var _arms: Array[Node3D] = []
var _yaw := 0.0
var _idle_t := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 1
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	axis_lock_linear_y = true
	safe_margin = 0.02

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.36
	cyl.height = 2.1
	col.shape = cyl
	col.position = Vector3(0.0, 1.05, 0.0)
	add_child(col)

	_build_spirit_visual()
	_build_glide_motes()

	var hero_fill := OmniLight3D.new()
	hero_fill.light_color = Color(0.86, 0.90, 1.0)
	hero_fill.light_energy = 0.42
	hero_fill.omni_range = 3.8
	hero_fill.position = Vector3(0.0, 2.6, 1.4)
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


func _get_expr_tex(mood: StringName) -> Texture2D:
	if _expr_cache.has(mood) and _expr_cache[mood] != null:
		return _expr_cache[mood] as Texture2D
	var path: String = String(EXPR_TEXTURES.get(mood, HERO_SPIRIT_TEX))
	var tex := MatLib3D._tex(path)
	if tex:
		_expr_cache[mood] = tex
	return tex


func _base_visual_scale() -> Vector3:
	var ratio := (ROOM_HEIGHT_M / CORRIDOR_HEIGHT_M) if in_room else 1.0
	return Vector3.ONE * ratio


# ---------------------------------------------------------------- 3D rig
func _hero_part_mat(col: Color, with_face: bool = false, ink: float = 0.022) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hero_toon.gdshader") as Shader
	m.set_shader_parameter("albedo_color", col)
	m.set_shader_parameter("use_face", with_face)
	if ink > 0.0:
		var om := ShaderMaterial.new()
		om.shader = load("res://shaders/ink_outline.gdshader") as Shader
		om.set_shader_parameter("thickness", ink)
		om.set_shader_parameter("outline_color", INK)
		m.next_pass = om
	_body_mats.append(m)
	return m


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = sc
	parent.add_child(mi)
	return mi


func _build_spirit_visual() -> void:
	visual_root = Node3D.new()
	visual_root.name = "HeroVisual"
	add_child(visual_root)

	for mood in EXPR_TEXTURES:
		_get_expr_tex(mood)

	body_pivot = Node3D.new()
	body_pivot.name = "SpiritRig3D"
	visual_root.add_child(body_pivot)

	var skin_m := _hero_part_mat(SKIN)
	var jacket_m := _hero_part_mat(JACKET)
	var hair_m := _hero_part_mat(HAIR, false, 0.026)
	var tie_m := _hero_part_mat(TIE, false, 0.012)
	var shirt_m := _hero_part_mat(SHIRT, false, 0.012)

	# --- Ghost tail: the lower body tapers and fades out like a spirit
	var tm := CylinderMesh.new()
	tm.top_radius = 0.31
	tm.bottom_radius = 0.035
	tm.height = 1.0
	tm.radial_segments = 18
	tm.rings = 12
	tail_mat = ShaderMaterial.new()
	tail_mat.shader = load("res://shaders/spirit_tail.gdshader") as Shader
	tail_mat.set_shader_parameter("half_height", 0.5)
	tail_mesh = _part(body_pivot, tm, tail_mat, Vector3(0.0, 0.52, 0.0))
	tail_mesh.name = "GhostTail"
	tail_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# --- Torso: jacket, white collar, tie
	var torso := CylinderMesh.new()
	torso.top_radius = 0.235
	torso.bottom_radius = 0.315
	torso.height = 0.62
	torso.radial_segments = 20
	_part(body_pivot, torso, jacket_m, Vector3(0.0, 1.31, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.82)).name = "Jacket"
	var collar := PrismMesh.new()
	collar.size = Vector3(0.26, 0.2, 0.05)
	_part(body_pivot, collar, shirt_m, Vector3(0.0, 1.53, 0.17), Vector3(-14.0, 0.0, 180.0)).name = "Collar"
	var knot := BoxMesh.new()
	knot.size = Vector3(0.08, 0.07, 0.05)
	_part(body_pivot, knot, tie_m, Vector3(0.0, 1.55, 0.205), Vector3(-14.0, 0.0, 0.0)).name = "TieKnot"
	var tie := PrismMesh.new()
	tie.size = Vector3(0.12, 0.40, 0.035)
	_part(body_pivot, tie, tie_m, Vector3(0.0, 1.33, 0.235), Vector3(-9.0, 0.0, 180.0)).name = "Tie"

	# --- Arms (jacket sleeves) + hands
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		var arm_pivot := Node3D.new()
		arm_pivot.name = "Arm_%d" % i
		arm_pivot.position = Vector3(0.27 * sx, 1.56, 0.0)
		body_pivot.add_child(arm_pivot)
		var sleeve := CapsuleMesh.new()
		sleeve.radius = 0.08
		sleeve.height = 0.5
		_part(arm_pivot, sleeve, jacket_m, Vector3(0.03 * sx, -0.22, 0.0), Vector3(0.0, 0.0, 9.0 * sx))
		var hand := SphereMesh.new()
		hand.radius = 0.072
		hand.height = 0.144
		_part(arm_pivot, hand, skin_m, Vector3(0.07 * sx, -0.5, 0.02))
		_arms.append(arm_pivot)

	var neck := CylinderMesh.new()
	neck.top_radius = 0.075
	neck.bottom_radius = 0.085
	neck.height = 0.16
	_part(body_pivot, neck, skin_m, Vector3(0.0, 1.66, 0.0))

	# --- Chibi head: face-decal sphere + ears + 360° hair cap + fringe + spikes
	head_pivot = Node3D.new()
	head_pivot.name = "Head"
	head_pivot.position = Vector3(0.0, 1.98, 0.0)
	body_pivot.add_child(head_pivot)

	hero_mat = _hero_part_mat(SKIN, true)
	hero_mat.set_shader_parameter("face_rect", Vector4(0.0, -0.075, 0.27, 0.255))
	var ftex := _get_expr_tex(&"neutral")
	if ftex:
		hero_mat.set_shader_parameter("face_tex", ftex)
	var head := SphereMesh.new()
	head.radius = 0.4
	head.height = 0.8
	head.radial_segments = 32
	head.rings = 18
	hero_mesh = _part(head_pivot, head, hero_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.96, 0.93))
	hero_mesh.name = "HeadFace"

	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		var ear := SphereMesh.new()
		ear.radius = 0.075
		ear.height = 0.15
		_part(head_pivot, ear, skin_m, Vector3(0.385 * sx, -0.04, -0.01), Vector3.ZERO, Vector3(0.6, 1.0, 0.9))

	var cap := SphereMesh.new()
	cap.radius = 0.43
	cap.height = 0.43
	cap.is_hemisphere = true
	cap.radial_segments = 32
	cap.rings = 10
	_part(head_pivot, cap, hair_m, Vector3(0.0, 0.035, -0.025), Vector3(-30.0, 0.0, 0.0), Vector3(1.03, 1.0, 1.0)).name = "HairCap"
	var nape := SphereMesh.new()
	nape.radius = 0.38
	nape.height = 0.7
	_part(head_pivot, nape, hair_m, Vector3(0.0, -0.03, -0.12), Vector3.ZERO, Vector3(1.04, 0.95, 0.82)).name = "HairBack"
	var fringe := [[-0.24, 0.17, 0.27, -10.0], [-0.12, 0.14, 0.325, 4.0], [0.0, 0.16, 0.34, -6.0], [0.13, 0.14, 0.325, 8.0], [0.25, 0.17, 0.27, 12.0]]
	for spec in fringe:
		var strand := PrismMesh.new()
		strand.size = Vector3(0.15, 0.2, 0.07)
		_part(head_pivot, strand, hair_m, Vector3(spec[0], spec[1], spec[2]), Vector3(-28.0, float(spec[0]) * 70.0, 180.0 + float(spec[3])))
	var spikes := [[-0.12, 0.42, 0.02, -22.0, 10.0], [0.08, 0.44, -0.05, 18.0, -12.0], [0.0, 0.36, -0.24, -52.0, 0.0], [0.2, 0.33, -0.15, 30.0, -40.0], [-0.2, 0.32, -0.16, -30.0, 38.0]]
	for spec in spikes:
		var spike := CylinderMesh.new()
		spike.top_radius = 0.0
		spike.bottom_radius = 0.085
		spike.height = 0.2
		spike.radial_segments = 6
		_part(head_pivot, spike, hair_m, Vector3(spec[0], spec[1], spec[2]), Vector3(spec[3], 0.0, spec[4]))

	visual_root.add_child(MatLib3D.make_contact_shadow(0.95))


func _set_body_param(param: StringName, value: Variant) -> void:
	for m in _body_mats:
		if m:
			m.set_shader_parameter(param, value)
	if tail_mat and (param == &"ember_warmth" or param == &"ghost" or param == &"light_scale"):
		tail_mat.set_shader_parameter(param, value)


func _build_glide_motes() -> void:
	_dust = CPUParticles3D.new()
	_dust.position = Vector3(0.0, 0.18, 0.0)
	_dust.amount = 10
	_dust.lifetime = 0.65
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.24, 0.05, 0.18)
	_dust.direction = Vector3(0.0, 1.0, 0.0)
	_dust.spread = 38.0
	_dust.gravity = Vector3(0.0, 0.45, 0.0)
	_dust.initial_velocity_min = 0.20
	_dust.initial_velocity_max = 0.52
	_dust.angle_max = 360.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.11, 0.11)
	_dust.mesh = qm
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust.material_override = MatLib3D.make_ink_particle_mat("res://assets/fx/ink_mote.png", Color(0.86, 0.92, 1.0, 0.42))
	_dust.emitting = false
	add_child(_dust)


func set_expression(mood: StringName, duration: float = 0.0) -> void:
	var m := mood if EXPR_TEXTURES.has(mood) else &"neutral"
	var prev := current_expression
	current_expression = m
	_expr_timer = maxf(0.0, duration)
	if (m == &"surprised" or m == &"angry") and m != prev:
		_expr_pop = 0.14 if m == &"surprised" else 0.11
	if hero_mat == null:
		return
	var tex: Texture2D = _get_expr_tex(m)
	if tex:
		hero_mat.set_shader_parameter("face_tex", tex)


func reset_expression() -> void:
	_expr_timer = 0.0
	set_expression(base_expression, 0.0)


func play_door_peek(active: bool) -> void:
	if _is_peeking == active:
		return
	_is_peeking = active
	if _peek_tween and is_instance_valid(_peek_tween):
		_peek_tween.kill()

	var base_sc := _base_visual_scale()
	if active:
		var peek_tex := _get_expr_tex(&"peek")
		if hero_mat and peek_tex:
			hero_mat.set_shader_parameter("face_tex", peek_tex)
		current_expression = &"peek"
		_expr_timer = 0.0
		_peek_tween = create_tween().set_parallel(true)
		if visual_root:
			var lean_z := -float(facing) * 6.0
			_peek_tween.tween_property(visual_root, "rotation_degrees", Vector3(-6.0, 0.0, lean_z), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_peek_tween.tween_property(visual_root, "scale", base_sc * Vector3(1.04, 0.96, 1.04), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if head_pivot:
			_peek_tween.tween_property(head_pivot, "rotation_degrees:z", float(facing) * 14.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		_peek_tween = create_tween().set_parallel(true)
		if visual_root:
			_peek_tween.tween_property(visual_root, "rotation_degrees", Vector3.ZERO, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_peek_tween.tween_property(visual_root, "scale", base_sc, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if head_pivot:
			_peek_tween.tween_property(head_pivot, "rotation_degrees:z", 0.0, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if not wind_active:
			reset_expression()


func _on_memory_resolved(_id: StringName, _redeemed: bool) -> void:
	sync_moral_state()


func sync_moral_state() -> void:
	var diff := clampf(float(GameState.yellow_count - GameState.black_count) / 3.0, -1.0, 1.0)
	_set_body_param(&"ember_warmth", diff)
	base_expression = &"sad" if GameState.black_count > GameState.yellow_count else &"neutral"
	if _expr_timer <= 0.0 and not wind_active and not Dialog.is_open and not _is_peeking:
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
	_set_body_param(&"light_scale", 1.0)
	room_origin = Vector3.ZERO
	bounds_min = Vector2(-4.35, -85.0)
	bounds_max = Vector2(4.35, 5.2)
	if _is_peeking:
		play_door_peek(false)
	elif visual_root:
		visual_root.scale = _base_visual_scale()


func set_room_bounds(min_xz: Vector2, max_xz: Vector2, origin: Vector3 = Vector3(140.0, 0.0, 0.0)) -> void:
	in_room = true
	_set_body_param(&"light_scale", 0.5)
	room_origin = origin
	bounds_min = min_xz
	bounds_max = max_xz
	overhead_toggled = false
	_sync_overhead_state()
	if _is_peeking:
		play_door_peek(false)
	elif visual_root:
		visual_root.scale = _base_visual_scale()


# ---------------------------------------------------------------- camera
static func _orbit_offset(pitch_deg: float, dist: float) -> Vector3:
	var p := deg_to_rad(pitch_deg)
	return Vector3(0.0, sin(p) * dist, cos(p) * dist)


func _room_anchor() -> Vector3:
	var anchor := global_position.lerp(active_wind.head_pos, 0.45) if (wind_active and is_instance_valid(active_wind)) else global_position
	# Follow the spirit loosely so the whole room stays framed (GTA/Hades high 3/4).
	var lx := clampf((anchor.x - room_origin.x) * 0.55, -2.6, 2.6)
	var lz := clampf((anchor.z - room_origin.z) * 0.45, -1.2, 0.8)
	return room_origin + Vector3(lx, CAM_LOOK_H, lz - 0.35)


func _corridor_targets(blend: float) -> Array:
	var track := global_position.lerp(active_wind.head_pos, 0.45) if (wind_active and is_instance_valid(active_wind)) else global_position
	var look := Vector3(track.x * 0.35, CAM_LOOK_H, track.z - 0.6)
	var off_n := _orbit_offset(CAM_PITCH_DEG, CAM_DIST_CORRIDOR)
	var off_o := _orbit_offset(CAM_OVERHEAD_PITCH_DEG, CAM_DIST_OVERHEAD)
	return [look + off_n.lerp(off_o, blend), look]


func snap_camera() -> void:
	if camera == null:
		return
	if in_room:
		_cam_look = _room_anchor()
		_cam_pos = _cam_look + _orbit_offset(CAM_PITCH_DEG, CAM_DIST_ROOM)
		camera.global_position = _cam_pos
		camera.look_at(_cam_look, Vector3.UP)
		camera.rotation_degrees.z = 0.0
		camera.fov = 42.0
		_update_cutaway()
		return

	var tg := _corridor_targets(0.0)
	_cam_pos = tg[0]
	_cam_look = tg[1]
	camera.global_position = _cam_pos
	camera.look_at(_cam_look, Vector3.UP)
	camera.rotation_degrees.z = 0.0
	camera.fov = 46.0
	_update_cutaway()


## Hides walls / arches / props (group "cutaway") that sit between the high camera and the spirit.
func _update_cutaway() -> void:
	if camera == null or not is_inside_tree():
		return
	var cam_z := camera.global_position.z
	var pz := global_position.z
	for n in get_tree().get_nodes_in_group("cutaway"):
		var n3 := n as Node3D
		if n3 == null or not n3.is_inside_tree():
			continue
		var np := n3.global_position
		if absf(np.x - global_position.x) > 40.0:
			continue
		var margin := float(n3.get_meta("cutaway_margin", 1.4))
		var hide_it := np.z > pz + margin and np.z < cam_z + 2.0
		if overhead_active and not in_room and n3.has_meta("overhead_hide"):
			hide_it = true
		n3.visible = not hide_it


func set_overhead_view(active: bool) -> void:
	overhead_toggled = active
	_sync_overhead_state()


func _sync_overhead_state() -> void:
	var hold_rmb: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not wind_active and not is_locked() and not Dialog.is_open
	var next: bool = overhead_toggled or hold_rmb
	if next != overhead_active:
		overhead_active = next
		overhead_changed.emit(overhead_active)


func knockback(impulse_xz: Vector2) -> void:
	_knock = Vector3(impulse_xz.x, 0.0, impulse_xz.y)


func add_spirit_wisp(is_gold: bool) -> Node3D:
	var orb := MatLib3D.make_spirit_orb(is_gold, 0.16)
	orb.position = global_position + Vector3(0.0, 1.6, 0.5)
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
		_wings_node.position = Vector3(0.0, 0.75, -0.25)
		add_child(_wings_node)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if wind_active and _wind_launch_grace <= 0.0 and not Dialog.is_open and not PauseMenu.is_open and not is_locked():
		if event.is_action_pressed("attack") or event.is_action_pressed("skip_dialog") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
			get_viewport().set_input_as_handled()
			release_wind()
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
	_wind_launch_grace = maxf(0.0, _wind_launch_grace - delta)
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_fov_kick = lerpf(_fov_kick, 0.0, clampf(delta * 9.0, 0.0, 1.0))
	_shake = maxf(0.0, _shake - delta * 1.45)

	if _expr_timer > 0.0:
		_expr_timer = maxf(0.0, _expr_timer - delta)
		if _expr_timer <= 0.0 and not wind_active and not Dialog.is_open and not _is_peeking:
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
	_update_cutaway()


func _animate_spirit(delta: float, move_2d: Vector2) -> void:
	if body_pivot == null or hero_mat == null:
		return
	if not _is_peeking:
		if move_2d.x < -0.1:
			facing = -1
		elif move_2d.x > 0.1:
			facing = 1

	var moving := move_2d.length() > 0.12 and not is_locked() and not wind_active and not _is_peeking
	if _dust:
		_dust.emitting = moving
	if moving and _glide_sfx_cd <= 0.0:
		_glide_sfx_cd = 0.62
		Audio.play_sfx("whisper", -24.0, randf_range(1.15, 1.35))

	# 360° turn toward travel; idle / dialog -> the spirit slowly turns its face back to the camera.
	_idle_t = 0.0 if moving else _idle_t + delta
	var want_yaw := _yaw
	if moving:
		want_yaw = atan2(move_2d.x, move_2d.y)
	elif _is_peeking:
		want_yaw = PI
	elif _idle_t > 1.1 or Dialog.is_open or is_locked():
		want_yaw = 0.0
	_yaw = lerp_angle(_yaw, want_yaw, clampf(delta * (11.0 if moving else 4.0), 0.0, 1.0))
	body_pivot.rotation.y = _yaw

	var want_lean := clampf(move_2d.length(), 0.0, 1.0) if moving else (0.35 if _is_peeking else 0.0)
	_cur_lean = lerpf(_cur_lean, want_lean, clampf(delta * 8.0, 0.0, 1.0))

	var hover := 0.06 + sin(_t * 2.4) * 0.05 + _cur_lean * 0.04
	body_pivot.position.y = lerpf(body_pivot.position.y, hover, clampf(delta * 9.0, 0.0, 1.0))
	body_pivot.rotation.x = lerpf(body_pivot.rotation.x, deg_to_rad(10.0) * _cur_lean, clampf(delta * 8.0, 0.0, 1.0))

	_expr_pop = lerpf(_expr_pop, 0.0, clampf(delta * 12.0, 0.0, 1.0))
	var breath := sin(_t * 2.6) * 0.02
	if head_pivot:
		head_pivot.scale = Vector3(1.0 - _expr_pop * 0.3, 1.0 + _expr_pop + breath * 0.5, 1.0 - _expr_pop * 0.3)
		var nod := -0.12 if Dialog.is_open else 0.0
		head_pivot.rotation.x = lerpf(head_pivot.rotation.x, nod, clampf(delta * 6.0, 0.0, 1.0))
		if not _is_peeking:
			head_pivot.rotation.z = sin(_t * 1.3) * 0.045
	var flash := clampf(_attack_timer / 0.34, 0.0, 1.0)
	for i in _arms.size():
		var arm := _arms[i]
		var sgn := -1.0 if i == 0 else 1.0
		var swing := sin(_t * 2.0 + float(i) * 1.7) * 0.10 - _cur_lean * 0.55
		if flash > 0.0:
			swing = -1.5 * flash
		arm.rotation.x = swing
		arm.rotation.z = sgn * (0.06 + breath)

	if tail_mat:
		tail_mat.set_shader_parameter("lean", _cur_lean)
		tail_mat.set_shader_parameter("sway", 1.0 + _cur_lean * 1.35 + absf(sin(_t * 1.8)) * 0.12)
	_set_body_param(&"attack_flash", flash)

	if visual_root and not _is_peeking:
		visual_root.rotation_degrees.z = lerpf(visual_root.rotation_degrees.z, -move_2d.x * 4.0, clampf(delta * 9.0, 0.0, 1.0))
		visual_root.rotation_degrees.x = lerpf(visual_root.rotation_degrees.x, 0.0, clampf(delta * 9.0, 0.0, 1.0))


func _update_wisps(delta: float) -> void:
	for i in wisp_trail_wisps.size():
		var w = wisp_trail_wisps[i]
		if not is_instance_valid(w):
			continue
		var ang := _t * (1.3 if overhead_active else 0.9) + float(i) * TAU / maxf(1.0, float(wisp_trail_wisps.size()))
		var rad := 1.45 if overhead_active else 1.05
		var target := global_position + Vector3(cos(ang) * rad, 1.55 + sin(_t * 2.1 + float(i)) * 0.18, sin(ang) * rad + 0.3)
		w.global_position = w.global_position.lerp(target, clampf(delta * 5.0, 0.0, 1.0))
		var sc := 1.45 if overhead_active else 0.95
		w.scale = w.scale.lerp(Vector3.ONE * sc, clampf(delta * 6.0, 0.0, 1.0))


func _update_camera(delta: float) -> void:
	if camera == null or camera_override:
		return

	var shake_off := Vector3.ZERO
	if _shake > 0.005:
		shake_off = Vector3(randf_range(-_shake, _shake), randf_range(-_shake, _shake), 0.0)

	if in_room:
		_overhead_blend = 0.0
		var target_look := _room_anchor()
		var target_pos := target_look + _orbit_offset(CAM_PITCH_DEG, CAM_DIST_ROOM)
		var lerp_t := clampf(delta * 6.5, 0.0, 1.0)
		_cam_pos = _cam_pos.lerp(target_pos, lerp_t)
		_cam_look = _cam_look.lerp(target_look, lerp_t)
		camera.global_position = _cam_pos + shake_off
		camera.look_at(_cam_look, Vector3.UP)
		camera.rotation_degrees.z = 0.0
		camera.fov = 42.0 + _fov_kick * 0.35
		return

	_overhead_blend = lerpf(_overhead_blend, 1.0 if overhead_active else 0.0, clampf(delta * 5.5, 0.0, 1.0))
	var tg := _corridor_targets(_overhead_blend)
	var target_fov := lerpf(46.0, 50.0, _overhead_blend) + _fov_kick
	if wind_active:
		target_fov += 2.0
	_cam_pos = _cam_pos.lerp(tg[0], clampf(delta * 8.2, 0.0, 1.0))
	_cam_look = _cam_look.lerp(tg[1], clampf(delta * 9.5, 0.0, 1.0))
	camera.global_position = _cam_pos + shake_off
	camera.look_at(_cam_look, Vector3.UP)
	camera.rotation_degrees.z = 0.0
	camera.fov = target_fov


func attack() -> void:
	if wind_active or _wind_cd > 0.0 or is_locked() or Dialog.is_open or PauseMenu.is_open:
		return
	if _is_peeking:
		play_door_peek(false)
	_attack_timer = 0.34
	_fov_kick = 2.4
	_wind_launch_grace = 0.18
	wind_active = true
	set_expression(&"angry", 0.0)
	_set_body_param(&"ghost", 1.0)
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


func release_wind() -> void:
	if wind_active and active_wind and is_instance_valid(active_wind):
		if active_wind.has_method("release_wind"):
			active_wind.release_wind()
		else:
			active_wind.end_wind()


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
	_wind_launch_grace = 0.0
	_set_body_param(&"ghost", 0.0)
	if not Dialog.is_open and not _is_peeking:
		reset_expression()
	wind_hud_updated.emit(false, 0.0, 1.0, 0, false)
	wind_ended.emit()
