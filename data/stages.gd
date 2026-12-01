extends RefCounted
## Live memory stages (played by memory.gd): a full-screen background + animated actors.
## Positions are relative to the memory node; the walk lane is y 0..140 (feet), the camera
## centres on (memory.x, -150) while the memory plays, so the bg covers the whole screen.
##
## Actor fields:
##   tex    res:// path of an S4 strip (or S1 image)
##   frame  manifest frame size (frame count = image width / frame width, see sprite_strip.gd)
##   pos    feet position, relative to the memory
##   fps, scale (display scale on top of the manifest size), flip, loop, indices (frame subset)
##   z      z_index inside the stage (default 0)
## "redeemed" / "failed": per-actor overrides applied after the choice (null = hide actor).
## "minigame": script path under res://scripts/minigames/.

const M := "res://assets/memories/"

const STAGES := {
	&"cat": {
		"bg": M + "cat/bg.png",
		"minigame": "res://scripts/minigames/minigame_cat.gd",
		"actors": {
			"child": {"tex": M + "cat/child_idle.png", "frame": Vector2(256, 320), "pos": Vector2(-120, 40), "fps": 5.0},
			"cat": {"tex": M + "cat/cat_hungry.png", "frame": Vector2(192, 160), "pos": Vector2(420, 70), "fps": 4.0, "flip": true},
		},
		"redeemed": {
			"cat": {"tex": M + "cat/cat_eating.png", "frame": Vector2(192, 160), "pos": Vector2(420, 70), "fps": 5.0, "flip": true},
		},
		"failed": {
			"cat": {"tex": M + "cat/cat_dead.png", "frame": Vector2(192, 128), "pos": Vector2(420, 70), "fps": 1.0, "flip": true},
		},
	},
	&"letter": {
		"bg": M + "letter/bg.png",
		"minigame": "res://scripts/minigames/minigame_letter.gd",
		"actors": {
			"teen": {"tex": M + "letter/teen_tear.png", "frame": Vector2(256, 384), "pos": Vector2(-160, 50), "fps": 4.0},
			"girl": {"tex": M + "letter/girl_idle.png", "frame": Vector2(256, 384), "pos": Vector2(200, 50), "fps": 4.0, "flip": true},
		},
		"redeemed": {
			"teen": {"tex": M + "letter/teen_idle.png", "frame": Vector2(256, 384), "pos": Vector2(-160, 50), "fps": 4.0},
			"letter": {"tex": M + "letter/letter.png", "frame": Vector2(256, 192), "pos": Vector2(20, -10), "scale": 0.6},
		},
		"failed": {
			"teen": {"tex": M + "letter/teen_idle.png", "frame": Vector2(256, 384), "pos": Vector2(-160, 50), "fps": 4.0},
			"girl": {"tex": M + "letter/girl_cry.png", "frame": Vector2(256, 384), "pos": Vector2(200, 50), "fps": 4.0, "flip": true},
		},
	},
	&"call": {
		"bg": M + "call/bg.png",
		"minigame": "res://scripts/minigames/minigame_call.gd",
		"actors": {
			"friend_a": {"tex": M + "call/friend_a.png", "frame": Vector2(256, 384), "pos": Vector2(300, 40), "fps": 4.0, "flip": true},
			"young": {"tex": M + "call/young_laugh.png", "frame": Vector2(320, 384), "pos": Vector2(560, 50), "fps": 5.0, "flip": true},
			"friend_b": {"tex": M + "call/friend_b.png", "frame": Vector2(256, 384), "pos": Vector2(800, 40), "fps": 4.0, "flip": true},
			"phone": {"tex": M + "call/phone.png", "frame": Vector2(128, 128), "pos": Vector2(690, 20), "fps": 6.0, "indices": [1, 3], "scale": 0.5, "z": 1},
		},
		"redeemed": {
			"young": {"tex": M + "call/young_phone.png", "frame": Vector2(320, 384), "pos": Vector2(560, 50), "fps": 3.0, "flip": true},
			"phone": null,
		},
		"failed": {
			"phone": {"tex": M + "call/phone.png", "frame": Vector2(128, 128), "pos": Vector2(690, 20), "fps": 1.0, "indices": [2], "scale": 0.5, "z": 1},
		},
	},
	&"crash": {
		"bg": M + "crash/bg.png",
		"minigame": "res://scripts/minigames/minigame_crash.gd",
		"actors": {
			"car": {"tex": M + "crash/car_crashed.png", "frame": Vector2(640, 384), "pos": Vector2(380, 60), "fps": 6.0},
			"wife": {"tex": M + "crash/wife_trapped.png", "frame": Vector2(256, 256), "pos": Vector2(360, -20), "fps": 3.0, "scale": 0.4, "z": 1},
			"man": {"tex": M + "crash/man_stumble.png", "frame": Vector2(256, 384), "pos": Vector2(-60, 60), "fps": 5.0, "flip": true},
		},
		"redeemed": {
			"wife": {"tex": M + "crash/wife_stand.png", "frame": Vector2(256, 384), "pos": Vector2(-650, 60), "fps": 4.0},
			"man": null,
		},
		"failed": {
			"man": null,
		},
	},
}

## Display scale applied to every actor (manifest sizes are ~2x the on-screen size).
const ACTOR_SCALE := 0.5


static func get_stage(id: StringName) -> Dictionary:
	return STAGES.get(id, {})
