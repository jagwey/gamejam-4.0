extends Node2D
## Repeats a texture horizontally forever around the active camera (no level edges).
## parallax 1.0 = locked to the world (floor), < 1.0 = farther away (moves slower).
## Keep this node at the world origin. Texture should tile seamlessly left/right.

@export var texture: Texture2D
@export_range(0.0, 2.0, 0.01) var parallax := 1.0
## World Y of the texture's top edge (ignored when follow_camera_y is on).
@export var top_y := 0.0
## Vertically centre the texture on the camera (for full-screen speck layers).
@export var follow_camera_y := false


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if texture == null:
		return
	var cam := get_viewport().get_camera_2d()
	var view := get_viewport().get_visible_rect().size
	var cam_pos := Vector2.ZERO
	if cam:
		cam_pos = cam.get_screen_center_position()
		view /= cam.zoom
	var tw := float(texture.get_width())
	var shift := cam_pos.x * (1.0 - parallax)
	var left := cam_pos.x - view.x * 0.5 - shift
	var x := floorf(left / tw) * tw
	var y := top_y
	if follow_camera_y:
		y = cam_pos.y - texture.get_height() * 0.5
	while x < left + view.x + tw:
		draw_texture(texture, Vector2(x + shift, y))
		x += tw
