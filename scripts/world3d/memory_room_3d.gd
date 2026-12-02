class_name MemoryRoom3D
extends Node3D
## Seamless Zero-Skew 2.5D Memory Room at STAGE_ORIGIN (Vector3(140, 0, 0)).
## Features:
##   - Pure hand-drawn 16:9 bg.png backdrop with zero-pitch/zero-roll FOV 34° camera
##     (no clashing 3D walls, corner pilasters, double desks, double pub tables, or double roads)
##   - Real painted-landmark alignment for all actors, clues, and 3D/2.5D minigames
##   - In-room TAB Spirit-Sight clue boost + Esinti Wind sweeps for letter/call minigames
##   - Depth-test-disabled speech bubbles and synchronized 4-expression dialogue drama

signal completed(memory_id: StringName, redeemed: bool)

const Stages := preload("res://data/stages.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const STAGE_ORIGIN := Vector3(140.0, 0.0, 0.0)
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
		"wife": Vector3(2.05, 0.35, -0.25),
		"redeemed_wife": Vector3(-3.20, 0.0, -0.15),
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
var mg_car_pos := Vector3.ZERO
var mg_road_pos := Vector3.ZERO
var mg_force_pulls := 0
var mg_carrying := false
var _crash_lights: Array[SpotLight3D] = []
var _hazard_light: OmniLight3D


func enter_room(p_id: StringName, p_data: MemoryData, cfg: Dictionary, p_player: Player3D) -> void:
	teardown()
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
	if _room_hud and is_instance_valid(_room_hud):
		_room_hud.queue_free()
	_room_hud = null
	if _room_root and is_instance_valid(_room_root):
		_room_root.queue_free()
	_room_root = null
	Audio.set_music_muffled(false, 0.25)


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

	var bg_path := String(cfg.get("bg", ""))
	if bg_path != "" and ResourceLoader.exists(bg_path):
		var back := MeshInstance3D.new()
		back.name = "Backdrop25D"
		var qm := QuadMesh.new()
		qm.size = Vector2(20.8, 11.7)
		back.mesh = qm
		back.position = Vector3(0.0, 2.65, -4.8)
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bg_mat = StandardMaterial3D.new()
		_bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bg_mat.albedo_texture = load(bg_path) as Texture2D
		_bg_mat.albedo_color = Color(0.96, 0.96, 0.96)
		_bg_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		back.material_override = _bg_mat
		_room_root.add_child(back)

	var sky_col: Color = cfg.get("mood_tint", Color.WHITE)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 22, 0)
	sun.light_color = sky_col
	sun.light_energy = 1.08
	sun.shadow_enabled = false
	_room_root.add_child(sun)

	var fill := OmniLight3D.new()
	fill.position = Vector3(0.0, 4.5, 2.5)
	fill.light_color = sky_col.lerp(Color.WHITE, 0.5)
	fill.light_energy = 0.85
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
				p.position = Vector3(-4.6, 4.4, -0.6)
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
				p.emission_box_extents = Vector3(1.4, 0.25, 1.8)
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
			mat.albedo_color = Color(0.78, 0.34, 0.65, 0.07)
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

	var lbl := Label3D.new()
	lbl.position = Vector3(0, h_m + 0.45, 0)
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
	if pick < 0:
		var tlimit := 7.0 if active_id == &"crash" else 0.0
		pick = await Dialog.ask_choice("Bu anda ne yapacaksın?", opts, "Ruh", tlimit, moods)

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
		await _play_outcome_lines(data.fail_lines, true)

	Audio.play_sfx("wisp_chime" if redeemed else "black_wisp", -6.0)
	player.add_spirit_wisp(redeemed)
	completed.emit(data.id, redeemed)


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
				"Arabaya koş, kapıyı zorlayıp onu çıkar",
				"Korkuyla donup kal",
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
			_mg_hint.text = "Mektup parçalarını topla — [Sol Tık / F] Esinti ile süpür! (0 / 6)"
		&"call":
			mg_phone_t = 0.0
			mg_phone_pos = STAGE_ORIGIN + Vector3(3.45, 0.0, -0.25)
			for i in 4:
				var cr := MatLib3D.make_sprite3d("res://assets/memories/call/crowd.png", Vector2(256, 384), 2.32, 4.0, i % 2 == 1, true)
				cr.position = Vector3(-1.6 + float(i) * 1.25, 0.0, -0.7 + float(i % 2) * 1.4)
				_room_root.add_child(cr)
				mg_crowd_nodes.append(cr)
			var ph := MatLib3D.make_sparkle_marker("[E] TELEFONU AÇ!", Color(1.0, 0.88, 0.48))
			ph.position = (mg_phone_pos - STAGE_ORIGIN) + Vector3(0, 1.4, 0)
			_room_root.add_child(ph)
			Audio.play_sfx("phone_vibrate")
			_mg_hint.text = "[Sol Tık / F] Esinti ile kalabalığı açıp [E] ile telefonu tut!"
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
				_mg_hint.text = "Mektup parçalarını topla — [Sol Tık / F] Esinti ile süpür! (%d / 6)" % mg_letter_collected
				Audio.play_sfx("paper_flutter", -4.0, 1.15)
				if mg_letter_collected - 1 < LETTER_FRAGMENTS.size():
					_show_sub(LETTER_FRAGMENTS[mg_letter_collected - 1])
				if mg_letter_collected >= 6:
					Audio.play_sfx("wisp_chime")
					mg_done = true
	elif active_mg_kind == &"call":
		mg_phone_t += delta
		_mg_bar.value = minf(1.0, mg_phone_t / 9.0)
		for i in mg_crowd_nodes.size():
			var cr := mg_crowd_nodes[i]
			if not is_instance_valid(cr):
				continue
			if has_wind and not cr.get_meta("wind_pushed", false):
				var wpos := player.active_wind.head_pos
				var d := Vector2(wpos.x - cr.global_position.x, wpos.z - cr.global_position.z).length()
				if d <= 2.45:
					cr.set_meta("wind_pushed", true)
					var push_dir := -1.0 if (i % 2 == 0) else 1.0
					var target_x := clampf(cr.position.x + push_dir * 2.2, -4.6, 4.6)
					cr.create_tween().tween_property(cr, "position:x", target_x, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					Audio.play_sfx("wisp_chime", -11.0, 1.25)
			elif not cr.get_meta("wind_pushed", false):
				cr.position.x += sin(_t * 1.8 + float(i) * 1.4) * 1.4 * delta
		if mg_phone_t >= 9.0:
			_mg_hint.text = "Son çalış! Şimdi yetiş — [E] bas!"
	elif active_mg_kind == &"crash" and mg_carrying:
		if player.global_position.distance_to(mg_road_pos) <= 1.75:
			_mg_bar.value = 1.0
			player.reset_limits()
			Audio.play_sfx("wisp_chime")
			mg_done = true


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
					player.speed_mult = 0.45
					var safe_mk := MatLib3D.make_sparkle_marker("BURAYA TAŞI (Yol Kenarı)", Color(0.55, 0.95, 0.65))
					safe_mk.position = (mg_road_pos - STAGE_ORIGIN) + Vector3(0, 1.4, 0)
					_room_root.add_child(safe_mk)
					_mg_hint.text = "Ağır ama bırakma — yolun karşısına (arkaya) taşı!"
