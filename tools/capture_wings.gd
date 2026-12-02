extends SceneTree
## v3.5 quick look at the broken wings: gameplay framing + close-ups (front/back/side).
## Usage: Godot --path . --windowed --resolution 1280x720 -s tools/capture_wings.gd

const OUT := "res://build/shots_v35/"


func _init() -> void:
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("shot ", name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var main: Node = load("res://scenes/world3d/main_3d.tscn").instantiate()
	main.skip_intro = true
	root.add_child(main)
	await _wait(1.5)
	var p: Node3D = main.player
	p.global_position = Vector3(0.0, 0.0, -12.0)
	p.snap_camera()
	await _wait(1.0)
	await _shot("v35_w0_gameplay")
	var cam := Camera3D.new()
	cam.fov = 34.0
	main.add_child(cam)
	cam.current = true
	var chest := p.global_position + Vector3(0, 1.45, 0)
	for view in [["v35_w1_front", Vector3(1.0, 2.4, 3.6)], ["v35_w2_back", Vector3(-1.2, 2.3, -3.4)], ["v35_w3_side", Vector3(3.6, 2.0, -0.6)]]:
		cam.global_position = chest + view[1]
		cam.look_at(chest, Vector3.UP)
		await _wait(0.5)
		await _shot(view[0])
	# repaired stage (4 memories)
	var gs := root.get_node("GameState")
	for id in [&"a", &"b", &"c", &"d"]:
		gs.memory_results[id] = true
	p.sync_wing_repair()
	cam.global_position = chest + Vector3(-1.2, 2.3, -3.4)
	cam.look_at(chest, Vector3.UP)
	await _wait(0.6)
	await _shot("v35_w4_back_mended")
	print("CAPTURE DONE")
	quit(0)
