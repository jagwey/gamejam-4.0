class_name MemoryRoom3D
extends Node3D
## v3.4 Real 3D cutaway Memory Room at STAGE_ORIGIN (Vector3(140, 0, 0)).
##   - Open-front dollhouse diorama (floor slab, back wall, stepped side walls, props,
##     SolidBlocker colliders) seen through the same 44° 3/4 camera as the corridor
## Features:
##   - In-room TAB Spirit-Sight clue boost + Esinti Wind sweeps for letter/call minigames
##   - Depth-test-disabled speech bubbles and synchronized 4-expression dialogue drama

signal completed(memory_id: StringName, redeemed: bool)

const Stages := preload("res://data/stages.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const STAGE_ORIGIN := Vector3(140.0, 0.0, 0.0)
## v3.4.1 per-room tone: shell material saturation/light gain + room sun/fill energy.
## (esinti_toon multiplies albedo twice, so saturated textures read ~squared; tame them here.)
const ROOM_TONE := {
	&"cat": {"sat": 0.62, "gain": 0.74, "sun": 0.84, "fill": 0.58, "sun_white": 0.5},
	&"letter": {"sat": 0.95, "gain": 0.68, "sun": 0.84, "fill": 0.55},
	&"call": {"sat": 0.72, "gain": 0.92, "sun": 1.0, "fill": 0.74},
}
const LETTER_FRAGMENTS := [
	"\"Sana bunu yüzüne bakarak söyleyemedim...\"",
	"\"Pencere kenarında sessizce oturduğunda...\"",
	"\"Herkes gülerken sen hep uzağa bakıyorsun.\"",
	"\"Yalnız olmadığını bil istedim.\"",
	"\"Eğer istersen okul çıkışı...\"",
	"\"...seninle biraz yürümek isterim.\"",
]

const ROOM_ACTOR_POS := {
	&"cat": {
		"child": Vector3(-1.85, 0.0, -0.25),
		"cat": Vector3(3.05, 0.0, -0.55),
	},
	&"letter": {
		"teen": Vector3(-1.55, 0.0, -0.55),
		"girl": Vector3(1.85, 0.0, -0.55),
		"letter": Vector3(0.15, 0.35, -0.45),
	},
	&"call": {
		"friend_a": Vector3(1.55, 0.0, -0.35),
		"young": Vector3(2.85, 0.0, -0.05),
		"friend_b": Vector3(4.05, 0.0, -0.25),
		"phone": Vector3(3.15, 0.85, 0.20),
	},
	&"crash": {
		"man": Vector3(-0.95, 0.0, -0.10),
		"car": Vector3(2.15, 0.0, -0.45),
		"wife": Vector3(2.15, 0.0, -0.40),
		"redeemed_wife": Vector3(0.05, 0.0, -0.30),
	},
}

var active_id: StringName = &""
var data: MemoryData
var player: Player3D
var is_active := false
var in_choice := false
var in_minigame := false
var redeemed := false

var clues: Array = []
var focal_pos := Vector3.ZERO
var _focal_marker: Node3D
var _actors := {}
var _speech_lbls := {}
var _bubbles: Array = []
var _bubble_t := 1.8
var _bubble_idx := 0
var _t := 0.0
var _busy := false
var _room_root: Node3D
var _bg_mat: StandardMaterial3D
var _weather: CPUParticles3D
var _room_hud: CanvasLayer
var _mg_panel: PanelContainer
var _mg_hint: Label
var _mg_bar: ProgressBar
var _mg_sub: Label

# 3D Mini-Game live state (also readable by smoke_test.gd)
var active_mg_kind: StringName = &""
var mg_done := false
var mg_bowl_spots: Array[Vector3] = []
var mg_bowl_idx := 1
var mg_has_bowl := false
var mg_cat_pos := Vector3.ZERO
var mg_bowl_markers: Array[Node3D] = []
var mg_letter_pieces: Array = []
var mg_letter_collected := 0
var mg_phone_pos := Vector3.ZERO
var mg_phone_t := 0.0
var mg_crowd_nodes: Array[Node3D] = []
## v3.6: the bar's purple shades are real threats — they drift toward the spirit, block the
## line to the phone and sting on contact; Esinti (wind head or the call burst) scatters them.
const SHADE_SPEED := 1.3
const SHADE_TOUCH_R := 0.78
const SHADE_SCATTER_T := 4.5
const SHADE_BOUNDS_MIN := Vector2(-4.6, -2.1)
const SHADE_BOUNDS_MAX := Vector2(4.6, 1.5)
var room_deaths := 0
## v3.6.1 (STORY.md): at 37, pressing SPACE ("boşluk") to pass her by shows "BENCİLSİN" instead of the events.
const SELFISH_PICK := 99
var selfish_shown := false
var selfish_layer: CanvasLayer
var mg_car_pos := Vector3.ZERO
var mg_road_pos := Vector3.ZERO
var mg_force_pulls := 0
var mg_carrying := false
var _crash_lights: Array[SpotLight3D] = []
var _hazard_light: OmniLight3D


func enter_room(p_id: StringName, p_data: MemoryData, cfg: Dictionary, p_player: Player3D) -> void:
	teardown()
	if not is_in_group("esinti_burst_listeners"):
		add_to_group("esinti_burst_listeners")
	room_deaths = 0
	selfish_shown = false
	active_id = p_id
	data = p_data
	player = p_player
	if player:
		player.cancel_wind()
	is_active = true
	in_choice = false
	in_minigame = false
	redeemed = false
	_busy = false

	_room_root = Node3D.new()
	_room_root.name = "RoomStage_%s" % String(p_id)
	_room_root.position = STAGE_ORIGIN
	add_child(_room_root)

	_build_base_enclosure(cfg)
	match p_id:
		&"cat":
			_build_cat_room(cfg)
		&"letter":
			_build_letter_room(cfg)
		&"call":
			_build_call_room(cfg)
		&"crash":
			_build_crash_room(cfg)

	_build_actors(cfg.get("actors", {}))
	_bubbles = cfg.get("ambient_bubbles", [])
	_build_mg_hud()

	player.global_position = STAGE_ORIGIN + Vector3(0.0, 0.0, 1.35)
	player.set_room_bounds(
		Vector2(STAGE_ORIGIN.x - 4.9, STAGE_ORIGIN.z - 2.3),
		Vector2(STAGE_ORIGIN.x + 4.9, STAGE_ORIGIN.z + 1.65),
		STAGE_ORIGIN
	)
	player.camera_override = false
	player.snap_camera()

	var fh := get_tree().get_first_node_in_group("feather_hud")
	if fh and fh.has_method("set_objective") and data:
		fh.set_objective(data.age_label + " Anısı")

	var music_name: String = String(cfg.get("music", ""))
	if music_name != "":
		Audio.play_music(music_name, 1.3)
	if p_id == &"call":
		Audio.set_music_muffled(true, 0.4)

	var atm := get_node_or_null("/root/Atmosphere")
	if atm:
		atm.set_mood(cfg.get("mood_tint", Color.WHITE), 0.44, 0.7)
		await atm.fade_in(0.35)

	player.unlock()


func teardown() -> void:
	if selfish_layer and is_instance_valid(selfish_layer):
		selfish_layer.queue_free()
	selfish_layer = null
	if player and is_instance_valid(player):
		player.cancel_wind()
	is_active = false
	in_choice = false
	in_minigame = false
	active_mg_kind = &""
	clues.clear()
	_actors.clear()
	_speech_lbls.clear()
	mg_bowl_spots.clear()
	mg_bowl_markers.clear()
	mg_letter_pieces.clear()
	mg_crowd_nodes.clear()
	_crash_lights.clear()
	_hazard_light = null
	_focal_marker = null
	_bg_mat = null
	_set_hud_objective_visible(true)
	if _room_hud and is_instance_valid(_room_hud):
		_room_hud.queue_free()
	_room_hud = null
	if _room_root and is_instance_valid(_room_root):
		_room_root.queue_free()
	_room_root = null
	Audio.set_music_muffled(false, 0.25)
	Audio.set_music_duck(false, 0.2)
	Audio.set_tension(0.0, 0.2)


# ------------------------------------------------------------------ Seamless 2.5D Enclosure
func _build_base_enclosure(cfg: Dictionary) -> void:
	var walls := StaticBody3D.new()
	for spec in [
		[Vector3(-5.3, 2.0, -0.35), Vector3(0.6, 5.0, 6.0)],
		[Vector3(5.3, 2.0, -0.35), Vector3(0.6, 5.0, 6.0)],
		[Vector3(0.0, 2.0, -2.85), Vector3(11.6, 5.0, 0.6)],
		[Vector3(0.0, 2.0, 2.15), Vector3(11.6, 5.0, 0.6)],
	]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = spec[1]
		cs.shape = bs
		cs.position = spec[0]
		walls.add_child(cs)
	_room_root.add_child(walls)

	# v3.4: real 3D cutaway diorama (no painted Backdrop25D quad)
	_build_room_shell(active_id)

	var tone: Dictionary = ROOM_TONE.get(active_id, {})
	var sky_col: Color = cfg.get("mood_tint", Color.WHITE)
	sky_col = sky_col.lerp(Color.WHITE, float(tone.get("sun_white", 0.0)))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 22, 0)
	sun.light_color = sky_col
	sun.light_energy = float(tone.get("sun", 1.08))
	sun.shadow_enabled = false
	_room_root.add_child(sun)

	var fill := OmniLight3D.new()
	fill.position = Vector3(0.0, 4.5, 2.5)
	fill.light_color = sky_col.lerp(Color.WHITE, 0.5)
	fill.light_energy = float(tone.get("fill", 0.85))
	fill.omni_range = 14.0
	_room_root.add_child(fill)

	_weather = _make_weather(String(cfg.get("weather", "dust")), active_id)
	if _weather:
		_room_root.add_child(_weather)


func _make_weather(kind: String, room_id: StringName) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	match kind:
		"rain", "storm":
			if room_id == &"letter":
				p.position = Vector3(-6.2, 4.4, -0.6)
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				p.emission_box_extents = Vector3(0.55, 0.25, 2.2)
				p.amount = 42
			else:
				p.position = Vector3(0.0, 5.2, -0.4)
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				p.emission_box_extents = Vector3(6.2, 0.3, 2.6)
				p.amount = 95
			p.lifetime = 0.66
			p.direction = Vector3(-0.18, -1.0, 0.0)
			p.spread = 4.0
			p.gravity = Vector3.ZERO
			p.initial_velocity_min = 9.0
			p.initial_velocity_max = 12.0
			var bm := BoxMesh.new()
			bm.size = Vector3(0.016, 0.32, 0.016)
			p.mesh = bm
			mat.albedo_color = Color(0.75, 0.86, 1.0, 0.38)
		"haze":
			p.position = Vector3(0.0, 1.9, -0.4)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = Vector3(5.6, 1.0, 2.4)
			p.amount = 18
			p.lifetime = 4.4
			p.direction = Vector3(0.45, 0.2, 0.0)
			p.spread = 35.0
			p.gravity = Vector3.ZERO
			p.initial_velocity_min = 0.18
			p.initial_velocity_max = 0.42
			var sm := SphereMesh.new()
			sm.radius = 0.26
			sm.height = 0.52
			p.mesh = sm
			mat.albedo_color = Color(0.78, 0.34, 0.65, 0.035)
		_:
			p.position = Vector3(0.0, 2.2, -0.4)
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			p.emission_box_extents = Vector3(5.8, 1.2, 2.4)
			p.amount = 22
			p.lifetime = 4.8
			p.direction = Vector3(0.35, 0.25, 0.0)
			p.spread = 42.0
			p.gravity = Vector3.ZERO
			p.initial_velocity_min = 0.16
			p.initial_velocity_max = 0.38
			var dm := SphereMesh.new()
			dm.radius = 0.028
			dm.height = 0.056
			p.mesh = dm
			mat.albedo_color = Color(1.0, 0.88, 0.58, 0.42)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.88, 0.58)
	p.material_override = mat
	p.emitting = true
	return p


func _set_hud_objective_visible(show_it: bool) -> void:
	if not is_inside_tree():
		return
	var fh := get_tree().get_first_node_in_group("feather_hud")
	if fh and fh.has_method("set_objective_visible"):
		fh.set_objective_visible(show_it)


# ------------------------------------------------------------------ v3.4 Real 3D Cutaway Diorama
const T3D := "res://assets/textures3d/"
const ROOM_W := 11.4          # floor slab width (x)
const ROOM_BACK_Z := -2.85    # back wall centre
const WALL_H := 3.2
const SIDE_X := 5.35


func _apply_tone(m: Material, tone: Dictionary) -> void:
	var sm := m as ShaderMaterial
	if sm == null or tone.is_empty():
		return
	sm.set_shader_parameter("saturation", float(tone.get("sat", 1.0)))
	sm.set_shader_parameter("light_gain", float(tone.get("gain", 1.0)))


func _rmat(key: String, tex: String, tint: Color, uv: Vector3, ink: float = 0.0) -> Material:
	return MatLib3D.stylized_mat("room34_" + key, (T3D + tex) if tex != "" else "", tint, uv,
		0.7, 0.0, Color.BLACK, 0.0, false, ink)


func _glow_mat(key: String, col: Color, energy: float = 2.2) -> Material:
	return MatLib3D.stylized_mat("room34_glow_" + key, "", col, Vector3.ONE, 0.5, 0.0, col, energy, false, 0.0)


func _rbox(size: Vector3, mat: Material, pos: Vector3, trim: float = 0.012, rot_y: float = 0.0) -> Node3D:
	var b := MatLib3D.make_ink_box(size, mat, trim)
	b.position = pos
	b.rotation_degrees.y = rot_y
	_room_root.add_child(b)
	return b


func _rcyl(top_r: float, bot_r: float, h: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	_room_root.add_child(mi)
	return mi


func _rsphere(r: float, mat: Material, pos: Vector3, squash: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3(1.0, squash, 1.0)
	_room_root.add_child(mi)
	return mi


var _blocker_n := 0


func _block(local_pos: Vector3, footprint: Vector2) -> void:
	var sb := MatLib3D.add_solid_blocker(null, local_pos, footprint)
	_blocker_n += 1
	sb.name = "SolidBlocker%d" % _blocker_n
	_room_root.add_child(sb)


## Builds an open-front dollhouse room: thick floor slab, back wall, stepped side
## walls (tall at the back, low in front) with dark cut-section caps, so the
## 44° 3/4 camera never has a wall between itself and the player.
func _build_room_shell(room_id: StringName) -> void:
	var ink := MatLib3D.ink_trim_mat()
	if room_id == &"crash":
		_build_crash_set()
		return

	var floor_mat: Material
	var wall_mat: Material
	var side_mat: Material
	var base_col := Color(0.30, 0.22, 0.18)
	match room_id:
		&"cat":
			floor_mat = _rmat("cat_floor", "alley_cobble.png", Color(0.90, 0.86, 0.82), Vector3(13, 5, 1))
			wall_mat = _rmat("cat_wall", "alley_plaster.png", Color(0.94, 0.84, 0.76), Vector3(12, 3.2, 1), 0.013)
			side_mat = _rmat("cat_side", "alley_plaster.png", Color(0.88, 0.78, 0.72), Vector3(6, 3.2, 1), 0.013)
			base_col = Color(0.42, 0.33, 0.28)
		&"letter":
			floor_mat = _rmat("letter_floor", "class_parquet.png", Color(0.96, 0.92, 0.86), Vector3(18, 7, 1))
			wall_mat = _rmat("letter_wall", "class_wall.png", Color.WHITE, Vector3(10, 3, 1), 0.013)
			side_mat = _rmat("letter_side", "class_wall.png", Color(0.94, 0.94, 0.98), Vector3(5, 3, 1), 0.013)
			base_col = Color(0.36, 0.26, 0.20)
		_:
			floor_mat = _rmat("call_floor", "bar_wood.png", Color(0.92, 0.84, 0.80), Vector3(18, 7, 1))
			wall_mat = _rmat("call_wall", "bar_brick.png", Color(0.90, 0.78, 0.78), Vector3(12, 3.4, 1), 0.013)
			side_mat = _rmat("call_side", "bar_brick.png", Color(0.80, 0.68, 0.72), Vector3(6, 3.4, 1), 0.013)
			base_col = Color(0.16, 0.10, 0.12)

	# v3.4.1: calm the toon double-albedo saturation / blown highlights per room
	var tone: Dictionary = ROOM_TONE.get(room_id, {})
	for m in [floor_mat, wall_mat, side_mat]:
		_apply_tone(m, tone)

	# Floor slab (cut edge visible at the front)
	_rbox(Vector3(ROOM_W, 0.4, 5.6), floor_mat, Vector3(0.0, -0.2, -0.35), 0.014)
	# Back wall + cut cap + skirting
	_rbox(Vector3(ROOM_W, WALL_H + 0.2, 0.3), wall_mat, Vector3(0.0, (WALL_H + 0.2) * 0.5, ROOM_BACK_Z))
	_rbox(Vector3(ROOM_W + 0.02, 0.08, 0.32), ink, Vector3(0.0, WALL_H + 0.24, ROOM_BACK_Z), 0.0)
	var base_mat := _rmat("base_" + String(room_id), "", base_col, Vector3.ONE, 0.01)
	_rbox(Vector3(ROOM_W - 0.6, 0.2, 0.06), base_mat, Vector3(0.0, 0.1, ROOM_BACK_Z + 0.18), 0.0)

	# Stepped side walls: tall back part, low front part (dollhouse cutaway)
	for sx in [-SIDE_X, SIDE_X]:
		var is_letter_window_wall: bool = room_id == &"letter" and sx < 0.0
		if is_letter_window_wall:
			_build_window_wall(side_mat, ink)
		else:
			_rbox(Vector3(0.3, WALL_H, 3.2), side_mat, Vector3(sx, WALL_H * 0.5, -1.4))
			_rbox(Vector3(0.32, 0.08, 3.22), ink, Vector3(sx, WALL_H + 0.04, -1.4), 0.0)
		# Stepped cut toward the camera: mid step, then low front parapet
		_rbox(Vector3(0.3, 2.0, 0.7), side_mat, Vector3(sx, 1.0, 0.55))
		_rbox(Vector3(0.32, 0.08, 0.72), ink, Vector3(sx, 2.04, 0.55), 0.0)
		_rbox(Vector3(0.3, 0.9, 1.3), side_mat, Vector3(sx, 0.45, 1.55))
		_rbox(Vector3(0.32, 0.08, 1.32), ink, Vector3(sx, 0.94, 1.55), 0.0)

	match room_id:
		&"cat":
			_build_cat_set()
		&"letter":
			_build_letter_set()
		_:
			_build_call_set()


func _build_window_wall(side_mat: Material, ink: Material) -> void:
	var x := -SIDE_X
	_rbox(Vector3(0.3, 0.95, 3.2), side_mat, Vector3(x, 0.475, -1.4))
	_rbox(Vector3(0.3, 0.75, 3.2), side_mat, Vector3(x, WALL_H - 0.375, -1.4))
	for pz in [-2.85, -1.4, 0.05]:
		_rbox(Vector3(0.3, 1.5, 0.3), side_mat, Vector3(x, 1.7, pz))
	_rbox(Vector3(0.32, 0.08, 3.22), ink, Vector3(x, WALL_H + 0.04, -1.4), 0.0)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color(0.62, 0.80, 1.0, 0.22)
	for gz in [-2.125, -0.675]:
		_rbox(Vector3(0.04, 1.5, 1.15), glass, Vector3(x, 1.7, gz), 0.0)
		_rbox(Vector3(0.06, 0.05, 1.15), ink, Vector3(x + 0.04, 1.7, gz), 0.0)
		_rbox(Vector3(0.36, 0.06, 1.2), _rmat("sill", "wood_oak.png", Color(0.9, 0.82, 0.74), Vector3.ONE, 0.01), Vector3(x + 0.05, 0.98, gz), 0.0)


func _build_cat_set() -> void:
	var wood := MatLib3D.wood_desk_mat()
	var ink := MatLib3D.ink_trim_mat()
	# Apartment door + stoop + lamp
	_rbox(Vector3(1.5, 2.5, 0.1), _rmat("cat_doorframe", "", Color(0.34, 0.24, 0.20), Vector3.ONE, 0.012), Vector3(1.2, 1.25, -2.66))
	_rbox(Vector3(1.2, 2.3, 0.06), _rmat("cat_door", "wood_oak.png", Color(0.56, 0.36, 0.30), Vector3(1, 2, 1), 0.012), Vector3(1.2, 1.15, -2.6))
	_rbox(Vector3(1.8, 0.16, 0.5), _rmat("cat_step", "alley_plaster.png", Color(0.72, 0.66, 0.62), Vector3.ONE, 0.012), Vector3(1.2, 0.08, -2.45))
	_rsphere(0.12, _glow_mat("cat_lamp", Color(1.0, 0.78, 0.44), 2.6), Vector3(1.2, 2.72, -2.55))
	# Shuttered windows
	for wx in [-2.4, 3.7]:
		_rbox(Vector3(1.1, 1.2, 0.08), _glow_mat("cat_window", Color(0.98, 0.84, 0.62), 0.5), Vector3(wx, 2.05, -2.68), 0.012)
		_rbox(Vector3(1.16, 0.06, 0.1), ink, Vector3(wx, 2.05, -2.62), 0.0)
		_rbox(Vector3(0.06, 1.2, 0.1), ink, Vector3(wx, 2.05, -2.62), 0.0)
		for sh in [-0.78, 0.78]:
			_rbox(Vector3(0.42, 1.3, 0.06), _rmat("cat_shutter", "", Color(0.32, 0.46, 0.40), Vector3.ONE, 0.012), Vector3(wx + sh, 2.05, -2.62))
	# Flower pots (clue "Saksılara Bak")
	var terracotta := _rmat("cat_pot", "", Color(0.74, 0.40, 0.28), Vector3.ONE, 0.012)
	var leaf := MatLib3D.foliage_mat(Color(0.30, 0.50, 0.30))
	var bloom := _rmat("cat_bloom", "", Color(0.92, 0.42, 0.62), Vector3.ONE, 0.008)
	for px in [-4.55, -3.85, -3.15]:
		_rcyl(0.26, 0.19, 0.48, terracotta, Vector3(px, 0.24, -2.4))
		_rsphere(0.33, leaf, Vector3(px, 0.66, -2.4), 0.8)
		_rsphere(0.08, bloom, Vector3(px - 0.12, 0.86, -2.25))
		_rsphere(0.07, bloom, Vector3(px + 0.14, 0.82, -2.3))
	_block(Vector3(-3.85, 0.0, -2.42), Vector2(2.0, 0.55))
	# Trash bin (clue "Çöp Kutusuna Bak")
	var bin_mat := _rmat("cat_bin", "", Color(0.26, 0.38, 0.34), Vector3.ONE, 0.012)
	_rcyl(0.32, 0.28, 0.86, bin_mat, Vector3(-0.25, 0.43, -2.4))
	var lid := _rcyl(0.36, 0.36, 0.06, bin_mat, Vector3(-0.1, 0.92, -2.4))
	lid.rotation_degrees.z = -12.0
	_block(Vector3(-0.25, 0.0, -2.4), Vector2(0.7, 0.6))
	# Stacked crates
	_rbox(Vector3(0.75, 0.62, 0.62), wood, Vector3(4.2, 0.31, -2.3))
	_rbox(Vector3(0.62, 0.55, 0.55), wood, Vector3(4.25, 0.9, -2.32), 0.012, 9.0)
	_rbox(Vector3(0.6, 0.5, 0.55), wood, Vector3(4.75, 0.25, -1.65), 0.012, -14.0)
	_block(Vector3(4.4, 0.0, -2.05), Vector2(1.1, 0.95))


func _build_letter_set() -> void:
	var wood := MatLib3D.wood_desk_mat()
	var ink := MatLib3D.ink_trim_mat()
	# Chalkboard + chalk tray
	_rbox(Vector3(4.3, 1.55, 0.08), _rmat("letter_board_frame", "wood_oak.png", Color(0.62, 0.44, 0.32), Vector3.ONE, 0.012), Vector3(-0.3, 1.8, -2.67))
	_rbox(Vector3(4.0, 1.3, 0.06), MatLib3D.chalkboard_mat(), Vector3(-0.3, 1.8, -2.62), 0.0)
	_rbox(Vector3(4.0, 0.05, 0.14), wood, Vector3(-0.3, 1.04, -2.58), 0.0)
	# Wall clock
	_rcyl(0.24, 0.24, 0.05, _rmat("letter_clock", "", Color(0.96, 0.94, 0.88), Vector3.ONE, 0.012), Vector3(2.6, 2.6, -2.66)).rotation_degrees.x = 90.0
	# Cork pin board on right wall (clue "Panoya Bak")
	_rbox(Vector3(0.06, 1.1, 1.5), _rmat("letter_cork", "", Color(0.74, 0.56, 0.38), Vector3.ONE, 0.012), Vector3(SIDE_X - 0.18, 1.7, -0.95))
	var note_cols := [Color(1.0, 0.94, 0.62), Color(0.96, 0.96, 0.96), Color(0.70, 0.86, 1.0), Color(1.0, 0.76, 0.76)]
	for i in 6:
		var nz := -1.45 + float(i % 3) * 0.45
		var ny := 1.95 - float(i / 3) * 0.48
		_rbox(Vector3(0.02, 0.32, 0.3), _rmat("letter_note_%d" % (i % 4), "", note_cols[i % 4], Vector3.ONE, 0.0), Vector3(SIDE_X - 0.22, ny, nz), 0.0, float((i * 37) % 11) - 5.0)
	# Teacher desk, bookshelf, lockers (solid)
	_rbox(Vector3(1.6, 0.78, 0.6), wood, Vector3(-3.2, 0.39, -2.4))
	_rbox(Vector3(0.36, 0.05, 0.26), _rmat("letter_book", "", Color(0.62, 0.22, 0.20), Vector3.ONE, 0.006), Vector3(-3.5, 0.81, -2.4), 0.0, 12.0)
	_block(Vector3(-3.2, 0.0, -2.42), Vector2(1.6, 0.55))
	_rbox(Vector3(1.2, 2.0, 0.42), wood, Vector3(4.35, 1.0, -2.46))
	var spine_cols := [Color(0.62, 0.22, 0.2), Color(0.22, 0.36, 0.56), Color(0.86, 0.66, 0.28), Color(0.3, 0.5, 0.34)]
	for row in 3:
		for k in 5:
			_rbox(Vector3(0.16, 0.42, 0.06), _rmat("letter_spine_%d" % ((row + k) % 4), "", spine_cols[(row + k) % 4], Vector3.ONE, 0.0),
				Vector3(3.95 + float(k) * 0.2, 0.42 + float(row) * 0.6, -2.24), 0.0)
	_block(Vector3(4.35, 0.0, -2.45), Vector2(1.2, 0.5))
	var locker := _rmat("letter_locker", "", Color(0.48, 0.62, 0.70), Vector3.ONE, 0.012)
	for lk in 2:
		_rbox(Vector3(0.48, 1.8, 0.42), locker, Vector3(2.15 + float(lk) * 0.5, 0.9, -2.46))
		_rbox(Vector3(0.2, 0.04, 0.02), ink, Vector3(2.15 + float(lk) * 0.5, 1.55, -2.24), 0.0)
	_block(Vector3(2.4, 0.0, -2.45), Vector2(1.0, 0.5))
	# Student desks (ghost passes through them; kept clear of letter pieces)
	for dpos in [Vector3(-3.1, 0.0, 0.62), Vector3(-1.45, 0.0, 0.62), Vector3(1.45, 0.0, 0.66), Vector3(3.4, 0.0, 0.52)]:
		_rbox(Vector3(1.05, 0.05, 0.55), wood, dpos + Vector3(0, 0.72, 0))
		for lx in [-0.45, 0.45]:
			_rbox(Vector3(0.05, 0.7, 0.5), _rmat("letter_desk_leg", "", Color(0.28, 0.30, 0.34), Vector3.ONE, 0.0), dpos + Vector3(lx, 0.35, 0), 0.0)


func _build_call_set() -> void:
	var wood := MatLib3D.wood_desk_mat()
	var ink := MatLib3D.ink_trim_mat()
	var lacquer := _rmat("call_lacquer", "", Color(0.42, 0.22, 0.20), Vector3.ONE, 0.012)
	# Bar counter (clue "Bar Tezgâhına Bak")
	_rbox(Vector3(4.0, 1.02, 0.66), _rmat("call_counter", "wood_oak.png", Color(0.86, 0.56, 0.44), Vector3(3, 1, 1), 0.012), Vector3(2.55, 0.51, -2.3))
	_rbox(Vector3(4.15, 0.07, 0.8), lacquer, Vector3(2.55, 1.05, -2.3))
	_block(Vector3(2.55, 0.0, -2.3), Vector2(4.0, 0.7))
	# Bottle shelves + bottles
	for sy in [1.65, 2.2]:
		_rbox(Vector3(3.6, 0.05, 0.22), wood, Vector3(2.55, sy, -2.6), 0.0)
	var bottle_cols := [Color(0.3, 0.75, 0.45), Color(0.85, 0.55, 0.2), Color(0.55, 0.3, 0.75), Color(0.85, 0.85, 0.95)]
	for i in 12:
		var bx := 0.95 + float(i % 6) * 0.62
		var by := 1.82 if i < 6 else 2.37
		_rcyl(0.05, 0.07, 0.3, _glow_mat("bottle_%d" % (i % 4), bottle_cols[i % 4], 0.8), Vector3(bx, by, -2.58))
	# Neon tubes
	_rbox(Vector3(2.4, 0.07, 0.05), _glow_mat("neon_pink", Color(1.0, 0.32, 0.78), 3.2), Vector3(-3.1, 2.55, -2.66), 0.0)
	_rbox(Vector3(1.7, 0.07, 0.05), _glow_mat("neon_pink", Color(1.0, 0.32, 0.78), 3.2), Vector3(-3.1, 2.3, -2.66), 0.0)
	_rbox(Vector3(3.6, 0.07, 0.05), _glow_mat("neon_cyan", Color(0.3, 0.92, 1.0), 3.0), Vector3(2.55, 2.85, -2.66), 0.0)
	# Exit door (clue "Kapıya Bak")
	_rbox(Vector3(1.4, 2.45, 0.1), lacquer, Vector3(-1.25, 1.22, -2.66))
	_rbox(Vector3(1.15, 2.25, 0.06), _rmat("call_door", "", Color(0.22, 0.22, 0.26), Vector3.ONE, 0.012), Vector3(-1.25, 1.12, -2.6))
	_rbox(Vector3(0.5, 0.18, 0.05), _glow_mat("exit", Color(0.3, 1.0, 0.5), 2.4), Vector3(-1.25, 2.62, -2.6), 0.0)
	# Round tables (two solid ones on the left, the phone table is walk-around)
	var stool_mat := _rmat("call_stool", "", Color(0.18, 0.16, 0.2), Vector3.ONE, 0.01)
	for tpos in [Vector3(-3.95, 0.0, 1.05), Vector3(-4.05, 0.0, -1.75), Vector3(3.2, 0.0, 0.32)]:
		_rcyl(0.48, 0.48, 0.06, lacquer, tpos + Vector3(0, 0.78, 0))
		_rcyl(0.06, 0.06, 0.76, stool_mat, tpos + Vector3(0, 0.38, 0))
		_rcyl(0.28, 0.3, 0.04, stool_mat, tpos + Vector3(0, 0.02, 0))
		_rcyl(0.05, 0.05, 0.16, _glow_mat("drink", Color(1.0, 0.72, 0.3), 0.9), tpos + Vector3(0.16, 0.89, 0.08))
	_block(Vector3(-3.95, 0.0, 1.05), Vector2(0.95, 0.95))
	_block(Vector3(-4.05, 0.0, -1.75), Vector2(0.95, 0.95))
	# Bar stools (visual)
	for sx in [0.95, 3.15, 4.15]:
		_rcyl(0.2, 0.2, 0.08, lacquer, Vector3(sx, 0.72, -1.72))
		_rcyl(0.04, 0.04, 0.7, stool_mat, Vector3(sx, 0.35, -1.72))


func _build_crash_set() -> void:
	var ink := MatLib3D.ink_trim_mat()
	var asphalt := _rmat("crash_road", "road_asphalt.png", Color(0.62, 0.64, 0.72), Vector3(3, 8, 1))
	var grass := _rmat("crash_grass", "grass_verge.png", Color(0.52, 0.62, 0.58), Vector3(18, 3, 1))
	var curb := _rmat("crash_curb", "corridor_stone.png", Color(0.62, 0.62, 0.66), Vector3(12, 2, 1), 0.012)
	# Ground: back verge, road, front sidewalk (cut slab)
	_rbox(Vector3(ROOM_W, 0.4, 0.95), grass, Vector3(0.0, -0.2, -2.68), 0.014)
	_rbox(Vector3(ROOM_W, 0.4, 3.35), asphalt, Vector3(0.0, -0.21, -0.525), 0.014)
	_rbox(Vector3(ROOM_W, 0.46, 1.25), curb, Vector3(0.0, -0.17, 1.775), 0.014)
	# Lane dashes + brake marks (clue "Fren İzlerine Bak")
	var paint := _rmat("lane", "", Color(0.86, 0.84, 0.74), Vector3.ONE, 0.0)
	for i in 7:
		_rbox(Vector3(0.95, 0.015, 0.12), paint, Vector3(-5.0 + float(i) * 1.7, 0.008, -0.55), 0.0)
	var skid := _rmat("crash_skid", "", Color(0.06, 0.05, 0.06), Vector3.ONE, 0.0)
	for off in [-0.2, 0.2]:
		_rbox(Vector3(2.6, 0.012, 0.11), skid, Vector3(-3.6, 0.012, 0.2 + off), 0.0, 7.0)
	# Back hedge row
	var hedge := MatLib3D.foliage_mat(Color(0.14, 0.24, 0.20))
	_rbox(Vector3(ROOM_W, 1.25, 0.55), hedge, Vector3(0.0, 0.625, -2.95))
	for hx in [-4.6, -1.0, 1.8]:
		_rsphere(0.6, hedge, Vector3(hx, 1.2, -2.85), 0.7)
	# Side hedges (dark, low)
	for sx in [-SIDE_X - 0.05, SIDE_X + 0.05]:
		_rbox(Vector3(0.5, 0.9, 5.4), hedge, Vector3(sx, 0.45, -0.55))
	# Tree (clue "Ağaca Bak")
	var bark := _rmat("crash_bark", "", Color(0.26, 0.18, 0.14), Vector3.ONE, 0.012)
	_rcyl(0.16, 0.24, 2.6, bark, Vector3(4.1, 1.3, -2.35))
	var crown := MatLib3D.foliage_mat(Color(0.18, 0.32, 0.24))
	_rsphere(1.05, crown, Vector3(4.1, 3.05, -2.45), 0.85)
	_rsphere(0.7, crown, Vector3(3.35, 2.75, -2.2), 0.85)
	_rsphere(0.65, crown, Vector3(4.8, 2.6, -2.1), 0.85)
	_block(Vector3(4.1, 0.0, -2.35), Vector2(0.6, 0.6))
	# Street lamp
	var iron := MatLib3D.dark_iron_mat()
	_rcyl(0.06, 0.08, 3.6, iron, Vector3(-2.3, 1.8, -2.45))
	_rbox(Vector3(0.9, 0.06, 0.08), iron, Vector3(-1.9, 3.55, -2.45), 0.0)
	_rsphere(0.16, _glow_mat("street_lamp", Color(1.0, 0.82, 0.5), 3.0), Vector3(-1.5, 3.42, -2.45), 0.7)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-1.5, 3.1, -2.2)
	lamp.light_color = Color(1.0, 0.8, 0.5)
	lamp.light_energy = 1.3
	lamp.omni_range = 6.5
	_room_root.add_child(lamp)
	_block(Vector3(-2.3, 0.0, -2.45), Vector2(0.4, 0.4))
	# Guardrail
	var rail := _rmat("crash_rail", "", Color(0.36, 0.38, 0.42), Vector3.ONE, 0.012)
	_rbox(Vector3(3.2, 0.22, 0.06), rail, Vector3(0.6, 0.62, -2.42))
	for rx in [-0.8, 0.6, 2.0]:
		_rbox(Vector3(0.1, 0.7, 0.1), iron, Vector3(rx, 0.35, -2.46), 0.0)
	_block(Vector3(0.6, 0.0, -2.48), Vector2(3.2, 0.3))
	# Front curb trim (cut edge)
	_rbox(Vector3(ROOM_W, 0.06, 0.08), ink, Vector3(0.0, 0.06, 1.17), 0.0)


func _add_clue(local_pos: Vector3, prompt: String, clue_lines: PackedStringArray) -> void:
	var m := MatLib3D.make_sparkle_marker("[E] " + prompt, Color(1.0, 0.88, 0.48))
	m.position = local_pos + Vector3(0, 0.72, 0)
	m.scale = Vector3.ONE * 0.75
	if m.has_node("Tag"):
		m.get_node("Tag").visible = false
	m.visible = false
	_room_root.add_child(m)

	var glint := Sprite3D.new()
	glint.texture = MatLib3D.make_sparkle_tex()
	glint.pixel_size = 0.0056
	glint.modulate = Color(1.0, 0.90, 0.56, 0.76)
	glint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glint.position = local_pos + Vector3(0, 0.45, 0)
	glint.no_depth_test = true
	glint.render_priority = 3
	_room_root.add_child(glint)

	clues.append({
		"pos": local_pos,
		"prompt": prompt,
		"lines": clue_lines,
		"marker": m,
		"glint": glint,
		"done": false,
	})


# ------------------------------------------------------------------ 4 Seamless Landmark-Aligned 2.5D Rooms
func _build_cat_room(_cfg: Dictionary) -> void:
	_add_clue(Vector3(-3.85, 0.0, -1.55), "Saksılara Bak", PackedStringArray([
		"Apartmanın kapısında annemin suladığı küpe çiçekleri... O yaz yağmur yağmamıştı.",
	]))

	if ResourceLoader.exists("res://assets/props/cat_ball.png"):
		var ball_2d := MatLib3D.make_prop_sprite3d("res://assets/props/cat_ball.png", 0.44)
		ball_2d.position = Vector3(-1.35, 0.0, 0.45)
		_room_root.add_child(ball_2d)
	_add_clue(Vector3(-1.35, 0.0, 0.45), "Eski Topa Bak", PackedStringArray([
		"Çizgileri silinmiş kırmızı bir lastik top. O gün tek düşündüğüm akşama kadar oynamaktı.",
	]))

	_add_clue(Vector3(-0.25, 0.0, -1.95), "Çöp Kutusuna Bak", PackedStringArray([
		"Kapağı aralık, içi boş. Yalnızca akşam serinliği sinmiş sokak taşlarına.",
	]))

	var spot := SpotLight3D.new()
	spot.position = Vector3(3.8, 4.2, 1.2)
	spot.transform.basis = Basis.looking_at(Vector3(-2.6, -3.5, -1.4).normalized(), Vector3.UP)
	spot.light_color = Color(1.0, 0.72, 0.40)
	spot.light_energy = 2.8
	spot.spot_range = 14.0
	spot.spot_angle = 52.0
	_room_root.add_child(spot)

	focal_pos = Vector3(2.75, 0.0, -0.45)
	_setup_focal_marker("Aç Kediye Yaklaş", Color(1.0, 0.82, 0.42))


func _build_letter_room(_cfg: Dictionary) -> void:
	_add_clue(Vector3(-4.45, 0.0, -1.15), "Pencereye Bak", PackedStringArray([
		"Teneffüs zili çalmış, camlarda ince bir yağmur buğusu. Dışarıdaki dünya ne kadar uzaktı.",
	]))
	_add_clue(Vector3(-1.35, 0.0, 0.25), "Sıraya Bak", PackedStringArray([
		"Çizilmiş ahşap sıra. Herkesin gözünün içine bakıp kendimi korumaya çalıştığım yıllar.",
	]))
	_add_clue(Vector3(4.45, 0.0, -0.95), "Panoya Bak", PackedStringArray([
		"İsimler, nöbet listeleri, küçük duyurular... Ama kimse birbirinin kalbinden geçeni yazmazdı.",
	]))

	var sp := SpotLight3D.new()
	sp.position = Vector3(-4.6, 3.6, 0.6)
	sp.transform.basis = Basis.looking_at(Vector3(4.2, -3.0, -0.8).normalized(), Vector3.UP)
	sp.light_color = Color(0.68, 0.86, 1.0)
	sp.light_energy = 2.6
	sp.spot_range = 14.0
	sp.spot_angle = 50.0
	_room_root.add_child(sp)

	focal_pos = Vector3(0.20, 0.0, -0.55)
	_setup_focal_marker("Mektup Anına Yaklaş", Color(0.65, 0.85, 1.0))


func _build_call_room(_cfg: Dictionary) -> void:
	for nspec in [
		[Vector3(-3.8, 3.0, 0.4), Color(0.95, 0.28, 0.78)],
		[Vector3(3.8, 3.0, 0.4), Color(0.25, 0.86, 0.96)],
	]:
		var ol := OmniLight3D.new()
		ol.position = nspec[0]
		ol.light_color = nspec[1]
		ol.light_energy = 1.45
		ol.omni_range = 9.0
		_room_root.add_child(ol)

	_add_clue(Vector3(-3.25, 0.0, 0.55), "Masaya Bak", PackedStringArray([
		"Yarım kalmış buzlu bardaklar. Gürültü arttıkça kendi sesimi duymamak daha kolay geliyordu.",
	]))
	_add_clue(Vector3(-1.25, 0.0, -2.05), "Kapıya Bak", PackedStringArray([
		"Dışarıda serin gece var ama içeri giren bir daha dışarıyı düşünmüyor.",
	]))
	_add_clue(Vector3(2.05, 0.0, -1.85), "Bar Tezgâhına Bak", PackedStringArray([
		"Boğuk bir bas ritmi, neon ışıkların gölgesinde kaybolan saatler...",
	]))

	focal_pos = Vector3(2.75, 0.0, 0.15)
	_setup_focal_marker("Masaya Yaklaş", Color(0.95, 0.45, 0.78))


func _build_crash_room(_cfg: Dictionary) -> void:
	_hazard_light = OmniLight3D.new()
	_hazard_light.position = Vector3(2.0, 1.8, 0.2)
	_hazard_light.light_color = Color(1.0, 0.52, 0.18)
	_hazard_light.light_energy = 1.6
	_hazard_light.omni_range = 7.5
	_room_root.add_child(_hazard_light)

	for lx in [-0.6, 0.4]:
		var hs := SpotLight3D.new()
		hs.position = Vector3(-4.5, 1.4, lx + 1.0)
		hs.transform.basis = Basis.looking_at(Vector3(5.2, -1.0, -0.4).normalized(), Vector3.UP)
		hs.light_color = Color(1.0, 0.92, 0.72)
		hs.light_energy = 4.2
		hs.spot_range = 14.0
		hs.spot_angle = 28.0
		_room_root.add_child(hs)
		_crash_lights.append(hs)

	_add_clue(Vector3(-3.85, 0.0, 0.25), "Fren İzlerine Bak", PackedStringArray([
		"Islak asfaltta birbirine dolanmış iki siyah lastik izi... Yağmur hâlâ dinmedi.",
	]))
	_add_clue(Vector3(-0.55, 0.0, 0.55), "Kırık Aynaya Bak", PackedStringArray([
		"Çatlamış camda gecenin farları yüz parçaya bölünüyor. Ellerim titriyordu.",
	]))
	_add_clue(Vector3(3.65, 0.0, -1.55), "Ağaca Bak", PackedStringArray([
		"Bazen tek bir saniyelik korku, geri kalan bütün yılların rengini değiştirir.",
	]))

	focal_pos = Vector3(1.55, 0.0, 0.10)
	_setup_focal_marker("Arabaya Yaklaş", Color(0.95, 0.35, 0.30))


func _setup_focal_marker(prompt: String, col: Color) -> void:
	_focal_marker = MatLib3D.make_sparkle_marker("[E] " + prompt, col)
	_focal_marker.position = focal_pos + Vector3(0, 2.35, 0)
	_room_root.add_child(_focal_marker)

	var wisp := MatLib3D.make_spirit_orb(true, 0.13)
	wisp.position = focal_pos + Vector3(0, 2.15, 0)
	_room_root.add_child(wisp)


func _build_actors(actors: Dictionary) -> void:
	for actor_name in actors:
		_set_actor(String(actor_name), actors[actor_name])


func _set_actor(actor_name: String, cfg, stage_prefix: String = "") -> void:
	if cfg == null:
		var old: Node3D = _actors.get(actor_name)
		if old and is_instance_valid(old):
			old.visible = false
		return

	var pos_map: Dictionary = ROOM_ACTOR_POS.get(active_id, {})
	var world_pos: Vector3
	if stage_prefix != "" and pos_map.has(stage_prefix + "_" + actor_name):
		world_pos = pos_map[stage_prefix + "_" + actor_name]
	elif pos_map.has(actor_name):
		world_pos = pos_map[actor_name]
	else:
		var pos2d: Vector2 = cfg.get("pos", Vector2.ZERO)
		world_pos = Vector3(clampf(pos2d.x / 165.0, -4.4, 4.4), 0.0, clampf((pos2d.y - 45.0) / 55.0 - 0.6, -2.0, 1.3))

	var fsize: Vector2 = cfg.get("frame", Vector2(256, 384))
	var h_m := clampf((fsize.y / 384.0) * 2.32 * float(cfg.get("scale", 1.0)), 0.35, 2.55)

	var old_n: Node3D = _actors.get(actor_name)
	if old_n and is_instance_valid(old_n):
		old_n.queue_free()

	var node := MatLib3D.make_sprite3d(cfg["tex"], fsize, h_m, float(cfg.get("fps", 4.0)), bool(cfg.get("flip", false)), true)
	node.position = world_pos
	_room_root.add_child(node)
	_actors[actor_name] = node
	var lbl_h := h_m
	if active_id == &"crash" and actor_name == "wife" and stage_prefix == "":
		lbl_h = _seat_wife_in_car(node, fsize)

	var lbl := Label3D.new()
	lbl.position = Vector3(0, lbl_h + 0.45, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.0044
	lbl.font_size = 30
	lbl.modulate = Color(1.0, 0.94, 0.78, 0.0)
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.02, 0.02, 0.04, 0.95)
	lbl.no_depth_test = true
	lbl.render_priority = 10
	node.add_child(lbl)
	_speech_lbls[actor_name] = lbl


## v3.6.2: the trapped wife sits INSIDE the crashed car, behind the front side
## window. Team sprite untouched: only a region crop (head + shoulders, above the
## window line), a billboard-space offset onto the car's window and a glass tint.
## Returns the visible top height (m) for the speech label.
const CAR_WINDOW_PX := Vector2(322.0, 232.0)	# bottom-centre of the front side window in car frame px
const WIFE_CROP_PX := 124.0					# rows of the 256-px wife frame kept (head + shoulders)

func _seat_wife_in_car(node: Node3D, fsize: Vector2) -> float:
	var spr := node.get_node_or_null("Sprite3D") as Sprite3D
	var car: Node3D = _actors.get("car")
	if spr == null or spr.texture == null or car == null or not is_instance_valid(car):
		return 0.65
	var car_spr := car.get_node_or_null("Sprite3D") as Sprite3D
	if car_spr == null:
		return 0.65
	for ch in node.get_children():
		if ch != spr:
			ch.visible = false	# no contact shadow on the road for a seated passenger
	var cps := car_spr.pixel_size
	var car_frame_h := float(car_spr.texture.get_height())
	var car_frame_w := float(car_spr.texture.get_width()) / float(maxi(1, car_spr.hframes))
	# window bottom-centre relative to the car node, in metres (billboard plane)
	var wx := (CAR_WINDOW_PX.x - car_frame_w * 0.5) * cps
	var wy := (car_spr.offset.y + car_frame_h * 0.5 - CAR_WINDOW_PX.y) * cps
	var crop := minf(WIFE_CROP_PX, fsize.y)
	spr.region_enabled = true
	spr.region_rect = Rect2(0.0, 0.0, fsize.x * float(spr.hframes), crop)
	var wps := spr.pixel_size
	spr.offset = Vector2(wx / wps, wy / wps + crop * 0.5)
	# behind the glass: cooler, slightly dimmer
	spr.modulate = Color(0.80, 0.82, 0.92, 0.92)
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# same billboard plane as the car, nudged a hair toward the camera so the glass shows her
	node.position = car.position + Vector3(0.0, 0.0, 0.06)
	node.set_meta("in_car", true)
	return wy + crop * wps


func _apply_stage(which: String, cfg: Dictionary) -> void:
	var ov: Dictionary = cfg.get(which, {})
	for actor_name in ov:
		_set_actor(String(actor_name), ov[actor_name], which)


# ------------------------------------------------------------------ Frame Update & Interaction
func _process(delta: float) -> void:
	if not is_active:
		return
	_t += delta

	for aname in _actors:
		var n: Node3D = _actors[aname]
		if not is_instance_valid(n) or not n.visible:
			continue
		var spr := n.get_node_or_null("Sprite3D") as Sprite3D
		if spr and spr.hframes > 1:
			var fps := float(n.get_meta("fps", 4.0))
			spr.frame = int(_t * fps) % spr.hframes

	if _hazard_light and is_instance_valid(_hazard_light):
		_hazard_light.light_energy = 1.65 if int(_t * 2.5) % 2 == 0 else 0.35

	var spirit_on := bool(player and is_instance_valid(player) and player.overhead_active)
	if _bg_mat:
		var want_bg := Color(0.56, 0.58, 0.68) if spirit_on else Color(0.96, 0.96, 0.96)
		_bg_mat.albedo_color = _bg_mat.albedo_color.lerp(want_bg, delta * 7.0)
	for sp in clues:
		var gl: Sprite3D = sp.get("glint") as Sprite3D
		if gl and is_instance_valid(gl):
			var want_sc := 1.65 if spirit_on else 1.0
			gl.scale = gl.scale.lerp(Vector3.ONE * want_sc, delta * 8.0)
			gl.modulate.a = 1.0 if spirit_on else 0.76

	if in_minigame:
		_tick_minigame(delta)
		return

	if in_choice or _busy or Dialog.is_open or player == null or player.is_locked():
		return

	var near_prompt := ""
	for sp in clues:
		var d := player.global_position.distance_to(STAGE_ORIGIN + sp["pos"])
		var m: Node3D = sp["marker"]
		m.visible = d <= 2.3
		if m.visible:
			near_prompt = "[E] " + String(sp["prompt"])

	var df := player.global_position.distance_to(STAGE_ORIGIN + focal_pos)
	if _focal_marker:
		_focal_marker.visible = df <= 2.6
		if _focal_marker.visible:
			near_prompt = _focal_marker.get_node("Tag").text

	var fh := get_tree().get_first_node_in_group("feather_hud")
	if fh and fh.has_method("set_prompt"):
		fh.set_prompt(near_prompt)

	_bubble_t -= delta
	if _bubble_t <= 0.0 and not _bubbles.is_empty():
		_bubble_t = 4.2
		var b: Array = _bubbles[_bubble_idx % _bubbles.size()]
		_bubble_idx += 1
		var lbl: Label3D = _speech_lbls.get(String(b[0]))
		if lbl and is_instance_valid(lbl):
			lbl.text = String(b[1])
			var tw := lbl.create_tween()
			tw.tween_property(lbl, "modulate:a", 0.95, 0.3)
			tw.tween_interval(2.4)
			tw.tween_property(lbl, "modulate:a", 0.0, 0.4)


func _unhandled_input(event: InputEvent) -> void:
	if not is_active or event.is_echo() or not event.is_action_pressed("interact"):
		return
	if Dialog.is_open or PauseMenu.is_open:
		return
	if in_minigame:
		get_viewport().set_input_as_handled()
		_on_mg_interact()
		return
	if _busy or in_choice or player == null or player.is_locked():
		return

	var df := player.global_position.distance_to(STAGE_ORIGIN + focal_pos)
	if df <= 2.6:
		get_viewport().set_input_as_handled()
		trigger_focal()
		return
	for i in clues.size():
		var d := player.global_position.distance_to(STAGE_ORIGIN + clues[i]["pos"])
		if d <= 2.3:
			get_viewport().set_input_as_handled()
			inspect_clue(i)
			return


func inspect_clue(idx: int) -> void:
	if idx < 0 or idx >= clues.size() or _busy:
		return
	_busy = true
	player.lock()
	Audio.play_sfx("paper_flutter", -10.0)
	var sp: Dictionary = clues[idx]
	sp["marker"].visible = false
	Dialog.set_hero_mood(&"sad", true)
	await Dialog.play(PackedStringArray(sp["lines"]), "Ruh")
	sp["done"] = true
	player.unlock()
	_busy = false


## v3.5: next point of interest for the Esinti guide inside this memory.
func esinti_goal() -> Vector3:
	if not is_active:
		return Vector3.INF
	if in_minigame:
		match active_mg_kind:
			&"cat":
				if mg_has_bowl or mg_bowl_idx >= mg_bowl_spots.size():
					return mg_cat_pos
				return mg_bowl_spots[mg_bowl_idx]
			&"letter":
				if mg_letter_pieces.is_empty():
					return Vector3.INF
				return mg_letter_pieces[0]["pos"]
			&"call":
				return mg_phone_pos
			&"crash":
				return mg_road_pos if mg_carrying else mg_car_pos
	return STAGE_ORIGIN + focal_pos


func trigger_focal(force_pick: int = -1) -> void:
	if in_choice or _busy or data == null:
		return
	in_choice = true
	player.lock()
	if _focal_marker:
		_focal_marker.visible = false
	var fh := get_tree().get_first_node_in_group("feather_hud")
	if fh and fh.has_method("set_prompt"):
		fh.set_prompt("")

	if active_id == &"crash":
		Dialog.set_hero_mood(&"surprised", false)
	await Dialog.play(data.intro_lines, data.age_label)
	Dialog.set_hero_mood(&"sad", true)
	await Dialog.play(data.regret_lines, "Ruh")

	var opts := _options_for(active_id)
	var moods: Array = [&"angry", &"sad"] if opts.size() == 2 else [&"angry", &"neutral", &"sad"]
	var pick := force_pick
	var selfish := false
	if pick == SELFISH_PICK:
		pick = opts.size() - 1
		selfish = active_id == &"crash"
	elif pick < 0:
		# v3.6.1 (STORY.md): at 37 the choice is E = save her, SPACE = step past her into the
		# void. No timer: the box simply waits (nothing can soft-lock), like the other memories.
		var key_picks := {}
		if active_id == &"crash":
			key_picks = {"interact": 0, "skip_dialog": opts.size() - 1}
		pick = await Dialog.ask_choice("Bu anda ne yapacaksın?", opts, "Ruh", 0.0, moods, key_picks)
	# Passing her by (SPACE, or clicking the same option) shows "BENCİLSİN" instead of the events.
	if active_id == &"crash" and pick == opts.size() - 1:
		selfish = true

	if active_id == &"cat" and pick == 1:
		Dialog.set_hero_mood(&"sad", true)
		await Dialog.play(PackedStringArray([
			"Dizlerimin üstüne çöküp tüylerine dokundum. Titriyordu ama hâlâ sıcak.",
		]), "Ruh")
		var sub_pick: int = await Dialog.ask_choice(
			"Onu böyle bırakacak mısın?",
			["Evden süt bulup getir", "Kalkıp oyuna dön"],
			"Ruh", 0.0, [&"angry", &"sad"]
		)
		redeemed = (sub_pick == 0)
	elif active_id == &"letter" and pick == 1:
		Dialog.set_hero_mood(&"angry", true)
		await Dialog.play(PackedStringArray(["\"Yeter! Dalga geçilecek ne var bunda?!\" Sınıfta çıt çıkmadı."]), "Genç")
		redeemed = true
	elif active_id == &"call" and pick == 1:
		Dialog.set_hero_mood(&"angry", true)
		await Dialog.play(PackedStringArray(["\"Susun bir dakika!\" Masadaki kahkahalar kesildi."]), "25 Yaş")
		redeemed = true
	else:
		redeemed = (pick < opts.size() - 1)

	in_choice = false
	GameState.record_memory(data.id, redeemed)

	var cfg := Stages.get_stage(active_id)
	if redeemed:
		Dialog.set_hero_mood(&"angry", true)
		await Dialog.play(PackedStringArray([data.redeem_shout]), "Ruh")
		await _run_minigame()
		_apply_stage("redeemed", cfg)
		await _play_outcome_lines(data.redeem_lines, false)
	else:
		_apply_stage("failed", cfg)
		Dialog.set_hero_mood(&"sad", true)
		if selfish:
			await _play_selfish_card()
		else:
			Audio.set_music_muffled(true, 0.6)
			await _play_outcome_lines(data.fail_lines, true)

	Audio.play_sfx("wisp_chime" if redeemed else "black_wisp", -6.0)
	player.add_spirit_wisp(redeemed)
	completed.emit(data.id, redeemed)


func _play_selfish_card() -> void:
	selfish_layer = CanvasLayer.new()
	selfish_layer.name = "SelfishCard"
	selfish_layer.layer = 21
	add_child(selfish_layer)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.012, 0.014, 0.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selfish_layer.add_child(bg)
	var word := Label.new()
	word.set_anchors_preset(Control.PRESET_FULL_RECT)
	word.offset_bottom = -40.0
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	word.text = "BENCİLSİN"
	word.add_theme_font_override("font", UI.glitch())
	word.add_theme_font_size_override("font_size", 132)
	word.add_theme_color_override("font_color", Color(0.90, 0.20, 0.17))
	word.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	word.add_theme_constant_override("shadow_offset_y", 5)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.modulate.a = 0.0
	selfish_layer.add_child(word)
	var sub := Label.new()
	sub.set_anchors_preset(Control.PRESET_FULL_RECT)
	sub.offset_top = 190.0
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub.text = "Kendini kurtardın. Onu orada bıraktın."
	sub.add_theme_font_override("font", UI.serif_italic())
	sub.add_theme_font_size_override("font_size", 34)
	sub.add_theme_color_override("font_color", Color(0.86, 0.82, 0.78))
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.modulate.a = 0.0
	selfish_layer.add_child(sub)
	selfish_shown = true
	Audio.stop_music(0.18)
	Audio.set_tension(0.0, 0.15)
	Audio.play_sfx("heavy_impact_dark", -2.0)
	Audio.play_sfx("flatline", -13.0)
	Audio.play_sfx("black_wisp", -2.0, 0.8)
	var tw := create_tween()
	tw.tween_property(bg, "color:a", 0.94, 0.6)
	tw.tween_property(word, "modulate:a", 1.0, 0.5)
	tw.tween_property(sub, "modulate:a", 1.0, 0.7)
	await tw.finished
	await get_tree().create_timer(2.6, false).timeout
	tw = create_tween().set_parallel(true)
	tw.tween_property(bg, "color:a", 0.0, 0.8)
	tw.tween_property(word, "modulate:a", 0.0, 0.6)
	tw.tween_property(sub, "modulate:a", 0.0, 0.6)
	await tw.finished
	if is_instance_valid(selfish_layer):
		selfish_layer.queue_free()
	selfish_layer = null


func _options_for(id: StringName) -> Array:
	match id:
		&"cat":
			return [
				"Süt bulup kediyi doyur",
				"Yanına oturup başını okşa, sonra karar ver",
				"Oyuna dönüp görmezden gel",
			]
		&"letter":
			return [
				"Yırtılan mektup parçalarını toplayıp özür dile",
				"Sınıfa dönüp \"Yeter, komik değil\" de",
				"Kahkahalara katılıp sırtını dön",
			]
		&"call":
			return [
				"Kalabalığı yarıp telefonu aç",
				"Masadakileri susturup telefona koş",
				"Telefonu ters çevirip geceye devam et",
			]
		&"crash":
			return [
				"[E] Arabaya koş, kapıyı zorlayıp onu çıkar",
				"[SPACE] Geç, onu orada bırak",
			]
	return ["Müdahale et", "Seyirci kal"]


func _play_outcome_lines(lines: PackedStringArray, is_fail: bool = false) -> void:
	var clean := PackedStringArray()
	for raw in lines:
		var s := String(raw)
		if s.begins_with("[EFEKT]") or s.begins_with("[HUZME]"):
			continue
		if s.begins_with("[EKRAN]"):
			var body := s.substr(s.find("]") + 1).strip_edges()
			Audio.play_sfx("black_wisp", -4.0)
			clean.append(body)
		else:
			clean.append(s)
	if not clean.is_empty():
		if is_fail:
			Dialog.set_hero_mood(&"sad", true)
		await Dialog.play(clean, "Ruh")


# ------------------------------------------------------------------ 3D Mini-Games
func _build_mg_hud() -> void:
	_room_hud = CanvasLayer.new()
	_room_hud.layer = 9
	add_child(_room_hud)

	_mg_panel = PanelContainer.new()
	_mg_panel.anchor_left = 0.5
	_mg_panel.anchor_right = 0.5
	_mg_panel.offset_left = -420.0
	_mg_panel.offset_right = 420.0
	_mg_panel.offset_top = 18.0
	_mg_panel.offset_bottom = 112.0
	_mg_panel.add_theme_stylebox_override("panel", UI.make_brush_box(52, 14))
	_mg_panel.visible = false
	_room_hud.add_child(_mg_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_mg_panel.add_child(v)

	_mg_hint = Label.new()
	_mg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mg_hint.add_theme_font_override("font", UI.serif_bold())
	_mg_hint.add_theme_font_size_override("font_size", 22)
	_mg_hint.add_theme_color_override("font_color", Color(0.99, 0.91, 0.62))
	_mg_hint.add_theme_constant_override("outline_size", 5)
	_mg_hint.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.94))
	v.add_child(_mg_hint)

	_mg_bar = ProgressBar.new()
	_mg_bar.custom_minimum_size = Vector2(0, 14)
	_mg_bar.max_value = 1.0
	_mg_bar.show_percentage = false
	UI.style_gauge(_mg_bar, Color(0.98, 0.86, 0.46, 0.96))
	v.add_child(_mg_bar)

	_mg_sub = Label.new()
	_mg_sub.anchor_left = 0.5
	_mg_sub.anchor_right = 0.5
	_mg_sub.anchor_top = 1.0
	_mg_sub.anchor_bottom = 1.0
	_mg_sub.offset_left = -520.0
	_mg_sub.offset_right = 520.0
	_mg_sub.offset_top = -170.0
	_mg_sub.offset_bottom = -90.0
	_mg_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mg_sub.add_theme_font_override("font", UI.serif_italic())
	_mg_sub.add_theme_font_size_override("font_size", 30)
	_mg_sub.add_theme_constant_override("outline_size", 8)
	_mg_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_mg_sub.add_theme_color_override("font_color", Color(0.96, 0.90, 0.78))
	_mg_sub.visible = false
	_room_hud.add_child(_mg_sub)


func _show_sub(txt: String) -> void:
	if _mg_sub == null:
		return
	_mg_sub.text = txt
	_mg_sub.visible = true
	_mg_sub.modulate.a = 1.0
	var tw := _mg_sub.create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(_mg_sub, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): _mg_sub.visible = false)


func _run_minigame() -> void:
	in_minigame = true
	mg_done = false
	active_mg_kind = active_id
	_mg_panel.visible = true
	_set_hud_objective_visible(false)
	_mg_bar.value = 0.0
	player.unlock()

	match active_id:
		&"cat":
			mg_has_bowl = false
			mg_bowl_idx = 1
			mg_bowl_spots = [
				STAGE_ORIGIN + Vector3(-3.6, 0.0, 0.8),
				STAGE_ORIGIN + Vector3(-1.1, 0.0, -1.5),
				STAGE_ORIGIN + Vector3(1.2, 0.0, 1.0),
			]
			mg_cat_pos = STAGE_ORIGIN + focal_pos
			for sp in mg_bowl_spots:
				var mk := MatLib3D.make_sparkle_marker("[E] Ara", Color(1.0, 0.88, 0.48))
				mk.position = (sp - STAGE_ORIGIN) + Vector3(0, 1.0, 0)
				_room_root.add_child(mk)
				mg_bowl_markers.append(mk)
			_mg_hint.text = "Süt kâsesini bul ([E] ile ara)"
		&"letter":
			mg_letter_collected = 0
			var p_tex := "res://assets/memories/letter/pieces.png"
			for i in 6:
				var p3d := MatLib3D.make_sprite3d(p_tex, Vector2(128, 128), 0.72, 2.0, false, false)
				var lp := Vector3(-3.6 + float(i) * 1.44, 0.45, -1.6 + float(i % 3) * 1.35)
				p3d.position = lp
				var orb := MatLib3D.make_spirit_orb(true, 0.13)
				orb.position = Vector3(0, 0.45, 0)
				p3d.add_child(orb)
				_room_root.add_child(p3d)
				mg_letter_pieces.append({"node": p3d, "pos": STAGE_ORIGIN + lp})
			Audio.play_sfx("paper_flutter")
			_mg_hint.text = "Mektup parçalarını topla — [F / Sol Tık] Esinti'yi çağır, süpürsün! (0 / 6)"
		&"call":
			mg_phone_t = 0.0
			mg_phone_pos = STAGE_ORIGIN + Vector3(3.45, 0.0, -0.25)
			for i in 4:
				var cr := MatLib3D.make_sprite3d("res://assets/memories/call/crowd.png", Vector2(256, 384), 2.32, 4.0, i % 2 == 1, true)
				cr.position = Vector3(-1.6 + float(i) * 1.25, 0.0, -0.7 + float(i % 2) * 1.4)
				# Even shades hunt the spirit, odd shades guard the phone line.
				cr.set_meta("role", &"hunt" if i % 2 == 0 else &"guard")
				cr.set_meta("scatter_t", 0.0)
				cr.set_meta("hit_cd", 0.0)
				cr.set_meta("home", cr.position)
				_room_root.add_child(cr)
				mg_crowd_nodes.append(cr)
			var ph := MatLib3D.make_sparkle_marker("[E] TELEFONU AÇ!", Color(1.0, 0.88, 0.48))
			ph.position = (mg_phone_pos - STAGE_ORIGIN) + Vector3(0, 1.4, 0)
			_room_root.add_child(ph)
			Audio.play_sfx("phone_vibrate")
			_mg_hint.text = "Mor gölgeler yolu kesiyor — dokunurlarsa canın gider! [F] Esinti onları dağıtsın, [E] ile telefonu aç!"
		&"crash":
			mg_force_pulls = 0
			mg_carrying = false
			mg_car_pos = STAGE_ORIGIN + Vector3(1.55, 0.0, 0.10)
			mg_road_pos = STAGE_ORIGIN + Vector3(-2.8, 0.0, -1.65)
			Audio.play_sfx("heartbeat")
			_mg_hint.text = "[E] tuşuna art arda bas — kapıyı zorla! (0 / 5)"

	while not mg_done:
		await get_tree().process_frame

	player.cancel_wind()
	_mg_panel.visible = false
	_set_hud_objective_visible(true)
	player.reset_limits()
	player.lock()
	in_minigame = false


func _tick_minigame(delta: float) -> void:
	var has_wind := bool(player and player.wind_active and is_instance_valid(player.active_wind))
	if active_mg_kind == &"letter":
		for i in range(mg_letter_pieces.size() - 1, -1, -1):
			var item: Dictionary = mg_letter_pieces[i]
			var n: Node3D = item["node"]
			var pos: Vector3 = item["pos"]
			var caught := player.global_position.distance_to(pos) <= 1.55
			if has_wind:
				var wpos := player.active_wind.head_pos
				var wd := Vector2(wpos.x - pos.x, wpos.z - pos.z).length()
				if wd <= 2.25:
					caught = true
				elif wd <= 4.2 and is_instance_valid(n):
					var pull := (wpos - pos)
					pull.y = 0.0
					if pull.length() > 0.05:
						var step := pull.normalized() * 3.8 * delta
						n.position += step
						item["pos"] = pos + step
			if caught:
				n.queue_free()
				mg_letter_pieces.remove_at(i)
				mg_letter_collected += 1
				_mg_bar.value = float(mg_letter_collected) / 6.0
				_mg_hint.text = "Mektup parçalarını topla — [F / Sol Tık] Esinti'yi çağır, süpürsün! (%d / 6)" % mg_letter_collected
				Audio.play_sfx("paper_flutter", -4.0, 1.15)
				if mg_letter_collected - 1 < LETTER_FRAGMENTS.size():
					_show_sub(LETTER_FRAGMENTS[mg_letter_collected - 1])
				if mg_letter_collected >= 6:
					Audio.play_sfx("wisp_chime")
					mg_done = true
	elif active_mg_kind == &"call":
		mg_phone_t += delta
		_mg_bar.value = minf(1.0, mg_phone_t / 9.0)
		_tick_shades(delta, has_wind)
		if mg_phone_t >= 9.0:
			_mg_hint.text = "Son çalış! Gölgeleri dağıt, yetiş — [E] bas!"
	elif active_mg_kind == &"crash" and mg_carrying:
		if player.global_position.distance_to(mg_road_pos) <= 1.75:
			_mg_bar.value = 1.0
			player.reset_limits()
			Audio.play_sfx("wisp_chime")
			mg_done = true


func _tick_shades(delta: float, has_wind: bool) -> void:
	if not player or not is_instance_valid(player):
		return
	# Gets gentler after every fall in this room (no softlock, moderate difficulty).
	var speed := SHADE_SPEED * maxf(0.55, 1.0 - 0.15 * float(room_deaths))
	var p_loc := player.global_position - STAGE_ORIGIN
	p_loc.y = 0.0
	var phone_loc := mg_phone_pos - STAGE_ORIGIN
	var can_hurt := not player.dead and not player.is_locked() and not Dialog.is_open
	for i in mg_crowd_nodes.size():
		var cr := mg_crowd_nodes[i]
		if not is_instance_valid(cr):
			continue
		var scat := float(cr.get_meta("scatter_t", 0.0))
		var hit_cd := maxf(0.0, float(cr.get_meta("hit_cd", 0.0)) - delta)
		cr.set_meta("hit_cd", hit_cd)
		var spr := cr.get_node_or_null("Sprite3D") as Sprite3D
		if spr:
			spr.frame = int(_t * 4.0 + float(i)) % maxi(1, spr.hframes)
		if player.is_locked() or player.dead:
			continue  # frozen while the spirit is in a dialog / the ink veil
		if has_wind and scat <= 0.6:
			var wpos := player.active_wind.head_pos
			if Vector2(wpos.x - cr.global_position.x, wpos.z - cr.global_position.z).length() <= 2.45:
				_scatter_shade(cr, wpos)
				scat = SHADE_SCATTER_T
		var to_p := p_loc - cr.position
		to_p.y = 0.0
		if scat > 0.0:
			scat = maxf(0.0, scat - delta)
			cr.set_meta("scatter_t", scat)
			var away: Vector3 = cr.get_meta("scatter_dir", Vector3.ZERO)
			cr.position += away * 2.6 * delta * clampf(scat / SHADE_SCATTER_T * 2.0, 0.0, 1.0)
			if spr:
				spr.modulate.a = lerpf(spr.modulate.a, 0.38, delta * 6.0)
		else:
			if spr:
				spr.modulate.a = lerpf(spr.modulate.a, 1.0, delta * 3.0)
			var target: Vector3
			if cr.get_meta("role", &"hunt") == &"guard":
				# Stand on the line between the spirit and the phone, ~1.4 m in front of the phone.
				var line := p_loc - phone_loc
				line.y = 0.0
				var side := (-0.55 if i == 1 else 0.55)
				var n := line.normalized() if line.length() > 0.1 else Vector3(-1, 0, 0)
				target = phone_loc + n * 1.4 + Vector3(-n.z, 0.0, n.x) * side
			else:
				target = p_loc
			var dv := target - cr.position
			dv.y = 0.0
			var sp := speed * (1.0 if dv.length() > 0.6 else dv.length() / 0.6)
			if dv.length() > 0.05:
				cr.position += dv.normalized() * sp * delta
			cr.position.x += sin(_t * 1.8 + float(i) * 1.4) * 0.35 * delta
			# Contact: sting the spirit and body-block it.
			var dist := to_p.length()
			if dist < SHADE_TOUCH_R and can_hurt:
				if hit_cd <= 0.0 and not player.is_invulnerable():
					if player.take_damage(1, cr):
						cr.set_meta("hit_cd", 1.6)
						Audio.play_sfx("black_wisp", -9.0, 1.2)
						# Recoil a little so they never pin the spirit in place.
						cr.set_meta("scatter_dir", (-to_p).normalized() if dist > 0.05 else Vector3(1, 0, 0))
						cr.set_meta("scatter_t", 0.7)
				elif dist > 0.05:
					var push := to_p.normalized() * (SHADE_TOUCH_R - dist)
					cr.position -= push * 0.5
		# Separation between shades.
		for k in mg_crowd_nodes.size():
			if k == i or not is_instance_valid(mg_crowd_nodes[k]):
				continue
			var sep := cr.position - mg_crowd_nodes[k].position
			sep.y = 0.0
			if sep.length() < 0.9 and sep.length() > 0.001:
				cr.position += sep.normalized() * (0.9 - sep.length()) * 0.5
		cr.position.x = clampf(cr.position.x, SHADE_BOUNDS_MIN.x, SHADE_BOUNDS_MAX.x)
		cr.position.z = clampf(cr.position.z, SHADE_BOUNDS_MIN.y, SHADE_BOUNDS_MAX.y)
		cr.position.y = 0.0


func _scatter_shade(cr: Node3D, from_global: Vector3) -> void:
	var away := cr.global_position - from_global
	away.y = 0.0
	if away.length() < 0.05:
		away = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
	cr.set_meta("scatter_dir", away.normalized())
	cr.set_meta("scatter_t", SHADE_SCATTER_T)
	cr.set_meta("wind_pushed", true)
	Audio.play_sfx("wisp_chime", -11.0, 1.25)


## Called by Player3D.repel_threats() when Esinti is summoned (F) — scatters nearby shades.
func on_esinti_burst(src: Vector3, radius: float) -> void:
	if not is_active or active_mg_kind != &"call" or not in_minigame:
		return
	for cr in mg_crowd_nodes:
		if is_instance_valid(cr) and Vector2(cr.global_position.x - src.x, cr.global_position.z - src.z).length() <= radius + 0.6:
			_scatter_shade(cr, src)


## WindGust3D broadcasts to the same group; shades already react via the wind head in _tick_shades.
func on_wind_gust(_a = null, _b = null, _c = null) -> void:
	pass


## v3.6: in-room checkpoint — back to the room entrance with minigame progress kept.
func respawn_player(p: Player3D) -> void:
	room_deaths += 1
	if p and is_instance_valid(p):
		p.cancel_wind()
		p.global_position = STAGE_ORIGIN + Vector3(0.0, 0.0, 1.35)
	var entry := STAGE_ORIGIN + Vector3(0.0, 0.0, 1.35)
	for cr in mg_crowd_nodes:
		if is_instance_valid(cr):
			cr.position = cr.get_meta("home", cr.position)
			_scatter_shade(cr, entry)
			cr.set_meta("scatter_t", 2.2)
			cr.set_meta("hit_cd", 2.5)


func _on_mg_interact() -> void:
	match active_mg_kind:
		&"cat":
			if not mg_has_bowl:
				for i in mg_bowl_spots.size():
					if player.global_position.distance_to(mg_bowl_spots[i]) <= 2.2:
						if i == mg_bowl_idx:
							mg_has_bowl = true
							for mk in mg_bowl_markers:
								if is_instance_valid(mk):
									mk.visible = false
							_mg_bar.value = 0.5
							_mg_hint.text = "Süt bulundu! Kediye götür ve [E] bas."
							Audio.play_sfx("wisp_chime", -4.0)
						else:
							_mg_hint.text = "Burada değil... diğer yere bak."
							Audio.play_sfx("ui_select", -10.0)
						return
			else:
				if player.global_position.distance_to(mg_cat_pos) <= 2.5:
					_mg_bar.value = 1.0
					Audio.play_sfx("lap_milk")
					mg_done = true
		&"call":
			if player.global_position.distance_to(mg_phone_pos) <= 2.6:
				_mg_bar.value = 1.0
				Audio.set_music_muffled(false, 0.35)
				Audio.play_sfx("ui_select", -4.0)
				_mg_hint.text = "Alo? Anne... iyi misin?"
				mg_done = true
		&"crash":
			if not mg_carrying and player.global_position.distance_to(mg_car_pos) <= 2.7:
				mg_force_pulls += 1
				_mg_bar.value = float(mg_force_pulls) / 5.0
				Audio.play_sfx("door_force", -4.0, 0.9 + mg_force_pulls * 0.05)
				_mg_hint.text = "[E] ile kapıyı zorla (%d / 5)" % mg_force_pulls
				if mg_force_pulls >= 5:
					mg_carrying = true
					var seated: Node3D = _actors.get("wife")
					if seated and is_instance_valid(seated) and seated.has_meta("in_car"):
						seated.visible = false	# pulled out of the car; she stands beside it on redeem
					player.speed_mult = 0.45
					var safe_mk := MatLib3D.make_sparkle_marker("BURAYA TAŞI (Yol Kenarı)", Color(0.55, 0.95, 0.65))
					safe_mk.position = (mg_road_pos - STAGE_ORIGIN) + Vector3(0, 1.4, 0)
					_room_root.add_child(safe_mk)
					_mg_hint.text = "Ağır ama bırakma — yolun karşısına (arkaya) taşı!"
