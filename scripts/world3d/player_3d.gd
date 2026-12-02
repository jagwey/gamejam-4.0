class_name Player3D
extends CharacterBody3D
## v3.4 Floating Legless 3D Cel-Shaded Spirit Protagonist in Esinti.
## Features:
##   - Real 3D chibi rig (big head, 360° hair, jacket, shirt + tie, arms) with #241816 ink hull outline
##   - Swaying 3D ghost tail: the lower body fades out like a spirit (spirit_tail.gdshader)
##   - Team's 4 hand-drawn expressions projected as a face decal on the head (hero_face_*.png)
##   - Anti-climb flat-bottom CylinderShape3D + FLOATING motion mode clamped to Y = 0
##   - High ~44° 3/4 top-down camera (GTA / Hades) in corridor AND rooms + automatic occluder cutaway
##   - v3.5: broken wings (no flight); Esinti is a separate guide entity called with F / LMB / E

signal attacked
signal overhead_changed(active: bool)
signal wind_started
signal wind_ended
signal wind_hud_updated(active: bool, time_left: float, max_time: float, combo: int, is_gold: bool)
signal hp_changed(hp: int, max_hp: int)
signal damaged(amount: int)
signal died

const HERO_SPIRIT_TEX := "res://assets/art/hero_face_neutral.png"
const EXPR_TEXTURES := {
	&"neutral": "res://assets/art/hero_face_neutral.png",
	&"surprised": "res://assets/art/hero_face_surprised.png",
	&"sad": "res://assets/art/hero_face_sad.png",
	&"angry": "res://assets/art/hero_face_angry.png",
	&"peek": "res://assets/art/hero_face_peek.png",
}
const CORRIDOR_HEIGHT_M := 2.42
const ROOM_HEIGHT_M := 2.25  # v3.4.1: spirit ~7% smaller in rooms so paper NPCs read in proportion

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

# v3.6 health ("ruh kıvılcımları"): never game over — main_3d respawns at the checkpoint.
const MAX_HP := 4
const INVULN_TIME := 1.25
var max_hp := MAX_HP
var hp := MAX_HP
var dead := false
var _invuln := 0.0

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
## v3.5: tall NPC to keep in frame (Archangel); Vector3.INF = none.
var camera_focus := Vector3.INF
var _focus_w := 0.0
var bounds_min := Vector2(-4.35, -85.5)
var bounds_max := Vector2(4.35, 5.5)

var current_expression: StringName = &"neutral"
var base_expression: StringName = &"neutral"
var wind_active := false
var active_wind: WindGust3D
var esinti: WindGust3D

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

	_build_broken_wings()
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
	sync_wing_repair()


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
	var anchor := global_position
	# Follow the spirit loosely so the whole room stays framed (GTA/Hades high 3/4).
	var lx := clampf((anchor.x - room_origin.x) * 0.55, -2.6, 2.6)
	var lz := clampf((anchor.z - room_origin.z) * 0.45, -1.2, 0.8)
	return room_origin + Vector3(lx, CAM_LOOK_H, lz - 0.35)


## v3.5: framing weight (0..1) toward a tall NPC ahead (set by main via camera_focus),
## so the Archangel stays fully in frame below the objective banner.
func _focus_weight() -> float:
	if camera_focus == Vector3.INF:
		return 0.0
	var ahead := global_position.z - camera_focus.z
	if ahead < 0.8:
		return 0.0
	return clampf((11.5 - ahead) / 4.0, 0.0, 1.0) * clampf((ahead - 0.8) / 1.6, 0.0, 1.0)


func _corridor_targets(blend: float) -> Array:
	var track := global_position
	var look := Vector3(track.x * 0.35, CAM_LOOK_H, track.z - 0.6)
	var dist := CAM_DIST_CORRIDOR
	var w := _focus_weight()
	if w > 0.0:
		var mid := Vector3((track.x + camera_focus.x) * 0.5 * 0.35, 1.6, lerpf(track.z, camera_focus.z, 0.58))
		look = look.lerp(mid, w)
		dist = lerpf(dist, 14.0, w)
	var off_n := _orbit_offset(CAM_PITCH_DEG, dist)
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
		# v3.5: while framing the Archangel, cut away the arch beams in front of her too
		if _focus_w > 0.06 and not in_room and camera_focus != Vector3.INF and np.z > camera_focus.z - 1.6 and np.z < pz:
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


# ---------------------------------------------------------------- v3.6 health
func is_invulnerable() -> bool:
	return _invuln > 0.0


## Returns true if the hit landed. Ignored while dead, invulnerable, locked (cinematics,
## door transitions, death screen) or while a dialog is open.
func take_damage(amount: int = 1, from: Node3D = null) -> bool:
	if dead or amount <= 0 or _invuln > 0.0 or is_locked() or Dialog.is_open:
		return false
	hp = maxi(0, hp - amount)
	_invuln = INVULN_TIME
	Audio.play_sfx("hit", -2.0, 0.86)
	add_camera_shake(0.34)
	set_expression(&"surprised", 1.2)
	if from and is_instance_valid(from):
		var away := global_position - from.global_position
		away.y = 0.0
		if away.length() > 0.05:
			away = away.normalized() * 7.0
			knockback(Vector2(away.x, away.z))
	for h in get_tree().get_nodes_in_group("feather_hud"):
		if h.has_method("flash_damage"):
			h.flash_damage()
	hp_changed.emit(hp, max_hp)
	damaged.emit(amount)
	if hp <= 0:
		dead = true
		cancel_wind()
		died.emit()
	return true


## v3.6: calling Esinti releases a gust ring that shoves nearby shades away.
func repel_threats(radius: float) -> void:
	var me := global_position
	for g in get_tree().get_nodes_in_group("ghosts"):
		var g3 := g as Node3D
		if g3 and is_instance_valid(g3) and g3.has_method("repel"):
			var d := Vector2(g3.global_position.x - me.x, g3.global_position.z - me.z).length()
			if d <= radius:
				g3.repel(me)
	get_tree().call_group("esinti_burst_listeners", "on_esinti_burst", me, radius)


func heal_full() -> void:
	hp = max_hp
	dead = false
	_invuln = maxf(_invuln, 1.6)
	hp_changed.emit(hp, max_hp)


func _tick_invuln(delta: float) -> void:
	if _invuln <= 0.0:
		return
	_invuln = maxf(0.0, _invuln - delta)
	if visual_root:
		# hurt blink (spirit flickers while untouchable)
		visual_root.visible = dead or _invuln <= 0.0 or int(_invuln * 14.0) % 2 == 0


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
	if wings_root:
		wings_root.visible = false  # the broken wings give way to the full pair
	# v3.6.2: the team's own wing drawing (res://assets/art/wings_open.png) wins when present.
	var w_path := "res://assets/player/wings_open.png"
	var w_frame := Vector2(768, 512)
	var team_open := "res://assets/art/wings_open.png"
	if ResourceLoader.exists(team_open):
		w_path = team_open
		var tt := load(team_open) as Texture2D
		if tt:
			w_frame = Vector2(tt.get_width(), tt.get_height())
	if ResourceLoader.exists(w_path):
		_wings_node = MatLib3D.make_sprite3d(w_path, w_frame, 2.8, 5.0, false, false)
		_wings_node.name = "Wings"
		_wings_node.position = Vector3(0.0, 0.75, -0.25)
		add_child(_wings_node)
		# the mended pair unfurls out of the broken stubs
		_wings_node.scale = Vector3(0.18, 0.12, 0.18)
		_wings_node.create_tween().tween_property(_wings_node, "scale", Vector3.ONE, 0.75) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if wind_active and _wind_launch_grace <= 0.0 and not Dialog.is_open and not PauseMenu.is_open and not is_locked():
		if event.is_action_pressed("attack"):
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
	_tick_invuln(delta)

	if _expr_timer > 0.0:
		_expr_timer = maxf(0.0, _expr_timer - delta)
		if _expr_timer <= 0.0 and not wind_active and not Dialog.is_open and not _is_peeking:
			reset_expression()

	_sync_overhead_state()

	var move_2d := Vector2.ZERO
	if not is_locked() and not Dialog.is_open and not PauseMenu.is_open:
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

	var moving := move_2d.length() > 0.12 and not is_locked() and not _is_peeking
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

	_animate_wings(delta)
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
	_focus_w = lerpf(_focus_w, _focus_weight(), clampf(delta * 3.0, 0.0, 1.0))
	var target_fov := lerpf(lerpf(46.0, 52.0, _focus_w), 50.0, _overhead_blend) + _fov_kick
	_cam_pos = _cam_pos.lerp(tg[0], clampf(delta * 8.2, 0.0, 1.0))
	_cam_look = _cam_look.lerp(tg[1], clampf(delta * 9.5, 0.0, 1.0))
	camera.global_position = _cam_pos + shake_off
	camera.look_at(_cam_look, Vector3.UP)
	camera.rotation_degrees.z = 0.0
	camera.fov = target_fov


## v3.5: the player no longer turns into wind. Esinti is a separate guide
## entity (WindGust3D in guide mode); calling her sends her out to work.
func attack() -> void:
	call_esinti()


func spawn_esinti() -> WindGust3D:
	if esinti and is_instance_valid(esinti):
		return esinti
	var host := get_parent() if get_parent() else self
	esinti = WindGust3D.new()
	esinti.name = "EsintiGuide"
	host.add_child(esinti)
	esinti.start_guide(self)
	esinti.state_updated.connect(_on_wind_state_updated)
	esinti.dispatch_finished.connect(_on_wind_finished)
	return esinti


func set_esinti_goal(goal: Vector3) -> void:
	if esinti and is_instance_valid(esinti):
		esinti.guide_goal = goal


func call_esinti() -> void:
	if wind_active or _wind_cd > 0.0 or is_locked() or Dialog.is_open or PauseMenu.is_open:
		return
	if esinti == null or not is_instance_valid(esinti):
		spawn_esinti()
	if not esinti.dispatch():
		return
	if _is_peeking:
		play_door_peek(false)
	_attack_timer = 0.34
	_fov_kick = 1.2
	_wind_launch_grace = 0.18
	repel_threats(3.4)
	wind_active = true
	active_wind = esinti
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
	_cleanup_wind_state(0.0)


func _on_wind_state_updated(tl: float, mt: float, combo: int, gold: bool) -> void:
	if wind_active:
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
	wind_hud_updated.emit(false, 0.0, 1.0, 0, false)
	wind_ended.emit()


# ---------------------------------------------------------------- v3.5 broken wings
## Small, drooping, plucked wings on the spirit's back. The left one has a
## broken bone (sharp kink + splinter) and most feathers missing; the right one
## is plucked thin. Each memory feather (HUD 0/4) mends them one small step;
## the heaven ending swaps them for the full wings_open artwork.
const WING_FEATHER := Color(0.62, 0.58, 0.52)
const WING_FEATHER_DIM := Color(0.47, 0.43, 0.39)
const WING_BONE := Color(0.70, 0.66, 0.59)
const WING_PRIMARIES := 6

var wings_root: Node3D
var _wing_roots: Array[Node3D] = []
var _wing_elbows: Array[Node3D] = []
var _wing_primaries: Array = [[], []]
var _wing_secondaries: Array = [[], []]
var _wing_stage := -1
var _wing_twitch_cd := 2.5
var _wing_flutter := 0.0
var _wing_droop := [36.0, 26.0]
var _wing_kink := [70.0, 22.0]


func _build_broken_wings() -> void:
	wings_root = Node3D.new()
	wings_root.name = "BrokenWings"
	wings_root.scale = Vector3.ONE * 1.15
	body_pivot.add_child(wings_root)
	var feather_m := _hero_part_mat(WING_FEATHER, false, 0.028)
	var dim_m := _hero_part_mat(WING_FEATHER_DIM, false, 0.028)
	var bone_m := _hero_part_mat(WING_BONE, false, 0.030)

	var bone := CapsuleMesh.new()
	bone.radius = 0.034
	bone.height = 0.42
	var fore := CapsuleMesh.new()
	fore.radius = 0.03
	fore.height = 0.40
	var covert := SphereMesh.new()
	covert.radius = 0.2
	covert.height = 0.4
	var feather := SphereMesh.new()
	feather.radius = 0.055
	feather.height = 0.5
	feather.radial_segments = 10
	feather.rings = 6
	var short_feather := SphereMesh.new()
	short_feather.radius = 0.05
	short_feather.height = 0.34
	short_feather.radial_segments = 10
	short_feather.rings = 6

	for side in 2:
		var sx := -1.0 if side == 0 else 1.0   # side 0 = left = broken wing
		var root := Node3D.new()
		root.name = "WingRoot_%d" % side
		root.position = Vector3(0.11 * sx, 1.36, -0.19)
		root.rotation_degrees = Vector3(0.0, 14.0 * sx, 0.0)
		wings_root.add_child(root)
		_wing_roots.append(root)
		# upper bone + soft covert fluff
		_part(root, bone, bone_m, Vector3(0.2 * sx, 0.0, 0.0), Vector3(0.0, 0.0, 90.0))
		_part(root, covert, feather_m, Vector3(0.21 * sx, -0.07, 0.0), Vector3.ZERO, Vector3(1.15, 0.5, 0.22))
		var secs: Array = []
		for j in 3:
			var f := _part(root, short_feather, dim_m if j == 1 else feather_m,
				Vector3((0.10 + 0.12 * float(j)) * sx, -0.22, -0.01 * float(j)),
				Vector3(0.0, 0.0, sx * (6.0 - 7.0 * float(j))), Vector3(1.0, 1.0, 0.32))
			secs.append(f)
		_wing_secondaries[side] = secs
		# elbow + forearm (the left one is snapped)
		var elbow := Node3D.new()
		elbow.name = "WingElbow_%d" % side
		elbow.position = Vector3(0.41 * sx, 0.0, 0.0)
		root.add_child(elbow)
		_wing_elbows.append(elbow)
		_part(elbow, fore, bone_m, Vector3(0.19 * sx, 0.0, 0.0), Vector3(0.0, 0.0, 90.0))
		if side == 0:
			var splinter := CylinderMesh.new()
			splinter.top_radius = 0.0
			splinter.bottom_radius = 0.026
			splinter.height = 0.13
			splinter.radial_segments = 5
			_part(elbow, splinter, bone_m, Vector3(0.02 * sx, 0.07, 0.0), Vector3(0.0, 0.0, -sx * 38.0)).name = "BrokenBone"
		var prims: Array = []
		for k in WING_PRIMARIES:
			var t := float(k) / float(WING_PRIMARIES - 1)
			var f2 := _part(elbow, feather, dim_m if (k % 3 == 1) else feather_m,
				Vector3((0.03 + 0.34 * t) * sx, -0.26 - 0.05 * t, -0.012 * float(k)),
				Vector3(0.0, 0.0, sx * (12.0 - 26.0 * t)), Vector3(1.0, 1.0 + 0.25 * t, 0.3))
			prims.append(f2)
		_wing_primaries[side] = prims
	for mi in wings_root.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sync_wing_repair()


## Feathers collected (0..4) mend the wings one small step: more feathers grow
## back, the droop lifts, and the broken bone slowly straightens.
func sync_wing_repair() -> void:
	if wings_root == null:
		return
	var results = GameState.get("memory_results")
	var stage := clampi(results.size() if results is Dictionary else 0, 0, 4)
	if stage == _wing_stage:
		return
	var first := _wing_stage < 0
	_wing_stage = stage
	_wing_droop = [36.0 - 5.0 * stage, 26.0 - 4.5 * stage]
	_wing_kink = [70.0 - 11.0 * stage, 22.0 - 4.0 * stage]
	var base_vis := [2, 3]
	for side in 2:
		var prims: Array = _wing_primaries[side]
		var show := mini(prims.size(), int(base_vis[side]) + stage)
		# plucked gaps: keep the outermost feathers first, regrow the inner ones
		for k in prims.size():
			var idx := prims.size() - 1 - k
			(prims[idx] as Node3D).visible = k < show
		var secs: Array = _wing_secondaries[side]
		for j in secs.size():
			(secs[j] as Node3D).visible = j < (1 + side + stage)
	if not first:
		_wing_flutter = 1.0


func _animate_wings(delta: float) -> void:
	if wings_root == null or not wings_root.visible:
		return
	_wing_twitch_cd -= delta
	if _wing_twitch_cd <= 0.0:
		_wing_twitch_cd = randf_range(2.4, 4.8)
		_wing_flutter = 1.0
	_wing_flutter = maxf(0.0, _wing_flutter - delta / 0.55)
	# a weak, helpless twitch: a couple of fast flicks that never lift the spirit
	var flick := sin(_t * 34.0) * 9.0 * _wing_flutter
	var sway := sin(_t * 1.6) * 2.0
	for side in _wing_roots.size():
		var sx := -1.0 if side == 0 else 1.0
		var weak := 0.55 if side == 0 else 1.0
		var root := _wing_roots[side]
		var droop := float(_wing_droop[side]) + _cur_lean * 6.0 - (flick * weak) - sway
		root.rotation_degrees.z = -sx * droop
		root.rotation_degrees.x = -flick * 0.6 * weak
		var elbow := _wing_elbows[side]
		elbow.rotation_degrees.z = -sx * (float(_wing_kink[side]) + sin(_t * 2.2 + float(side)) * 2.5 - flick * 0.4 * weak)
