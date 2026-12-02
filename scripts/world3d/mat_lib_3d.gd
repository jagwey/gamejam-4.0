class_name MatLib3D
extends RefCounted
## Cohesive Hand-Inked HD-2D / Stylized PBR Material, Shader Spirit Wisp & 2.5D Prop Library.
## Attaches ink_outline.gdshader next_pass to stylized 3D architecture/furniture so 3D forms
## share crisp comic linework with the hand-drawn characters, doors, and props.

static var _tex_cache := {}
static var _mat_cache := {}
static var _outline_cache := {}
static var _star_tex: ImageTexture
static var _wisp_shader: Shader
static var _shaft_shader: Shader
static var _water_shader: Shader
static var _outline_shader: Shader


static func _tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_tex_cache[path] = t
	return t


static func apply_ink_outline(mat: StandardMaterial3D, thickness: float = 0.014,
		col: Color = Color(0.08, 0.06, 0.08, 1.0)) -> StandardMaterial3D:
	if mat == null or thickness <= 0.0:
		return mat
	if _outline_shader == null:
		_outline_shader = load("res://shaders/ink_outline.gdshader") as Shader
	var okey := "%s_%.3f" % [str(col), thickness]
	var om: ShaderMaterial = _outline_cache.get(okey)
	if om == null and _outline_shader:
		om = ShaderMaterial.new()
		om.shader = _outline_shader
		om.set_shader_parameter("thickness", thickness)
		om.set_shader_parameter("outline_color", col)
		_outline_cache[okey] = om
	if om:
		mat.next_pass = om
	return mat


static func stylized_mat(key: String, tex_path: String = "", tint: Color = Color.WHITE,
		uv_scale: Vector3 = Vector3.ONE, roughness: float = 0.68, metallic: float = 0.0,
		emission: Color = Color.BLACK, emission_energy: float = 0.0,
		transparent: bool = false, ink_thickness: float = 0.0) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.albedo_color = tint
	m.roughness = roughness
	m.metallic = metallic
	if tex_path != "":
		var t := _tex(tex_path)
		if t:
			m.albedo_texture = t
			m.uv1_scale = uv_scale
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if ink_thickness > 0.0:
		apply_ink_outline(m, ink_thickness)
	_mat_cache[key] = m
	return m


static func toon_mat(key: String, _tex_unused: Texture2D = null, tint: Color = Color.WHITE,
		uv_scale: Vector3 = Vector3.ONE, roughness: float = 0.58, metallic: float = 0.0,
		emission: Color = Color.BLACK, emission_energy: float = 0.0,
		transparent: bool = false) -> StandardMaterial3D:
	return stylized_mat(key, "", tint, uv_scale, roughness, metallic, emission, emission_energy, transparent)


static func corridor_floor_mat() -> StandardMaterial3D:
	return stylized_mat("mat_corridor_obsidian", "res://assets/textures3d/corridor_obsidian.png",
		Color(0.92, 0.94, 1.0), Vector3(4, 34, 1), 0.24, 0.22)


static func corridor_carpet_mat() -> StandardMaterial3D:
	return stylized_mat("mat_corridor_carpet", "res://assets/textures3d/corridor_carpet.png",
		Color.WHITE, Vector3(1, 28, 1), 0.78, 0.04)


static func stone_arch_mat() -> StandardMaterial3D:
	return stylized_mat("mat_corridor_stone", "res://assets/textures3d/corridor_stone.png",
		Color(0.92, 0.94, 1.0), Vector3(1, 2, 1), 0.70, 0.05, Color.BLACK, 0.0, false, 0.014)


static func warm_stone_mat() -> StandardMaterial3D:
	return stylized_mat("mat_warm_sandstone", "res://assets/textures3d/corridor_stone.png",
		Color(1.0, 0.80, 0.62), Vector3(2, 1, 1), 0.78, 0.0, Color.BLACK, 0.0, false, 0.012)


static func alley_plaster_mat() -> StandardMaterial3D:
	return stylized_mat("mat_alley_plaster", "res://assets/textures3d/alley_plaster.png",
		Color(0.94, 0.86, 0.80), Vector3(3, 1.6, 1), 0.84)


static func brick_wall_mat() -> StandardMaterial3D:
	return stylized_mat("mat_brick_wall", "res://assets/textures3d/bar_brick.png",
		Color(1.0, 0.88, 0.80), Vector3(3.5, 2.0, 1), 0.78)


static func cobble_floor_mat() -> StandardMaterial3D:
	return stylized_mat("mat_alley_cobble", "res://assets/textures3d/alley_cobble.png",
		Color(0.96, 0.90, 0.84), Vector3(5, 5, 1), 0.72, 0.04)


static func classroom_floor_mat() -> StandardMaterial3D:
	return stylized_mat("mat_class_parquet", "res://assets/textures3d/class_parquet.png",
		Color(0.96, 0.94, 0.90), Vector3(5, 4.5, 1), 0.44, 0.04)


static func classroom_wall_mat() -> StandardMaterial3D:
	return stylized_mat("mat_class_wall", "res://assets/textures3d/class_wall.png",
		Color.WHITE, Vector3(3.5, 1.5, 1), 0.78)


static func wood_desk_mat() -> StandardMaterial3D:
	return stylized_mat("mat_wood_oak_ink", "res://assets/textures3d/wood_oak.png",
		Color(0.94, 0.88, 0.82), Vector3(1, 1, 1), 0.56, 0.0, Color.BLACK, 0.0, false, 0.012)


static func bar_floor_mat() -> StandardMaterial3D:
	return stylized_mat("mat_bar_wood", "res://assets/textures3d/bar_wood.png",
		Color.WHITE, Vector3(5, 4.5, 1), 0.36, 0.06)


static func bar_brick_mat() -> StandardMaterial3D:
	return stylized_mat("mat_bar_brick", "res://assets/textures3d/bar_brick.png",
		Color.WHITE, Vector3(3.5, 1.8, 1), 0.76)


static func road_asphalt_mat() -> StandardMaterial3D:
	return stylized_mat("mat_road_asphalt", "res://assets/textures3d/road_asphalt.png",
		Color.WHITE, Vector3(1, 4, 1), 0.28, 0.12)


static func dark_iron_mat() -> StandardMaterial3D:
	return stylized_mat("mat_dark_iron_ink", "", Color(0.11, 0.12, 0.15), Vector3.ONE, 0.42, 0.55, Color.BLACK, 0.0, false, 0.010)


static func brass_mat() -> StandardMaterial3D:
	return stylized_mat("mat_brass_ink", "", Color(0.76, 0.60, 0.28), Vector3.ONE, 0.30, 0.72, Color.BLACK, 0.0, false, 0.010)


static func ink_trim_mat() -> StandardMaterial3D:
	return stylized_mat("mat_ink_trim", "", Color(0.06, 0.05, 0.08), Vector3.ONE, 0.88)


static func make_light_shaft_mat(col: Color, max_alpha: float = 0.095) -> ShaderMaterial:
	if _shaft_shader == null:
		_shaft_shader = load("res://shaders/light_shaft.gdshader") as Shader
	var sm := ShaderMaterial.new()
	sm.shader = _shaft_shader
	sm.set_shader_parameter("ray_color", Color(col.r, col.g, col.b, 1.0))
	sm.set_shader_parameter("max_alpha", max_alpha)
	return sm


static func make_mirror_water_mat() -> ShaderMaterial:
	if _water_shader == null:
		_water_shader = load("res://shaders/mirror_water.gdshader") as Shader
	var sm := ShaderMaterial.new()
	sm.shader = _water_shader
	return sm


static func frame_count(tex: Texture2D, frame_size: Vector2) -> int:
	if tex == null or tex.get_height() <= 0 or frame_size.y <= 0.0:
		return 1
	var img_aspect := float(tex.get_width()) / float(tex.get_height())
	var frame_aspect := frame_size.x / frame_size.y
	return maxi(1, roundi(img_aspect / frame_aspect))


static func make_contact_shadow(width_m: float = 0.92) -> MeshInstance3D:
	var sh := MeshInstance3D.new()
	sh.name = "ContactShadow"
	var qm := QuadMesh.new()
	qm.size = Vector2(width_m, width_m * 0.70)
	sh.mesh = qm
	sh.position = Vector3(0, 0.015, 0)
	sh.rotation_degrees = Vector3(-90, 0, 0)
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(0.02, 0.02, 0.04, 0.45)
	var gtex := _tex("res://assets/fx/glow_soft.png")
	if gtex:
		sm.albedo_texture = gtex
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sh.material_override = sm
	return sh


## Creates a Node3D holding a cel-lit bottom-pivoted 2.5D Sprite3D + soft radial ground shadow.
static func make_sprite3d(tex_path: String, frame_size: Vector2, height_m: float = 1.75,
		fps: float = 5.0, flip_h: bool = false, shadow: bool = true) -> Node3D:
	var root := Node3D.new()
	var tex: Texture2D = load(tex_path) as Texture2D if ResourceLoader.exists(tex_path) else null
	var spr := Sprite3D.new()
	spr.name = "Sprite3D"
	if tex:
		var count := frame_count(tex, frame_size)
		spr.texture = tex
		spr.hframes = count
		spr.vframes = 1
		spr.frame = 0
		spr.pixel_size = height_m / float(tex.get_height())
		spr.offset = Vector2(0.0, float(tex.get_height()) * 0.5)
	spr.centered = true
	spr.flip_h = flip_h
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.shaded = true
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	spr.alpha_scissor_threshold = 0.22
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.add_to_group("sprites_25d")
	root.add_child(spr)

	if shadow:
		root.add_child(make_contact_shadow(0.92 * (height_m / 1.75)))

	root.set_meta("fps", fps)
	return root


## Single-frame hand-inked 2.5D architectural/prop cutout Sprite3D (zero chunky 3D primitive look!).
static func make_prop_sprite3d(tex_path: String, height_m: float,
		billboard_mode: BaseMaterial3D.BillboardMode = BaseMaterial3D.BILLBOARD_FIXED_Y,
		shadow: bool = true, center_pivot: bool = false) -> Node3D:
	var root := Node3D.new()
	var tex: Texture2D = _tex(tex_path)
	var spr := Sprite3D.new()
	spr.name = "Sprite3D"
	if tex:
		spr.texture = tex
		spr.pixel_size = height_m / float(maxi(1, tex.get_height()))
		spr.offset = Vector2.ZERO if center_pivot else Vector2(0.0, float(tex.get_height()) * 0.5)
	spr.centered = true
	spr.billboard = billboard_mode
	spr.shaded = true
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	spr.alpha_scissor_threshold = 0.28
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
		spr.add_to_group("sprites_25d")
	root.add_child(spr)

	if shadow and not center_pivot:
		var w := 0.85 * height_m
		if tex and tex.get_height() > 0:
			w = clampf((float(tex.get_width()) / float(tex.get_height())) * height_m * 0.85, 0.45, 2.4)
		root.add_child(make_contact_shadow(w))
	return root


static func make_ink_box(size: Vector3, main_mat: Material, trim_thickness: float = 0.0) -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	body.mesh = bm
	body.material_override = main_mat
	n.add_child(body)

	if trim_thickness > 0.0:
		var outline := MeshInstance3D.new()
		var om := BoxMesh.new()
		om.size = size + Vector3.ONE * minf(trim_thickness, 0.014)
		om.flip_faces = true
		outline.mesh = om
		outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		outline.material_override = ink_trim_mat()
		n.add_child(outline)
	return n


static func make_sparkle_tex() -> ImageTexture:
	if _star_tex:
		return _star_tex
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var c := (s - 1) * 0.5
	for y in s:
		for x in s:
			var dx := absf(x - c) / c
			var dy := absf(y - c) / c
			var star := pow(maxf(0.0, 1.0 - dx), 3.0) * pow(maxf(0.0, 1.0 - dy * 3.5), 1.5) \
				+ pow(maxf(0.0, 1.0 - dy), 3.0) * pow(maxf(0.0, 1.0 - dx * 3.5), 1.5)
			var core := maxf(0.0, 1.0 - sqrt(dx * dx + dy * dy) * 1.45)
			var a := clampf(star * 1.4 + core * 0.7, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.94, 0.72, a))
	_star_tex = ImageTexture.create_from_image(img)
	return _star_tex


## Shader-driven ethereal Yellow (#FFE27A) or Icy-Blue (#6AD8FF) Spirit Wisp with rising motes.
static func make_spirit_orb(is_gold: bool, base_radius: float = 0.22) -> Node3D:
	if _wisp_shader == null:
		_wisp_shader = load("res://shaders/spirit_wisp.gdshader") as Shader

	var root := Node3D.new()
	var col := Color(1.0, 0.88, 0.44) if is_gold else Color(0.42, 0.84, 1.0)

	var quad := MeshInstance3D.new()
	quad.name = "Flame"
	var qm := QuadMesh.new()
	var sz := clampf(base_radius * 3.8, 0.42, 0.88)
	qm.size = Vector2(sz, sz * 1.25)
	quad.mesh = qm
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = _wisp_shader
	sm.set_shader_parameter("flame_tex", _tex("res://assets/textures3d/spirit_flame.png"))
	sm.set_shader_parameter("wisp_color", Color(col.r, col.g, col.b, 0.92))
	sm.set_shader_parameter("intensity", 1.55)
	sm.set_shader_parameter("pulse_phase", randf() * TAU)
	quad.material_override = sm
	root.add_child(quad)

	var motes := CPUParticles3D.new()
	motes.name = "Motes"
	motes.amount = 7
	motes.lifetime = 1.25
	motes.direction = Vector3(0.0, 1.0, 0.0)
	motes.spread = 28.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.22
	motes.initial_velocity_max = 0.48
	var pm := SphereMesh.new()
	pm.radius = 0.025
	pm.height = 0.05
	motes.mesh = pm
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = col
	pmat.emission_enabled = true
	pmat.emission = col
	pmat.emission_energy_multiplier = 2.0
	motes.material_override = pmat
	motes.emitting = true
	root.add_child(motes)

	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = col
	light.light_energy = 0.95
	light.omni_range = 3.6
	root.add_child(light)

	root.set_meta("is_spirit_orb", true)
	root.set_meta("is_gold", is_gold)
	root.add_to_group("spirit_orbs")
	return root


static func make_sparkle_marker(prompt_text: String, col: Color = Color(1.0, 0.88, 0.48)) -> Node3D:
	var root := Node3D.new()
	var spr := Sprite3D.new()
	spr.name = "Star"
	spr.texture = make_sparkle_tex()
	spr.pixel_size = 0.009
	spr.modulate = col
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.no_depth_test = true
	spr.render_priority = 4
	root.add_child(spr)

	var lbl := Label3D.new()
	lbl.name = "Tag"
	lbl.text = prompt_text
	lbl.position = Vector3(0, 0.50, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.0042
	lbl.font_size = 34
	lbl.modulate = col
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.02, 0.02, 0.04, 0.94)
	lbl.no_depth_test = true
	lbl.render_priority = 5
	root.add_child(lbl)
	return root
