extends Node2D
## Owns the chain of wisps trailing behind the player (group "wisp_trail").
## Memories call: get_tree().call_group("wisp_trail", "add_wisp", redeemed, spawn_pos)

const WISP_SCENE := preload("res://scenes/actors/wisp.tscn")

## Set by main: the player's WispAnchor marker (head of the chain).
var anchor: Node2D
var wisps: Array[Node2D] = []


func _ready() -> void:
	add_to_group("wisp_trail")


func add_wisp(yellow: bool, spawn_global_pos: Vector2) -> void:
	var wisp: Node2D = WISP_SCENE.instantiate()
	var target: Node2D = wisps.back() if not wisps.is_empty() else anchor
	wisp.setup(yellow, target)
	add_child(wisp)
	wisp.global_position = spawn_global_pos
	wisps.append(wisp)


func get_wisps(yellow: bool) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for w in wisps:
		if is_instance_valid(w) and w.is_yellow == yellow:
			out.append(w)
	return out


## Removes the newest yellow wisp and re-links the chain. Returns true if one was removed.
func remove_last_yellow() -> bool:
	for i in range(wisps.size() - 1, -1, -1):
		var w := wisps[i]
		if is_instance_valid(w) and w.is_yellow:
			var prev: Node2D = wisps[i - 1] if i > 0 else anchor
			if i + 1 < wisps.size():
				wisps[i + 1].follow_target = prev
			wisps.remove_at(i)
			var tw := w.create_tween()
			tw.tween_property(w, "modulate:a", 0.0, 0.4)
			tw.tween_callback(w.queue_free)
			return true
	return false
