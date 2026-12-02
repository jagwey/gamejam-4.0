class_name MatLib3D
extends RefCounted
## Cohesive Hand-Inked HD-2D / Cel-Toon Material, 4-Frame Spirit Wisp & 2.5D Prop Library.
## Routes opaque 3D surfaces through esinti_toon.gdshader and attaches warm espresso
## ink_outline.gdshader next_pass to architectural blocks, walls, furniture, and vehicles
## (never to flat floor planes, avoiding z-fighting).

const ESPRESSO_INK := Color(0.141, 0.094, 0.086, 1.0)
const DEFAULT_SHADOW_TINT := Color(0.58, 0.50, 0.60, 1.0)

static var _tex_cache := {}
static var _mat_cache := {}
static var _outline_cache := {}
static var _bottom_pad_cache := {}
static var _white_tex: ImageTexture
static var _star_tex: ImageTexture
static var _toon_shader: Shader
static var _shaft_shader: Shader
static var _water_shader: Shader
static var _outline_shader: Shader


static func _tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path) as Texture2D
	if t == null:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				t = ImageTexture.create_from_image(img)
	_tex_cache[path] = t
	return t


static func _get_white_tex() -> ImageTexture:
	if _white_tex == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white_tex = ImageTexture.create_from_image(img)
	return _white_tex


static func apply_ink_outline(mat: Material, thickness: float = 0.014,
		col: Color = ESPRESSO_INK) -> Material:
	if mat == null or thickness <= 0.0:
		return mat
	if _outline_shader == null:
		_outline_shader = load("res://shaders/ink_outline.gdshader") as Shader
	var okey := "%s_%.4f" % [col.to_html(true), thickness]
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
		transparent: bool = false, ink_thickness: float = 0.0,
		shadow_tint: Color = DEFAULT_SHADOW_TINT) -> Material:
	if _mat_cache.has(key):
		return _mat_cache[key]

	if not transparent:
		if _toon_shader == null:
			_toon_shader = load("res://shaders/esinti_toon.gdshader") as Shader
		if _toon_shader:
			var sm := ShaderMaterial.new()
			sm.shader = _toon_shader
			var t: Texture2D = _tex(tex_path)
			if t == null:
				t = _get_white_tex()
			sm.set_shader_parameter("albedo_tex", t)
			sm.set_shader_parameter("albedo_color", tint)
			sm.set_shader_parameter("uv_scale", uv_scale)
			sm.set_shader_parameter("shadow_tint", shadow_tint)
			sm.set_shader_parameter("emission_color", emission)
			sm.set_shader_parameter("emission_energy", emission_energy)
			if ink_thickness > 0.0:
				apply_ink_outline(sm, ink_thickness, ESPRESSO_INK)
			_mat_cache[key] = sm
			return sm

	var m := StandardMaterial3D.new()
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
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
		apply_ink_outline(m, ink_thickness, ESPRESSO_INK)
	_mat_cache[key] = m
	return m


static func toon_mat(key: String, tex: Texture2D = null, tint: Color = Color.WHITE,
		uv_scale: Vector3 = Vector3.ONE, roughness: float = 0.58, metallic: float = 0.0,
		emission: Color = Color.BLACK, emission_energy: float = 0.0,
		transparent: bool = false, ink_thickness: float = 0.0) -> Material:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := stylized_mat(key, "", tint, uv_scale, roughness, metallic, emission, emission_energy, transparent, ink_thickness)
	if tex != null:
		if mat is ShaderMaterial:
			(mat as ShaderMaterial).set_shader_parameter("albedo_tex", tex)
		elif mat is StandardMaterial3D:
			var std := mat as StandardMaterial3D
			std.albedo_texture = tex
			std.uv1_scale = uv_scale
	return mat


static func corridor_floor_mat() -> Material:
	return stylized_mat("mat_corridor_obsidian", "res://assets/textures3d/corridor_obsidian.png",
		Color(0.92, 0.94, 1.0), Vector3(4, 34, 1), 0.24, 0.22)


static func corridor_carpet_mat() -> Material:
	return stylized_mat("mat_corridor_carpet", "res://assets/textures3d/corridor_carpet.png",
		Color.WHITE, Vector3(1, 28, 1), 0.78, 0.04)


static func stone_arch_mat() -> Material:
	return stylized_mat("mat_corridor_stone", "res://assets/textures3d/corridor_stone.png",
		Color(0.92, 0.94, 1.0), Vector3(1, 2, 1), 0.70, 0.05, Color.BLACK, 0.0, false, 0.014)


static func warm_stone_mat() -> Material:
	return stylized_mat("mat_warm_sandstone", "res://assets/textures3d/corridor_stone.png",
		Color(1.0, 0.80, 0.62), Vector3(2, 1, 1), 0.78, 0.0, Color.BLACK, 0.0, false, 0.012)


static func alley_plaster_mat() -> Material:
	return stylized_mat("mat_alley_plaster", "res://assets/textures3d/alley_plaster.png",
		Color(0.94, 0.86, 0.80), Vector3(3, 1.6, 1), 0.84, 0.0, Color.BLACK, 0.0, false, 0.013)


static func brick_wall_mat() -> Material:
	return stylized_mat("mat_brick_wall", "res://assets/textures3d/bar_brick.png",
		Color(1.0, 0.88, 0.80), Vector3(3.5, 2.0, 1), 0.78, 0.0, Color.BLACK, 0.0, false, 0.013)


static func cobble_floor_mat() -> Material:
	return stylized_mat("mat_alley_cobble", "res://assets/textures3d/alley_cobble.png",
		Color(0.96, 0.90, 0.84), Vector3(5, 5, 1), 0.72, 0.04)


static func alley_cobble_mat() -> Material:
	return cobble_floor_mat()


static func classroom_floor_mat() -> Material:
	return stylized_mat("mat_class_parquet", "res://assets/textures3d/class_parquet.png",
		Color(0.96, 0.94, 0.90), Vector3(5, 4.5, 1), 0.44, 0.04)


static func classroom_wall_mat() -> Material:
	return stylized_mat("mat_class_wall", "res://assets/textures3d/class_wall.png",
		Color.WHITE, Vector3(3.5, 1.5, 1), 0.78, 0.0, Color.BLACK, 0.0, false, 0.013)


static func wood_desk_mat() -> Material:
	return stylized_mat("mat_wood_oak_ink", "res://assets/textures3d/wood_oak.png",
		Color(0.94, 0.88, 0.82), Vector3(1, 1, 1), 0.56, 0.0, Color.BLACK, 0.0, false, 0.012)


static func bar_floor_mat() -> Material:
	return stylized_mat("mat_bar_wood", "res://assets/textures3d/bar_wood.png",
		Color.WHITE, Vector3(5, 4.5, 1), 0.36, 0.06)


static func bar_brick_mat() -> Material:
	return stylized_mat("mat_bar_brick", "res://assets/textures3d/bar_brick.png",
		Color.WHITE, Vector3(3.5, 1.8, 1), 0.76, 0.0, Color.BLACK, 0.0, false, 0.013)


static func road_asphalt_mat() -> Material:
	return stylized_mat("mat_road_asphalt", "res://assets/textures3d/road_asphalt.png",
		Color.WHITE, Vector3(1, 4, 1), 0.28, 0.12)


static func grass_verge_mat() -> Material:
	return stylized_mat("mat_grass_verge", "res://assets/textures3d/grass_verge.png",
		Color.WHITE, Vector3(4, 4, 1), 0.88, 0.0)


static func chalkboard_mat() -> Material:
	return stylized_mat("mat_chalkboard", "res://assets/textures3d/chalkboard.png",
		Color.WHITE, Vector3.ONE, 0.76, 0.0, Color.BLACK, 0.0, false, 0.012)


static func car_body_mat(tint: Color = Color(0.16, 0.21, 0.28)) -> Material:
	return stylized_mat("mat_car_body_%s" % tint.to_html(false), "", tint, Vector3.ONE,
		0.72, 0.0, Color.BLACK, 0.0, false, 0.014)


static func foliage_mat(tint: Color = Color(0.17, 0.30, 0.20)) -> Material:
	return stylized_mat("mat_foliage_%s" % tint.to_html(false), "", tint, Vector3.ONE,
		0.86, 0.0, Color.BLACK, 0.0, false, 0.014)


static func dark_iron_mat() -> Material:
	return stylized_mat("mat_dark_iron_ink", "", Color(0.11, 0.12, 0.15), Vector3.ONE,
		0.42, 0.55, Color.BLACK, 0.0, false, 0.012)


static func brass_mat() -> Material:
	return stylized_mat("mat_brass_ink", "", Color(0.76, 0.60, 0.28), Vector3.ONE,
		0.30, 0.72, Color.BLACK, 0.0, false, 0.012)


static func ink_trim_mat() -> Material:
	return stylized_mat("mat_ink_trim", "", ESPRESSO_INK, Vector3.ONE,
		0.88, 0.0, Color.BLACK, 0.0, false, 0.0, ESPRESSO_INK)


static func make_ink_particle_mat(tex_path: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pmat.billboard_keep_scale = true
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.no_depth_test = false
	pmat.vertex_color_use_as_albedo = true
	pmat.albedo_color = tint
	if tex_path != "":
		var t := _tex(tex_path)
		if t:
			pmat.albedo_texture = t
	return pmat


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


static func get_bottom_transparent_px(tex_path: String, tex: Texture2D, hframes: int = 1) -> float:
	if tex == null:
		return 0.0
	var hf := maxi(1, hframes)
	var ckey := "%s#%d" % [tex_path, hf] if tex_path != "" else ""
	if ckey != "" and _bottom_pad_cache.has(ckey):
		return float(_bottom_pad_cache[ckey])
	var img := tex.get_image()
	if img == null or img.is_empty():
		return 0.0
	if img.is_compressed():
		img.decompress()
	var w := mini(img.get_width(), maxi(1, img.get_width() / hf))
	var h := img.get_height()
	if w <= 0 or h <= 0:
		return 0.0
	var max_y := -1
	for y in range(h - 1, -1, -1):
		var found := false
		for x in w:
			if img.get_pixel(x, y).a > 0.15:
				found = true
				break
		if found:
			max_y = y
			break
	var pad := 0.0 if max_y < 0 else clampf(float(h - 1 - max_y), 0.0, float(h - 1))
	if ckey != "":
		_bottom_pad_cache[ckey] = pad
	return pad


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
	sm.albedo_color = Color(0.08, 0.05, 0.05, 0.44)
	var gtex := _tex("res://assets/fx/glow_soft.png")
	if gtex:
		sm.albedo_texture = gtex
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sh.material_override = sm
	return sh


## Paper cut-out lean toward the fixed-yaw 44° high camera. An upright card is foreshortened by
## cos(44°) ≈ 0.72; leaning it back 30° (pivot = feet) shows it at cos(14°) ≈ 0.97 of its height.
const PAPER_TILT_DEG := 30.0


## Poses every 2.5D paper sprite (group "sprites_25d"). Normal camera: billboard off, world yaw 0,
## leaned back PAPER_TILT_DEG around the feet. Overhead spirit sight: full camera billboard.
## Called every frame so sprites under rotated/animated parents (doors, wings) stay aligned.
static func pose_paper_sprites(tree: SceneTree, overhead_on: bool) -> void:
	var lean := Basis(Vector3.RIGHT, deg_to_rad(-PAPER_TILT_DEG))
	for n in tree.get_nodes_in_group("sprites_25d"):
		var spr := n as Sprite3D
		if spr == null or not is_instance_valid(spr) or not spr.is_inside_tree():
			continue
		if overhead_on:
			if spr.billboard != BaseMaterial3D.BILLBOARD_ENABLED:
				spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				spr.rotation = Vector3.ZERO
		else:
			if spr.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
				spr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			var sc := spr.global_basis.get_scale()
			spr.global_basis = lean * Basis.from_scale(sc)


## Creates a Node3D holding a cel-lit bottom-pivoted 2.5D Sprite3D + soft warm espresso ground shadow.
static func make_sprite3d(tex_path: String, frame_size: Vector2, height_m: float = 1.75,
		fps: float = 5.0, flip_h: bool = false, shadow: bool = true, grounded: bool = true) -> Node3D:
	var root := Node3D.new()
	var tex: Texture2D = _tex(tex_path)
	var spr := Sprite3D.new()
	spr.name = "Sprite3D"
	var count := 1
	if tex:
		count = frame_count(tex, frame_size)
		spr.texture = tex
		spr.hframes = count
		spr.vframes = 1
		spr.frame = 0
		spr.pixel_size = height_m / float(maxi(1, tex.get_height()))
		var pad_px := get_bottom_transparent_px(tex_path, tex, count) if grounded else 0.0
		spr.offset = Vector2(0.0, float(tex.get_height()) * 0.5 - pad_px)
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
		var sw := 0.92 * (height_m / 1.75)
		if tex and tex.get_height() > 0:
			var fw := float(tex.get_width()) / float(maxi(1, count))
			sw = clampf((fw / float(tex.get_height())) * height_m * 0.78, 0.42, 2.6)
		root.add_child(make_contact_shadow(sw))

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
		if center_pivot:
			spr.offset = Vector2.ZERO
		else:
			var pad_px := get_bottom_transparent_px(tex_path, tex, 1)
			spr.offset = Vector2(0.0, float(tex.get_height()) * 0.5 - pad_px)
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


## Faceless 4-frame hand-inked Gold (#FFE070), Blue (#75D6FF), or Ash Spirit Wisp with rising ink motes.
static func make_spirit_orb(is_gold: bool, base_radius: float = 0.22, is_ash: bool = false) -> Node3D:
	var root := Node3D.new()
	var wpath := "res://assets/fx/mini_spirit_blue.png"
	var col := Color(0.46, 0.84, 1.0)
	if is_ash:
		wpath = "res://assets/fx/mini_spirit_ash.png"
		col = Color(0.58, 0.54, 0.62)
	elif is_gold:
		wpath = "res://assets/fx/mini_spirit_gold.png"
		col = Color(1.0, 0.88, 0.44)

	var spr := Sprite3D.new()
	spr.name = "WispSprite"
	var wtex := _tex(wpath)
	if wtex:
		spr.texture = wtex
		spr.hframes = 4
		spr.vframes = 1
		spr.frame = randi() % 4
		var h_px := float(maxi(1, wtex.get_height()))
		spr.pixel_size = clampf((base_radius * 2.8) / h_px, 0.0026, 0.0046)
	spr.centered = true
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.shaded = false
	spr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(spr)

	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = col
	light.light_energy = 0.35 if is_ash else 0.72
	light.omni_range = 3.2
	root.add_child(light)

	var motes := CPUParticles3D.new()
	motes.name = "Motes"
	motes.amount = 6
	motes.lifetime = 1.25
	motes.direction = Vector3(0.0, 1.0, 0.0)
	motes.spread = 28.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.22
	motes.initial_velocity_max = 0.48
	var pm := QuadMesh.new()
	pm.size = Vector2(0.08, 0.08)
	motes.mesh = pm
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.material_override = make_ink_particle_mat("res://assets/fx/ink_mote.png", col)
	motes.emitting = true
	root.add_child(motes)

	var phase := randf() * TAU
	root.set_meta("is_spirit_orb", true)
	root.set_meta("is_gold", is_gold)
	root.set_meta("is_ash", is_ash)
	root.set_meta("wisp_sprite", spr)
	root.set_meta("wisp_phase", phase)
	root.add_to_group("spirit_orbs")
	return root


static func animate_spirit_orbs(tree: SceneTree, t: float) -> void:
	if tree == null:
		return
	for orb in tree.get_nodes_in_group("spirit_orbs"):
		if not is_instance_valid(orb) or not (orb is Node3D):
			continue
		var spr := orb.get_meta("wisp_sprite", null) as Sprite3D
		var phase := float(orb.get_meta("wisp_phase", 0.0))
		if spr and is_instance_valid(spr):
			if spr.hframes > 1:
				spr.frame = int(floor(t * 6.5 + phase)) % spr.hframes
			spr.position.y = sin(t * 2.6 + phase) * 0.06
			var pulse := 1.0 + sin(t * 3.4 + phase) * 0.07
			spr.scale = Vector3(pulse, 2.0 - pulse, 1.0)


static func make_sparkle_marker(prompt_text: String, col: Color = Color(1.0, 0.88, 0.48),
		show_label: bool = false) -> Node3D:
	var root := Node3D.new()
	var spr := Sprite3D.new()
	spr.name = "Star"
	var ring_tex := _tex("res://assets/fx/clue_ring.png")
	spr.texture = ring_tex if ring_tex else make_sparkle_tex()
	spr.pixel_size = 0.0048 if ring_tex else 0.009
	spr.modulate = col
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.no_depth_test = false
	spr.render_priority = 4
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(spr)

	var lbl := Label3D.new()
	lbl.name = "Tag"
	lbl.text = prompt_text
	lbl.visible = show_label
	lbl.position = Vector3(0, 0.50, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.0042
	lbl.font_size = 34
	lbl.modulate = col
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.141, 0.094, 0.086, 0.92)
	lbl.no_depth_test = false
	lbl.render_priority = 5
	root.add_child(lbl)
	return root


static func add_solid_blocker(parent: Node3D, local_pos: Vector3, footprint_xz: Vector2) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = "SolidBlocker"
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = Vector3(local_pos.x, 0.0, local_pos.z)

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(maxf(0.15, footprint_xz.x), 2.8, maxf(0.15, footprint_xz.y))
	cs.shape = bs
	cs.position = Vector3(0.0, 1.4, 0.0)
	sb.add_child(cs)

	if parent != null:
		parent.add_child(sb)
	return sb
