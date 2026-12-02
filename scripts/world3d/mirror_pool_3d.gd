class_name MirrorPool3D
extends Node3D
## Sunken Sacred Mirror Basin near the end of the 3D Sanctuary (z = -78).
## Animated mirror_water.gdshader ripples + dynamic reflection of the team's 3 artworks.

const WATER_TEX_HEAVEN := "res://assets/art/ending_heaven_cut.png"
const WATER_TEX_HELL := "res://assets/art/ending_hell_cut.png"
const WATER_TEX_VOID := "res://assets/art/hero_one_wing_cut.png"

var triggered := false
var _ref_spr: Sprite3D
var _tex_heaven: Texture2D
var _tex_hell: Texture2D
var _tex_void: Texture2D
var _t := 0.0
var _pool_glow: OmniLight3D


func _ready() -> void:
	_tex_heaven = load(WATER_TEX_HEAVEN) as Texture2D if ResourceLoader.exists(WATER_TEX_HEAVEN) else null
	_tex_hell = load(WATER_TEX_HELL) as Texture2D if ResourceLoader.exists(WATER_TEX_HELL) else null
	_tex_void = load(WATER_TEX_VOID) as Texture2D if ResourceLoader.exists(WATER_TEX_VOID) else null
	_build()


func _build() -> void:
	var stone := MatLib3D.stone_arch_mat()
	var brass := MatLib3D.brass_mat()

	# Sculpted raised stone coping curbs framing the sunken water basin
	for side_spec in [
		[Vector3(-3.35, 0.10, 0.0), Vector3(0.45, 0.22, 5.4)],
		[Vector3(3.35, 0.10, 0.0), Vector3(0.45, 0.22, 5.4)],
		[Vector3(0.0, 0.10, -2.55), Vector3(7.1, 0.22, 0.45)],
		[Vector3(0.0, 0.10, 2.55), Vector3(7.1, 0.22, 0.45)],
	]:
		var curb := MatLib3D.make_ink_box(side_spec[1], stone, 0.0)
		curb.position = side_spec[0]
		add_child(curb)

	# Corner lantern bollards with brass caps
	for cx in [-3.35, 3.35]:
		for cz in [-2.55, 2.55]:
			var post := MatLib3D.make_ink_box(Vector3(0.55, 0.42, 0.55), stone, 0.0)
			post.position = Vector3(cx, 0.21, cz)
			add_child(post)
			var cap := MatLib3D.make_ink_box(Vector3(0.42, 0.08, 0.42), brass, 0.0)
			cap.position = Vector3(cx, 0.46, cz)
			add_child(cap)

	var water := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(6.3, 4.7)
	q.subdivide_width = 16
	q.subdivide_depth = 16
	water.mesh = q
	water.position = Vector3(0, 0.08, 0)
	water.rotation_degrees = Vector3(-90, 0, 0)
	water.material_override = MatLib3D.make_mirror_water_mat()
	add_child(water)

	# Floating team-art reflection resting cleanly on the mirror surface
	_ref_spr = Sprite3D.new()
	_ref_spr.name = "MirrorArtReflection"
	_ref_spr.position = Vector3(0, 0.10, 0)
	_ref_spr.rotation_degrees = Vector3(-90, 0, 0)
	_ref_spr.modulate = Color(0.85, 0.90, 1.0, 0.0)
	_ref_spr.no_depth_test = false
	_ref_spr.render_priority = 2
	add_child(_ref_spr)

	_pool_glow = OmniLight3D.new()
	_pool_glow.position = Vector3(0, 1.4, 0)
	_pool_glow.light_color = Color(0.62, 0.80, 1.0)
	_pool_glow.light_energy = 1.65
	_pool_glow.omni_range = 7.0
	add_child(_pool_glow)

	var orb_l := MatLib3D.make_spirit_orb(false, 0.15)
	orb_l.position = Vector3(-3.35, 0.85, 0.0)
	add_child(orb_l)
	var orb_r := MatLib3D.make_spirit_orb(true, 0.15)
	orb_r.position = Vector3(3.35, 0.85, 0.0)
	add_child(orb_r)

	var lbl := Label3D.new()
	lbl.text = "Ayna Gölü"
	lbl.position = Vector3(0, 2.3, -2.3)
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.pixel_size = 0.0052
	lbl.font_size = 38
	lbl.modulate = Color(0.76, 0.88, 1.0, 0.88)
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.02, 0.02, 0.04, 0.94)
	add_child(lbl)


func tick_player(player: Node3D) -> void:
	if player == null:
		return
	var dist := player.global_position.distance_to(global_position)
	var near := dist <= 3.8
	_update_reflection(near)
	if near and not triggered and not Dialog.is_open:
		triggered = true
		Audio.play_music("emptiness", 2.0)
		Audio.play_sfx("wisp_chime" if GameState.yellow_count >= GameState.black_count else "whisper", -8.0)
		Dialog.play(PackedStringArray(["Suda beliren bu suret... attığım her adımın toplamı mı?"]), "Ruh")


func _update_reflection(near: bool) -> void:
	var ending := GameState.get_ending()
	var want_tex: Texture2D = _tex_void
	var want_col := Color(0.85, 0.88, 0.96)
	match ending:
		&"heaven":
			want_tex = _tex_heaven
			want_col = Color(0.80, 0.95, 1.0)
		&"hell":
			want_tex = _tex_hell
			want_col = Color(0.88, 0.56, 0.62)
		_:
			want_tex = _tex_void
			want_col = Color(0.88, 0.86, 0.84)

	if want_tex and _ref_spr.texture != want_tex:
		_ref_spr.texture = want_tex
		_ref_spr.pixel_size = 3.2 / float(want_tex.get_height())
	_pool_glow.light_color = want_col

	var target_a := 0.82 if near else 0.28
	_ref_spr.modulate = Color(want_col.r, want_col.g, want_col.b, lerpf(_ref_spr.modulate.a, target_a, 0.08))


func _process(delta: float) -> void:
	_t += delta
	if _ref_spr:
		_ref_spr.position.z = sin(_t * 1.8) * 0.04
