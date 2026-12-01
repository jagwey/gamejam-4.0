extends Node
## Global run state (autoload "GameState").
## The ending reads get_ending() (counts only).

signal memory_resolved(memory_id: StringName, redeemed: bool)

## Redeemed memories -> yellow wisps.
var yellow_count: int = 0
## Failed memories -> black (smoky) wisps.
var black_count: int = 0
## memory_id (StringName) -> bool (true = redeemed / yellow, false = failed / black)
var memory_results: Dictionary = {}


func record_memory(memory_id: StringName, redeemed: bool) -> void:
	if memory_results.has(memory_id):
		push_warning("GameState: memory '%s' already resolved" % memory_id)
		return
	memory_results[memory_id] = redeemed
	if redeemed:
		yellow_count += 1
	else:
		black_count += 1
	memory_resolved.emit(memory_id, redeemed)


## &"heaven" (yellow > black), &"hell" (black > yellow), &"void" (equal).
func get_ending() -> StringName:
	if yellow_count > black_count:
		return &"heaven"
	if black_count > yellow_count:
		return &"hell"
	return &"void"


## A ghost stole a yellow wisp (only when ghost.gd STEALS_WISP_ON_TOUCH is on).
func lose_yellow() -> void:
	yellow_count = maxi(0, yellow_count - 1)


func is_resolved(memory_id: StringName) -> bool:
	return memory_results.has(memory_id)


func reset() -> void:
	yellow_count = 0
	black_count = 0
	memory_results.clear()
