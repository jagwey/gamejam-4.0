extends Node
## Spawns ghosts (kötü ruhlar) after redeems. Memories call:
##   get_tree().call_group("ghost_spawner", "queue_ghosts", n)
## Queued ghosts appear only once dialogue is closed and the player can move;
## never during endings. At most MAX_ALIVE at once.

const GHOST_SCENE := preload("res://scenes/actors/ghost.tscn")
const MAX_ALIVE := 5

## Set by main.
var player: Node2D
var container: Node2D
var enabled := true

var _pending := 0


func _ready() -> void:
	add_to_group("ghost_spawner")


func queue_ghosts(count: int) -> void:
	if enabled:
		_pending += count


func alive_count() -> int:
	var n := 0
	for g in get_tree().get_nodes_in_group("ghosts"):
		if not g.is_dispelled():
			n += 1
	return n


## Ending start: stop spawning and remove every ghost.
func clear_all() -> void:
	enabled = false
	_pending = 0
	for g in get_tree().get_nodes_in_group("ghosts"):
		g.vanish()


func _process(_delta: float) -> void:
	if _pending <= 0 or not enabled or player == null or container == null:
		return
	if Dialog.is_open or (player.has_method("is_locked") and player.is_locked()):
		return
	while _pending > 0 and alive_count() < MAX_ALIVE:
		_pending -= 1
		_spawn_one()
	# extra ghosts beyond the cap are simply dropped ("keep it small")
	_pending = 0


func _spawn_one() -> void:
	var g: Node2D = GHOST_SCENE.instantiate()
	g.target = player
	var side := -1.0 if randf() < 0.5 else 1.0
	var pos := player.global_position + Vector2(side * randf_range(420.0, 650.0), 0.0)
	pos.y = randf_range(10.0, 130.0)
	container.add_child(g)
	g.global_position = pos
