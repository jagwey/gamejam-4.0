extends RefCounted
## Cutscenes data cleared for Esinti v2.0 (static placeholder panels removed;
## all narrative & endings play seamlessly inside the live 2D world).

const PANELS := {}


static func get_panels(key: StringName) -> Array:
	return PANELS.get(key, [])


static func has(key: StringName) -> bool:
	return PANELS.has(key)
