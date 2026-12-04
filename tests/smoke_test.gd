extends Node
## Headless smoke test, run by CI:  godot --headless --path . res://tests/smoke_test.tscn
## Runs with autoloads active. Exits 0 on success, 1 on any failure.
##  1. Every script compiles and every data resource loads.
##  2. Every enemy can be fought to a finish by a simple bot without errors.
##  3. Every screen scene can be instantiated.

var _failures: PackedStringArray = PackedStringArray()


func _ready() -> void:
	print("== Seamwild smoke test ==")
	_check_scripts("res://scripts")
	_check_resources("res://data")
	_check_combat()
	_check_scenes()
	if _failures.is_empty():
		print("SMOKE TEST PASSED")
		get_tree().quit(0)
	else:
		for failure: String in _failures:
			printerr("FAIL: " + failure)
		printerr("SMOKE TEST FAILED (%d)" % _failures.size())
		get_tree().quit(1)


func _fail(message: String) -> void:
	_failures.append(message)


func _files(dir_path: String, extension: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return out
	for file_name: String in dir.get_files():
		var clean: String = file_name.trim_suffix(".remap")
		if clean.ends_with(extension):
			out.append(dir_path.path_join(clean))
	for sub: String in dir.get_directories():
		out.append_array(_files(dir_path.path_join(sub), extension))
	return out


func _check_scripts(root: String) -> void:
	var count: int = 0
	for path: String in _files(root, ".gd"):
		var script: GDScript = load(path) as GDScript
		count += 1
		if script == null or not script.can_instantiate():
			_fail("script does not compile: " + path)
	print("scripts checked: %d" % count)


func _check_resources(root: String) -> void:
	var count: int = 0
	for path: String in _files(root, ".tres"):
		var res: Resource = load(path)
		count += 1
		if res == null:
			_fail("resource failed to load: " + path)
		elif res.get_script() == null:
			_fail("resource has no script: " + path)
	print("resources checked: %d" % count)
	for card: CardData in DataRegistry.all_cards():
		if card.display_name == "":
			_fail("card without a name: %s" % card.id)
	if DataRegistry.characters().is_empty():
		_fail("no characters found")
	if DataRegistry.enemies_of_tier(EnemyData.Tier.NORMAL).is_empty():
		_fail("no normal enemies found")
	for card: CardData in DataRegistry.all_cards():
		if card.upgraded_id != &"" and DataRegistry.get_card(card.upgraded_id) == null:
			_fail("card %s upgrades to missing %s" % [card.id, card.upgraded_id])
		for effect: EffectData in card.get_effects():
			if (effect.kind == EffectData.Kind.CREATE_CARD or effect.kind == EffectData.Kind.PLACE_STRUCTURE) \
					and effect.card == null:
				_fail("card %s has an effect missing its card" % card.id)
	for character: CharacterData in DataRegistry.characters():
		if DataRegistry.cards_from_ids(character.starter_deck).size() != character.starter_deck.size():
			_fail("starter deck of %s has unknown cards" % character.id)
		if character.starting_relic_id != &"" and DataRegistry.get_relic(character.starting_relic_id) == null:
			_fail("starting relic of %s missing" % character.id)
	if DataRegistry.all_relics().is_empty():
		_fail("no relics found")


func _check_combat() -> void:
	var wren: CharacterData = DataRegistry.get_character(&"wren")
	if wren == null:
		_fail("wren missing")
		return
	var all_enemies: Array[EnemyData] = []
	for tier: int in [EnemyData.Tier.NORMAL, EnemyData.Tier.ELITE, EnemyData.Tier.BOSS]:
		all_enemies.append_array(DataRegistry.enemies_of_tier(tier))
	var deck: Array[CardData] = DataRegistry.cards_from_ids(wren.starter_deck)
	# A stronger deck too, so every reward card gets exercised.
	var big_deck: Array[CardData] = []
	big_deck.append_array(deck)
	big_deck.append_array(DataRegistry.reward_pool())
	var starter_relics: Array[RelicData] = DataRegistry.relics_from_ids([wren.starting_relic_id])
	var every_relic: Array[RelicData] = DataRegistry.all_relics()
	var upgraded_deck: Array[CardData] = []
	for card: CardData in big_deck:
		var up: CardData = DataRegistry.get_card(card.upgraded_id) if card.upgraded_id != &"" else null
		upgraded_deck.append(up if up != null else card)
	for enemy: EnemyData in all_enemies:
		for seed_value: int in [1, 2, 3]:
			_simulate(enemy, deck, wren, seed_value, starter_relics)
			_simulate(enemy, big_deck, wren, seed_value + 100, every_relic)
			_simulate(enemy, upgraded_deck, wren, seed_value + 200, every_relic)
	# Every Wanderer's starter deck + starting relic must work too.
	for character: CharacterData in DataRegistry.characters():
		_simulate(all_enemies[0], DataRegistry.cards_from_ids(character.starter_deck), character, 7,
			DataRegistry.relics_from_ids([character.starting_relic_id]))


func _simulate(enemy: EnemyData, deck: Array[CardData], character: CharacterData, seed_value: int,
		relics: Array[RelicData]) -> void:
	var c: CombatController = CombatController.new()
	c.setup(enemy, deck, character.max_hp, character.max_hp, character.mechanic, seed_value, relics)
	c.start_combat()
	c.start_player_turn()
	var turns: int = 0
	while not c.is_over() and turns < 60:
		turns += 1
		var played: bool = true
		var safety: int = 0
		while played and safety < 20 and not c.is_over():
			played = false
			safety += 1
			for i: int in c.state.deck.hand.size():
				if not c.can_play(i):
					continue
				var card: CardData = c.state.deck.hand[i]
				for target: Dictionary in c.all_candidate_targets():
					if c.is_valid_target(card, target):
						var events: Array[Dictionary] = c.play_card(i, target)
						if events.is_empty():
							_fail("legal play returned no events: %s vs %s" % [card.id, enemy.id])
						played = true
						break
				if played:
					break
		c.end_player_turn()
		for lane: int in CombatController.LANE_COUNT:
			c.clash_lane(lane)
		if not c.is_over():
			c.begin_enemy_phase()
			for lane: int in CombatController.LANE_COUNT:
				c.minion_strike(lane)
			c.foe_action()
			c.end_of_round()
			c.start_player_turn()
		var s: CombatState = c.state
		if s.hero_hp < 0 or s.foe_hp < 0 or s.spark < 0:
			_fail("negative stat vs %s" % enemy.id)
		var total_cards: int = s.deck.draw_pile.size() + s.deck.hand.size() + s.deck.discard.size()
		for lane_state: LaneState in s.lanes:
			if lane_state.ally != null:
				total_cards += 1
			if lane_state.structure != null:
				total_cards += 1
		if total_cards != deck.size() + s.cards_created:
			_fail("card count drifted (%d != %d) vs %s" % [total_cards, deck.size() + s.cards_created, enemy.id])
			return
	if not c.is_over():
		_fail("combat vs %s (seed %d) did not finish in 60 turns" % [enemy.id, seed_value])
	else:
		print("  %s seed %d (%d cards, %d relics): %s in %d turns, %d HP left" % [enemy.id, seed_value,
			deck.size(), relics.size(),
			"win" if c.state.outcome == CombatState.Outcome.VICTORY else "loss", turns, c.state.hero_hp])


func _check_scenes() -> void:
	# Combat needs a run with a pending fight.
	var wren: CharacterData = DataRegistry.get_character(&"wren")
	RunManager.start_new_run(wren, 12345)
	if RunManager.get_relics().is_empty():
		_fail("new run has no starting relic")
	var upgradable: Array[int] = RunManager.upgradable_indices()
	if upgradable.is_empty() or not RunManager.upgrade_card(upgradable[0]):
		_fail("upgrading a starter card failed")
	RunManager.obtain_relic(&"thimble_of_plenty")
	if RunManager.current_run.max_hp != wren.max_hp + 8:
		_fail("Thimble of Plenty did not raise max HP")
	RunManager.begin_combat(RunManager.pick_skirmish())
	for path: String in _files("res://scenes", ".tscn"):
		var packed: PackedScene = load(path) as PackedScene
		if packed == null:
			_fail("scene failed to load: " + path)
			continue
		var node: Node = packed.instantiate()
		if node == null:
			_fail("scene failed to instantiate: " + path)
			continue
		add_child(node)
		node.queue_free()
		print("scene ok: " + path)
	RunManager.end_run(false)
