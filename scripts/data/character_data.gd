class_name CharacterData
extends Resource
## Definition of a playable Wanderer. One .tres per character in res://data/characters/.

enum UnlockType {
	NONE,          ## Unlocked only if unlocked_by_default is true.
	REACH_FLOOR,   ## Reach floor >= unlock_value in any run.
	WIN_RUNS,      ## Win >= unlock_value runs with any character.
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var title: String = ""
@export var sort_order: int = 0
@export_multiline var description: String = ""
@export var playstyle: String = ""

## Signature rule implemented by the combat engine.
enum Mechanic {
	NONE,
	ROOTED,  ## Wren: creatures starting your turn on matching terrain gain +1/+1.
	INK,     ## Mott (Milestone 5).
	KINDLE,  ## Hesper (Milestone 5).
}

@export_group("Mechanic")
@export var mechanic: Mechanic = Mechanic.NONE
@export var mechanic_name: String = ""
@export_multiline var mechanic_text: String = ""

@export_group("Run Start")
@export var max_hp: int = 70
@export var starting_gold: int = 99
## Card ids; card definitions live in res://data/cards/ (Milestone 2–3).
@export var starter_deck: Array[StringName] = []
@export var starting_relic_id: StringName = &""
## Display text until RelicData exists (Milestone 3). Remove once relics are data-driven.
@export var starting_relic_name: String = ""
@export_multiline var starting_relic_text: String = ""

@export_group("Unlock")
@export var unlocked_by_default: bool = false
@export var unlock_type: UnlockType = UnlockType.NONE
@export var unlock_value: int = 0
@export var unlock_hint: String = ""

@export_group("Presentation")
@export var accent_color: Color = Color.WHITE
## Optional final art. When null, a generated emblem is drawn instead.
@export var portrait: Texture2D
