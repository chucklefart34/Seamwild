extends Node
## Versioned, corruption-tolerant persistence for profile, settings and the current run.
## Every file is wrapped in an envelope: { "version", "saved_at", "data" }.
## Load order on failure: primary -> backup -> defaults (bad files are quarantined).

const SAVE_VERSION: int = 1
const KEY_PROFILE: String = "profile"
const KEY_SETTINGS: String = "settings"
const KEY_RUN: String = "run"
const MAX_BEST_RUNS: int = 10

## Swap this for a cloud-backed implementation later (see SaveBackend).
var backend: SaveBackend = LocalSaveBackend.new()
## Live profile dictionary. Mutate through the helper functions below, then save_profile().
var profile: Dictionary = {}


func _ready() -> void:
	profile = _merge_defaults(default_profile(), load_dict(KEY_PROFILE))


# ---------------------------------------------------------------- generic API

## Loads a saved dictionary, or {} if missing or unrecoverable.
func load_dict(key: String) -> Dictionary:
	var text: String = backend.read_text(key)
	var envelope: Variant = _parse_envelope(text)
	if envelope == null and not text.is_empty():
		push_warning("SaveManager: '%s' is corrupt, trying backup." % key)
		backend.quarantine(key)
	if envelope == null:
		envelope = _parse_envelope(backend.read_text(key, true))
		if envelope != null:
			push_warning("SaveManager: restored '%s' from backup." % key)
	if envelope == null:
		return {}
	var data: Dictionary = envelope["data"]
	return _migrate(key, int(envelope.get("version", 0)), data)


func save_dict(key: String, data: Dictionary) -> bool:
	var envelope: Dictionary = {
		"version": SAVE_VERSION,
		"saved_at": int(Time.get_unix_time_from_system()),
		"data": data,
	}
	return backend.write_text(key, JSON.stringify(envelope, "\t"))


func has_save(key: String) -> bool:
	return backend.exists(key)


func delete_save(key: String) -> void:
	backend.remove(key)


func _parse_envelope(text: String) -> Variant:
	if text.is_empty():
		return null
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	var dict: Dictionary = parsed
	if not dict.has("data") or typeof(dict["data"]) != TYPE_DICTIONARY:
		return null
	return dict


## Upgrade old save formats here. Return the data in the current format.
func _migrate(_key: String, from_version: int, data: Dictionary) -> Dictionary:
	if from_version > SAVE_VERSION:
		push_warning("SaveManager: save is from a newer version (%d); loading best-effort." % from_version)
	# Example for the future:
	# if from_version < 2 and _key == KEY_PROFILE: data["new_field"] = default
	return data


## Recursively keeps loaded values whose type matches the default; fills gaps with defaults.
func _merge_defaults(defaults: Dictionary, loaded: Dictionary) -> Dictionary:
	var result: Dictionary = defaults.duplicate(true)
	for key: Variant in defaults.keys():
		if not loaded.has(key):
			continue
		var def_value: Variant = defaults[key]
		var loaded_value: Variant = loaded[key]
		var def_type: int = typeof(def_value)
		var loaded_type: int = typeof(loaded_value)
		if def_type == TYPE_DICTIONARY and loaded_type == TYPE_DICTIONARY:
			var def_dict: Dictionary = def_value
			if def_dict.is_empty():
				result[key] = loaded_value  # open-ended map (e.g. per-character progress)
			else:
				result[key] = _merge_defaults(def_dict, loaded_value)
		elif def_type == loaded_type:
			result[key] = loaded_value
		elif def_type == TYPE_INT and loaded_type == TYPE_FLOAT:
			result[key] = int(loaded_value)  # JSON stores all numbers as floats
	return result


# ---------------------------------------------------------------- profile

func default_profile() -> Dictionary:
	return {
		"unlocked_characters": [],
		"character_progress": {},  # id -> { "xp": int, "level": int, "wins": int }
		"stats": {
			"runs_started": 0,
			"runs_won": 0,
			"runs_lost": 0,
			"best_floor": 0,
			"best_score": 0,
		},
		"best_runs": [],  # [{ character, victory, floor, score, unix }]
		"seen_cards": [],
		"seen_relics": [],
		"seen_enemies": [],
		"unlocks": [],
	}


func save_profile() -> void:
	save_dict(KEY_PROFILE, profile)
	EventBus.profile_changed.emit()


func get_stat(stat: String) -> int:
	var stats: Dictionary = profile["stats"]
	return int(stats.get(stat, 0))


func add_stat(stat: String, amount: int = 1) -> void:
	var stats: Dictionary = profile["stats"]
	stats[stat] = int(stats.get(stat, 0)) + amount


func set_stat_max(stat: String, value: int) -> void:
	var stats: Dictionary = profile["stats"]
	stats[stat] = maxi(int(stats.get(stat, 0)), value)


func is_character_unlocked(character: CharacterData) -> bool:
	if character == null:
		return false
	if character.unlocked_by_default:
		return true
	var unlocked: Array = profile["unlocked_characters"]
	return unlocked.has(String(character.id))


func unlock_character(id: StringName) -> void:
	var unlocked: Array = profile["unlocked_characters"]
	if not unlocked.has(String(id)):
		unlocked.append(String(id))


func get_character_progress(id: StringName) -> Dictionary:
	var all: Dictionary = profile["character_progress"]
	var key: String = String(id)
	if not all.has(key) or typeof(all[key]) != TYPE_DICTIONARY:
		all[key] = {"xp": 0, "level": 0, "wins": 0}
	return all[key]


func record_best_run(entry: Dictionary) -> void:
	var runs: Array = profile["best_runs"]
	runs.append(entry)
	runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("score", 0)) > int(b.get("score", 0)))
	if runs.size() > MAX_BEST_RUNS:
		runs.resize(MAX_BEST_RUNS)


func mark_seen(list_name: String, id: StringName) -> void:
	if not profile.has(list_name):
		return
	var list: Array = profile[list_name]
	if not list.has(String(id)):
		list.append(String(id))
