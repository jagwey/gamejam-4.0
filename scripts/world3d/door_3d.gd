class_name MemoryDoor3D
extends Node3D
## Sculpted HD-2D 3D Architectural Memory Door on the Corridor Colonnade.
## Features:
##   - Hand-inked antique brass-ink lintel molding & jamb anti-climb blockers
##   - Subtle warm parchment/twilight portal reveal (zero harsh neon emission)
##   - Distance-faded serif title_lbl synced with espresso outline alpha (never overlaps top HUD)
##   - 4-beat Approach -> Crack Open & Audio Spill -> Curious Peek -> Enter choreography

signal enter_requested(door: MemoryDoor3D)

const UI := preload("res://scripts/ui/ui_theme.gd")
const DOOR_ARTS := {
	&"cat": "res://assets/env/door_cat.png",
	&"letter": "res://assets/env/door_letter.png",
	&"call": "res://assets/env/door_call.png",
	&"crash": "res://assets/env/door_crash.png",
}
const STAGE_LEAK_SFX := {
	&"cat": "meow_weak",
	&"letter": "paper_flutter",
	&"call": "phone_vibrate",
	&"crash": "heartbeat",
}

var memory_id: StringName = &""
var data: MemoryData
var side := -1
var door_color := Color(1.0, 0.78, 0.42)
var door_title := ""
var resolved := false
var redeemed := false

var hinge: Node3D
var beam_mesh: MeshInstance3D
var spot: SpotLight3D
var portal_light: OmniLight3D
var marker: Node3D
var title_lbl: Label3D
var _spirits: Array[Node3D] = []
var _portal_mat: StandardMaterial3D
var _beam_mat: ShaderMaterial
var _t := 0.0
var _entering := false
var _leak_played := false


func setup(p_id: StringName, p_data: MemoryData, cfg: Dictionary, p_side: int) -> void:
	memory_id = p_id
	data = p_data
	side = p_side
	door_title = String(cfg.get("door_title", p_data.age_label if p_data else String(p_id)))
	var dc: Color = cfg.get("door_color", Color(1.0, 0.78, 0.42, 0.8))
	door_color = Color(dc.r, dc.g, dc.b, 1.0)
	_build_geometry(String(cfg.get("bg", "")))


func _build_geometry(bg_path: String) -> void:
	var stone_mat := MatLib3D.stone_arch_mat()
	var wood_mat := MatLib3D.wood_desk_mat()
	var gold_mat := MatLib3D.brass_mat()

	# Stepped carved stone threshold base
	var step1 := MatLib3D.make_ink_box(Vector3(3.3, 0.12, 1.15), stone_mat, 0.0)
	step1.position = Vector3(0, 0.06, 0.22)
	add_child(step1)
	var step2 := MatLib3D.make_ink_box(Vector3(2.85, 0.12, 0.82), stone_mat, 0.0)
	step2.position = Vector3(0, 0.18, 0.05)
	add_child(step2)

	# Side pilasters with bases, capitals, brass rosettes, and anti-climb blockers (center doorway clear)
	for sx in [-1.22, 1.22]:
		var plinth := MatLib3D.make_ink_box(Vector3(0.46, 0.32, 0.68), stone_mat, 0.0)
		plinth.position = Vector3(sx, 0.28, 0.0)
		add_child(plinth)

		var jamb := MatLib3D.make_ink_box(Vector3(0.32, 3.25, 0.52), stone_mat, 0.0)
		jamb.position = Vector3(sx, 1.90, 0.0)
		add_child(jamb)

		var cap := MatLib3D.make_ink_box(Vector3(0.48, 0.22, 0.68), stone_mat, 0.0)
		cap.position = Vector3(sx, 3.58, 0.0)
		add_child(cap)

		var rosette := MatLib3D.make_ink_box(Vector3(0.38, 0.10, 0.58), gold_mat, 0.0)
		rosette.position = Vector3(sx, 3.44, 0.02)
		add_child(rosette)

		MatLib3D.add_solid_blocker(self, Vector3(sx, 0.0, 0.0), Vector2(0.52, 0.72))

	var lintel := MatLib3D.make_ink_box(Vector3(3.0, 0.38, 0.62), stone_mat, 0.0)
	lintel.position = Vector3(0, 3.82, 0.02)
	add_child(lintel)
	var crown := MatLib3D.make_ink_box(Vector3(2.55, 0.22, 0.50), stone_mat, 0.0)
	crown.position = Vector3(0, 4.08, 0.02)
	add_child(crown)

	# Sculpted warm antique brass-ink lintel molding (replaces neon emissive bar)
	var brass_molding := MatLib3D.make_ink_box(Vector3(2.26, 0.10, 0.14), gold_mat, 0.0)
	brass_molding.position = Vector3(0.0, 3.56, 0.28)
	add_child(brass_molding)

	var keystone_plaque := MatLib3D.make_ink_box(Vector3(0.34, 0.22, 0.16), gold_mat, 0.0)
	keystone_plaque.position = Vector3(0.0, 3.82, 0.30)
	add_child(keystone_plaque)

	# Backlit interior diorama peek (bg.png) in subtle warm parchment/twilight glow
	var portal := MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(2.12, 3.24)
	portal.mesh = pq
	portal.position = Vector3(0, 1.86, -0.22)
	var bg_tex: Texture2D = load(bg_path) as Texture2D if bg_path != "" and ResourceLoader.exists(bg_path) else null
	_portal_mat = StandardMaterial3D.new()
	_portal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_portal_mat.albedo_color = Color(0.86, 0.83, 0.82)
	if bg_tex:
		_portal_mat.albedo_texture = bg_tex
		_portal_mat.emission_texture = bg_tex
	_portal_mat.emission_enabled = true
	_portal_mat.emission = door_color.lerp(Color(0.96, 0.88, 0.74), 0.45)
	_portal_mat.emission_energy_multiplier = 0.28
	portal.material_override = _portal_mat
	add_child(portal)

	# Hinged 3D Door Leaf showcasing the clean alpha-scissored door art
	hinge = Node3D.new()
	hinge.name = "Hinge"
	hinge.position = Vector3(-1.02, 0.24, 0.05)
	hinge.rotation_degrees.y = -22.0
	add_child(hinge)

	# Slim core frame recessed inside the door PNG rectangle so silhouette edges stay clean
	var leaf := MatLib3D.make_ink_box(Vector3(1.80, 3.04, 0.08), wood_mat, 0.0)
	leaf.position = Vector3(1.02, 1.56, 0.0)
	hinge.add_child(leaf)

	var art_path := String(DOOR_ARTS.get(memory_id, ""))
	var door_tex: Texture2D = load(art_path) as Texture2D if art_path != "" and ResourceLoader.exists(art_path) else null
	if door_tex:
		var face_mat := StandardMaterial3D.new()
		face_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
		face_mat.albedo_texture = door_tex
		face_mat.albedo_color = Color(0.96, 0.93, 0.89)
		face_mat.roughness = 0.62
		face_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		face_mat.alpha_scissor_threshold = 0.35
		face_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		face_mat.emission_enabled = true
		face_mat.emission_texture = door_tex
		face_mat.emission_energy_multiplier = 0.10

		for fside in [1.0, -1.0]:
			var face := MeshInstance3D.new()
			var fq := QuadMesh.new()
			fq.size = Vector2(2.08, 3.22)
			face.mesh = fq
			face.position = Vector3(1.04, 1.61, 0.052 * fside)
			if fside < 0.0:
				face.rotation_degrees.y = 180.0
			face.material_override = face_mat
			hinge.add_child(face)

	# Sculpted antique brass door plate & handle (zero SphereMesh)
	var plate := MatLib3D.make_ink_box(Vector3(0.08, 0.22, 0.04), gold_mat, 0.0)
	plate.position = Vector3(1.85, 1.48, 0.075)
	hinge.add_child(plate)
	var handle := MatLib3D.make_ink_box(Vector3(0.14, 0.045, 0.07), gold_mat, 0.0)
	handle.position = Vector3(1.79, 1.48, 0.115)
	hinge.add_child(handle)

	title_lbl = Label3D.new()
	title_lbl.text = door_title
	title_lbl.position = Vector3(0, 4.55, 0.25)
	title_lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	title_lbl.pixel_size = 0.0058
	title_lbl.font = UI.serif_bold()
	title_lbl.font_size = 42
	var title_col := door_color.lerp(Color(0.99, 0.96, 0.88), 0.55)
	title_lbl.modulate = Color(title_col.r, title_col.g, title_col.b, 0.0)
	title_lbl.outline_size = 12
	title_lbl.outline_modulate = Color(0.141, 0.094, 0.086, 0.0)
	title_lbl.visible = false
	add_child(title_lbl)

	spot = SpotLight3D.new()
	spot.position = Vector3(0.2, 2.6, 0.35)
	spot.transform.basis = Basis.looking_at(Vector3(0.0, -2.5, 3.8).normalized(), Vector3.UP)
	spot.light_color = door_color.lerp(Color(1.0, 0.92, 0.78), 0.35)
	spot.light_energy = 3.2
	spot.spot_range = 10.0
	spot.spot_angle = 44.0
	spot.shadow_enabled = true
	add_child(spot)

	portal_light = OmniLight3D.new()
	portal_light.position = Vector3(0.2, 1.5, 0.85)
	portal_light.light_color = door_color.lerp(Color(1.0, 0.90, 0.74), 0.35)
	portal_light.light_energy = 1.25
	portal_light.omni_range = 6.0
	add_child(portal_light)

	beam_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.78
	cyl.bottom_radius = 1.85
	cyl.height = 4.2
	cyl.radial_segments = 24
	beam_mesh.mesh = cyl
	beam_mesh.position = Vector3(0.2, 1.35, 2.0)
	beam_mesh.rotation_degrees = Vector3(68, 0, 0)
	beam_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam_mat = MatLib3D.make_light_shaft_mat(door_color.lerp(Color(0.98, 0.90, 0.76), 0.30), 0.065)
	beam_mesh.material_override = _beam_mat
	add_child(beam_mesh)

	for i in 2:
		var sp := MatLib3D.make_spirit_orb(i == 0, 0.15)
		sp.position = Vector3((-0.85 if i == 0 else 0.85), 1.4 + i * 0.4, 1.65)
		add_child(sp)
		_spirits.append(sp)

	marker = MatLib3D.make_sparkle_marker("[E] Kapıyı Aç", door_color.lerp(Color.WHITE, 0.45))
	marker.position = Vector3(0.35, 2.45, 1.40)
	marker.visible = false
	add_child(marker)


func interact_pos() -> Vector3:
	return to_global(Vector3(0.2, 0.0, 2.05))


func is_player_near(player: Node3D) -> bool:
	if player == null:
		return false
	return player.global_position.distance_to(interact_pos()) <= 3.0


func set_prompt_visible(on: bool) -> void:
	if marker:
		marker.visible = on and not resolved and not _entering
	if on and not _leak_played:
		_leak_played = true
		Audio.play_sfx("whisper", -14.0)


func _update_title_distance_fade() -> void:
	if title_lbl == null:
		return
	var a := 0.0
	if is_visible_in_tree() and not _entering:
		var ref_pos := Vector3.INF
		var tree := get_tree()
		if tree:
			var p := tree.get_first_node_in_group("player") as Node3D
			if p and is_instance_valid(p):
				ref_pos = p.global_position
		if ref_pos == Vector3.INF and get_viewport():
			var cam := get_viewport().get_camera_3d()
			if cam and is_instance_valid(cam):
				ref_pos = cam.global_position
		if ref_pos != Vector3.INF:
			var dist := ref_pos.distance_to(global_position)
			a = clampf((15.0 - dist) / 6.0, 0.0, 1.0)
	title_lbl.modulate.a = a
	title_lbl.outline_modulate = Color(0.141, 0.094, 0.086, a * 0.94)
	title_lbl.visible = a > 0.02


func _process(delta: float) -> void:
	_t += delta
	_update_title_distance_fade()
	for i in _spirits.size():
		var sp := _spirits[i]
		if not is_instance_valid(sp):
			continue
		var a := _t * 1.35 + float(i) * PI
		sp.position = Vector3(cos(a) * 0.95, 1.50 + sin(_t * 2.1 + i) * 0.22, 1.75 + sin(a) * 0.42)
	if marker and marker.visible:
		var star := marker.get_node_or_null("Star")
		if star:
			star.rotation.z = sin(_t * 2.6) * 0.18


func _aim_camera_at(cam: Camera3D, look_target: Vector3) -> void:
	if cam == null or not is_instance_valid(cam):
		return
	if cam.global_position.distance_squared_to(look_target) > 0.001:
		cam.look_at(look_target, Vector3.UP)
	cam.rotation_degrees.z = 0.0


func play_enter_animation(player: Player3D) -> void:
	if _entering or resolved:
		return
	_entering = true
	if marker:
		marker.visible = false
	if title_lbl:
		title_lbl.visible = false
	player.lock()
	player.camera_override = true

	var door_center := to_global(Vector3(0.08, 1.65, -0.10))
	var beat1_player := to_global(Vector3(0.15, 0.0, 1.65))
	var beat1_cam := to_global(Vector3(0.45, 1.95, 3.85))
	var beat3_player := to_global(Vector3(-0.08, 0.0, 1.10))
	var beat3_cam := to_global(Vector3(0.28, 1.84, 3.15))
	var inside_player := to_global(Vector3(0.05, 0.0, 0.10))
	var inside_cam := to_global(Vector3(0.05, 1.70, 0.35))

	# Beat 1 (Approach, ~0.28s): smoothly glide hero & frame peek camera
	var tw1 := create_tween().set_parallel(true)
	tw1.tween_property(player, "global_position", beat1_player, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if player.camera:
		tw1.tween_property(player.camera, "global_position", beat1_cam, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw1.tween_method(func(_v: float): _aim_camera_at(player.camera, door_center), 0.0, 1.0, 0.28)
	await tw1.finished

	# Beat 2 (Crack Open & Sound/Light Spill, ~0.42s)
	Audio.play_sfx("door_force", -9.0, 0.92)
	var leak_sfx := String(STAGE_LEAK_SFX.get(memory_id, "whisper"))
	Audio.play_sfx(leak_sfx, -8.0, 1.0)

	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(hinge, "rotation_degrees:y", -46.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw2.tween_property(portal_light, "light_energy", 4.2, 0.42)
	tw2.tween_property(spot, "light_energy", 6.2, 0.42)
	if _portal_mat:
		tw2.tween_property(_portal_mat, "emission_energy_multiplier", 0.85, 0.42)
	if _beam_mat:
		tw2.tween_method(func(v: float): _beam_mat.set_shader_parameter("max_alpha", v), 0.065, 0.18, 0.42)
	await tw2.finished

	# Beat 3 (Door Peek, ~0.72s): curious lean into cracked gap
	if player.has_method("play_door_peek"):
		player.play_door_peek(true)
	var tw3 := create_tween().set_parallel(true)
	tw3.tween_property(player, "global_position", beat3_player, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if player.camera:
		tw3.tween_property(player.camera, "global_position", beat3_cam, 0.26).set_trans(Tween.TRANS_SINE)
		tw3.tween_property(player.camera, "fov", 43.0, 0.26).set_trans(Tween.TRANS_SINE)
		tw3.tween_method(func(_v: float): _aim_camera_at(player.camera, door_center), 0.0, 1.0, 0.26)
	await tw3.finished
	await get_tree().create_timer(0.46).timeout

	# Beat 4 (Full Swing & Enter, ~0.44s)
	if player.has_method("play_door_peek"):
		player.play_door_peek(false)
	Audio.play_sfx("wisp_chime", -10.0, 1.05)
	var tw4 := create_tween().set_parallel(true)
	tw4.tween_property(hinge, "rotation_degrees:y", -104.0, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw4.tween_property(player, "global_position", inside_player, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if player.camera:
		tw4.tween_property(player.camera, "global_position", inside_cam, 0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw4.tween_property(player.camera, "fov", 66.0, 0.44).set_trans(Tween.TRANS_QUAD)
		tw4.tween_method(func(_v: float): _aim_camera_at(player.camera, door_center), 0.0, 1.0, 0.44)
	await tw4.finished

	_entering = false
	if player.camera:
		player.camera.fov = 46.0


func mark_resolved(is_redeemed: bool) -> void:
	resolved = true
	redeemed = is_redeemed
	if marker:
		marker.visible = false
	hinge.rotation_degrees.y = -34.0 if is_redeemed else -10.0
	var col := Color(1.0, 0.85, 0.42) if is_redeemed else Color(0.48, 0.28, 0.64)
	spot.light_color = col
	spot.light_energy = 4.2 if is_redeemed else 1.6
	portal_light.light_color = col
	portal_light.light_energy = 2.2 if is_redeemed else 0.85
	if _portal_mat:
		_portal_mat.emission_energy_multiplier = 0.42 if is_redeemed else 0.14
	if _beam_mat:
		_beam_mat.set_shader_parameter("ray_color", Color(col.r, col.g, col.b, 1.0))
		_beam_mat.set_shader_parameter("max_alpha", 0.11 if is_redeemed else 0.04)
	for sp in _spirits:
		if is_instance_valid(sp):
			sp.visible = is_redeemed
