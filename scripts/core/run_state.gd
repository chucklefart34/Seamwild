class_name RunState
extends RefCounted
## All data needed to resume a run. Plain data + (de)serialization only — no game logic.
## Milestones 2–4 extend this with map state, potions-equivalents, etc. Bump FORMAT when
## fields change meaning, and handle old formats in from_dict().

const FORMAT: int = 1

var run_seed: int = 0
var character_id: StringName = &""
var max_hp: int = 70
var current_hp: int = 70
var gold: int = 0
var deck: Array[StringName] = []
var relics: Array[StringName] = []
var act: int = 1
var floor_index: int = 0       ## 0 = not yet entered the map
var started_unix: int = 0
var map_data: Dictionary = {}  ## Owned by the map system (Milestone 4).


func get_character() -> CharacterData:
	return DataRegistry.get_character(character_id)


func is_valid() -> bool:
	return character_id != &"" and get_character() != null and current_hp > 0 and max_hp > 0


func to_dict() -> Dictionary:
	return {
		"format": FORMAT,
		"run_seed": run_seed,
		"character_id": String(character_id),
		"max_hp": max_hp,
		"current_hp": current_hp,
		"gold": gold,
		"deck": _to_strings(deck),
		"relics": _to_strings(relics),
		"act": act,
		"floor_index": floor_index,
		"started_unix": started_unix,
		"map_data": map_data,
	}


static func from_dict(data: Dictionary) -> RunState:
	var run: RunState = RunState.new()
	run.run_seed = int(data.get("run_seed", 0))
	run.character_id = StringName(str(data.get("character_id", "")))
	run.max_hp = maxi(1, int(data.get("max_hp", 70)))
	run.current_hp = clampi(int(data.get("current_hp", run.max_hp)), 0, run.max_hp)
	run.gold = maxi(0, int(data.get("gold", 0)))
	run.act = maxi(1, int(data.get("act", 1)))
	run.floor_index = maxi(0, int(data.get("floor_index", 0)))
	run.started_unix = int(data.get("started_unix", 0))
	var deck_raw: Variant = data.get("deck", [])
	if deck_raw is Array:
		for card_id: Variant in deck_raw:
			run.deck.append(StringName(str(card_id)))
	var relics_raw: Variant = data.get("relics", [])
	if relics_raw is Array:
		for relic_id: Variant in relics_raw:
			run.relics.append(StringName(str(relic_id)))
	var map_raw: Variant = data.get("map_data", {})
	if map_raw is Dictionary:
		run.map_data = map_raw
	return run


static func _to_strings(ids: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for id: StringName in ids:
		out.append(String(id))
	return out
