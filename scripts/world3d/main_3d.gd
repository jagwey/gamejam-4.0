extends Node3D
## Main 3D Entry Scene for Esinti v3.4 HD-2D:
##   Undertale Prologue -> Charcoal-Plum Storybook 3D Anılar Koridoru ->
##   Interactive Archangel Q&A -> 5 3D Corridor Echoes -> 4-Beat Door Peek + Intro Cinematics ->
##   4 Seamless 2.5D Memory Rooms + Resolved Corridor Memory Traces ->
##   Dynamic 3D MirrorPool -> Ending3D.

signal intro_finished

const Stages := preload("res://data/stages.gd")
const PrologueScript := preload("res://scripts/world/prologue.gd")
const FeatherHUDScript := preload("res://scripts/ui/feather_hud.gd")
const MemoryIntroScript := preload("res://scripts/ui/memory_intro_cinematic.gd")
const DeathVeilScript := preload("res://scripts/ui/death_veil.gd")
const PLAYER_START := Vector3(0.0, 0.0, 2.5)
## v3.6: the corridor past the Archangel is sealed until her talk is over.
const ANGEL_GATE_DZ := 2.6
const END_Z := -84.5

const MEMORY_RES := {
	&"cat": "res://data/memories/01_cat.tres",
	&"letter": "res://data/memories/02_letter.tres",
	&"call": "res://data/memories/03_call.tres",
	&"crash": "res://data/memories/04_crash.tres",
}
const DOOR_SPECS := [
	{"id": &"cat",    "z": -24.0, "side": -1},
	{"id": &"letter", "z": -40.0, "side":  1},
	{"id": &"call",   "z": -56.0, "side": -1},
	{"id": &"crash",  "z": -70.0, "side":  1},
]
const DOOR_PROX_LEAKS := {
	&"cat": "meow_weak",
	&"letter": "paper_flutter",
	&"call": "phone_vibrate",
	&"crash": "heartbeat",
}

@export var skip_intro := false

var corridor: Corridor3D
var player: Player3D
var doors: Array[MemoryDoor3D] = []
var echoes: Array[CorridorEcho3D] = []
var mirror_pool: MirrorPool3D
var room: MemoryRoom3D
var ending: Ending3D
var prologue: CanvasLayer
var intro_cinematic: MemoryIntroCinematic
var hud: FeatherHUD

var ghost_spawner_enabled := true
var _pending_ghosts := 0
var _ghost_cd := 0.0
var _ended := false
var _entering_door := false
var _barrier_cd := 0.0
var _t := 0.0
var _world_env: Environment
var _sky_mat: ShaderMaterial
var _tutorial_ghost_spawned := false
var _door_prox_leak := {}
var death_veil: DeathVeil
var _dying := false
var deaths := 0
var _gate_hint_cd := 0.0
var _gate_hint_t := 0.0
var _tension_level := 0.0


func _ready() -> void:
	add_to_group("ghost_spawner")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_build_environment()
	_build_world()
	_build_ui()
	player.spawn_esinti()
	if not GameState.memory_resolved.is_connected(_on_memory_resolved_world):
		GameState.memory_resolved.connect(_on_memory_resolved_world)
	_update_world_morality()

	player.lock()
	if not skip_intro:
		await prologue.play()
	player.unlock()
	Audio.set_music_muffled(false, 0.25)
	Audio.play_music("void", 1.8)
	Audio.play_ambience("wind_loop", 1.8)
	intro_finished.emit()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/starry_sky.gdshader") as Shader
	_sky_mat = sky_mat
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.29, 0.38)
	env.ambient_light_energy = 0.78
	env.fog_enabled = true
	env.fog_light_color = Color(0.075, 0.065, 0.105)
	env.fog_density = 0.009
	env.glow_enabled = true
	env.glow_intensity = 0.16
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_world_env = env
	we.environment = env
	add_child(we)

	var dir_l := DirectionalLight3D.new()
	dir_l.rotation_degrees = Vector3(-52, 24, 0)
	dir_l.light_color = Color(0.86, 0.84, 0.94)
	dir_l.light_energy = 0.68
	dir_l.shadow_enabled = true
	add_child(dir_l)


func _build_world() -> void:
	corridor = Corridor3D.new()
	corridor.name = "Corridor"
	add_child(corridor)
	corridor.archangel_talked.connect(func():
		Audio.play_music("void", 1.8)
		if ghost_spawner_enabled and not _tutorial_ghost_spawned and not _ended:
			_tutorial_ghost_spawned = true
			var g := Ghost3D.new()
			g.position = Vector3(0.8, 0.0, -18.5)
			g.player = player
			corridor.add_child(g)
			if player.overhead_active:
				_sync_sprite_billboards(true))

	player = Player3D.new()
	player.name = "Player3D"
	player.position = Vector3(0.0, 0.0, 2.5)
	add_child(player)
	player.set_corridor_bounds()
	player.snap_camera()
	player.overhead_changed.connect(func(on: bool):
		corridor.set_overhead_mode(on)
		_sync_sprite_billboards(on)
		if hud:
			hud.set_overhead_indicator(on))

	for spec in DOOR_SPECS:
		var did: StringName = spec["id"]
		var ddata := load(MEMORY_RES[did]) as MemoryData
		var cfg := Stages.get_stage(did)
		var door := MemoryDoor3D.new()
		door.name = "Door_%s" % String(did)
		var s: int = spec["side"]
		door.position = Vector3(s * 4.85, 0.0, float(spec["z"]))
		# Left doors (s=-1) rotate +76 deg (-Z inward -> +X into corridor); right doors rotate -76 deg (-X)
		door.rotation_degrees.y = 76.0 if s < 0 else -76.0
		door.setup(did, ddata, cfg, s)
		corridor.add_child(door)
		doors.append(door)

	_build_echoes()

	mirror_pool = MirrorPool3D.new()
	mirror_pool.name = "MirrorPool"
	mirror_pool.position = Vector3(0.0, 0.0, -78.0)
	corridor.add_child(mirror_pool)

	room = MemoryRoom3D.new()
	room.name = "MemoryRoom3D"
	add_child(room)

	ending = Ending3D.new()
	ending.name = "Ending3D"
	add_child(ending)


func _sync_sprite_billboards(overhead_on: bool) -> void:
	MatLib3D.pose_paper_sprites(get_tree(), overhead_on)


func _build_echoes() -> void:
	var specs := [
		{
			"id": &"photo", "pos": Vector3(-3.35, 0.0, -6.5),
			"prompt": "Soluk Fotoğraf", "prop": "res://assets/env/echo_photo.png", "sfx": "paper_flutter",
			"lines": PackedStringArray([
				"Arka yüzünde silik kurşun kalemle 'Yaz 1998' yazılı bir fotoğraf.",
				"Köşeleri ıslanıp kıvrılmış ama yüzler hâlâ tanıdık.",
			]),
			"question": "Bu eski kareyi tutacak mısın?",
			"options": ["Cebime koyup hatırlamayı seç", "Yere bırakıp yürümeye devam et"],
			"replies": ["Fotoğraf parmaklarının arasında hafifçe ısındı.", "Soğuk taşın üstünde tek başına kaldı."],
		},
		{
			"id": &"cat_trace", "pos": Vector3(3.35, 0.0, -29.0),
			"prompt": "Pati İzleri", "prop": "res://assets/memories/cat/cat_hungry.png", "sfx": "cat_purr",
			"lines": PackedStringArray(["Çamurlu taşlarda minik pati izleri... Hemen ileride silikleşiyor."]),
			"cond": &"cat",
			"fail_lines": PackedStringArray(["Donmuş çamurun üstünde yarım kalmış pati izleri. Devamı yok."]),
		},
		{
			"id": &"locker", "pos": Vector3(-3.35, 0.0, -35.0),
			"prompt": "Paslı Dolap", "prop": "res://assets/env/echo_locker.png", "sfx": "locker_creak",
			"lines": PackedStringArray(["Okul koridorundan kopup gelmiş yeşil bir metal dolap. Kapağı aralık."]),
		},
		{
			"id": &"phonebooth", "pos": Vector3(3.35, 0.0, -49.0),
			"prompt": "Ankesörlü Telefon", "prop": "res://assets/env/echo_phonebooth.png", "sfx": "phone_vibrate",
			"lines": PackedStringArray(["Ahize boşlukta sallanıyor. İçinden hâlâ uzakta bir meşgul sesi geliyor."]),
			"question": "Ahizeyi yerine koyacak mısın?",
			"options": ["Yavaşça yerine as", "Olduğu gibi bırak"],
			"replies": ["Tık sesi koridorda yankılandı. Sanki geç kalmış bir cümle sustu.", "Boşlukta uğultu devam ediyor."],
		},
		{
			"id": &"watch", "pos": Vector3(-3.35, 0.0, -64.5),
			"prompt": "Kırık Kol Saati", "prop": "res://assets/env/echo_watch.png", "sfx": "glass_clink",
			"lines": PackedStringArray(["Camı çatlak bir kol saati. Akrep ile yelkovan saat 23:14'te donmuş."]),
			"question": "Son kapının ardından ne bekliyorsun?",
			"options": ["Gerçeği değiştiremesem de kaçmamayı", "Artık durup aynaya bakmayı"],
			"replies": ["O hâlde son suların önüne yürü.", "Göl hemen ileride."],
		},
	]
	for s in specs:
		var e := CorridorEcho3D.new()
		e.name = "Echo_%s" % String(s["id"])
		e.position = s["pos"]
		e.setup(s)
		corridor.add_child(e)
		echoes.append(e)


func _build_ui() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 6
	add_child(hud_layer)
	hud = FeatherHUDScript.new()
	hud.name = "FeatherHUD"
	hud.add_to_group("feather_hud")
	hud_layer.add_child(hud)
	hud.set_objective("Baş Melek ile konuş")
	if player and not player.wind_hud_updated.is_connected(hud.set_wind_status):
		player.wind_hud_updated.connect(hud.set_wind_status)

	prologue = PrologueScript.new()
	prologue.name = "Prologue"
	add_child(prologue)

	intro_cinematic = MemoryIntroScript.new()
	intro_cinematic.name = "MemoryIntroCinematic"
	add_child(intro_cinematic)

	death_veil = DeathVeilScript.new()
	death_veil.name = "DeathVeil"
	add_child(death_veil)
	if player:
		hud.set_health(player.hp, player.max_hp)
		player.hp_changed.connect(hud.set_health)
		player.died.connect(_on_player_died)


func _on_memory_resolved_world(_id: StringName, _r: bool) -> void:
	_update_world_morality()


func _update_world_morality() -> void:
	var diff := clampf(float(GameState.yellow_count - GameState.black_count) / 3.0, -1.0, 1.0)
	if _sky_mat:
		var sb := lerpf(1.0, 1.85, diff) if diff >= 0.0 else lerpf(1.0, 0.45, -diff)
		_sky_mat.set_shader_parameter("star_boost", sb)
		_sky_mat.set_shader_parameter("sky_warmth", diff)
	if _world_env:
		_world_env.fog_density = lerpf(0.009, 0.006, diff) if diff >= 0.0 else lerpf(0.009, 0.0145, -diff)


# ------------------------------------------------------------------ Ghost Spawner API
func queue_ghosts(count: int) -> void:
	_pending_ghosts += count
	_ghost_cd = 0.8


func clear_all() -> void:
	_pending_ghosts = 0
	if player and is_instance_valid(player):
		player.cancel_wind()
	for g in get_tree().get_nodes_in_group("ghosts"):
		if is_instance_valid(g):
			g.queue_free()


func _tick_ghosts(delta: float) -> void:
	if not ghost_spawner_enabled or _pending_ghosts <= 0 or room.is_active or _ended:
		return
	if Dialog.is_open or player.is_locked():
		return
	if get_tree().get_nodes_in_group("ghosts").size() >= 4:
		return
	_ghost_cd -= delta
	if _ghost_cd <= 0.0:
		_pending_ghosts -= 1
		_ghost_cd = 2.6
		var g := Ghost3D.new()
		var side := -1.0 if randf() < 0.5 else 1.0
		g.position = Vector3(side * 4.2, 0.0, clampf(player.global_position.z - 5.5, -80.0, -4.0))
		g.player = player
		corridor.add_child(g)
		if player.overhead_active:
			_sync_sprite_billboards(true)


# ------------------------------------------------------------------ Corridor Loop
func _process(delta: float) -> void:
	_t += delta
	_barrier_cd = maxf(0.0, _barrier_cd - delta)
	_gate_hint_cd = maxf(0.0, _gate_hint_cd - delta)
	_gate_hint_t = maxf(0.0, _gate_hint_t - delta)
	_tick_ghosts(delta)
	_sync_sprite_billboards(player.overhead_active)
	_update_esinti_goal()

	MatLib3D.animate_spirit_orbs(get_tree(), _t)
	for orb in get_tree().get_nodes_in_group("spirit_orbs"):
		if is_instance_valid(orb) and orb.get_parent() != player.get_parent():
			var want_sc := 1.48 if player.overhead_active else 1.0
			orb.scale = orb.scale.lerp(Vector3.ONE * want_sc, delta * 6.0)

	_update_music_tension()

	if _dying or _ended or room.is_active or _entering_door or prologue.is_playing or (intro_cinematic and intro_cinematic.is_playing):
		return

	_apply_angel_gate()

	if player.global_position.z <= END_Z:
		_ended = true
		_tension_level = 0.0
		Audio.set_tension(0.0, 0.35)
		Audio.set_music_duck(false, 0.2)
		if hud:
			hud.set_objective("")
		ending.play(player)
		return

	mirror_pool.tick_player(player)

	if Dialog.is_open or PauseMenu.is_open or player.is_locked():
		return

	# Subtle muffled door proximity sound leak & gentle unresolved-door barrier
	for d in doors:
		if not d.resolved:
			var dist_door := player.global_position.distance_to(d.global_position)
			if dist_door <= 5.5 and not _door_prox_leak.get(d.memory_id, false):
				_door_prox_leak[d.memory_id] = true
				var leak_sfx := String(DOOR_PROX_LEAKS.get(d.memory_id, "whisper"))
				Audio.play_sfx(leak_sfx, -18.0, 0.92)
			var dz := player.global_position.z - d.global_position.z
			if dz < -2.2 and dz > -5.5:
				player.global_position.z = d.global_position.z - 2.2
				if _barrier_cd <= 0.0:
					_barrier_cd = 3.2
					Audio.play_sfx("whisper", -12.0)

	# Prompt & objective tracking
	var next_door: MemoryDoor3D = null
	for d in doors:
		if not d.resolved:
			next_door = d
			break
	if hud:
		if not corridor.angel_talked:
			hud.set_objective("Baş Melek ile konuş")
		elif next_door != null:
			hud.set_objective("%s Kapısına İlerle" % next_door.door_title)
		elif not mirror_pool.triggered:
			hud.set_objective("Ayna Gölü'ne Yürü")
		else:
			hud.set_objective("Eşik'ten Geç")

	var prompt_txt := ""
	if _gate_hint_t > 0.0 and not corridor.angel_talked:
		prompt_txt = "Önce Baş Melek ile konuş"
	if corridor.is_near_archangel(player):
		prompt_txt = "[E] Baş Melek ile Konuş"
	else:
		for d in doors:
			var near_d := d.is_player_near(player)
			d.set_prompt_visible(near_d)
			if near_d and not d.resolved:
				prompt_txt = "[E] %s Kapısını Aç" % d.door_title
		for e in echoes:
			var near_e := e.is_player_near(player)
			e.set_prompt_visible(near_e)
			if near_e:
				prompt_txt = "[E] " + e.prompt_text
	if hud:
		hud.set_prompt(prompt_txt)


func _unhandled_input(event: InputEvent) -> void:
	if _dying or _ended or room.is_active or _entering_door or prologue.is_playing or (intro_cinematic and intro_cinematic.is_playing):
		return
	if Dialog.is_open or PauseMenu.is_open or player.is_locked():
		return
	if event.is_echo() or not event.is_action_pressed("interact"):
		return

	if corridor.is_near_archangel(player):
		get_viewport().set_input_as_handled()
		corridor.trigger_archangel_dialogue(player)
		return

	for d in doors:
		if not d.resolved and d.is_player_near(player):
			get_viewport().set_input_as_handled()
			open_door(d)
			return

	for e in echoes:
		if e.is_player_near(player):
			get_viewport().set_input_as_handled()
			e.interact_now(player)
			return

	# v3.5: nothing to talk to here -> E calls Esinti (same as F / Sol Tık)
	get_viewport().set_input_as_handled()
	player.call_esinti()


# ------------------------------------------------------------------ v3.6 Angel gate
func angel_gate_z() -> float:
	return corridor.angel_pos.z - ANGEL_GATE_DZ


## Invisible barrier just past the Archangel's dais until her talk is over; the first
## memory door (z -24) sits behind it, so the way forward stays closed.
func _apply_angel_gate() -> void:
	if corridor.angel_talked or player == null:
		return
	var gz := angel_gate_z()
	if player.global_position.z < gz:
		player.global_position.z = gz
		player.velocity.z = maxf(player.velocity.z, 0.0)
		if _gate_hint_cd <= 0.0:
			_gate_hint_cd = 2.4
			_gate_hint_t = 2.2
			Audio.play_sfx("whisper", -11.0, 1.1)
			if player.has_method("set_expression"):
				player.set_expression(&"surprised", 0.8)


# ------------------------------------------------------------------ v3.6 Death / checkpoint
## Where the spirit wakes up after Araf pulls it back (corridor). The current memory room
## uses its own entry point (MemoryRoom3D.respawn_player).
func corridor_checkpoint() -> Vector3:
	var cp := PLAYER_START
	for d in doors:
		if d.resolved:
			cp = Vector3(d.interact_pos().x * 0.65, 0.0, d.global_position.z)
	return cp


func _on_player_died() -> void:
	if _dying:
		return
	_dying = true
	deaths += 1
	player.lock()
	if hud:
		hud.set_prompt("")
	Audio.play_sfx("black_wisp", -4.0, 0.8)
	Audio.play_sfx("heartbeat", -8.0)
	Audio.set_music_muffled(true, 0.4)
	await death_veil.ink_in(1.1)

	var in_room := room != null and room.is_active
	var shades := 0
	if not in_room:
		shades = get_tree().get_nodes_in_group("ghosts").size()
		clear_all()
		player.global_position = corridor_checkpoint()
		player.set_corridor_bounds()
	else:
		room.respawn_player(player)
	player.velocity = Vector3.ZERO
	player.knockback(Vector2.ZERO)
	player.heal_full()
	player.reset_expression()
	player.snap_camera()
	await get_tree().create_timer(1.3, false).timeout
	Audio.set_music_muffled(false, 0.6)
	await death_veil.ink_out(0.9)
	if not in_room and shades > 0:
		queue_ghosts(mini(shades, 2))
		_ghost_cd = 3.0
	player.unlock()
	_dying = false


## v3.5: where the Esinti guide should lead the spirit next.
func _update_esinti_goal() -> void:
	if player == null or not is_instance_valid(player):
		return
	var goal := Vector3.INF
	if room and room.is_active:
		goal = room.esinti_goal()
	elif not corridor.angel_talked:
		goal = corridor.angel_pos + Vector3(0.0, 0.0, 2.2)
	else:
		for d in doors:
			if not d.resolved:
				goal = d.interact_pos()
				break
		if goal == Vector3.INF:
			goal = Vector3(0.0, 0.0, END_Z) if mirror_pool.triggered else mirror_pool.global_position
	player.set_esinti_goal(goal)
	player.camera_focus = corridor.angel_pos if (not corridor.angel_talked and not (room and room.is_active)) else Vector3.INF


func _update_music_tension() -> void:
	var want := 0.0
	if not _dying and not _ended and not _entering_door and not prologue.is_playing \
			and not (intro_cinematic and intro_cinematic.is_playing) \
			and not Dialog.is_open and not PauseMenu.is_open:
		if room != null and room.is_active:
			if room.in_minigame and room.active_mg_kind == &"call" and player and not player.is_locked():
				want = 0.85
		elif player and not player.is_locked():
			var g_count := get_tree().get_nodes_in_group("ghosts").size()
			if g_count > 0:
				want = clampf(0.55 + float(g_count) * 0.15, 0.65, 1.0)
	if not is_equal_approx(want, _tension_level):
		_tension_level = want
		Audio.set_tension(want, 0.85 if want > 0.0 else 1.1)


## Opens a 3D door with 4-beat peek choreography, plays MemoryIntroCinematic, and loads the 2.5D Memory Room.
func open_door(door: MemoryDoor3D) -> void:
	if _entering_door or door.resolved:
		return
	_entering_door = true
	if hud:
		hud.set_prompt("")
		hud.set_objective(door.door_title)
	clear_all()
	await door.play_enter_animation(player)

	corridor.visible = false
	Audio.stop_ambience(0.6)
	var cfg := Stages.get_stage(door.memory_id)
	_tension_level = 0.0
	Audio.set_tension(0.0, 0.4)
	var intro_music := String(cfg.get("music", ""))
	if intro_music != "":
		Audio.play_music(intro_music, 1.3)
	if door.memory_id == &"call":
		Audio.set_music_muffled(true, 0.5)
	if intro_cinematic:
		await intro_cinematic.play_memory_intro(door.memory_id)

	await room.enter_room(door.memory_id, door.data, cfg, player)
	player.snap_camera()
	_sync_sprite_billboards(player.overhead_active)
	_entering_door = false

	var res: Array = await room.completed
	var ok_redeemed := bool(res[1]) if res.size() >= 2 else bool(room.redeemed)
	var atm := get_node_or_null("/root/Atmosphere")
	if atm:
		await atm.fade_out(0.32, Color(0.02, 0.02, 0.04, 1.0))

	room.teardown()
	corridor.visible = true
	door.mark_resolved(ok_redeemed)
	corridor.spawn_memory_trace(door.memory_id, ok_redeemed, door.global_position)
	player.global_position = Vector3(door.interact_pos().x * 0.65, 0.0, door.global_position.z)
	player.set_corridor_bounds()
	player.camera_override = false
	player.snap_camera()
	Audio.play_music("void", 1.8)
	Audio.play_ambience("wind_loop", 1.4)

	if ok_redeemed and door.data.ghosts_on_redeem > 0:
		queue_ghosts(door.data.ghosts_on_redeem)

	# v3.6: a finished memory restores every spirit spark
	player.heal_full()
	if atm:
		atm.reset_mood(0.6)
		await atm.fade_in(0.35)
	player.unlock()
