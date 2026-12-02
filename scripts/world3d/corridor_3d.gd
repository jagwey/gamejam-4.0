class_name Corridor3D
extends Node3D
## Intimate Monumental Gothic Anılar Koridoru (11.4m wide, z = +10 down to z = -90).
## Features:
##   - Polished obsidian marble floor + woven indigo-gold carpet runner
##   - Sculpted 3-segment curved Gothic vaulted arch ribs + hanging wrought-iron parchment lanterns
##   - Hand-inked floating memory shards & curled ink motes (zero SphereMesh!)
##   - Solid anti-climb blockers around Archangel dais, MirrorPool posts, and Final Portal pillars
##   - Non-blocking aftermath keepsakes spawned near resolved doors (`spawn_memory_trace`)

signal archangel_talked

const ARCHANGEL_TEX := "res://assets/npc/archangel_idle.png"
const SHARD_TEXTURES := [
	"res://assets/fx/memory_shard_0.png",
	"res://assets/fx/memory_shard_1.png",
	"res://assets/fx/memory_shard_2.png",
	"res://assets/fx/memory_shard_3.png",
]
const GLOW_TEX := preload("res://assets/fx/glow_soft.png")

var angel_pos := Vector3(0.0, 0.0, -12.0)
var angel_talked := false
var _angel_busy := false
var _angel_spr: Sprite3D
var _angel_marker: Node3D
var _beams: Array[Node3D] = []
var _shafts: Array[ShaderMaterial] = []
var _trail_mats: Array[StandardMaterial3D] = []
var _ambient_spirits: Array = []
var _spirit_sparks: Array[WindNode3D] = []
var _void_shards: Array = []
var _memory_traces: Array = []
var _t := 0.0


func _ready() -> void:
	_build_corridor_architecture()
	_build_dreamscape_ruins()
	_build_archangel()
	_build_ambient_spirits()
	_build_spirit_sparks()
	_build_final_portal()
	_build_mirror_pool_post_blockers()
	# v3.4 high 3/4 camera: arches / hanging lanterns between camera and spirit are cut away by Player3D.
	for b in _beams:
		if is_instance_valid(b):
			# v3.6: the vault rib right above the Archangel used to pop in/out over her head
			# while the camera re-framed — leave her niche open to the sky instead.
			if not b.has_meta("angel_shaft") and absf(b.position.z - angel_pos.z) < 1.0:
				b.visible = false
				b.set_meta("niche_hidden", true)
				continue
			b.add_to_group("cutaway")
			b.set_meta("overhead_hide", true)


func _build_corridor_architecture() -> void:
	var floor_mat := MatLib3D.corridor_floor_mat()
	var carpet_mat := MatLib3D.corridor_carpet_mat()
	var stone_mat := MatLib3D.stone_arch_mat()
	var iron_mat := MatLib3D.dark_iron_mat()
	var brass_mat := MatLib3D.brass_mat()
	var parchment_mat := MatLib3D.stylized_mat(
		"corridor_parchment_lantern",
		"",
		Color(0.96, 0.87, 0.70),
		Vector3.ONE,
		0.78,
		0.0,
		Color(0.96, 0.76, 0.44),
		0.38,
		false,
		0.014,
		MatLib3D.ESPRESSO_INK
	)

	# 11.4m wide obsidian stone floor slab
	var floor_mesh := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(11.4, 0.45, 106.0)
	floor_mesh.mesh = fm
	floor_mesh.position = Vector3(0.0, -0.225, -40.0)
	floor_mesh.material_override = floor_mat
	add_child(floor_mesh)

	var carpet := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(2.8, 0.025, 98.0)
	carpet.mesh = cm
	carpet.position = Vector3(0.0, 0.014, -40.0)
	carpet.material_override = carpet_mat
	add_child(carpet)

	# Side stone balustrades & collision boundaries at ±5.0m
	for side_x in [-5.35, 5.35]:
		var parapet := MatLib3D.make_ink_box(Vector3(0.75, 0.72, 104.0), stone_mat, 0.0)
		parapet.position = Vector3(side_x, 0.36, -40.0)
		add_child(parapet)

		var coping := MatLib3D.make_ink_box(Vector3(0.92, 0.14, 104.0), stone_mat, 0.0)
		coping.position = Vector3(side_x, 0.78, -40.0)
		add_child(coping)

	var wall_body := StaticBody3D.new()
	for sx in [-4.95, 4.95]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.6, 4.8, 106.0)
		cs.shape = bs
		cs.position = Vector3(sx, 2.2, -40.0)
		wall_body.add_child(cs)
	add_child(wall_body)

	# 12 sculpted Gothic arched bays with iron-bracketed lanterns & overhead hanging parchment lanterns
	for idx in 12:
		var z_pos := 4.0 - float(idx) * 8.2
		for sx in [-5.05, 5.05]:
			var plinth := MatLib3D.make_ink_box(Vector3(0.96, 0.55, 0.96), stone_mat, 0.0)
			plinth.position = Vector3(sx, 0.275, z_pos)
			add_child(plinth)

			var col := MatLib3D.make_ink_box(Vector3(0.70, 5.1, 0.70), stone_mat, 0.0)
			col.position = Vector3(sx, 3.10, z_pos)
			add_child(col)

			var cap := MatLib3D.make_ink_box(Vector3(0.98, 0.30, 0.98), stone_mat, 0.0)
			cap.position = Vector3(sx, 5.75, z_pos)
			add_child(cap)

			# Sculpted wrought-iron bracket + brass cap + wind-ignitable lantern core
			if idx % 2 == 0:
				var sign_in := -1.0 if sx > 0 else 1.0
				var arm := MatLib3D.make_ink_box(Vector3(0.42, 0.07, 0.07), iron_mat, 0.0)
				arm.position = Vector3(sx + sign_in * 0.45, 2.65, z_pos)
				add_child(arm)

				var cap_top := MatLib3D.make_ink_box(Vector3(0.32, 0.08, 0.32), brass_mat, 0.0)
				cap_top.position = Vector3(sx + sign_in * 0.56, 2.58, z_pos)
				add_child(cap_top)

				var cap_bot := MatLib3D.make_ink_box(Vector3(0.24, 0.06, 0.24), iron_mat, 0.0)
				cap_bot.position = Vector3(sx + sign_in * 0.56, 2.26, z_pos)
				add_child(cap_bot)

				var wnode := WindNode3D.new()
				wnode.name = "Lantern_%d_%s" % [idx, "L" if sx < 0.0 else "R"]
				wnode.position = Vector3(sx + sign_in * 0.56, 2.42, z_pos)
				add_child(wnode)

				var lan := MeshInstance3D.new()
				var lm := CylinderMesh.new()
				lm.top_radius = 0.11
				lm.bottom_radius = 0.09
				lm.height = 0.24
				lan.mesh = lm
				var lcol := Color(1.0, 0.84, 0.48) if (idx % 4 == 0) else Color(0.76, 0.86, 0.98)
				var lmat := StandardMaterial3D.new()
				lmat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
				lmat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
				lmat.albedo_color = lcol
				lmat.roughness = 0.26
				lmat.emission_enabled = true
				lmat.emission = lcol
				lmat.emission_energy_multiplier = 0.72
				lan.material_override = lmat
				wnode.add_child(lan)
				wnode.setup_lantern(lmat, lcol)

		# Curved 3-segment Gothic Arch Overhead (hides automatically in Overhead Spirit-Sight!)
		var l_rib := MatLib3D.make_ink_box(Vector3(5.6, 0.44, 0.68), stone_mat, 0.0)
		l_rib.position = Vector3(-2.55, 6.28, z_pos)
		l_rib.rotation_degrees.z = 16.5
		add_child(l_rib)
		_beams.append(l_rib)

		var r_rib := MatLib3D.make_ink_box(Vector3(5.6, 0.44, 0.68), stone_mat, 0.0)
		r_rib.position = Vector3(2.55, 6.28, z_pos)
		r_rib.rotation_degrees.z = -16.5
		add_child(r_rib)
		_beams.append(r_rib)

		var keystone := MatLib3D.make_ink_box(Vector3(0.84, 0.72, 0.78), brass_mat, 0.0)
		keystone.position = Vector3(0.0, 6.96, z_pos)
		add_child(keystone)
		_beams.append(keystone)

		# Hanging wrought-iron parchment lantern suspended beneath alternate keystones (replaces neon strips!)
		if idx % 2 == 0:
			var hang := _build_hanging_parchment_lantern(iron_mat, brass_mat, parchment_mat)
			hang.position = Vector3(0.0, 6.60, z_pos)
			add_child(hang)
			_beams.append(hang)

			var ol := OmniLight3D.new()
			ol.light_color = Color(0.98, 0.82, 0.58)
			ol.light_energy = 1.15
			ol.omni_range = 11.5
			ol.position = Vector3(0.0, 5.15, z_pos)
			add_child(ol)

	# Delicate glowing ethereal wisp-dot paths on the stone toward each door
	for door_spec in [[-1.0, -24.0, true], [1.0, -40.0, false], [-1.0, -56.0, true], [1.0, -70.0, false]]:
		var sx_dir: float = door_spec[0]
		var dz: float = door_spec[1]
		var is_gold: bool = door_spec[2]
		var tcol := Color(1.0, 0.86, 0.44) if is_gold else Color(0.62, 0.84, 0.98)
		var tmat := StandardMaterial3D.new()
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tmat.albedo_texture = GLOW_TEX
		tmat.albedo_color = Color(tcol.r, tcol.g, tcol.b, 0.24)
		tmat.emission_enabled = true
		tmat.emission = tcol
		tmat.emission_energy_multiplier = 1.15
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		tmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_trail_mats.append(tmat)

		for k in 5:
			var dot := MeshInstance3D.new()
			var dqm := QuadMesh.new()
			dqm.size = Vector2(0.58, 0.58)
			dot.mesh = dqm
			dot.position = Vector3(sx_dir * (1.2 + float(k) * 0.72), 0.032, dz + 0.55)
			dot.rotation_degrees = Vector3(-90, 0, 0)
			dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dot.material_override = tmat
			add_child(dot)


func _build_hanging_parchment_lantern(iron_mat: Material, brass_mat: Material, parchment_mat: Material) -> Node3D:
	var root := Node3D.new()

	# Wrought-iron suspension rod/chain descending from keystone
	var chain := MatLib3D.make_ink_box(Vector3(0.055, 0.72, 0.055), iron_mat, 0.0)
	chain.position = Vector3(0.0, -0.36, 0.0)
	root.add_child(chain)

	var ring := MatLib3D.make_ink_box(Vector3(0.14, 0.09, 0.14), brass_mat, 0.0)
	ring.position = Vector3(0.0, -0.72, 0.0)
	root.add_child(ring)

	# Flared wrought-iron lantern hood
	var hood := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.09
	hm.bottom_radius = 0.28
	hm.height = 0.14
	hm.radial_segments = 12
	hood.mesh = hm
	hood.position = Vector3(0.0, -0.82, 0.0)
	hood.material_override = iron_mat
	root.add_child(hood)

	# Warm parchment cylindrical shade (esinti_toon + espresso outline, no neon!)
	var body := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.20
	bm.bottom_radius = 0.17
	bm.height = 0.42
	bm.radial_segments = 14
	body.mesh = bm
	body.position = Vector3(0.0, -1.08, 0.0)
	body.material_override = parchment_mat
	root.add_child(body)

	# 4 wrought-iron cage ribs framing the parchment cylinder
	for a_deg in [45.0, 135.0, 225.0, 315.0]:
		var ang := deg_to_rad(a_deg)
		var rib := MatLib3D.make_ink_box(Vector3(0.036, 0.46, 0.036), iron_mat, 0.0)
		rib.position = Vector3(cos(ang) * 0.205, -1.08, sin(ang) * 0.205)
		root.add_child(rib)

	# Bottom wrought-iron collar & brass finial
	var foot := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.22
	fm.bottom_radius = 0.10
	fm.height = 0.10
	fm.radial_segments = 12
	foot.mesh = fm
	foot.position = Vector3(0.0, -1.32, 0.0)
	foot.material_override = iron_mat
	root.add_child(foot)

	var finial := MatLib3D.make_ink_box(Vector3(0.09, 0.10, 0.09), brass_mat, 0.0)
	finial.position = Vector3(0.0, -1.41, 0.0)
	root.add_child(finial)
	return root


func _build_dreamscape_ruins() -> void:
	# Individual hand-drawn keepsake shards floating far in the misty twilight horizon
	var shard_texs: Array[Texture2D] = []
	for p in SHARD_TEXTURES:
		var t: Texture2D = MatLib3D._tex(p)
		if t:
			shard_texs.append(t)

	if not shard_texs.is_empty():
		for i in 16:
			var sp := Sprite3D.new()
			sp.texture = shard_texs[i % shard_texs.size()]
			sp.pixel_size = 0.011 + float(i % 3) * 0.003
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.shaded = false
			sp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sp.modulate = Color(0.90, 0.88, 0.96, 0.44)
			var sx := (-15.5 - (i % 3) * 4.2) if (i % 2 == 0) else (15.5 + (i % 3) * 4.2)
			var sy := -0.5 + float(i % 4) * 2.2
			var sz := -5.0 - float(i) * 5.2
			sp.position = Vector3(sx, sy, sz)
			add_child(sp)
			_void_shards.append({"node": sp, "base_y": sy, "phase": float(i) * 0.9})

	# Hand-inked curled drifting ink motes (ZERO SphereMesh!)
	var mist := CPUParticles3D.new()
	mist.name = "DreamscapeMotes"
	mist.position = Vector3(0, 1.6, -40.0)
	mist.amount = 65
	mist.lifetime = 6.5
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(14.0, 4.0, 48.0)
	mist.direction = Vector3(0.15, 0.25, 0.0)
	mist.spread = 30.0
	mist.gravity = Vector3.ZERO
	mist.initial_velocity_min = 0.15
	mist.initial_velocity_max = 0.42
	var pm := QuadMesh.new()
	pm.size = Vector2(0.11, 0.11)
	mist.mesh = pm
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.material_override = MatLib3D.make_ink_particle_mat(
		"res://assets/fx/ink_mote.png",
		Color(0.84, 0.88, 0.96, 0.45)
	)
	mist.emitting = true
	add_child(mist)


func _build_archangel() -> void:
	var stone_mat := MatLib3D.stone_arch_mat()
	var brass_mat := MatLib3D.brass_mat()

	var dais1 := MeshInstance3D.new()
	var cm1 := CylinderMesh.new()
	cm1.top_radius = 2.85
	cm1.bottom_radius = 3.15
	cm1.height = 0.16
	cm1.radial_segments = 32
	dais1.mesh = cm1
	dais1.position = angel_pos + Vector3(0, 0.08, -0.4)
	dais1.material_override = stone_mat
	add_child(dais1)

	var dais2 := MeshInstance3D.new()
	var cm2 := CylinderMesh.new()
	cm2.top_radius = 2.15
	cm2.bottom_radius = 2.35
	cm2.height = 0.14
	cm2.radial_segments = 32
	dais2.mesh = cm2
	dais2.position = angel_pos + Vector3(0, 0.23, -0.4)
	dais2.material_override = stone_mat
	add_child(dais2)

	var trim_ring := MeshInstance3D.new()
	var trm := TorusMesh.new()
	trm.inner_radius = 2.10
	trm.outer_radius = 2.20
	trim_ring.mesh = trm
	trim_ring.position = angel_pos + Vector3(0, 0.30, -0.4)
	trim_ring.material_override = brass_mat
	add_child(trim_ring)

	# Anti-climb solid blocker keeping front approach (z = -9.8, dist = 2.2m <= 3.4m) & side lanes clear
	MatLib3D.add_solid_blocker(self, angel_pos + Vector3(0.0, 0.0, -0.4), Vector2(3.6, 3.2))

	var angel_node := MatLib3D.make_sprite3d(ARCHANGEL_TEX, Vector2(512, 768), 3.75, 4.0, false, true)
	angel_node.position = angel_pos + Vector3(0, 0.30, -0.45)
	add_child(angel_node)
	_angel_spr = angel_node.get_node("Sprite3D") as Sprite3D

	var sp := SpotLight3D.new()
	sp.position = angel_pos + Vector3(0, 5.8, 1.5)
	sp.transform.basis = Basis.looking_at(Vector3(0.0, -5.2, -1.9).normalized(), Vector3.UP)
	sp.light_color = Color(1.0, 0.88, 0.56)
	sp.light_energy = 4.5
	sp.spot_range = 11.0
	sp.spot_angle = 40.0
	sp.shadow_enabled = true
	add_child(sp)

	var shaft := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.85
	sm.bottom_radius = 2.35
	sm.height = 6.0
	sm.radial_segments = 28
	shaft.mesh = sm
	shaft.position = angel_pos + Vector3(0, 3.15, -0.45)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh_mat := MatLib3D.make_light_shaft_mat(Color(1.0, 0.88, 0.54), 0.10)
	shaft.material_override = sh_mat
	_shafts.append(sh_mat)
	add_child(shaft)
	shaft.set_meta("angel_shaft", true)
	_beams.append(shaft)

	_angel_marker = MatLib3D.make_sparkle_marker("[E] Baş Melek", Color(1.0, 0.88, 0.48))
	_angel_marker.position = angel_pos + Vector3(0, 4.35, 0.25)
	add_child(_angel_marker)


func _build_ambient_spirits() -> void:
	for i in 18:
		var is_gold := (i % 2 == 0)
		var orb := MatLib3D.make_spirit_orb(is_gold, 0.15)
		var base := Vector3(-3.6 if (i % 2 == 0) else 3.6, 1.45 + (i % 3) * 0.42, -2.5 - float(i) * 4.5)
		orb.position = base
		add_child(orb)
		_ambient_spirits.append({"node": orb, "base": base, "phase": float(i) * 0.72})


func _build_spirit_sparks() -> void:
	var zs := [-15.0, -22.0, -31.0, -38.0, -47.0, -54.0, -63.0, -72.0]
	for i in zs.size():
		var spk := WindNode3D.new()
		spk.name = "SpiritSpark_%d" % i
		var sx := -2.5 if (i % 2 == 0) else 2.5
		spk.position = Vector3(sx, 1.25, zs[i])
		spk.setup_spark()
		add_child(spk)
		_spirit_sparks.append(spk)


func _build_final_portal() -> void:
	var z_end := -85.0
	var stone := MatLib3D.stone_arch_mat()
	var brass := MatLib3D.brass_mat()
	for sx in [-3.4, 3.4]:
		var p := MatLib3D.make_ink_box(Vector3(0.92, 6.2, 0.92), stone, 0.0)
		p.position = Vector3(sx, 3.1, z_end)
		add_child(p)
		var b := MatLib3D.make_ink_box(Vector3(1.15, 0.36, 1.15), brass, 0.0)
		b.position = Vector3(sx, 0.18, z_end)
		add_child(b)
		MatLib3D.add_solid_blocker(self, Vector3(sx, 0.0, z_end), Vector2(1.05, 1.05))
	var top := MatLib3D.make_ink_box(Vector3(7.9, 0.80, 1.10), stone, 0.0)
	top.position = Vector3(0, 6.45, z_end)
	add_child(top)

	# Layered soft twilight threshold veil (zero blinding flat white rectangle!)
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.albedo_texture = GLOW_TEX
	gmat.albedo_color = Color(0.76, 0.84, 0.96, 0.48)
	gmat.emission_enabled = true
	gmat.emission = Color(0.72, 0.82, 0.96)
	gmat.emission_energy_multiplier = 1.25
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var gate := MeshInstance3D.new()
	var gm := QuadMesh.new()
	gm.size = Vector2(5.9, 5.9)
	gate.mesh = gm
	gate.position = Vector3(0, 3.1, z_end - 0.1)
	gate.material_override = gmat
	add_child(gate)

	var core_veil := MeshInstance3D.new()
	var cm := QuadMesh.new()
	cm.size = Vector2(3.6, 4.4)
	core_veil.mesh = cm
	core_veil.position = Vector3(0, 2.8, z_end - 0.15)
	core_veil.material_override = gmat
	add_child(core_veil)

	var ol := OmniLight3D.new()
	ol.position = Vector3(0, 3.0, z_end + 1.8)
	ol.light_color = Color(0.84, 0.88, 0.98)
	ol.light_energy = 2.4
	ol.omni_range = 12.0
	add_child(ol)

	var lbl := Label3D.new()
	lbl.text = "EŞİK · SON"
	lbl.position = Vector3(0, 5.3, z_end + 0.6)
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.pixel_size = 0.0064
	lbl.font_size = 44
	lbl.modulate = Color(0.95, 0.94, 0.92)
	lbl.outline_size = 12
	lbl.outline_modulate = Color(0.141, 0.094, 0.086, 0.94)
	add_child(lbl)


func _build_mirror_pool_post_blockers() -> void:
	# Block only the 4 MirrorPool corner lantern bollards so side lanes (|x| > 3.6) and center remain walkable
	for cx in [-3.35, 3.35]:
		for cz in [-2.55, 2.55]:
			MatLib3D.add_solid_blocker(self, Vector3(cx, 0.0, -78.0 + cz), Vector2(0.65, 0.65))


func spawn_memory_trace(memory_id: StringName, redeemed: bool, door_pos: Vector3) -> void:
	var tname := "MemoryTrace_%s" % String(memory_id)
	var old := get_node_or_null(tname)
	if old and is_instance_valid(old):
		for idx in range(_memory_traces.size() - 1, -1, -1):
			var item: Dictionary = _memory_traces[idx]
			if item.get("owner") == old:
				_memory_traces.remove_at(idx)
		remove_child(old)
		old.queue_free()

	var trace_root := Node3D.new()
	trace_root.name = tname
	var dir_x := -1.0 if door_pos.x > 0.0 else 1.0
	trace_root.position = door_pos + Vector3(dir_x * 1.4, 0.0, 0.6)
	add_child(trace_root)

	var prop_node: Node3D = null
	match memory_id:
		&"cat":
			var p_cat := "res://assets/memories/cat/bowl.png" if redeemed else "res://assets/fx/memory_shard_0.png"
			prop_node = MatLib3D.make_prop_sprite3d(p_cat, 0.44, BaseMaterial3D.BILLBOARD_FIXED_Y, true, false)
		&"letter":
			var p_let := "res://assets/memories/letter/letter.png" if redeemed else "res://assets/fx/memory_shard_1.png"
			prop_node = MatLib3D.make_prop_sprite3d(p_let, 0.42, BaseMaterial3D.BILLBOARD_FIXED_Y, true, false)
		&"call":
			var phone_path := "res://assets/memories/call/phone.png"
			if ResourceLoader.exists(phone_path):
				prop_node = MatLib3D.make_sprite3d(phone_path, Vector2(128, 128), 0.46, 0.0, false, true)
				var spr := prop_node.get_node_or_null("Sprite3D") as Sprite3D
				if spr:
					spr.frame = 1 if redeemed else 2
			else:
				var p_call := "res://assets/env/echo_phonebooth.png" if redeemed else "res://assets/fx/memory_shard_2.png"
				prop_node = MatLib3D.make_prop_sprite3d(p_call, 0.50, BaseMaterial3D.BILLBOARD_FIXED_Y, true, false)
		_:
			var p_cr := "res://assets/fx/memory_shard_2.png" if redeemed else "res://assets/fx/memory_shard_3.png"
			prop_node = MatLib3D.make_prop_sprite3d(p_cr, 0.48, BaseMaterial3D.BILLBOARD_FIXED_Y, true, false)

	if prop_node:
		prop_node.position = Vector3(0.0, 0.05, 0.0)
		trace_root.add_child(prop_node)
		_memory_traces.append({
			"owner": trace_root,
			"node": prop_node,
			"base_y": 0.05,
			"phase": randf() * TAU,
		})

	var wisp := MatLib3D.make_spirit_orb(redeemed, 0.12, not redeemed)
	wisp.position = Vector3(dir_x * 0.28, 0.62, 0.0)
	trace_root.add_child(wisp)


func set_overhead_mode(on: bool) -> void:
	for b in _beams:
		if is_instance_valid(b) and not b.has_meta("niche_hidden"):
			b.visible = not on
	for s in _ambient_spirits:
		var n: Node3D = s["node"]
		if is_instance_valid(n):
			n.scale = Vector3.ONE * (1.42 if on else 1.0)
	for tm in _trail_mats:
		if tm:
			tm.albedo_color.a = 0.72 if on else 0.22
			tm.emission_energy_multiplier = 2.4 if on else 1.15
	for spk in _spirit_sparks:
		if is_instance_valid(spk):
			spk.set_overhead(on)


func is_near_archangel(player: Node3D) -> bool:
	if player == null or angel_talked or _angel_busy:
		return false
	return player.global_position.distance_to(angel_pos) <= 3.4


func trigger_archangel_dialogue(player: Node3D) -> void:
	if angel_talked or _angel_busy:
		return
	_angel_busy = true
	if _angel_marker:
		_angel_marker.visible = false
	if player.has_method("lock"):
		player.lock()

	Audio.play_music("angel", 1.8)
	Dialog.set_hero_mood(&"surprised", true)
	await Dialog.play(PackedStringArray([
		"Dur, gezgin. İlerideki kapılar seni bekliyor.",
		"Her kapının ardında kendi ellerinle geride bıraktığın bir anı var.",
	]), "Baş Melek")

	var a1: int = await Dialog.ask_choice(
		"Sence insanı aşağı çeken yaptığı yanlışlar mı, yoksa dönüp bakmaya cesaret edemedikleri mi?",
		[
			"Geri dönmeye cesaret edememek... çünkü sessizlik bile bir seçim.",
			"İkisi de. Pişmanlık geç olmadan onarılmadığında iz bırakır.",
		],
		"Baş Melek", 0.0, [&"angry", &"neutral"]
	)
	if a1 == 0:
		await Dialog.play(PackedStringArray(["Güzel bir cevap. O hâlde şimdi susma sırası değil, adım atma sırası."]), "Baş Melek")
	else:
		await Dialog.play(PackedStringArray(["Doğru gördün. Kırılanı onarmaya çalışmak bile kanatlarda iz bırakır."]), "Baş Melek")

	var a2: int = await Dialog.ask_choice(
		"Bu yürüyüşte neyi arıyorsun?",
		[
			"Kendimi affetmenin değil, yüzleşmenin yolunu.",
			"Eksik kalan kanadımı yeniden tamamlamayı.",
		],
		"Baş Melek", 0.0, [&"angry", &"neutral"]
	)
	if a2 == 0:
		await Dialog.play(PackedStringArray([
			"Yüzleşen her ruh yolunu görür. İstediğinde TAB veya Sağ Tık ile havadan bak; sarı ve mavi ruhlar sana iz göstersin.",
			"Kanatların kırık, uçamazsın. Ama yanındaki sarı esinti seni bekliyor: F ya da Sol Tık ile çağır; gölgeleri savursun, sönük fenerleri uyandırsın.",
		]), "Baş Melek")
	else:
		await Dialog.play(PackedStringArray([
			"Kanatlar yalnızca seçimin ağırlığıyla örülür. İhtiyaç duyduğunda TAB veya Sağ Tık ile yukarıdan bak; ruhlar seni bekliyor.",
			"Kanatların kırık, uçamazsın. Ama yanındaki sarı esinti seni bekliyor: F ya da Sol Tık ile çağır; gölgeleri savursun, sönük fenerleri uyandırsın.",
		]), "Baş Melek")

	angel_talked = true
	_angel_busy = false
	Audio.play_music("void", 2.0)
	if player.has_method("unlock"):
		player.unlock()
	archangel_talked.emit()


func _process(delta: float) -> void:
	_t += delta
	MatLib3D.animate_spirit_orbs(get_tree(), _t)

	if _angel_spr and _angel_spr.hframes > 1:
		_angel_spr.frame = int(_t * 4.5) % _angel_spr.hframes
	if _angel_marker and _angel_marker.visible:
		var star := _angel_marker.get_node_or_null("Star")
		if star:
			star.rotation.z = sin(_t * 2.2) * 0.15
	for s in _ambient_spirits:
		var n: Node3D = s["node"]
		var base: Vector3 = s["base"]
		var ph: float = s["phase"]
		if is_instance_valid(n):
			n.position = base + Vector3(sin(_t * 0.9 + ph) * 0.55, sin(_t * 1.4 + ph) * 0.25, cos(_t * 0.75 + ph) * 0.50)
	for sh in _void_shards:
		var n: Sprite3D = sh["node"]
		if is_instance_valid(n):
			n.position.y = float(sh["base_y"]) + sin(_t * 0.55 + float(sh["phase"])) * 0.55
	for tr in _memory_traces:
		var pn: Node3D = tr["node"]
		if is_instance_valid(pn):
			pn.position.y = float(tr["base_y"]) + sin(_t * 2.0 + float(tr["phase"])) * 0.05
