extends Node
## Owns the active RunState: start, resume, save, abandon and finish runs.
## Also awards meta progression (Spool XP, stats, unlocks) when a run ends.

const XP_PER_FLOOR: int = 10
const XP_FOR_WIN: int = 150
const XP_PER_LEVEL: int = 250
const MAX_SPOOL_LEVEL: int = 10

var current_run: RunState = null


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


## Picks this floor's skirmish deterministically from the seed (no rerolling by quitting).
## Milestone 4 replaces this with the map's encounter for the chosen node.
func pick_skirmish() -> EnemyData:
	var pool: Array[EnemyData] = DataRegistry.enemies_of_tier(EnemyData.Tier.NORMAL)
	if pool.is_empty() or current_run == null:
		return null
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = current_run.run_seed + current_run.floor_index * 31337
	return pool[rng.randi_range(0, pool.size() - 1)]


func begin_combat(enemy: EnemyData) -> void:
	if current_run == null or enemy == null:
		return
	current_run.map_data["pending_combat"] = String(enemy.id)
	SaveManager.mark_seen("seen_enemies", enemy.id)
	save_run()


## Called on victory: carries HP over, pays out, advances a floor.
func complete_combat(hero_hp: int, gold_reward: int) -> void:
	if current_run == null:
		return
	current_run.current_hp = clampi(hero_hp, 1, current_run.max_hp)
	current_run.gold += maxi(0, gold_reward)
	current_run.floor_index += 1
	current_run.map_data.erase("pending_combat")
	SaveManager.set_stat_max("best_floor", current_run.floor_index)
	SaveManager.save_profile()
	save_run()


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


## Relics offered after a fight: every 3rd floor (Milestone 4 moves this to elites/treasure).
func relic_reward_due() -> bool:
	return current_run != null and current_run.floor_index > 0 and current_run.floor_index % 3 == 0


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
