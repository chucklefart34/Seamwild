class_name EnemyData
extends Resource
## An enemy leader ("Foe") and its encounter setup. One .tres per Foe in res://data/enemies/.

enum Tier { NORMAL, ELITE, BOSS }

@export var id: StringName = &""
@export var display_name: String = ""
@export var title: String = ""
@export var tier: Tier = Tier.NORMAL
@export var max_hp: int = 30
@export var accent_color: Color = Palette.THREAD_RED

@export_group("Behaviour")
## IntentData resources, performed in order and then repeated. Untyped for .tres robustness.
@export var intents: Array = []

@export_group("Encounter")
## Terrain of lanes 0..2 (Terrain.Type values).
@export var starting_terrain: PackedInt32Array = PackedInt32Array([0, 0, 0])
## CardData minions on the board at the start, placed in starting_minion_lanes.
@export var starting_minions: Array = []
@export var starting_minion_lanes: PackedInt32Array = PackedInt32Array()
@export var gold_min: int = 10
@export var gold_max: int = 20

@export_group("Presentation")
@export var portrait: Texture2D


func get_intents() -> Array[IntentData]:
	var out: Array[IntentData] = []
	for entry: Variant in intents:
		if entry is IntentData:
			out.append(entry)
	return out


func get_starting_minions() -> Array[CardData]:
	var out: Array[CardData] = []
	for entry: Variant in starting_minions:
		if entry is CardData:
			out.append(entry)
	return out
