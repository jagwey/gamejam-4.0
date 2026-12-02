class_name MemoryDoor3D
extends Node3D
## Sculpted HD-2D 3D Architectural Memory Door on the Corridor Colonnade.
## Fixes transparent door PNG alpha-scissor & core leaf sizing so zero black boxes appear
## around arched hand-drawn doors, and pairs harmoniously with the 2.42m floating Spirit Hero.

signal enter_requested(door: MemoryDoor3D)

const DOOR_ARTS := {
	&"cat": "res://assets/env/door_cat.png",
	&"letter": "res://assets/env/door_letter.png",
	&"call": "res://assets/env/door_call.png",
	&"crash": "res://assets/env/door_crash.png",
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

	# Side pilasters with bases & capitals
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

	var lintel := MatLib3D.make_ink_box(Vector3(3.0, 0.38, 0.62), stone_mat, 0.0)
	lintel.position = Vector3(0, 3.82, 0.02)
	add_child(lintel)
	var crown := MatLib3D.make_ink_box(Vector3(2.55, 0.22, 0.50), stone_mat, 0.0)
	crown.position = Vector3(0, 4.08, 0.02)
	add_child(crown)

	# Glowing emissive strip along lintel
	var glow_bar := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(2.14, 0.05, 0.08)
	glow_bar.mesh = gm
	glow_bar.position = Vector3(0, 3.54, 0.28)
	glow_bar.material_override = MatLib3D.stylized_mat("door_glow_%s" % String(memory_id), "", door_color, Vector3.ONE, 0.2, 0.0, door_color, 1.7)
	add_child(glow_bar)

	# Backlit interior diorama peek (bg.png) recessed neatly inside archway
	var portal := MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(2.12, 3.24)
	portal.mesh = pq
	portal.position = Vector3(0, 1.86, -0.22)
	var bg_tex: Texture2D = load(bg_path) as Texture2D if bg_path != "" and ResourceLoader.exists(bg_path) else null
	_portal_mat = StandardMaterial3D.new()
	_portal_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_portal_mat.albedo_color = Color(0.95, 0.92, 0.90)
	if bg_tex:
		_portal_mat.albedo_texture = bg_tex
		_portal_mat.emission_texture = bg_tex
	_portal_mat.emission_enabled = true
	_portal_mat.emission = door_color
	_portal_mat.emission_energy_multiplier = 0.62
	portal.material_override = _portal_mat
	add_child(portal)

	# Hinged 3D Door Leaf showcasing the clean alpha-scissored door art (ZERO black corner box!)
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
		face_mat.albedo_color = Color(0.98, 0.96, 0.94)
		face_mat.roughness = 0.56
		face_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		face_mat.alpha_scissor_threshold = 0.35
		face_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		face_mat.emission_enabled = true
		face_mat.emission_texture = door_tex
		face_mat.emission_energy_multiplier = 0.26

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

	var knob := MeshInstance3D.new()
	var ks := SphereMesh.new()
	ks.radius = 0.07
	ks.height = 0.14
	knob.mesh = ks
	knob.position = Vector3(1.86, 1.48, 0.09)
	knob.material_override = gold_mat
	hinge.add_child(knob)

	title_lbl = Label3D.new()
	title_lbl.text = door_title
	title_lbl.position = Vector3(0, 4.55, 0.25)
	title_lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	title_lbl.pixel_size = 0.0058
	title_lbl.font_size = 42
	title_lbl.modulate = door_color.lerp(Color.WHITE, 0.42)
	title_lbl.outline_size = 12
	title_lbl.outline_modulate = Color(0.02, 0.02, 0.04, 0.96)
	add_child(title_lbl)

	spot = SpotLight3D.new()
	spot.position = Vector3(0.2, 2.6, 0.35)
	spot.transform.basis = Basis.looking_at(Vector3(0.0, -2.5, 3.8).normalized(), Vector3.UP)
	spot.light_color = door_color
	spot.light_energy = 4.0
	spot.spot_range = 10.0
	spot.spot_angle = 44.0
	spot.shadow_enabled = true
	add_child(spot)

	portal_light = OmniLight3D.new()
	portal_light.position = Vector3(0.2, 1.5, 0.85)
	portal_light.light_color = door_color
	portal_light.light_energy = 1.55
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
	_beam_mat = MatLib3D.make_light_shaft_mat(door_color, 0.09)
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


func _process(delta: float) -> void:
	_t += delta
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


func play_enter_animation(player: Player3D) -> void:
	if _entering or resolved:
		return
	_entering = true
	if marker:
		marker.visible = false
	player.lock()
	player.camera_override = true

	Audio.play_sfx("door_force", -10.0, 0.92)
	Audio.play_sfx("wisp_chime", -10.0, 1.05)

	var door_center := to_global(Vector3(0.1, 1.7, -0.1))
	var outside_cam := to_global(Vector3(0.2, 1.85, 3.6))
	var inside_cam := to_global(Vector3(0.05, 1.7, 0.35))
	var walk_target := to_global(Vector3(0.05, 0.0, 0.1))

	var tw := create_tween().set_parallel(true)
	tw.tween_property(hinge, "rotation_degrees:y", -98.0, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(portal_light, "light_energy", 5.2, 0.45)
	tw.tween_property(spot, "light_energy", 7.6, 0.45)
	if _beam_mat:
		tw.tween_method(func(v: float): _beam_mat.set_shader_parameter("max_alpha", v), 0.09, 0.22, 0.45)
	if player.camera:
		tw.tween_property(player.camera, "global_position", outside_cam, 0.32).set_trans(Tween.TRANS_SINE)
	await tw.finished

	if player.camera:
		player.camera.look_at(door_center, Vector3.UP)

	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(player, "global_position", walk_target, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if player.camera:
		tw2.tween_property(player.camera, "global_position", inside_cam, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw2.tween_property(player.camera, "fov", 82.0, 0.46).set_trans(Tween.TRANS_QUAD)
	await tw2.finished

	var atm := get_node_or_null("/root/Atmosphere")
	if atm:
		await atm.fade_out(0.28, Color(0.02, 0.02, 0.04, 1.0))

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
	spot.light_energy = 4.6 if is_redeemed else 1.8
	portal_light.light_color = col
	portal_light.light_energy = 2.4 if is_redeemed else 0.9
	if _beam_mat:
		_beam_mat.set_shader_parameter("ray_color", Color(col.r, col.g, col.b, 1.0))
		_beam_mat.set_shader_parameter("max_alpha", 0.13 if is_redeemed else 0.045)
	for sp in _spirits:
		if is_instance_valid(sp):
			sp.visible = is_redeemed
