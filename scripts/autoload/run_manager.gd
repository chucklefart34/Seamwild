extends Node
## Owns the active RunState: start, resume, save, abandon and finish runs.
## Also awards meta progression (Spool XP, stats, unlocks) when a run ends.

const XP_PER_FLOOR: int = 10
const XP_FOR_WIN: int = 150
const XP_PER_LEVEL: int = 250
const MAX_SPOOL_LEVEL: int = 10

var current_run: RunState = null
## Summary of the most recently finished run, shown by the run-end screen.
var last_result: Dictionary = {}


func _ready() -> void:
	var data: Dictionary = SaveManager.load_dict(SaveManager.KEY_RUN)
	if data.is_empty():
		return
	var run: RunState = RunState.from_dict(data)
	if run.is_valid():
		current_run = run
	else:
		push_warning("RunManager: saved run is invalid (unknown character or 0 HP); discarding.")
		SaveManager.delete_save(SaveManager.KEY_RUN)


func has_active_run() -> bool:
	return current_run != null


func start_new_run(character: CharacterData, seed_override: int = 0) -> RunState:
	assert(character != null, "start_new_run needs a character")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()

	var run: RunState = RunState.new()
	run.run_seed = seed_override if seed_override != 0 else int(rng.randi() & 0x7FFFFFFF)
	run.character_id = character.id
	run.max_hp = character.max_hp
	run.current_hp = character.max_hp
	run.gold = character.starting_gold
	run.deck = character.starter_deck.duplicate()
	run.started_unix = int(Time.get_unix_time_from_system())

	current_run = run
	if character.starting_relic_id != &"":
		obtain_relic(character.starting_relic_id, false)
	SaveManager.add_stat("runs_started")
	SaveManager.save_profile()
	save_run()
	EventBus.run_started.emit(run)
	return run


func save_run() -> void:
	if current_run == null:
		return
	SaveManager.save_dict(SaveManager.KEY_RUN, current_run.to_dict())


# ---------------------------------------------------------------- combat hand-off

## Enemy id of the fight in progress (saved, so leaving and returning restarts the same fight).
func pending_combat_id() -> StringName:
	if current_run == null:
		return &""
	return StringName(str(current_run.map_data.get("pending_combat", "")))


func has_pending_combat() -> bool:
	return pending_combat_id() != &""


func begin_combat(enemy: EnemyData) -> void:
	if current_run == null or enemy == null:
		return
	current_run.map_data["pending_combat"] = String(enemy.id)
	SaveManager.mark_seen("seen_enemies", enemy.id)
	save_run()


## Called on victory: carries HP over, pays out, resolves the map node.
func complete_combat(hero_hp: int, gold_reward: int) -> void:
	if current_run == null:
		return
	current_run.current_hp = clampi(hero_hp, 1, current_run.max_hp)
	current_run.gold += maxi(0, gold_reward)
	finish_node()


# ---------------------------------------------------------------- map & nodes

## Generates the act's map on first use.
func get_map() -> Dictionary:
	if current_run == null:
		return {}
	if not current_run.map_data.has("map"):
		current_run.map_data["map"] = QuiltMap.generate(current_run.run_seed * 31 + current_run.act * 7,
			current_run.act)
		save_run()
	return current_run.map_data["map"]


## Map position of the node you're on, or (-1, -1) before the first node.
func current_node() -> Vector2i:
	if current_run == null:
		return Vector2i(-1, -1)
	var raw: Variant = current_run.map_data.get("current", [])
	if raw is Array and (raw as Array).size() == 2:
		return Vector2i(int(raw[0]), int(raw[1]))
	return Vector2i(-1, -1)


func current_node_type() -> int:
	return QuiltMap.node_type(get_map(), current_node())


## True once the current node's screen has been completed.
func is_node_done() -> bool:
	return current_run == null or bool(current_run.map_data.get("node_done", true))


func reachable_nodes() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if current_run == null or not is_node_done():
		return out
	return QuiltMap.reachable(get_map(), current_node())


func visited_nodes() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if current_run == null:
		return out
	for raw: Variant in current_run.map_data.get("visited", []):
		if raw is Array and (raw as Array).size() == 2:
			out.append(Vector2i(int(raw[0]), int(raw[1])))
	return out


## Moves onto a node. Returns the scene id to open, or &"" if the move is not allowed.
func enter_node(pos: Vector2i) -> StringName:
	if not reachable_nodes().has(pos):
		return &""
	var map: Dictionary = get_map()
	var t: int = QuiltMap.node_type(map, pos)
	current_run.map_data["current"] = [pos.x, pos.y]
	current_run.map_data["node_done"] = false
	var visited: Array = current_run.map_data.get("visited", [])
	visited.append([pos.x, pos.y])
	current_run.map_data["visited"] = visited
	for key: String in ["pending_combat", "shop", "event", "treasure", "event_done"]:
		current_run.map_data.erase(key)
	current_run.floor_index = pos.x + 1
	SaveManager.set_stat_max("best_floor", current_run.floor_index)
	if t == QuiltMap.NodeType.COMBAT or t == QuiltMap.NodeType.ELITE or t == QuiltMap.NodeType.BOSS:
		begin_combat(enemy_for_node(t, pos))
	save_run()
	return scene_for_current_node()


## Screen for the node you're on (used by Continue / Resume too).
func scene_for_current_node() -> StringName:
	var t: int = current_node_type()
	if t == QuiltMap.NodeType.COMBAT or t == QuiltMap.NodeType.ELITE or t == QuiltMap.NodeType.BOSS:
		return &"combat"
	if t == QuiltMap.NodeType.REST:
		return &"rest"
	if t == QuiltMap.NodeType.TREASURE:
		return &"treasure"
	if t == QuiltMap.NodeType.SHOP:
		return &"shop"
	if t == QuiltMap.NodeType.EVENT:
		return &"event"
	return &"map"


func finish_node() -> void:
	if current_run == null:
		return
	current_run.map_data["node_done"] = true
	current_run.map_data.erase("pending_combat")
	save_run()


func enemy_for_node(t: int, pos: Vector2i) -> EnemyData:
	var tier: int = EnemyData.Tier.NORMAL
	if t == QuiltMap.NodeType.ELITE:
		tier = EnemyData.Tier.ELITE
	elif t == QuiltMap.NodeType.BOSS:
		tier = EnemyData.Tier.BOSS
	var pool: Array[EnemyData] = DataRegistry.enemies_of_tier(tier)
	if pool.is_empty():
		pool = DataRegistry.enemies_of_tier(EnemyData.Tier.NORMAL)
	if pool.is_empty():
		return null
	var rng: RandomNumberGenerator = node_rng(pos, 1)
	return pool[rng.randi_range(0, pool.size() - 1)]


## Deterministic RNG per node and purpose, so quitting and returning never rerolls anything.
func node_rng(pos: Vector2i, purpose: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = current_run.run_seed + current_run.act * 1000003 + pos.x * 7919 + pos.y * 104729 + purpose * 31
	return rng


# ---------------------------------------------------------------- shop

const CARD_PRICES: Dictionary = {CardData.Rarity.COMMON: 50, CardData.Rarity.UNCOMMON: 75, CardData.Rarity.RARE: 150}
const RELIC_PRICES: Dictionary = {RelicData.Rarity.COMMON: 150, RelicData.Rarity.UNCOMMON: 200, RelicData.Rarity.RARE: 260}
const REMOVAL_BASE_PRICE: int = 75
const REMOVAL_PRICE_STEP: int = 25


## The Peddler's stock for the current node; generated once and saved (sold items stay sold).
func shop_stock() -> Dictionary:
	if current_run.map_data.has("shop"):
		return current_run.map_data["shop"]
	var rng: RandomNumberGenerator = node_rng(current_node(), 3)
	var cards: Array = []
	var pool: Array[CardData] = DataRegistry.reward_pool(current_run.character_id)
	for i: int in 5:
		if pool.is_empty():
			break
		var card: CardData = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(card)
		var price: int = int(CARD_PRICES.get(card.rarity, 60)) + rng.randi_range(-6, 6)
		cards.append({"id": String(card.id), "price": price, "sold": false})
	var relics: Array = []
	for relic: RelicData in relic_choices(rng, 2):
		var price: int = int(RELIC_PRICES.get(relic.rarity, 180)) + rng.randi_range(-10, 10)
		relics.append({"id": String(relic.id), "price": price, "sold": false})
	var removals: int = int(current_run.map_data.get("removals", 0))
	var stock: Dictionary = {
		"cards": cards,
		"relics": relics,
		"removal_price": REMOVAL_BASE_PRICE + removals * REMOVAL_PRICE_STEP,
		"removal_used": false,
	}
	current_run.map_data["shop"] = stock
	save_run()
	return stock


## Buys stock entry `index` from list "cards" or "relics". Returns true on success.
func shop_buy(list_name: String, index: int) -> bool:
	var stock: Dictionary = shop_stock()
	var items: Array = stock.get(list_name, [])
	if index < 0 or index >= items.size():
		return false
	var item: Dictionary = items[index]
	var price: int = int(item["price"])
	if bool(item["sold"]) or current_run.gold < price:
		return false
	current_run.gold -= price
	item["sold"] = true
	if list_name == "cards":
		add_card_to_deck(StringName(str(item["id"])))
	else:
		obtain_relic(StringName(str(item["id"])))
	save_run()
	return true


func shop_remove_card(deck_index: int) -> bool:
	var stock: Dictionary = shop_stock()
	var price: int = int(stock["removal_price"])
	if bool(stock["removal_used"]) or current_run.gold < price or current_run.deck.size() <= 1:
		return false
	current_run.gold -= price
	stock["removal_used"] = true
	current_run.map_data["removals"] = int(current_run.map_data.get("removals", 0)) + 1
	remove_card_at(deck_index)
	save_run()
	return true


# ---------------------------------------------------------------- events

## The Curio for the current node; picked once (avoiding repeats this run) and saved.
func current_event() -> EventData:
	var saved: String = str(current_run.map_data.get("event", ""))
	if saved != "":
		return DataRegistry.get_event(StringName(saved))
	var seen: Array = current_run.map_data.get("seen_events", [])
	var pool: Array[EventData] = []
	for event: EventData in DataRegistry.all_events():
		if not seen.has(String(event.id)):
			pool.append(event)
	if pool.is_empty():
		pool = DataRegistry.all_events()
	if pool.is_empty():
		return null
	var event: EventData = pool[node_rng(current_node(), 4).randi_range(0, pool.size() - 1)]
	seen.append(String(event.id))
	current_run.map_data["seen_events"] = seen
	current_run.map_data["event"] = String(event.id)
	save_run()
	return event


func can_choose_option(option: EventOptionData) -> bool:
	return current_run.gold >= option.min_gold


## Applies an option's outcomes (except remove_card, which the UI handles with a picker).
## Returns extra lines describing what happened.
func apply_event_option(option: EventOptionData) -> PackedStringArray:
	var notes: PackedStringArray = PackedStringArray()
	var rng: RandomNumberGenerator = node_rng(current_node(), 5)
	if option.gold_delta != 0:
		gain_gold(option.gold_delta)
		notes.append("%+d Buttons" % option.gold_delta)
	if option.hp_delta != 0:
		change_hp(option.hp_delta)
		notes.append("%+d HP" % option.hp_delta)
	if option.heal_percent > 0:
		var amount: int = ceili(current_run.max_hp * option.heal_percent / 100.0)
		change_hp(amount)
		notes.append("+%d HP" % amount)
	if option.max_hp_delta != 0:
		change_max_hp(option.max_hp_delta)
		notes.append("%+d max HP" % option.max_hp_delta)
	if option.add_card_id != &"" and DataRegistry.get_card(option.add_card_id) != null:
		add_card_to_deck(option.add_card_id)
		notes.append("Added %s to your deck" % DataRegistry.get_card(option.add_card_id).display_name)
	if option.add_random_card:
		var card: CardData = random_reward_card(rng)
		if card != null:
			add_card_to_deck(card.id)
			notes.append("Added %s to your deck" % card.display_name)
	for i: int in option.upgrade_random_count:
		var options: Array[int] = upgradable_indices()
		if options.is_empty():
			break
		var index: int = options[rng.randi_range(0, options.size() - 1)]
		var before: String = DataRegistry.get_card(current_run.deck[index]).display_name
		upgrade_card(index)
		notes.append("Upgraded %s" % before)
	var relic_id: StringName = option.relic_id
	if option.random_relic:
		var picks: Array[RelicData] = relic_choices(rng, 1)
		relic_id = picks[0].id if not picks.is_empty() else &""
		if relic_id == &"":
			gain_gold(50)
			notes.append("+50 Buttons (no relics left)")
	if relic_id != &"" and DataRegistry.get_relic(relic_id) != null:
		obtain_relic(relic_id, false)
		notes.append("Gained %s" % DataRegistry.get_relic(relic_id).display_name)
	save_run()
	return notes


# ---------------------------------------------------------------- run resources

func gain_gold(amount: int) -> void:
	current_run.gold = maxi(0, current_run.gold + amount)


func change_hp(amount: int) -> void:
	current_run.current_hp = clampi(current_run.current_hp + amount, 1, current_run.max_hp)


func change_max_hp(amount: int) -> void:
	current_run.max_hp = maxi(1, current_run.max_hp + amount)
	current_run.current_hp = clampi(current_run.current_hp + maxi(0, amount), 1, current_run.max_hp)


func remove_card_at(deck_index: int) -> void:
	if deck_index >= 0 and deck_index < current_run.deck.size():
		current_run.deck.remove_at(deck_index)


func random_reward_card(rng: RandomNumberGenerator) -> CardData:
	var pool: Array[CardData] = DataRegistry.reward_pool(current_run.character_id)
	return pool[rng.randi_range(0, pool.size() - 1)] if not pool.is_empty() else null


# ---------------------------------------------------------------- relics & upgrades

func get_relics() -> Array[RelicData]:
	var out: Array[RelicData] = []
	if current_run != null:
		out = DataRegistry.relics_from_ids(current_run.relics)
	return out


## Adds a relic (once) and applies one-time bonuses such as max HP.
func obtain_relic(relic_id: StringName, save: bool = true) -> void:
	var relic: RelicData = DataRegistry.get_relic(relic_id)
	if current_run == null or relic == null or current_run.relics.has(relic_id):
		return
	current_run.relics.append(relic_id)
	if relic.bonus_max_hp != 0:
		current_run.max_hp = maxi(1, current_run.max_hp + relic.bonus_max_hp)
		current_run.current_hp = clampi(current_run.current_hp + relic.bonus_max_hp, 1, current_run.max_hp)
	SaveManager.mark_seen("seen_relics", relic_id)
	if save:
		save_run()


func relic_choices(rng: RandomNumberGenerator, count: int) -> Array[RelicData]:
	var pool: Array[RelicData] = []
	for relic: RelicData in DataRegistry.all_relics():
		if relic.rarity != RelicData.Rarity.STARTER and not current_run.relics.has(relic.id):
			pool.append(relic)
	var picks: Array[RelicData] = []
	while picks.size() < count and not pool.is_empty():
		var index: int = rng.randi_range(0, pool.size() - 1)
		picks.append(pool[index])
		pool.remove_at(index)
	return picks


## Deck indices whose card has an upgraded version.
func upgradable_indices() -> Array[int]:
	var out: Array[int] = []
	if current_run == null:
		return out
	for i: int in current_run.deck.size():
		var card: CardData = DataRegistry.get_card(current_run.deck[i])
		if card != null and card.upgraded_id != &"" and DataRegistry.get_card(card.upgraded_id) != null:
			out.append(i)
	return out


func upgrade_card(deck_index: int) -> bool:
	if not upgradable_indices().has(deck_index):
		return false
	var card: CardData = DataRegistry.get_card(current_run.deck[deck_index])
	current_run.deck[deck_index] = card.upgraded_id
	save_run()
	return true


func add_card_to_deck(card_id: StringName) -> void:
	if current_run == null or DataRegistry.get_card(card_id) == null:
		return
	current_run.deck.append(card_id)
	SaveManager.mark_seen("seen_cards", card_id)
	save_run()


## Ends the run as a defeat (player gave up). Still grants progress for floors reached.
func abandon_run() -> void:
	if current_run == null:
		return
	end_run(false)


## Finishes the current run, records results, evaluates unlocks, deletes the run save.
## Returns the ids of characters unlocked by this result.
func end_run(victory: bool) -> Array[StringName]:
	var newly_unlocked: Array[StringName] = []
	if current_run == null:
		return newly_unlocked
	var run: RunState = current_run
	current_run = null
	SaveManager.delete_save(SaveManager.KEY_RUN)

	var floor_reached: int = run.floor_index
	var score: int = calculate_score(run, victory)
	SaveManager.add_stat("runs_won" if victory else "runs_lost")
	SaveManager.set_stat_max("best_floor", floor_reached)
	SaveManager.set_stat_max("best_score", score)
	SaveManager.record_best_run({
		"character": String(run.character_id),
		"victory": victory,
		"floor": floor_reached,
		"score": score,
		"unix": int(Time.get_unix_time_from_system()),
	})

	var progress: Dictionary = SaveManager.get_character_progress(run.character_id)
	var xp: int = int(progress.get("xp", 0)) + floor_reached * XP_PER_FLOOR + (XP_FOR_WIN if victory else 0)
	progress["xp"] = xp
	progress["level"] = mini(MAX_SPOOL_LEVEL, floori(float(xp) / XP_PER_LEVEL))
	if victory:
		progress["wins"] = int(progress.get("wins", 0)) + 1

	for character: CharacterData in DataRegistry.characters():
		if SaveManager.is_character_unlocked(character):
			continue
		if _meets_unlock(character):
			SaveManager.unlock_character(character.id)
			newly_unlocked.append(character.id)

	SaveManager.save_profile()
	var character: CharacterData = DataRegistry.get_character(run.character_id)
	last_result = {
		"victory": victory,
		"character": character.display_name if character else String(run.character_id),
		"floor": floor_reached,
		"score": score,
		"deck_size": run.deck.size(),
		"relics": run.relics.size(),
		"unlocked": newly_unlocked,
	}
	EventBus.run_ended.emit(victory, newly_unlocked)
	return newly_unlocked


func calculate_score(run: RunState, victory: bool) -> int:
	return run.floor_index * 25 + (run.act - 1) * 200 + (500 if victory else 0) + floori(run.gold / 10.0)


func _meets_unlock(character: CharacterData) -> bool:
	if character.unlock_type == CharacterData.UnlockType.REACH_FLOOR:
		return SaveManager.get_stat("best_floor") >= character.unlock_value
	if character.unlock_type == CharacterData.UnlockType.WIN_RUNS:
		return SaveManager.get_stat("runs_won") >= character.unlock_value
	return false
