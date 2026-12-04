class_name DataRegistry
extends RefCounted
## Static, lazily-populated lookup for data Resources stored as .tres files.
## Drop a new .tres into the right folder and it is picked up automatically — no code edits.
## Handles exported builds, where text resources may appear as "<name>.tres.remap".

const CHARACTER_DIR: String = "res://data/characters/"
const CARD_DIR: String = "res://data/cards/"
const ENEMY_DIR: String = "res://data/enemies/"
const RELIC_DIR: String = "res://data/relics/"
const EVENT_DIR: String = "res://data/events/"

static var _characters: Array[CharacterData] = []
static var _characters_by_id: Dictionary = {}
static var _cards_by_id: Dictionary = {}
static var _enemies_by_id: Dictionary = {}
static var _cards_loaded: bool = false
static var _enemies_loaded: bool = false
static var _relics_by_id: Dictionary = {}
static var _relics_loaded: bool = false
static var _events: Array[EventData] = []


# ---------------------------------------------------------------- characters

static func characters() -> Array[CharacterData]:
	if _characters.is_empty():
		_load_characters()
	return _characters


static func get_character(id: StringName) -> CharacterData:
	if _characters.is_empty():
		_load_characters()
	return _characters_by_id.get(id) as CharacterData


# ---------------------------------------------------------------- cards

static func get_card(id: StringName) -> CardData:
	_ensure_cards()
	return _cards_by_id.get(id) as CardData


static func all_cards() -> Array[CardData]:
	_ensure_cards()
	var out: Array[CardData] = []
	for card: Variant in _cards_by_id.values():
		out.append(card)
	out.sort_custom(func(a: CardData, b: CardData) -> bool: return String(a.id) < String(b.id))
	return out


## Cards that may be offered as rewards to `character_id` (&"" = every collectible card).
static func reward_pool(character_id: StringName = &"") -> Array[CardData]:
	var out: Array[CardData] = []
	for card: CardData in all_cards():
		if not card.collectible or card.rarity == CardData.Rarity.MINION or card.rarity == CardData.Rarity.STARTER:
			continue
		if character_id != &"" and card.character_pool != &"" and card.character_pool != character_id:
			continue
		out.append(card)
	return out


## Converts deck ids to CardData, skipping (and warning about) unknown ids.
static func cards_from_ids(ids: Array[StringName]) -> Array[CardData]:
	var out: Array[CardData] = []
	for id: StringName in ids:
		var card: CardData = get_card(id)
		if card == null:
			push_warning("DataRegistry: unknown card id '%s' skipped." % id)
		else:
			out.append(card)
	return out


# ---------------------------------------------------------------- enemies

static func get_enemy(id: StringName) -> EnemyData:
	_ensure_enemies()
	return _enemies_by_id.get(id) as EnemyData


static func enemies_of_tier(tier: int) -> Array[EnemyData]:
	_ensure_enemies()
	var out: Array[EnemyData] = []
	for enemy: Variant in _enemies_by_id.values():
		var data: EnemyData = enemy
		if data.tier == tier:
			out.append(data)
	out.sort_custom(func(a: EnemyData, b: EnemyData) -> bool: return String(a.id) < String(b.id))
	return out


# ---------------------------------------------------------------- relics

static func get_relic(id: StringName) -> RelicData:
	_ensure_relics()
	return _relics_by_id.get(id) as RelicData


static func all_relics() -> Array[RelicData]:
	_ensure_relics()
	var out: Array[RelicData] = []
	for relic: Variant in _relics_by_id.values():
		out.append(relic)
	out.sort_custom(func(a: RelicData, b: RelicData) -> bool: return String(a.id) < String(b.id))
	return out


static func relics_from_ids(ids: Array[StringName]) -> Array[RelicData]:
	var out: Array[RelicData] = []
	for id: StringName in ids:
		var relic: RelicData = get_relic(id)
		if relic == null:
			push_warning("DataRegistry: unknown relic id '%s' skipped." % id)
		else:
			out.append(relic)
	return out


static func _ensure_relics() -> void:
	if _relics_loaded:
		return
	_relics_loaded = true
	for path: String in list_resource_paths(RELIC_DIR, true):
		var res: Resource = load(path)
		if not (res is RelicData):
			push_warning("DataRegistry: %s is not a RelicData." % path)
			continue
		var relic: RelicData = res
		if relic.id == &"" or _relics_by_id.has(relic.id):
			push_warning("DataRegistry: missing or duplicate relic id in %s." % path)
			continue
		_relics_by_id[relic.id] = relic


# ---------------------------------------------------------------- events

static func all_events() -> Array[EventData]:
	if _events.is_empty():
		for path: String in list_resource_paths(EVENT_DIR, true):
			var res: Resource = load(path)
			if res is EventData:
				_events.append(res)
			else:
				push_warning("DataRegistry: %s is not an EventData." % path)
	return _events


static func get_event(id: StringName) -> EventData:
	for event: EventData in all_events():
		if event.id == id:
			return event
	return null


# ---------------------------------------------------------------- cache

## Clears caches (useful for hot-reloading data while developing).
static func clear_cache() -> void:
	_characters.clear()
	_characters_by_id.clear()
	_cards_by_id.clear()
	_enemies_by_id.clear()
	_relics_by_id.clear()
	_events.clear()
	_cards_loaded = false
	_enemies_loaded = false
	_relics_loaded = false


static func _load_characters() -> void:
	_characters.clear()
	_characters_by_id.clear()
	for path: String in list_resource_paths(CHARACTER_DIR):
		var res: Resource = load(path)
		if not (res is CharacterData):
			push_warning("DataRegistry: %s is not a CharacterData." % path)
			continue
		var character: CharacterData = res
		if character.id == &"" or _characters_by_id.has(character.id):
			push_warning("DataRegistry: missing or duplicate character id in %s." % path)
			continue
		_characters.append(character)
		_characters_by_id[character.id] = character
	_characters.sort_custom(func(a: CharacterData, b: CharacterData) -> bool:
		return a.sort_order < b.sort_order)


static func _ensure_cards() -> void:
	if _cards_loaded:
		return
	_cards_loaded = true
	for path: String in list_resource_paths(CARD_DIR, true):
		var res: Resource = load(path)
		if not (res is CardData):
			push_warning("DataRegistry: %s is not a CardData." % path)
			continue
		var card: CardData = res
		if card.id == &"" or _cards_by_id.has(card.id):
			push_warning("DataRegistry: missing or duplicate card id in %s." % path)
			continue
		_cards_by_id[card.id] = card


static func _ensure_enemies() -> void:
	if _enemies_loaded:
		return
	_enemies_loaded = true
	for path: String in list_resource_paths(ENEMY_DIR, true):
		var res: Resource = load(path)
		if not (res is EnemyData):
			push_warning("DataRegistry: %s is not an EnemyData." % path)
			continue
		var enemy: EnemyData = res
		if enemy.id == &"" or _enemies_by_id.has(enemy.id):
			push_warning("DataRegistry: missing or duplicate enemy id in %s." % path)
			continue
		_enemies_by_id[enemy.id] = enemy


## Returns loadable resource paths (.tres/.res) in a folder, sorted, remap-safe.
static func list_resource_paths(dir_path: String, recursive: bool = false) -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		push_error("DataRegistry: cannot open %s" % dir_path)
		return paths
	for file_name: String in dir.get_files():
		var clean: String = file_name.trim_suffix(".remap")
		if clean.ends_with(".tres") or clean.ends_with(".res"):
			var full: String = dir_path.path_join(clean)
			if not paths.has(full):
				paths.append(full)
	if recursive:
		for sub: String in dir.get_directories():
			paths.append_array(list_resource_paths(dir_path.path_join(sub), true))
	paths.sort()
	return paths
