extends RefCounted
## Helpers for "S4" sprite strips (docs/PLAN.md §5): one horizontal row of N frames.
## Use through a preload:  const Strip := preload("res://scripts/util/sprite_strip.gd")
##
## The frame count is computed from the image, never hard-coded:
##   frames = round( (image_w / image_h) / (frame_w / frame_h) )
## so a 4-frame strip (1024x384 for a 256x384 frame) gives 4, an old single-frame
## placeholder gives 1, and art saved at a different resolution still works.


## Loads a texture if it exists (imported), else null. Never errors.
static func load_tex(path: String) -> Texture2D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func frame_count(tex: Texture2D, frame_size: Vector2) -> int:
	if tex == null or tex.get_height() <= 0 or frame_size.y <= 0.0:
		return 1
	var img_aspect := float(tex.get_width()) / float(tex.get_height())
	var frame_aspect := frame_size.x / frame_size.y
	return maxi(1, roundi(img_aspect / frame_aspect))


## Scale that makes the texture show at its manifest pixel size (1.0 for exact-size art).
static func native_scale(tex: Texture2D, frame_size: Vector2) -> float:
	if tex == null or tex.get_height() <= 0:
		return 1.0
	return frame_size.y / float(tex.get_height())


## Adds (or replaces) animation `anim` in `frames` from a strip.
## `indices` = optional subset/order of frame indices (clamped to what the strip has).
static func add_anim(frames: SpriteFrames, anim: StringName, tex: Texture2D, frame_size: Vector2,
		fps: float = 6.0, loop: bool = true, indices: Array = []) -> void:
	if frames.has_animation(anim):
		frames.remove_animation(anim)
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, loop)
	if tex == null:
		return
	var n := frame_count(tex, frame_size)
	var w := float(tex.get_width()) / n
	var order: Array = indices if not indices.is_empty() else range(n)
	for i in order:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(floorf(clampi(i, 0, n - 1) * w), 0.0, floorf(w), tex.get_height())
		frames.add_frame(anim, at)


## Ready-to-use AnimatedSprite2D, feet (bottom-centre) at the node origin, shown at
## `display_scale` x the manifest pixel size.
static func make_sprite(path: String, frame_size: Vector2, fps: float = 6.0, loop: bool = true,
		display_scale: float = 1.0, indices: Array = []) -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	set_strip(spr, path, frame_size, fps, loop, display_scale, indices)
	return spr


## Swaps the strip shown by an AnimatedSprite2D (keeps feet pivot + on-screen size).
static func set_strip(spr: AnimatedSprite2D, path: String, frame_size: Vector2, fps: float = 6.0,
		loop: bool = true, display_scale: float = 1.0, indices: Array = []) -> void:
	var tex := load_tex(path)
	var frames := SpriteFrames.new()
	add_anim(frames, &"default", tex, frame_size, fps, loop, indices)
	spr.sprite_frames = frames
	spr.centered = true
	if tex:
		spr.offset = Vector2(0, -tex.get_height() * 0.5)
		spr.scale = Vector2.ONE * native_scale(tex, frame_size) * display_scale
	spr.frame = 0
	spr.play(&"default")
