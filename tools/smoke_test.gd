extends SceneTree
## Headless smoke test for Esinti v2.0:
##   - Zero placeholder / AI-slop asset check
##   - Title screen (Start / Settings / Credits / Quit) + PauseMenu settings modal
##   - Literary Prologue + IntroEyes + Echo 1 (photo)
##   - Archangel dialogue + 2-question philosophical Q&A via Dialog.ask_choice
##   - Door 1 (cat): E opens door -> room spot inspect -> focal point -> early E -> milk bowl
##   - Echo 2 (reactive cat trace) + Echo 3 (locker) + peaceful 2-pulse ghost dispel
##   - Door 2 (letter): Space grace (1.2s) -> Space after grace -> fail
##   - Echo 4 (phonebooth)
##   - Door 3 (call): E during choice -> crowd/phone minigame
##   - Echo 5 (watch)
##   - Door 4 (crash): timeout -> fail (BENCİLSİN)
##   - MirrorPool reflection trigger
##   - Void ending + epilogue + real 5-person team credits (OSMAN, FATİH, AYDIN, ARDA, EDA)
##   - Forced Heaven (crash redeem + wings_open) & Hell (letter redeem + 6 fragments)

var _failed := false
var _memory_idle_state := 0
var _memory_done_state := 6


func _initialize() -> void:
	Engine.time_scale = 5.0
	_run.call_deferred()


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok   ", msg)
	else:
		print("  FAIL ", msg)
		_failed = true


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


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


func _drain_dialog(dialog: Node) -> void:
	var guard := 0
	while dialog.is_open and guard < 220:
		if dialog.is_choosing:
			dialog.pick_choice(0)
		else:
			await _send_action("skip_dialog")
		await _frames(1)
		guard += 1


func _to_dialog(dialog: Node) -> void:
	var guard := 0
	while not dialog.is_open and guard < 1200:
		await _frames(2)
		guard += 1


func _finish_memory(dialog: Node, player: Node, mem: Node) -> void:
	var guard := 0
	while (dialog.is_open or player.is_locked() or mem.state != _memory_done_state) and guard < 4000:
		await _pump(dialog)
		guard += 1


func _to_minigame(dialog: Node, mem: Node) -> Node:
	var guard := 0
	while mem.active_minigame == null and guard < 600:
		await _pump(dialog)
		guard += 1
	await _frames(3)
	return mem.active_minigame


func _wait_minigame_end(mem: Node) -> void:
	var guard := 0
	while mem.active_minigame != null and guard < 1200:
		await process_frame
		guard += 1


func _vanish_ghosts() -> void:
	for g in get_nodes_in_group("ghosts"):
		g.vanish()
	await _frames(35)


func _tp(player: Node2D, pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	await _frames(2)


func _inspect_echo(player: Node2D, echo: Node2D, dialog: Node) -> void:
	echo.interact_now(player)
	await _frames(3)
	await _drain_dialog(dialog)
	var guard := 0
	while (not echo.inspected or player.is_locked()) and guard < 600:
		await _drain_dialog(dialog)
		await _frames(2)
		guard += 1


func _open_door_and_focus(player: Node2D, mem: Node2D, inspect_first: bool = false) -> void:
	await _tp(player, Vector2(mem.global_position.x - 40.0, 70))
	await _frames(3)
	mem.open_door(player)
	var guard := 0
	while mem.state != mem.State.EXPLORE and guard < 900:
		await _frames(2)
		guard += 1
	_check(mem.state == mem.State.EXPLORE, "%s: entered playable room" % mem.data.id)
	if inspect_first and not mem.inspect_spots.is_empty():
		var spot: Dictionary = mem.inspect_spots[0]
		await _tp(player, mem.global_position + spot["pos"])
		await _send_action("interact")
		await _frames(3)
		await _drain_dialog(root.get_node("Dialog"))
		await _frames(3)
		_check(spot["done"], "%s: room inspect spot works" % mem.data.id)
	mem.trigger_focal_point()
	await _frames(4)


# ------------------------------------------------------------------ mini game drivers
func _play_cat(player: Node2D, mg: Node) -> void:
	var guard := 0
	while is_instance_valid(mg) and not mg.has_bowl and guard < 10:
		await _tp(player, mg.to_global(mg.spots[mg.bowl_index]))
		await _send_action("interact")
		guard += 1
	_check(is_instance_valid(mg) and mg.has_bowl, "cat: milk bowl found")
	guard = 0
	while is_instance_valid(mg) and not mg.finished and guard < 10:
		await _tp(player, mg.to_global(mg.cat_pos))
		await _send_action("interact")
		await _frames(5)
		guard += 1


func _play_letter(player: Node2D, mg: Node) -> void:
	await _frames(20)
	var guard := 0
	while is_instance_valid(mg) and not mg.pieces.is_empty() and guard < 400:
		var p: Node2D = mg.pieces[0]
		if not is_instance_valid(p):
			await _frames(2)
			guard += 1
			continue
		await _tp(player, p.global_position)
		guard += 1
	_check(is_instance_valid(mg) and mg.collected == 6, "letter: 6 pieces collected (got %d)" % (mg.collected if is_instance_valid(mg) else -1))


func _play_call(player: Node2D, mg: Node) -> void:
	var guard := 0
	while is_instance_valid(mg) and not mg.finished and guard < 30:
		await _tp(player, mg.to_global(mg.phone_pos))
		await _send_action("interact")
		await _frames(3)
		guard += 1
	_check(is_instance_valid(mg) and mg.finished, "call: phone answered")


func _play_crash(player: Node2D, mg: Node) -> void:
	await _tp(player, mg.to_global(mg.car_pos))
	var guard := 0
	while is_instance_valid(mg) and mg.phase == mg.Phase.FORCE and guard < 80:
		player.global_position = mg.to_global(mg.car_pos)
		await _send_action("interact")
		guard += 1
	_check(is_instance_valid(mg) and mg.phase == mg.Phase.CARRY, "crash: door forced (E spam)")
	_check(is_equal_approx(player.speed_mult, 0.45), "crash: carrying slows you")
	guard = 0
	while is_instance_valid(mg) and not mg.finished and guard < 300:
		player.global_position = mg.to_global(mg.road_pos)
		await _frames(2)
		guard += 1
	_check(is_instance_valid(mg) and mg.finished, "crash: wife carried to the roadside")


func _drive_minigame(player: Node2D, mg: Node, id: StringName) -> void:
	_check(mg != null, "%s: mini game started" % id)
	if mg == null:
		return
	_check(not player.is_locked(), "%s: player free during mini game" % id)
	match id:
		&"cat":
			await _play_cat(player, mg)
		&"letter":
			await _play_letter(player, mg)
		&"call":
			await _play_call(player, mg)
		&"crash":
			await _play_crash(player, mg)


# ------------------------------------------------------------------ run
func _run() -> void:
	var memory_script: GDScript = load("res://scripts/memory/memory.gd")
	_memory_idle_state = memory_script.State.IDLE
	_memory_done_state = memory_script.State.DONE

	var game_state := root.get_node("GameState")
	var dialog := root.get_node("Dialog")
	var pause_menu := root.get_node("PauseMenu")

	# ---- zero placeholder asset check
	_check(not DirAccess.dir_exists_absolute("res://assets/panels"), "assets: panels placeholder folder removed")
	for old_ui in ["title_bg.png", "logo.png", "dialog_box.png"]:
		_check(not FileAccess.file_exists("res://assets/ui/" + old_ui), "assets: old ui/%s removed" % old_ui)
	for req in [
		"res://assets/fonts/Lora-Regular.ttf",
		"res://assets/fonts/Nunito-Regular.ttf",
		"res://assets/npc/archangel_portrait.png",
		"res://assets/portraits/hero.png",
		"res://assets/portraits/child.png",
		"res://assets/portraits/cat.png",
		"res://assets/portraits/girl.png",
		"res://assets/portraits/wife.png",
		"res://assets/player/hero_attack.png",
		"res://assets/player/wings_open.png",
		"res://assets/env/door_cat.png",
		"res://assets/env/door_letter.png",
		"res://assets/env/door_call.png",
		"res://assets/env/door_crash.png",
		"res://assets/env/echo_photo.png",
		"res://assets/env/echo_locker.png",
		"res://assets/env/echo_phonebooth.png",
		"res://assets/env/echo_watch.png",
		"res://assets/env/void_fragments.png",
	]:
		_check(ResourceLoader.exists(req), "assets: exists %s" % req.get_file())

	# ---- title screen + settings modal
	var title: Node = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	await _frames(5)
	_check(title.start_button != null and "Yolculuğa Başla" in title.start_button.text, "title: Yolculuğa Başla button")
	_check(title.settings_button != null, "title: Ayarlar button")
	_check(title.credits_button != null, "title: Emeği Geçenler button")
	_check(title.quit_button != null and "Çıkış" in title.quit_button.text, "title: Çıkış button")
	pause_menu.open_settings_only()
	await _frames(2)
	_check(pause_menu.is_open, "pause_menu: settings opens cleanly")
	pause_menu.close()
	await _frames(2)
	_check(not pause_menu.is_open, "pause_menu: settings closes cleanly")
	title.queue_free()
	await _frames(2)

	# ---- main world + literary prologue
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("PathDressing").waves_enabled = false
	var intro_done := [false]
	main.intro_finished.connect(func(): intro_done[0] = true)
	root.add_child(main)
	var player: Node2D = main.get_node("Entities/Player")
	var timer: Node = main.get_node("HUD/MomentTimer")
	var spawner: Node = main.get_node("GhostSpawner")
	var mems := main.get_node("Memories").get_children()
	var echoes := main.get_node("CorridorEchoes").get_children()

	_check(main.get_node_or_null("HUD/FeatherHUD") != null, "hud: FeatherHUD present")
	_check(echoes.size() == 5, "corridor: 5 Echoes present (got %d)" % echoes.size())

	await _frames(6)
	_check(main.prologue.is_playing, "prologue: literary prologue started")
	var guard := 0
	while not intro_done[0] and guard < 4000:
		await _pump(dialog, main)
		guard += 1
	_check(intro_done[0], "prologue + intro eyes finished")
	_check(main.get_node("Breeze").visible, "breeze appeared after prologue")

	# ---- Echo 1 (photo)
	await _tp(player, echoes[0].global_position)
	await _inspect_echo(player, echoes[0], dialog)
	_check(echoes[0].inspected, "echo 1 (photo): inspected")

	# ---- Archangel Q&A
	var angel: Node2D = main.get_node("Entities/Archangel")
	await _tp(player, Vector2(angel.global_position.x - 220.0, 70))
	await _frames(4)
	_check(dialog.is_open, "archangel dialogue opened")
	guard = 0
	var saw_choice := false
	while (dialog.is_open or player.is_locked()) and guard < 500:
		if dialog.is_choosing:
			saw_choice = true
		await _pump(dialog)
		guard += 1
	_check(saw_choice, "archangel: philosophical Q&A choice presented")
	_check(not player.is_locked(), "archangel done, player free")

	# ---- Door 1 (cat): explore spot -> focal point -> early E -> milk bowl
	var m1: Node2D = mems[0]
	await _open_door_and_focus(player, m1, true)
	await _to_dialog(dialog)
	_check(dialog.is_open, "memory 1 dialogue opened")
	guard = 0
	while dialog.is_open and not timer.is_hint() and guard < 100:
		await _send_action("skip_dialog")
		guard += 1
	_check(timer.is_hint(), "memory 1: E hint shown during regret line")
	await _send_action("interact")
	await _frames(2)
	_check(game_state.memory_results.get(&"cat", false) == true, "memory 1 redeemed by early E")
	await _drive_minigame(player, await _to_minigame(dialog, m1), &"cat")
	await _wait_minigame_end(m1)
	await _finish_memory(dialog, player, m1)
	_check(is_nan(main._focus_x), "camera released after memory 1")

	guard = 0
	while spawner.alive_count() < 2 and guard < 600:
		await process_frame
		guard += 1
	_check(spawner.alive_count() == 2, "2 ghosts after redeem (got %d)" % spawner.alive_count())
	await _vanish_ghosts()

	# ---- Echo 2 (cat_trace) + Echo 3 (locker)
	for idx in [1, 2]:
		await _tp(player, echoes[idx].global_position)
		await _inspect_echo(player, echoes[idx], dialog)
		_check(echoes[idx].inspected, "echo %d (%s): inspected" % [idx + 1, echoes[idx].echo_id])

	# ---- Peaceful 2-pulse Esinti dispel
	await _tp(player, Vector2(m1.global_position.x + 1500.0, 70))
	var ghost: Node2D = load("res://scenes/actors/ghost.tscn").instantiate()
	ghost.target = player
	main.get_node("Entities").add_child(ghost)
	ghost.global_position = player.global_position + Vector2(90, 0)
	await _frames(3)
	player.attack()
	await _frames(20)
	_check(is_instance_valid(ghost) and not ghost.is_dispelled(), "ghost survives 1 Esinti pulse")
	if is_instance_valid(ghost):
		ghost.global_position = player.global_position + Vector2(90, 0)
	player.attack()
	await _frames(25)
	_check(not is_instance_valid(ghost) or ghost.is_dispelled(), "ghost gently dispelled after 2 pulses")
	await _vanish_ghosts()

	# ---- Door 2 (letter): Space grace (1.2s) -> Space after grace -> fail
	var m2: Node2D = mems[1]
	await _open_door_and_focus(player, m2, false)
	await _to_dialog(dialog)
	await _drain_dialog(dialog)
	await _frames(2)
	_check(timer.is_active, "memory 2 choice active")
	_check(timer.is_space_locked(), "memory 2: Space locked during grace")
	await _send_action("skip_dialog")
	_check(timer.is_active, "memory 2: Space during grace ignored")
	guard = 0
	while timer.is_space_locked() and guard < 600:
		await process_frame
		guard += 1
	_check(timer.is_active, "memory 2: still active after grace")
	await _send_action("skip_dialog")
	_check(not timer.is_active, "memory 2: Space after grace resolved")
	_check(game_state.memory_results.get(&"letter", true) == false, "memory 2 failed by Space")
	await _finish_memory(dialog, player, m2)
	_check(m2.active_minigame == null, "memory 2: no mini game on fail")

	# ---- Echo 4 (phonebooth)
	await _tp(player, echoes[3].global_position)
	await _inspect_echo(player, echoes[3], dialog)
	_check(echoes[3].inspected, "echo 4 (phonebooth): inspected")

	# ---- Door 3 (call): E redeem -> minigame
	var m3: Node2D = mems[2]
	await _open_door_and_focus(player, m3, false)
	await _to_dialog(dialog)
	await _drain_dialog(dialog)
	await _frames(2)
	_check(timer.is_active, "memory 3 choice active")
	await _send_action("interact")
	_check(game_state.memory_results.get(&"call", false) == true, "memory 3 redeemed by E")
	await _drive_minigame(player, await _to_minigame(dialog, m3), &"call")
	await _wait_minigame_end(m3)
	await _finish_memory(dialog, player, m3)
	await _vanish_ghosts()

	# ---- Echo 5 (watch)
	await _tp(player, echoes[4].global_position)
	await _inspect_echo(player, echoes[4], dialog)
	_check(echoes[4].inspected, "echo 5 (watch): inspected")

	# ---- Door 4 (crash): timeout -> fail
	var m4: Node2D = mems[3]
	await _open_door_and_focus(player, m4, false)
	await _to_dialog(dialog)
	await _drain_dialog(dialog)
	await _frames(2)
	_check(timer.is_active, "memory 4 choice active")
	guard = 0
	while timer.is_active and guard < 4000:
		await process_frame
		guard += 1
	_check(game_state.memory_results.get(&"crash", true) == false, "memory 4 failed by timeout")
	await _finish_memory(dialog, player, m4)

	_check(game_state.yellow_count == 2, "yellow_count == 2 (got %d)" % game_state.yellow_count)
	_check(game_state.black_count == 2, "black_count == 2 (got %d)" % game_state.black_count)
	_check(main.get_node("WispTrail").wisps.size() == 4, "4 wisps in trail")

	# ---- MirrorPool before EndTrigger
	await _tp(player, main.mirror_pool.global_position)
	await _frames(5)
	_check(main.mirror_pool.triggered, "mirror_pool triggered before ending")

	# ---- natural end: void + epilogue + real team credits
	await _end_and_check(main, &"void", true)
	main.queue_free()
	await _frames(2)

	# ---- forced counts: heaven (crash redeem) / hell (letter redeem)
	for forced in [[3, 1, &"heaven", 3], [1, 3, &"hell", 1]]:
		game_state.reset()
		var m: Node = load("res://scenes/main.tscn").instantiate()
		m.skip_intro = true
		m.get_node("PathDressing").waves_enabled = false
		root.add_child(m)
		await _frames(4)
		var p: Node2D = m.get_node("Entities/Player")
		var mem: Node2D = m.get_node("Memories").get_child(forced[3])
		var tm: Node = m.get_node("HUD/MomentTimer")
		await _open_door_and_focus(p, mem, false)
		await _to_dialog(dialog)
		await _drain_dialog(dialog)
		await _frames(2)
		await _send_action("interact")
		_check(game_state.memory_results.get(mem.data.id, false) == true, "%s redeemed" % mem.data.id)
		await _drive_minigame(p, await _to_minigame(dialog, mem), mem.data.id)
		await _wait_minigame_end(mem)
		await _finish_memory(dialog, p, mem)
		_check(not tm.is_active, "%s: timer closed" % mem.data.id)
		get_nodes_in_group("ghost_spawner")[0].clear_all()
		var trail: Node = m.get_node("WispTrail")
		for i in forced[0] - 1:
			trail.add_wisp(true, p.global_position)
		for i in forced[1]:
			trail.add_wisp(false, p.global_position)
		game_state.yellow_count = forced[0]
		game_state.black_count = forced[1]
		await _frames(8)
		await _end_and_check(m, forced[2], false)
		m.queue_free()
		await _frames(2)

	print("SMOKE RESULT: ", "FAILED" if _failed else "PASSED")
	quit(1 if _failed else 0)


func _end_and_check(main: Node, expected: StringName, check_team: bool) -> void:
	var ending: Node = main.get_node("Ending")
	ending.epilogue_seconds = 0.2
	var player: Node2D = main.get_node("Entities/Player")
	var start_y := player.global_position.y
	main.get_node("GhostSpawner").queue_ghosts(1)
	await _frames(5)
	player.global_position = Vector2(main.END_X, 70)
	await _frames(4)
	_check(ending.is_playing, "%s: ending started at path end" % expected)
	await _frames(40)
	_check(get_nodes_in_group("ghosts").size() == 0, "%s: ghosts cleared" % expected)

	var guard := 0
	var saw_epilogue := false
	var saw_credits := false
	var credits_names := {}
	while not ending.can_restart and guard < 4500:
		if ending.has_node("EpilogueLayer"):
			saw_epilogue = true
		for c in ending.get_children():
			if c.has_method("roll"):
				saw_credits = true
				if check_team and credits_names.is_empty():
					for child in c.get_children():
						if child is VBoxContainer:
							for lbl in child.get_children():
								if lbl is Label:
									credits_names[lbl.text] = true
		if saw_credits:
			await _send_action("skip_dialog")
		await _frames(3)
		guard += 1

	_check(saw_epilogue and ending.epilogue_shown, "%s: epilogue played" % expected)
	_check(not ending.has_node("EpilogueLayer"), "%s: epilogue layer cleaned up" % expected)
	_check(saw_credits, "%s: credits rolled" % expected)
	if check_team:
		for member in ["OSMAN", "FATİH", "AYDIN", "ARDA", "EDA"]:
			_check(credits_names.has(member), "credits: includes %s" % member)
	_check(ending.kind == expected, "ending kind == %s (got %s)" % [expected, ending.kind])
	_check(ending.quote_text() == ending.QUOTES[expected], "%s: quote shown" % expected)
	await create_timer(1.8).timeout
	_check(ending.restart_visible(), "%s: restart / menu prompt shown" % expected)
	match expected:
		&"heaven":
			_check(player.global_position.y < start_y - 1000.0, "heaven: player rose off screen")
			_check(player.has_node("Wings"), "heaven: wings attached")
		&"hell":
			_check(player.global_position.y > start_y + 1000.0, "hell: player pulled down")
		&"void":
			_check(player.scale.x < 0.1, "void: player shrank to a dot")
