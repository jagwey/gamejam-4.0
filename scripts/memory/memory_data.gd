class_name MemoryData
extends Resource
## Data for one memory (anı). One .tres per memory in res://data/memories/.
## Writers edit these files only; memory.gd plays them.
##
## Line tags (any line list):
##   "[Anne] Oğlum..."    -> this line's speaker is "Anne" ("[] metin" = no speaker)
##   "[EKRAN] BENCİLSİN"   -> big centered text on screen for a moment (memory outcomes)
##   "[EFEKT] mektup"      -> play a visual effect (mektup | sicak_isik | duman)
##   "[HUZME]"             -> the wisp comes out right here (default: end of the outcome)

@export var id: StringName
## Shown above the island and as the narration speaker, e.g. "Çocukluk", "16-17 yaş".
@export var age_label: String = ""
## Scene narration, played line by line (speaker = age_label unless tagged).
@export var intro_lines: PackedStringArray = PackedStringArray()
## The dead character's own lines (speaker "Ruh"). The [E] hint is already on screen
## during the LAST one, and E there redeems immediately.
@export var regret_lines: PackedStringArray = PackedStringArray()
## Caption above the choice, e.g. "Kediyi besle".
@export var action_prompt: String = "Kurtar"
## Seconds before the moment slips away (timeout = fail). [SPACE] fails at once.
@export var choice_seconds: float = 6.0

@export_group("Redeem (E)")
@export var redeem_shout: String = "HAYIRRR BU KEZ BUNA İZİN VERMEM!"
@export var redeem_lines: PackedStringArray = PackedStringArray()
## White screen flash on redeem.
@export var redeem_flash: bool = false
## Bad spirits that appear after this redeem (the archangel said "go straight").
@export var ghosts_on_redeem: int = 2

@export_group("Fail (Space / timeout)")
@export var fail_lines: PackedStringArray = PackedStringArray()

@export_group("Visuals")
@export var scene_texture: Texture2D
@export var redeemed_texture: Texture2D
@export var failed_texture: Texture2D
