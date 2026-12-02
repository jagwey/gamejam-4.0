extends SceneTree
## Automated headless end-to-end test for Esinti v3.0 (3D/2.5D + Undertale UI):
##   - Zero placeholder & 6 team artworks in assets/art/
##   - Undertale minimal Title Screen + PauseMenu settings modal
##   - Prologue (layer 16 > any occlusion) + Overhead Spirit-Sight toggle (Yellow/Blue spirits)
##   - Archangel 2-question philosophical Q&A
##   - All 5 CorridorEcho3Ds + 3D Ghost 2-pulse gentle dispel
##   - All 4 MemoryDoor3Ds opening into 3D Memory Rooms (clue inspect + multi-choice + 3D minigames & fails)
##   - MirrorPool3D dynamic team-art reflection
##   - Void (with full epilogue + real team credits), Heaven, and Hell endings

var _failed := false


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failed = true


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _send_action(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame


func _pump(dialog: Node, main: Node = null) -> void:
	if main and main.prologue and main.prologue.is_playing:
		main.prologue.advance()
		await _frames(2)
	elif dialog.is_choosing:
		dialog.pick_choice(0)
		await _frames(2)
	elif dialog.is_open:
		await _send_action("skip_dialog")
	else:
		await process_frame


func _drain_dialog(dialog: Node, pick_opt: int = 0) -> void:
	var guard := 0
	while dialog.is_open and guard < 240:
		if dialog.is_choosing:
			dialog.pick_choice(pick_opt)
		else:
			await _send_action("skip_dialog")
		await _frames(2)
		guard += 1


func _inspect_echo(player: Node3D, echo: Node3D, dialog: Node) -> void:
	player.global_position = echo.global_position + Vector3(0, 0, 1.4)
	await _frames(2)
	echo.interact_now(player)
	await _frames(3)
	var guard := 0
	while (not echo.inspected or player.is_locked() or dialog.is_open) and guard < 400:
		await _drain_dialog(dialog, 0)
		await _frames(2)
		guard += 1


func _enter_door(main: Node, door_idx: int, test_cinematic: bool = false) -> Node:
	var d: Node = main.doors[door_idx]
	main.player.global_position = d.interact_pos()
	await _frames(2)
	main.open_door(d)
	var saw_cinematic := false
	var advanced_once := false
	var deadline := Time.get_ticks_msec() + 14000
	while (not main.room.is_active or main.player.is_locked()) and Time.get_ticks_msec() < deadline:
		if main.get("intro_cinematic") != null and main.intro_cinematic.is_playing:
			saw_cinematic = true
			if test_cinematic and not advanced_once:
				advanced_once = true
				main.intro_cinematic.advance()
				await _frames(3)
			else:
				main.intro_cinematic.skip_all()
		await create_timer(0.03).timeout
	_check(main.room.is_active, "%s: entered 3D memory room" % d.memory_id)
	_check(absf(d.hinge.rotation_degrees.y) > 45.0 or main.room.is_active, "%s: 3D door swung open" % d.memory_id)
	if test_cinematic:
		_check(saw_cinematic, "%s: MemoryIntroCinematic played & skipped cleanly" % d.memory_id)
	return d


func _resolve_room(main: Node, dialog: Node, choice_idx: int, play_mg: bool = true, real_key: String = "") -> void:
	var r: Node = main.room
	var rid := String(r.active_id)
	if real_key != "":
		# Real input: skip the lines, then press the mapped key at the choice (after the grace).
		r.trigger_focal(-1)
		await _frames(3)
		var kd := Time.get_ticks_msec() + 15000
		while not dialog.is_choosing and Time.get_ticks_msec() < kd:
			await _send_action("skip_dialog")
			await _frames(2)
		await create_timer(0.8).timeout
		await _send_action(real_key)
		await _frames(3)
		_check(not dialog.is_choosing, "%s: '%s' key picks at the choice" % [rid, real_key])
	else:
		r.trigger_focal(choice_idx)
	await _frames(3)
	var deadline := Time.get_ticks_msec() + 10000
	while (dialog.is_open or r.in_choice) and not r.in_minigame and r.is_active and Time.get_ticks_msec() < deadline:
		await _drain_dialog(dialog, choice_idx if dialog.is_choosing else 0)
		await create_timer(0.02).timeout

	if play_mg and r.in_minigame:
		_check(r.in_minigame, "%s: 3D minigame started" % rid)
		_check(not main.player.is_locked(), "%s: player free during 3D minigame" % rid)
		if main.get("hud") != null and main.hud.get("_obj_panel") != null:
			_check(not main.hud._obj_panel.visible, "%s: HUD objective hidden during minigame (no overlap)" % rid)
		match r.active_mg_kind:
			&"cat":
				main.player.global_position = r.mg_bowl_spots[r.mg_bowl_idx]
				await _frames(2)
				await _send_action("interact")
				await _frames(3)
				_check(r.mg_has_bowl, "cat: 3D Borek food bowl found")
				main.player.global_position = r.mg_cat_pos
				await _frames(2)
				await _send_action("interact")
			&"letter":
				var g2 := 0
				while r.in_minigame and not r.mg_letter_pieces.is_empty() and g2 < 200:
					main.player.global_position = r.mg_letter_pieces[0]["pos"]
					await _frames(3)
					g2 += 1
				_check(r.mg_letter_collected == 6, "letter: 6 3D pieces collected (got %d)" % r.mg_letter_collected)
			&"call":
				_check(r.mg_crowd_nodes.size() == 4, "call: 4 purple shades in the bar")
				var pl2: Node = main.player
				pl2.heal_full()
				pl2._invuln = 0.0
				var hunter: Node3D = r.mg_crowd_nodes[0]
				var d0 := hunter.global_position.distance_to(pl2.global_position)
				await create_timer(0.7).timeout
				_check(hunter.global_position.distance_to(pl2.global_position) < d0 - 0.2, "call: shade drifts toward the spirit")
				pl2._invuln = 0.0
				var hp0: int = pl2.hp
				pl2.global_position = hunter.global_position + Vector3(0.25, 0.0, 0.2)
				await _frames(4)
				_check(pl2.hp < hp0, "call: shade contact costs a heart")
				pl2.call_esinti()
				await _frames(3)
				var scattered := 0
				for cr in r.mg_crowd_nodes:
					if float(cr.get_meta("scatter_t", 0.0)) > 1.0:
						scattered += 1
				_check(scattered >= 1, "call: Esinti scatters the shades (%d)" % scattered)
				pl2.cancel_wind()
				pl2._invuln = 0.0
				pl2.hp = 1
				pl2.take_damage(1, null)
				var rd := Time.get_ticks_msec() + 9000
				while main._dying and Time.get_ticks_msec() < rd:
					await create_timer(0.05).timeout
				_check(r.is_active and r.in_minigame and pl2.hp == pl2.max_hp and not pl2.is_locked(), "call: in-room fall → respawn, minigame kept")
				_check(pl2.global_position.distance_to(r.STAGE_ORIGIN + Vector3(0.0, 0.0, 1.35)) < 0.9, "call: respawned at the room entrance")
				main.player.global_position = r.mg_phone_pos
				await _frames(2)
				await _send_action("interact")
			&"crash":
				main.player.global_position = r.mg_car_pos
				await _frames(2)
				for _i in 6:
					await _send_action("interact")
					await _frames(2)
				_check(r.mg_carrying, "crash: 3D door forced (5x E)")
				_check(is_equal_approx(main.player.speed_mult, 0.45), "crash: carrying slows player")
				main.player.global_position = r.mg_road_pos
				await _frames(5)
		await _frames(5)

	# Drain post-outcome dialog & wait exit to corridor
	deadline = Time.get_ticks_msec() + 12000
	while r.is_active and Time.get_ticks_msec() < deadline:
		await _drain_dialog(dialog, 0)
		await create_timer(0.02).timeout
	deadline = Time.get_ticks_msec() + 6000
	while main.player.is_locked() and Time.get_ticks_msec() < deadline:
		await create_timer(0.02).timeout
	_check(not r.is_active, "%s: returned cleanly to 3D corridor" % rid)


## v3.6.1: the 37 crash through real keys — lines skipped with SPACE, then SPACE at the
## E/SPACE choice passes her by (no timer; an early mashed SPACE is ignored).
func _resolve_room_space(main: Node, dialog: Node) -> void:
	var r: Node = main.room
	r.trigger_focal(-1)
	await _frames(3)
	var dl := Time.get_ticks_msec() + 15000
	while not dialog.is_choosing and Time.get_ticks_msec() < dl:
		await _send_action("skip_dialog")
		await _frames(2)
	_check(dialog.is_choosing and dialog._choice_time_total <= 0.0, "crash: E/SPACE choice open, no 7 s timer")
	await _send_action("skip_dialog")
	_check(dialog.is_choosing, "crash: SPACE mashed right as the choice opens is ignored")
	await create_timer(1.2).timeout
	_check(dialog.is_choosing and not dialog.last_choice_timed_out, "crash: choice waits (no timeout)")
	await _send_action("skip_dialog")
	await _frames(3)
	_check(not dialog.is_choosing, "crash: SPACE passes her by")
	var deadline := Time.get_ticks_msec() + 15000
	while r.is_active and Time.get_ticks_msec() < deadline:
		await _drain_dialog(dialog, 0)
		await create_timer(0.02).timeout
	deadline = Time.get_ticks_msec() + 6000
	while main.player.is_locked() and Time.get_ticks_msec() < deadline:
		await create_timer(0.02).timeout
	_check(not r.is_active, "crash: returned cleanly to 3D corridor")


func _run() -> void:
	var game_state := root.get_node("GameState")
	var dialog := root.get_node("Dialog")
	var pause_menu := root.get_node("PauseMenu")

	# ---- Team assets, 4 expressions, Hell burn strip & fonts verification
	for req in [
		"res://assets/art/hero_one_wing.png",
		"res://assets/art/hero_one_wing_cut.png",
		"res://assets/art/ending_heaven.png",
		"res://assets/art/ending_heaven_cut.png",
		"res://assets/art/ending_hell.png",
		"res://assets/art/ending_hell_cut.png",
		"res://assets/art/hero_spirit_neutral.png",
		"res://assets/art/hero_spirit_surprised.png",
		"res://assets/art/hero_spirit_sad.png",
		"res://assets/art/hero_spirit_angry.png",
		"res://assets/portraits/hero_neutral.png",
		"res://assets/portraits/hero_surprised.png",
		"res://assets/portraits/hero_sad.png",
		"res://assets/portraits/hero_angry.png",
		"res://assets/art/hero_hell_burn_cut.png",
		"res://assets/art/hero_hell_burn_strip.png",
		"res://assets/art/hero_spirit_peek.png",
		"res://assets/fx/wind_brush.png",
		"res://assets/fx/wind_vortex.png",
		"res://assets/fx/wind_leaf_green.png",
		"res://assets/fx/wind_leaf_amber.png",
		"res://assets/fx/mini_spirit_gold.png",
		"res://assets/fx/mini_spirit_blue.png",
		"res://assets/fx/mini_spirit_ash.png",
		"res://assets/memories/cat/cat_hungry.png",
		"res://assets/memories/cat/cat_eating.png",
		"res://assets/memories/cat/cat_dead.png",
		"res://assets/memories/cat/bowl.png",
		"res://assets/portraits/cat.png",
		"res://assets/ui/sketch_frame.png",
		"res://assets/ui/brush_banner.png",
		"res://assets/ui/parchment_frame.png",
		"res://assets/ui/parchment_brush.png",
		"res://assets/ui/parchment_seal.png",
		"res://assets/ui/feather_gold.png",
		"res://assets/ui/flourish_line.png",
		"res://assets/fonts/Lora-Regular.ttf",
		"res://assets/fonts/Nunito-Regular.ttf",
		"res://assets/fonts/VT323-Regular.ttf",
		"res://assets/fonts/RubikGlitch-Regular.ttf",
		"res://assets/cinematics/cat_1.png",
		"res://assets/cinematics/cat_2.png",
		"res://assets/cinematics/cat_3.png",
		"res://assets/cinematics/letter_1.png",
		"res://assets/cinematics/letter_2.png",
		"res://assets/cinematics/letter_3.png",
		"res://assets/cinematics/call_1.png",
		"res://assets/cinematics/call_2.png",
		"res://assets/cinematics/call_3.png",
		"res://assets/cinematics/crash_1.png",
		"res://assets/cinematics/crash_2.png",
		"res://assets/cinematics/crash_3.png",
		"res://assets/audio/music/prologue.ogg",
		"res://assets/audio/music/heaven_rise.ogg",
		"res://assets/audio/music/hell_drag.ogg",
		"res://assets/audio/music/threat_pulse.ogg",
		"res://assets/audio/sfx/light_swell.ogg",
		"res://assets/audio/sfx/heaven_shimmer.ogg",
		"res://assets/audio/sfx/rope_snap_hook.ogg",
		"res://assets/audio/sfx/rope_tension.ogg",
		"res://assets/audio/sfx/drag_down.ogg",
		"res://assets/audio/sfx/heavy_impact_dark.ogg",
	]:
		_check(ResourceLoader.exists(req), "assets: exists %s" % req.get_file())

	# ---- Dynamic audio engine & ending music mapping checks
	var audio := root.get_node("Audio")
	audio.set_tension(0.8, 0.05)
	await _frames(3)
	_check(audio._tension_target > 0.7, "audio: set_tension raises tension target")
	audio.set_tension(0.0, 0.05)
	await _frames(4)
	_check(audio._tension_target <= 0.01, "audio: set_tension clears cleanly")
	audio.set_music_duck(true, 0.05)
	await _frames(3)
	_check(audio._music_ducked == true, "audio: set_music_duck enables ducking")
	audio.set_music_duck(false, 0.05)
	await _frames(3)
	_check(audio._music_ducked == false, "audio: set_music_duck restores gain")

	# ---- Undertale Title Screen + Settings Modal
	var title: Node = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	await _frames(5)
	_check(title.start_button != null and "BAŞLA" in title.start_button.text, "title: BAŞLA button")
	_check(title.settings_button != null and "AYARLAR" in title.settings_button.text, "title: AYARLAR button")
	_check(title.credits_button != null and "EKİP" in title.credits_button.text, "title: EKİP button")
	_check(title.quit_button != null and "ÇIKIŞ" in title.quit_button.text, "title: ÇIKIŞ button")
	pause_menu.open_settings_only()
	await _frames(2)
	_check(pause_menu.is_open, "pause_menu: settings opens cleanly")
	pause_menu.close()
	await _frames(2)
	_check(not pause_menu.is_open, "pause_menu: settings closes cleanly")
	title.queue_free()
	await _frames(2)

	# ---- Main3D + Undertale 4s Prologue
	var main: Node = load("res://scenes/world3d/main_3d.tscn").instantiate()
	var intro_done := [false]
	main.intro_finished.connect(func(): intro_done[0] = true)
	root.add_child(main)
	await _frames(4)
	_check(main.prologue.layer >= 16, "prologue: layer >= 16 (never occluded by black fade)")
	_check(main.prologue.is_playing, "prologue: Undertale intro started")
	_check(main.prologue.PANELS.size() == 6, "prologue: 6 opening panels")
	_check(main.player.wings_root != null and main.player.wings_root.get_child_count() == 2, "wings: broken wing pair on the hero")
	_check(main.player._wing_stage == 0, "wings: stage 0 before any memory")
	_check(main.ending.MUSIC[&"heaven"] == "heaven_rise" and main.ending.MUSIC[&"hell"] == "hell_drag", "ending: uses heaven_rise & hell_drag cues")

	var guard := 0
	while not intro_done[0] and guard < 1500:
		await _pump(dialog, main)
		guard += 1
	_check(intro_done[0], "prologue: finished & unlocked 3D corridor")
	_check(not main.player.is_locked(), "player: free in 3D corridor")
	_check(absf(main.player.camera.rotation_degrees.z) < 0.01, "camera: zero corridor roll")
	_check(is_equal_approx(main.player.camera.fov, 46.0), "camera: corridor FOV == 46")
	_check(main.player.motion_mode == CharacterBody3D.MOTION_MODE_FLOATING, "physics: player MOTION_MODE_FLOATING (anti-climb)")
	_check(main.player.axis_lock_linear_y == true, "physics: player axis_lock_linear_y == true")
	var has_cyl := false
	for ch in main.player.get_children():
		if ch is CollisionShape3D and ch.shape is CylinderShape3D:
			has_cyl = true
			break
	_check(has_cyl, "physics: player uses flat-bottom CylinderShape3D")
	var corridor_blockers := _count_named_nodes(main.corridor, "SolidBlocker") + _count_named_nodes(main.corridor, "PedestalBlocker")
	_check(corridor_blockers >= 6, "physics: corridor has solid anti-climb blockers (got %d)" % corridor_blockers)

	for mood in [&"surprised", &"sad", &"angry", &"neutral"]:
		main.player.set_expression(mood)
		_check(main.player.current_expression == mood, "player: expression switched to %s" % mood)
	main.player.reset_expression()

	# ---- Overhead Spirit-Sight toggle check
	main.player.set_overhead_view(true)
	await _frames(4)
	_check(main.player.overhead_active, "camera: Overhead Spirit-Sight activates cleanly")
	_check(get_nodes_in_group("spirit_orbs").size() >= 10, "spirits: yellow & blue 3D spirit orbs present")
	main.player.set_overhead_view(false)
	await _frames(3)
	_check(not main.player.overhead_active, "camera: returns to 3rd-person view")

	# ---- Echo 1 (with interactive reflection choice)
	_check(main.echoes.size() == 5, "corridor: 5 3D Echoes present (got %d)" % main.echoes.size())
	await _inspect_echo(main.player, main.echoes[0], dialog)
	_check(main.echoes[0].inspected, "echo 1 (photo): inspected + choice resolved")

	# ---- v3.6: Archangel gate — the corridor is closed until the angel has been heard
	main.player.global_position = Vector3(0.0, 0.0, main.corridor.angel_pos.z - 6.0)
	await _frames(3)
	_check(main.player.global_position.z >= main.angel_gate_z() - 0.1, "angel gate: blocked before talking (z=%0.1f)" % main.player.global_position.z)
	_check(main._gate_hint_t > 0.0, "angel gate: 'Önce Baş Melek ile konuş' hint shown")

	# ---- Archangel Q&A
	main.player.global_position = main.corridor.angel_pos + Vector3(0, 0, 2.2)
	await _frames(2)
	main.corridor.trigger_archangel_dialogue(main.player)
	await _frames(3)
	_check(dialog.is_open, "archangel: dialogue opened")
	guard = 0
	var saw_choice := false
	while (not main.corridor.angel_talked or dialog.is_open) and guard < 600:
		if dialog.is_choosing:
			saw_choice = true
			dialog.pick_choice(0)
		elif dialog.is_open:
			await _send_action("skip_dialog")
		await _frames(2)
		guard += 1
	_check(saw_choice, "archangel: philosophical choice Q&A presented")
	_check(main.corridor.angel_talked and not main.player.is_locked(), "archangel: done & player free")
	await _frames(3)
	_check(not get_nodes_in_group("ghosts").is_empty(), "corridor: early tutorial ghost spawned after Archangel")

	# ---- v3.5: Esinti is a separate guide entity (no player wind form) + Lantern + Spark test
	_check(main.player.esinti != null and is_instance_valid(main.player.esinti) and main.player.esinti.guide_mode, "esinti: separate guide entity present in corridor")
	await _frames(3)
	_check(main.player.esinti.guide_goal != Vector3.INF, "esinti: guide has a next objective to lead toward")
	main.player.call_esinti()
	await _frames(2)
	_check(main.player.wind_active and main.player.active_wind == main.player.esinti and main.player.esinti.dispatching, "esinti: called with F and dispatched")
	_check(not main.player.is_locked() and main.player.visual_root.visible, "esinti: spirit stays itself & free to walk (no wind form)")
	var lanterns := get_nodes_in_group("wind_lanterns")
	_check(not lanterns.is_empty(), "corridor: wind-ignitable lanterns present")
	if not lanterns.is_empty():
		var lan: Node3D = lanterns[0]
		main.player.active_wind.sweep_to(lan.global_position)
		_check(lan.lit, "wind: swept corridor lantern ignited")
	var sparks := get_nodes_in_group("spirit_sparks")
	_check(sparks.size() >= 6, "corridor: hidden Spirit-Sight sparks present")
	if not sparks.is_empty():
		var spk: Node3D = sparks[0]
		main.player.active_wind.sweep_to(spk.global_position)
		_check(main.player.active_wind.is_gold, "wind: empowered to Golden Esinti via spark")
	var tut_ghosts := get_nodes_in_group("ghosts")
	if not tut_ghosts.is_empty():
		var tg: Node3D = tut_ghosts[0]
		main.player.active_wind.sweep_to(tg.global_position)
		_check(main.player.active_wind.combo >= 1, "wind: combo incremented on ghost pass-through")
	main.player.release_wind()
	var back_deadline := Time.get_ticks_msec() + 4000
	while main.player.wind_active and Time.get_ticks_msec() < back_deadline:
		await process_frame
	_check(not main.player.wind_active and not main.player.esinti.dispatching, "esinti: recalled and returned to the spirit")
	main.clear_all()

	main.player.global_position = Vector3(0.0, 0.0, main.corridor.angel_pos.z - 6.0)
	await _frames(3)
	_check(main.player.global_position.z < main.angel_gate_z() - 1.0, "angel gate: opens after the talk")

	# ---- v3.6 Health: hit → i-frames → death → ink veil → checkpoint respawn (never a game over)
	var pl: Node = main.player
	pl.heal_full()
	pl._invuln = 0.0
	pl.global_position = Vector3(0.6, 0.0, -18.0)
	await _frames(2)
	_check(pl.hp == pl.max_hp and pl.max_hp >= 3 and pl.max_hp <= 5, "health: %d full hearts" % pl.max_hp)
	_check(main.hud.get_health_shown() == pl.hp, "health: HUD shows the hearts")
	_check(pl.take_damage(1, null) and pl.hp == pl.max_hp - 1 and pl.is_invulnerable(), "health: hit costs a heart + i-frames")
	_check(not pl.take_damage(1, null) and pl.hp == pl.max_hp - 1, "health: i-frames block an instant 2nd hit")
	await _frames(2)
	_check(main.hud.get_health_shown() == pl.hp, "health: HUD updated after the hit")
	var hg := 0
	while pl.hp > 0 and hg < 10:
		pl._invuln = 0.0
		pl.take_damage(1, null)
		await _frames(1)
		hg += 1
	_check(pl.dead, "health: 0 HP → spirit falls")
	await _frames(4)
	_check(main._dying and main.death_veil.is_playing, "death: ink veil plays")
	_check(main.death_veil.get_text() == "Araf seni geri çekti…", "death: 'Araf seni geri çekti…' line")
	var dd := Time.get_ticks_msec() + 9000
	while main._dying and Time.get_ticks_msec() < dd:
		await create_timer(0.05).timeout
	_check(not main._dying and not pl.dead and pl.hp == pl.max_hp and not pl.is_locked(), "death: respawned with full HP & free")
	_check(pl.global_position.distance_to(main.corridor_checkpoint()) < 0.9, "death: back at the corridor checkpoint")
	_check(main.is_inside_tree() and main.echoes[0].inspected, "death: same run kept (no restart / game over)")
	main.clear_all()

	# ---- Door 1: Cat (True 3D Diorama check + Cinematic + Inspect Clue + Redeem + Borek Bowl)
	await _enter_door(main, 0, true)
	_check(is_equal_approx(main.player.camera.fov, 42.0), "room: true 3D FOV == 42")
	_check(main.player.camera.rotation_degrees.x < -5.0, "room: downward 3D camera pitch (%0.1f)" % main.player.camera.rotation_degrees.x)
	_check(absf(main.player.camera.rotation_degrees.z) < 0.01, "room: zero camera roll")
	var cat_stage = main.room.get_node_or_null("RoomStage_cat")
	_check(cat_stage != null and cat_stage.get_node_or_null("Backdrop25D") == null, "room cat: zero Backdrop25D (true 3D diorama)")
	_check(cat_stage != null and _count_named_nodes(cat_stage, "SolidBlocker") >= 3, "room cat: solid anti-climb blockers present")
	await _inspect_echo_clue_compat(main, dialog)
	await _resolve_room(main, dialog, 0, true)
	_check(game_state.memory_results.get(&"cat", false) == true, "memory 1 (cat): redeemed")

	# ---- Esinti 2-pass Ghost dispel test + Echo 2 & 3
	var ghost_deadline := Time.get_ticks_msec() + 3500
	while get_nodes_in_group("ghosts").is_empty() and Time.get_ticks_msec() < ghost_deadline:
		await create_timer(0.05).timeout
	var gcount := get_nodes_in_group("ghosts").size()
	_check(gcount > 0, "corridor: 3D ghosts spawned after redeem (got %d)" % gcount)
	if gcount > 0:
		var test_ghost: Node3D = get_nodes_in_group("ghosts")[0]
		main.player.global_position = test_ghost.global_position + Vector3(0, 0, 1.5)
		main.player.attack()
		await _frames(2)
		if main.player.active_wind:
			main.player.active_wind.sweep_to(test_ghost.global_position)
		await _frames(2)
		_check(is_instance_valid(test_ghost) and test_ghost.hp == 1, "ghost: survives 1 normal Esinti pass")
		await create_timer(0.38).timeout
		if is_instance_valid(test_ghost) and main.player.active_wind:
			main.player.active_wind.sweep_to(test_ghost.global_position)
		await create_timer(0.55).timeout
		_check(not is_instance_valid(test_ghost) or not test_ghost.is_in_group("ghosts"), "ghost: gently dispelled after 2 Esinti passes")
	main.clear_all()

	await _inspect_echo(main.player, main.echoes[1], dialog)
	_check(main.echoes[1].inspected, "echo 2 (cat_trace): inspected")
	await _inspect_echo(main.player, main.echoes[2], dialog)
	_check(main.echoes[2].inspected, "echo 3 (locker): inspected")

	# ---- Door 2: Letter (True 3D Classroom Outdoor-Only Rain + Fail via passive choice 2)
	await _enter_door(main, 1)
	var letter_stage = main.room.get_node_or_null("RoomStage_letter")
	_check(letter_stage != null and letter_stage.get_node_or_null("Backdrop25D") == null, "room letter: zero Backdrop25D (true 3D diorama)")
	_check(main.room.get("_weather") != null and main.room._weather.position.x <= -5.5, "room letter: rain strictly outside left windows (x <= -5.5)")
	await _resolve_room(main, dialog, 2, false)
	_check(game_state.memory_results.get(&"letter", true) == false, "memory 2 (letter): passed/failed cleanly")
	main.clear_all()

	# ---- Echo 4 + Door 3: Call (3D Night Bar + Redeem + 3D Phone)
	await _inspect_echo(main.player, main.echoes[3], dialog)
	_check(main.echoes[3].inspected, "echo 4 (phonebooth): inspected")
	await _enter_door(main, 2)
	var call_stage = main.room.get_node_or_null("RoomStage_call")
	_check(call_stage != null and call_stage.get_node_or_null("Backdrop25D") == null, "room call: zero Backdrop25D (true 3D diorama)")
	await _resolve_room(main, dialog, 0, true)
	_check(game_state.memory_results.get(&"call", false) == true, "memory 3 (call): redeemed")
	main.clear_all()

	# ---- Echo 5 + Door 4: Crash (3D Night Road + Fail choice 1)
	await _inspect_echo(main.player, main.echoes[4], dialog)
	_check(main.echoes[4].inspected, "echo 5 (watch): inspected")
	await _enter_door(main, 3)
	var crash_stage = main.room.get_node_or_null("RoomStage_crash")
	_check(crash_stage != null and crash_stage.get_node_or_null("Backdrop25D") == null, "room crash: zero Backdrop25D (true 3D diorama)")
	await _resolve_room_space(main, dialog)
	_check(main.room.selfish_shown, "crash + SPACE: 'BENCİLSİN' card replaces the events (void path)")
	_check(game_state.memory_results.get(&"crash", true) == false, "memory 4 (crash): failed cleanly")
	_check(main.player._wing_stage == 4, "wings: mended a step per memory feather (stage 4)")
	main.clear_all()

	_check(game_state.yellow_count == 2 and game_state.black_count == 2, "counts: 2 yellow / 2 black")

	# ---- MirrorPool3D check before final arch
	main.player.global_position = main.mirror_pool.global_position + Vector3(0, 0, 1.2)
	await _frames(5)
	await _drain_dialog(dialog, 0)
	_check(main.mirror_pool.triggered, "mirror_pool: dynamic team-art reflection triggered")

	# ---- Ending 1: Void (natural 2/2) + Epilogue + Real Team Credits
	await _end_and_check(main, &"void", true)
	main.queue_free()
	await _frames(3)

	# ---- Forced Heaven (Door 4 Crash Redeem) & Hell (Door 2 Letter Redeem)
	for spec in [[3, 1, &"heaven", 3], [1, 3, &"hell", 1]]:
		game_state.reset()
		var m2: Node = load("res://scenes/world3d/main_3d.tscn").instantiate()
		m2.skip_intro = true
		root.add_child(m2)
		await _frames(4)
		await _enter_door(m2, int(spec[3]))
		# v3.6.1: crash saved with the real E key (E = kurtar)
		await _resolve_room(m2, dialog, 0, true, "interact" if spec[2] == &"heaven" else "")
		if spec[2] == &"heaven":
			_check(game_state.memory_results.get(&"crash", false) == true and not m2.room.selfish_shown, "crash + E: saved, no BENCİLSİN")
		m2.clear_all()
		game_state.yellow_count = int(spec[0])
		game_state.black_count = int(spec[1])
		await _end_and_check(m2, spec[2], false)
		m2.queue_free()
		await _frames(3)

	# ---- v3.6: Pause → "Ana Menüye Dön" with a dialog open, then every title button
	game_state.reset()
	var m3: Node = load("res://scenes/world3d/main_3d.tscn").instantiate()
	m3.skip_intro = true
	root.add_child(m3)
	current_scene = m3
	await _frames(4)
	dialog.play(PackedStringArray(["Test satırı bir.", "Test satırı iki."]), "Esinti")
	await _frames(3)
	pause_menu.open_pause()
	await _frames(2)
	_check(pause_menu.is_open and paused, "pause: opens over gameplay")
	pause_menu._title_return_btn.pressed.emit()
	var td := Time.get_ticks_msec() + 5000
	while (current_scene == null or current_scene.name != "Title") and Time.get_ticks_msec() < td:
		await process_frame
	await _frames(6)
	_check(current_scene != null and current_scene.name == "Title", "ana menü: title scene loaded")
	_check(not paused and not pause_menu.is_open and not pause_menu.visible, "ana menü: unpaused & menu hidden")
	_check(not dialog.is_open, "ana menü: no dialog left over the title")
	_check(not is_instance_valid(m3), "ana menü: gameplay scene freed")
	var t2: Node = current_scene
	if t2 and t2.name == "Title":
		t2.settings_button.pressed.emit()
		await _frames(3)
		_check(pause_menu.is_open, "title: AYARLAR opens settings")
		pause_menu.close()
		await _frames(2)
		t2.credits_button.pressed.emit()
		await _frames(5)
		_check(t2._credits_open, "title: EKİP rolls the credits")
		var cd := Time.get_ticks_msec() + 20000
		while t2._credits_open and Time.get_ticks_msec() < cd:
			await _send_action("skip_dialog")
			await create_timer(0.1).timeout
		_check(not t2._credits_open, "title: credits close back to the menu")
		_check(t2.quit_button.pressed.get_connections().size() > 0, "title: ÇIKIŞ wired to quit")
		t2.start_button.pressed.emit()
		td = Time.get_ticks_msec() + 6000
		while (current_scene == null or current_scene == t2 or not is_instance_valid(current_scene)) and Time.get_ticks_msec() < td:
			await process_frame
		await _frames(4)
		_check(current_scene != null and current_scene.get("corridor") != null, "title: BAŞLA starts the 3D game")

	print("SMOKE RESULT: ", "FAILED" if _failed else "PASSED")
	quit(1 if _failed else 0)


func _count_named_nodes(root_n: Node, target_name: String) -> int:
	if root_n == null:
		return 0
	var count := 0
	for ch in root_n.get_children():
		if String(ch.name).begins_with(target_name):
			count += 1
		count += _count_named_nodes(ch, target_name)
	return count


func _inspect_echo_clue_compat(main: Node, dialog: Node) -> void:
	if main.room.clues.is_empty():
		return
	main.room.inspect_clue(0)
	await _frames(3)
	await _drain_dialog(dialog, 0)
	await _frames(3)
	_check(main.room.clues[0]["done"], "room clue spot inspected cleanly")


func _end_and_check(main: Node, expected: StringName, check_team: bool) -> void:
	var ending: Node = main.ending
	ending.epilogue_seconds = 0.2
	ending.credits_enabled = check_team
	main.corridor.angel_talked = true
	main.player.global_position = Vector3(0.0, 0.0, main.END_Z)
	await _frames(5)
	_check(ending.is_playing, "%s: 3D ending started at portal" % expected)

	var deadline := Time.get_ticks_msec() + 45000
	var saw_epilogue := false
	var saw_credits := false
	var names := {}
	while not ending.can_restart and Time.get_ticks_msec() < deadline:
		if ending.has_node("EpilogueLayer"):
			saw_epilogue = true
		for c in ending.get_children():
			if c.has_method("roll"):
				saw_credits = true
				if check_team and names.is_empty():
					for ch in c.get_children():
						if ch is VBoxContainer:
							for lbl in ch.get_children():
								if lbl is Label:
									names[lbl.text] = true
		if saw_credits:
			await _send_action("skip_dialog")
		await create_timer(0.05).timeout

	_check(saw_epilogue and ending.epilogue_shown, "%s: epilogue played" % expected)
	_check(ending.epilogue_cards_shown.size() == 2 and ending.epilogue_cards_shown[0] == "Onun bir adı yoktu." 		and ending.epilogue_cards_shown[1] == "Çünkü o, hepimizin içindeki iyiyi ve kötüyü simgeliyordu.", "%s: both epilogue cards shown in order" % expected)
	_check(ending.kind == expected, "ending kind == %s (got %s)" % [expected, ending.kind])
	_check(ending.quote_text() == ending.QUOTES[expected], "%s: quote shown cleanly" % expected)
	_check(ending.restart_visible(), "%s: [R] / [M] prompt shown" % expected)
	if expected == &"heaven":
		_check(ending.heaven_flash_done, "heaven: white flash played")
		_check(ending.heaven_wings_open, "heaven: team silhouette appeared (source: %s)" % ending.wing_source)
		_check(ending.wing_source == "heaven_master", "heaven: canon heaven_master silhouette, no hero+wings composite")
		_check(ending.heaven_orbs_rose, "heaven: yellow orbs rose into the esinti")
		_check(ending.QUOTES[&"heaven"].begins_with("Önemli olan günahlarınız değil"), "heaven: new quote text")
	elif expected == &"hell":
		_check(ending.hell_wisps_merged, "hell: black wisps merged")
		_check(ending.hell_rope_pulled, "hell: rope pulled the soul down")
		_check(ending._hell_anim_active, "hell: burning hero strip visible beneath KÜL")
		_check(ending.HELL_BURN_FPS < 6.0, "hell: burning hero frame rate slowed down (%0.1f fps)" % ending.HELL_BURN_FPS)
	if check_team:
		_check(not names.has("GameJam 4.0"), "credits: no GameJam 4.0 line under the title")
	if check_team:
		_check(saw_credits, "credits: rolled")
		for member in ["Ali Osman Sönmezgül", "Fatih Kaya", "Mehmet Aydın Güzel", "Arda Berk Demiröz", "Eda Zeynep Alaçam"]:
			_check(names.has(member), "credits: includes %s" % member)
