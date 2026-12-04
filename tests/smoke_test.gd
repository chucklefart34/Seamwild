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
	_check_maps()
	_check_run_flow()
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
	# Every Wanderer's starter deck + starting relic, and their full card pool, must work too.
	for character: CharacterData in DataRegistry.characters():
		var relics: Array[RelicData] = DataRegistry.relics_from_ids([character.starting_relic_id])
		var starter: Array[CardData] = DataRegistry.cards_from_ids(character.starter_deck)
		var pool_deck: Array[CardData] = []
		pool_deck.append_array(starter)
		pool_deck.append_array(DataRegistry.reward_pool(character.id))
		for enemy: EnemyData in all_enemies:
			_simulate(enemy, starter, character, 7, relics)
			_simulate(enemy, pool_deck, character, 8, relics)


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


func _check_maps() -> void:
	for seed_value: int in range(1, 301):
		var map: Dictionary = QuiltMap.generate(seed_value, 1)
		var nodes: Array[Vector2i] = QuiltMap.all_nodes(map)
		if QuiltMap.reachable(map, Vector2i(-1, -1)).is_empty():
			_fail("map %d: no start nodes" % seed_value)
		for pos: Vector2i in nodes:
			var t: int = QuiltMap.node_type(map, pos)
			if t < 0:
				_fail("map %d: untyped node %s" % [seed_value, pos])
			if pos.x < QuiltMap.BOSS_ROW and QuiltMap.next_of(map, pos).is_empty():
				_fail("map %d: dead end at %s" % [seed_value, pos])
			if pos.x == QuiltMap.BOSS_ROW and t != QuiltMap.NodeType.BOSS:
				_fail("map %d: non-boss in boss row" % seed_value)
			if pos.x == QuiltMap.REST_ROW and t != QuiltMap.NodeType.REST:
				_fail("map %d: row %d should be Hearths" % [seed_value, pos.x])
			if t == QuiltMap.NodeType.ELITE and pos.x < QuiltMap.FIRST_ELITE_ROW:
				_fail("map %d: early elite" % seed_value)
			if t == QuiltMap.NodeType.BOSS and pos.x != QuiltMap.BOSS_ROW:
				_fail("map %d: stray boss" % seed_value)
	print("maps checked: 300")


## Walks a whole run through the map using RunManager, resolving every node type.
func _check_run_flow() -> void:
	var wren: CharacterData = DataRegistry.get_character(&"wren")
	RunManager.start_new_run(wren, 777)
	RunManager.current_run.gold = 999
	var types_seen: Dictionary = {}
	var steps: int = 0
	while steps < 20:
		steps += 1
		var options: Array[Vector2i] = RunManager.reachable_nodes()
		if options.is_empty():
			_fail("run flow: no reachable nodes at %s" % RunManager.current_node())
			break
		var pos: Vector2i = options[steps % options.size()]
		var scene: StringName = RunManager.enter_node(pos)
		if scene == &"" or not GameManager.SCENES.has(scene):
			_fail("run flow: bad scene for %s" % pos)
			break
		var t: int = RunManager.current_node_type()
		types_seen[QuiltMap.type_name(t)] = true
		if RunManager.current_run.floor_index != pos.x + 1:
			_fail("run flow: floor mismatch")
		if scene == &"combat":
			if not RunManager.has_pending_combat():
				_fail("run flow: combat node without enemy")
			RunManager.complete_combat(RunManager.current_run.current_hp, 10)
			if t == QuiltMap.NodeType.BOSS:
				RunManager.end_run(true)
				break
		elif scene == &"shop":
			var stock: Dictionary = RunManager.shop_stock()
			if (stock["cards"] as Array).is_empty():
				_fail("run flow: empty shop")
			var deck_before: int = RunManager.current_run.deck.size()
			if not RunManager.shop_buy("cards", 0) or RunManager.current_run.deck.size() != deck_before + 1:
				_fail("run flow: shop purchase failed")
			if not RunManager.shop_remove_card(0):
				_fail("run flow: card removal failed")
			RunManager.finish_node()
		elif scene == &"event":
			var event: EventData = RunManager.current_event()
			if event == null or event.get_options().is_empty():
				_fail("run flow: event missing")
			else:
				for option: EventOptionData in event.get_options():
					if not option.remove_card and RunManager.can_choose_option(option):
						RunManager.apply_event_option(option)
						break
			RunManager.finish_node()
		else:
			RunManager.finish_node()
	if RunManager.has_active_run():
		_fail("run flow: boss not reached in 20 steps")
		RunManager.end_run(false)
	elif not bool(RunManager.last_result.get("victory", false)):
		_fail("run flow: run did not end in victory")
	print("run flow ok, node types visited: %s" % ", ".join(PackedStringArray(types_seen.keys())))
	# Shop directly (the walk above may not pass a Peddler).
	RunManager.start_new_run(wren, 779)
	RunManager.current_run.gold = 999
	var stock: Dictionary = RunManager.shop_stock()
	if (stock["cards"] as Array).size() != 5 or (stock["relics"] as Array).is_empty():
		_fail("shop stock incomplete")
	var deck_size: int = RunManager.current_run.deck.size()
	if not RunManager.shop_buy("cards", 0) or not RunManager.shop_buy("relics", 0):
		_fail("shop purchase failed")
	if RunManager.shop_buy("cards", 0):
		_fail("bought a sold item twice")
	if not RunManager.shop_remove_card(0) or RunManager.shop_remove_card(0):
		_fail("card removal should work exactly once per shop")
	if RunManager.current_run.deck.size() != deck_size:
		_fail("deck size after buy + remove is wrong")
	for item: Variant in stock["cards"]:
		var card: CardData = DataRegistry.get_card(StringName(str((item as Dictionary)["id"])))
		if card.character_pool != &"" and card.character_pool != &"wren":
			_fail("shop offered another Wanderer's card: %s" % card.id)
	RunManager.end_run(false)
	# Every event option must apply cleanly.
	RunManager.start_new_run(wren, 778)
	RunManager.current_run.gold = 999
	for event: EventData in DataRegistry.all_events():
		for option: EventOptionData in event.get_options():
			RunManager.apply_event_option(option)
	RunManager.end_run(false)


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
	RunManager.enter_node(RunManager.reachable_nodes()[0])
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
