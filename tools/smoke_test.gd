extends SceneTree
## Headless smoke test: plays the whole path automatically, then forces the other endings.
## godot --headless --path . -s res://tools/smoke_test.gd
##   Title screen builds (Başla / Çık).
##   Intro panels + eye-opening -> archangel (wing flap + 7 lines).
##   Memory 1 (cat):    E during the last regret line (hint) -> redeem -> milk-bowl mini game
##   Memory 2 (letter): Space at once is ignored (grace), Space after -> fail
##   Memory 3 (call):   E during the choice -> redeem -> crowd/phone mini game
##   Memory 4 (crash):  timeout -> fail
##   Ghosts spawn after a redeem and die in 2 hits.
##   yellow 2 / black 2 -> void ending (+ credits). Fresh runs with forced counts -> heaven, hell;
##   the heaven run also redeems the crash memory and the hell run the letter memory, so all
##   four mini games are driven.

var _failed := false
var _cutscene: Node
var _memory_idle_state := 0
var _memory_done_state := 5


func _initialize() -> void:
	Engine.time_scale = 4.0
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


## One step of "click through": advances a running cutscene, else skips a dialogue line.
func _pump(dialog: Node) -> void:
	if _cutscene.is_playing:
		_cutscene.advance()
		await _frames(2)
	elif dialog.is_open:
		await _send_action("skip_dialog")
	else:
		await process_frame


func _drain_dialog(dialog: Node) -> void:
	var guard := 0
	while dialog.is_open and guard < 200:
		await _send_action("skip_dialog")
		guard += 1


## Clicks through cutscenes until a dialogue box is open (memory intro panels -> live lines).
func _to_dialog(dialog: Node) -> void:
	var guard := 0
	while not dialog.is_open and guard < 3000:
		await _pump(dialog)
		guard += 1


## Drains dialogue/cutscenes until the memory hands control back.
func _finish_memory(dialog: Node, player: Node, mem: Node) -> void:
	var guard := 0
	while (dialog.is_open or player.is_locked() or mem.state != _memory_done_state) and guard < 5000:
		await _pump(dialog)
		guard += 1


## Skips dialogue after a redeem until the memory's mini game is running.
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
	await _frames(40)


func _tp(player: Node2D, pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	await _frames(2)


func _enter_memory(player: Node2D, mem: Node2D) -> void:
	await _tp(player, Vector2(mem.global_position.x - 760.0, 70))
	await _frames(4)


# ------------------------------------------------------------------ mini game drivers
func _play_cat(player: Node2D, mg: Node) -> void:
	var guard := 0
	while not mg.has_bowl and guard < 10:
		await _tp(player, mg.to_global(mg.spots[mg.bowl_index]))
		await _send_action("interact")
		guard += 1
	_check(mg.has_bowl, "cat: milk bowl found")
	guard = 0
	while not mg.finished and guard < 10:
		await _tp(player, mg.to_global(mg.cat_pos))
		await _send_action("interact")
		await _frames(5)
		guard += 1


func _play_letter(player: Node2D, mg: Node) -> void:
	await _frames(20)  # pieces blown out
	var guard := 0
	while not mg.pieces.is_empty() and guard < 400:
		var p: Node2D = mg.pieces[0]
		await _tp(player, p.global_position)
		guard += 1
	_check(mg.collected == 6, "letter: 6 pieces collected (got %d)" % mg.collected)


func _play_call(player: Node2D, mg: Node) -> void:
	var guard := 0
	while not mg.finished and guard < 30:
		await _tp(player, mg.to_global(mg.phone_pos))
		await _send_action("interact")
		await _frames(3)
		guard += 1
	_check(mg.finished, "call: phone answered")


func _play_crash(player: Node2D, mg: Node) -> void:
	await _tp(player, mg.to_global(mg.car_pos))
	var guard := 0
	while mg.phase == mg.Phase.FORCE and guard < 80:
		player.global_position = mg.to_global(mg.car_pos)
		await _send_action("interact")
		guard += 1
	_check(mg.phase == mg.Phase.CARRY, "crash: door forced (E spam)")
	_check(is_equal_approx(player.speed_mult, 0.45), "crash: carrying slows you")
	guard = 0
	while not mg.finished and guard < 300:
		player.global_position = mg.to_global(mg.road_pos)
		await _frames(2)
		guard += 1
	_check(mg.finished, "crash: wife carried to the roadside")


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
	_cutscene = root.get_node("Cutscene")
	var game_state := root.get_node("GameState")
	var dialog := root.get_node("Dialog")

	# ---- title
	var title: Node = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	await _frames(5)
	_check(title.start_button != null and title.start_button.text == "Başla", "title: Başla button")
	_check(title.quit_button != null and title.quit_button.text == "Çık", "title: Çık button")
	title.queue_free()
	await _frames(2)

	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("PathDressing").waves_enabled = false
	var intro_done := [false]
	main.intro_finished.connect(func(): intro_done[0] = true)
	root.add_child(main)
	var player: Node2D = main.get_node("Entities/Player")
	var timer: Node = main.get_node("HUD/MomentTimer")
	var spawner: Node = main.get_node("GhostSpawner")
	var mems := main.get_node("Memories").get_children()

	print("SMOKE: intro panels + eyes")
	await _frames(10)
	_check(_cutscene.is_playing, "intro panels playing")
	var guard := 0
	while not intro_done[0] and guard < 4000:
		await _pump(dialog)
		guard += 1
	_check(intro_done[0], "intro finished")
	_check(main.get_node("Breeze").visible, "breeze appeared after intro")

	# ---- archangel
	var angel: Node2D = main.get_node("Entities/Archangel")
	await _tp(player, Vector2(angel.global_position.x - 220.0, 70))
	await _frames(4)
	_check(dialog.is_open, "archangel dialogue opened")
	_check(angel.lines.size() >= 6, "archangel has %d lines" % angel.lines.size())
	guard = 0
	while (dialog.is_open or player.is_locked()) and guard < 400:
		await _pump(dialog)
		guard += 1
	_check(not player.is_locked(), "archangel done, player free")

	# ---- Memory 1 (cat): E during the hint -> early redeem -> mini game
	var m1: Node2D = mems[0]
	await _enter_memory(player, m1)
	_check(m1.state != _memory_idle_state, "memory 1 triggered")
	_check(main._focus_x == m1.global_position.x, "camera pinned on memory 1")
	await _to_dialog(dialog)
	_check(dialog.is_open, "memory 1 dialogue opened")
	guard = 0
	while dialog.is_open and not timer.is_hint() and guard < 100:
		await _send_action("skip_dialog")
		guard += 1
	_check(timer.is_hint(), "memory 1: E hint shown during the regret line")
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
	_check(spawner.alive_count() == 2, "2 ghosts after a redeem (got %d)" % spawner.alive_count())
	await _vanish_ghosts()

	# 2-hit dispel via the player's attack hook
	await _tp(player, Vector2(m1.global_position.x + 2000.0, 70))
	var ghost: Node2D = load("res://scenes/actors/ghost.tscn").instantiate()
	ghost.target = player
	main.get_node("Entities").add_child(ghost)
	ghost.global_position = player.global_position + Vector2(100, 0)
	await _frames(3)
	player.attack()
	await _frames(20)
	_check(is_instance_valid(ghost) and not ghost.is_dispelled(), "ghost survives 1 hit")
	if is_instance_valid(ghost):
		ghost.global_position = player.global_position + Vector2(100, 0)
	player.attack()
	await _frames(20)
	_check(not is_instance_valid(ghost) or ghost.is_dispelled(), "ghost dispelled after 2 hits")
	await _vanish_ghosts()

	# ---- Memory 2 (letter): Space during grace is ignored, Space after grace refuses
	var m2: Node2D = mems[1]
	await _enter_memory(player, m2)
	await _to_dialog(dialog)
	_check(dialog.is_open, "memory 2 dialogue opened")
	await _drain_dialog(dialog)
	await _frames(2)
	_check(timer.is_active, "memory 2 choice active")
	_check(timer.is_space_locked(), "memory 2: Space locked right after prompt")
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

	# ---- Memory 3 (call): E during the choice -> mini game
	var m3: Node2D = mems[2]
	await _enter_memory(player, m3)
	await _to_dialog(dialog)
	_check(dialog.is_open, "memory 3 dialogue opened")
	await _drain_dialog(dialog)
	await _frames(2)
	_check(timer.is_active, "memory 3 choice active")
	await _send_action("interact")
	_check(game_state.memory_results.get(&"call", false) == true, "memory 3 redeemed by E")
	await _drive_minigame(player, await _to_minigame(dialog, m3), &"call")
	await _wait_minigame_end(m3)
	await _finish_memory(dialog, player, m3)
	await _vanish_ghosts()

	# ---- Memory 4 (crash): timeout
	var m4: Node2D = mems[3]
	await _enter_memory(player, m4)
	await _to_dialog(dialog)
	_check(dialog.is_open, "memory 4 dialogue opened")
	await _drain_dialog(dialog)
	await _frames(2)
	_check(timer.is_active, "memory 4 choice active")
	guard = 0
	while timer.is_active and guard < 3000:
		await process_frame
		guard += 1
	_check(game_state.memory_results.get(&"crash", true) == false, "memory 4 failed by timeout")
	await _finish_memory(dialog, player, m4)

	_check(game_state.yellow_count == 2, "yellow_count == 2 (got %d)" % game_state.yellow_count)
	_check(game_state.black_count == 2, "black_count == 2 (got %d)" % game_state.black_count)
	_check(main.get_node("WispTrail").wisps.size() == 4, "4 wisps in trail")
	_check(main.get_node("PathDressing").get_child_count() > 60, "path dressing built")

	# ---- natural end: equal -> void
	await _end_and_check(main, &"void")
	main.queue_free()
	if _cutscene.visible:
		await _cutscene.close()
	await _frames(2)

	# ---- forced counts: heaven (after a crash redeem) / hell (after a letter redeem)
	for forced in [[3, 1, &"heaven", 3], [1, 3, &"hell", 1]]:
		game_state.reset()
		var m: Node = load("res://scenes/main.tscn").instantiate()
		m.skip_intro = true
		m.get_node("PathDressing").waves_enabled = false
		root.add_child(m)  # skip_intro: intro_finished fires inside _ready
		await _frames(4)
		var p: Node2D = m.get_node("Entities/Player")
		var mem: Node2D = m.get_node("Memories").get_child(forced[3])
		var tm: Node = m.get_node("HUD/MomentTimer")
		await _enter_memory(p, mem)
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
		await _frames(10)
		await _end_and_check(m, forced[2])
		m.queue_free()
		if _cutscene.visible:
			await _cutscene.close()
		await _frames(2)

	print("SMOKE RESULT: ", "FAILED" if _failed else "PASSED")
	quit(1 if _failed else 0)


func _end_and_check(main: Node, expected: StringName) -> void:
	var ending: Node = main.get_node("Ending")
	ending.epilogue_seconds = 0.2
	var player: Node2D = main.get_node("Entities/Player")
	var start_y := player.global_position.y
	# a ghost alive when the ending starts must be cleared
	main.get_node("GhostSpawner").queue_ghosts(1)
	await _frames(5)
	player.global_position = Vector2(main.END_X, 70)
	await _frames(4)
	_check(ending.is_playing, "%s: ending started at path end" % expected)
	await _frames(40)
	_check(get_nodes_in_group("ghosts").size() == 0, "%s: ghosts cleared" % expected)
	# Space skips the credits roll
	var guard := 0
	var saw_epilogue := false
	var saw_credits := false
	while not ending.can_restart and guard < 4000:
		if ending.has_node("EpilogueLayer"):
			saw_epilogue = true
		for c in ending.get_children():
			if c.has_method("roll"):
				saw_credits = true
		if saw_credits:
			await _send_action("skip_dialog")
		await _frames(3)
		guard += 1
	_check(saw_epilogue and ending.epilogue_shown, "%s: epilogue played" % expected)
	_check(not ending.has_node("EpilogueLayer"), "%s: epilogue layer cleaned up" % expected)
	_check(saw_credits, "%s: credits rolled" % expected)
	_check(_cutscene.visible, "%s: end panel shown" % expected)
	_check(ending.kind == expected, "ending kind == %s (got %s)" % [expected, ending.kind])
	_check(ending.quote_text() == ending.QUOTES[expected], "%s: quote shown" % expected)
	await create_timer(2.0).timeout
	_check(ending.restart_visible(), "%s: [R] Yeniden başla shown" % expected)
	match expected:
		&"heaven":
			_check(player.global_position.y < start_y - 1000.0, "heaven: player rose off screen")
			_check(player.has_node("Wings"), "heaven: wings attached")
		&"hell":
			_check(player.global_position.y > start_y + 1000.0, "hell: player pulled down")
		&"void":
			_check(player.scale.x < 0.1, "void: player shrank to a dot")
