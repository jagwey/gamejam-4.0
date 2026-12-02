extends RefCounted
## v3.6.2 team wing override.
## When the team drops their own wing drawings at these paths, every wing spot
## (prologue panels, heaven ending, 3D heaven wings) picks them up automatically
## after the next import. Until then callers fall back to light-implied wings.
##   res://assets/art/wings_open.png    -> full, open pair (heaven / prologue)
##   res://assets/art/wings_broken.png  -> broken pair (prologue fall / void)

const OPEN_PATH := "res://assets/art/wings_open.png"
const BROKEN_PATH := "res://assets/art/wings_broken.png"


static func open_texture() -> Texture2D:
	return _load(OPEN_PATH)


static func broken_texture() -> Texture2D:
	return _load(BROKEN_PATH)


static func has_open() -> bool:
	return ResourceLoader.exists(OPEN_PATH)


static func has_broken() -> bool:
	return ResourceLoader.exists(BROKEN_PATH)


static func _load(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


# ------------------------------------------------------------------ wing group on a 2D hero
## v3.6.2 (EK NOT 6): the wing art is used exactly as drawn -- same frame, same size,
## same shape and spread, no rotation or mirroring. The ONLY change from v3.6.1 is a
## vertical move: the group's root line is put on the hero's shoulder-blade line
## (just under the collar) instead of floating above the head, and it is drawn behind.
const GAME_STRIP := "res://assets/player/wings_open.png"
const GAME_WINGS_FRAME := Rect2(2304, 0, 768, 512)	# fully open frame of the strip
const GAME_ROOT_FRAC := 72.0 / 512.0		# root line (top-inner of both wings) in that frame
const TEAM_ROOT_FRAC := 0.14				# assumed for a team drawing laid out like the strip
## Shoulder-blade line as a fraction of each hero drawing's own height.
const HERO_MASTER_SHOULDER := 287.0 / 568.0				# hero_master_cut.png
const HERO_SPIRIT_SHOULDER := (14.0 + 287.0) / 746.0	# hero_spirit_*.png (padded + tail)


## Places the wing group behind `hero` (TextureRect showing the whole drawing): height
## `wing_h` (the v3.6.1 size), centred on the hero's x, root line on the shoulder line.
## pivot_offset sits on the root line so scale tweens (unfold / flap) grow from the back.
static func place_behind(hero: Control, shoulder_frac: float, wing_h: float, tint := Color.WHITE) -> TextureRect:
	var parent := hero.get_parent()
	var tr := TextureRect.new()
	tr.name = "WingGroup"
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.modulate = tint
	var root_frac := GAME_ROOT_FRAC
	var team := open_texture()
	if team:
		tr.texture = team
		root_frac = TEAM_ROOT_FRAC
		tr.set_meta("source", "team")
	else:
		var strip := _load(GAME_STRIP)
		if strip:
			var at := AtlasTexture.new()
			at.atlas = strip
			at.region = GAME_WINGS_FRAME
			tr.texture = at
		tr.set_meta("source", "game")
	var aspect := 1.5
	if tr.texture:
		aspect = float(tr.texture.get_width()) / float(maxi(1, tr.texture.get_height()))
	tr.size = Vector2(wing_h * aspect, wing_h)
	var hero_cx := hero.position.x + hero.size.x * 0.5
	var shoulder_y := hero.position.y + hero.size.y * shoulder_frac
	tr.position = Vector2(hero_cx - tr.size.x * 0.5, shoulder_y - wing_h * root_frac)
	tr.pivot_offset = Vector2(tr.size.x * 0.5, wing_h * root_frac)
	parent.add_child(tr)
	parent.move_child(tr, hero.get_index())	# z-order: wings -> hero
	return tr
