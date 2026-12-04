class_name CombatController
extends RefCounted
## Pure combat rules (no nodes, no UI). The combat screen calls these step functions in order
## and plays back the returned event dictionaries as animations.
##
## Round order:
##   start_combat() -> start_player_turn() -> play_card()* -> end_player_turn()
##   -> clash_lane(0..2) -> begin_enemy_phase() -> minion_strike(0..2) -> foe_action()
##   -> end_of_round() -> start_player_turn() ...
##
## Event dictionaries always have "type"; most have "side" ("ally" | "enemy" | "hero" | "foe"),
## "lane" (-1 for hero/foe) and "amount".
##
## Targets are dictionaries: {"kind": "ally_slot"|"enemy_slot"|"hero"|"foe"|"lane"|"none", "lane": int}

const LANE_COUNT: int = 3
const HAND_SIZE: int = 5
const HAND_LIMIT: int = 10
const BASE_SPARK: int = 3
const SUMMON_FIZZLE_STITCH: int = 5
const MAX_INK: int = 5

var state: CombatState
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_uid: int = 1


func setup(enemy: EnemyData, deck_cards: Array[CardData], hero_hp: int, hero_max_hp: int,
		mechanic: int, seed_value: int, relics: Array[RelicData] = []) -> void:
	rng.seed = seed_value
	state = CombatState.new()
	state.enemy = enemy
	state.hero_hp = hero_hp
	state.hero_max_hp = hero_max_hp
	state.relics.append_array(relics)
	state.max_spark = BASE_SPARK
	state.hand_size = HAND_SIZE
	for relic: RelicData in relics:
		state.max_spark += relic.bonus_max_spark
		state.hand_size += relic.bonus_hand_size
	state.foe_hp = enemy.max_hp
	state.foe_max_hp = enemy.max_hp
	state.mechanic = mechanic

	for i: int in LANE_COUNT:
		var lane: LaneState = LaneState.new()
		if i < enemy.starting_terrain.size():
			lane.terrain = enemy.starting_terrain[i]
		state.lanes.append(lane)

	var minions: Array[CardData] = enemy.get_starting_minions()
	for i: int in minions.size():
		var lane_index: int = enemy.starting_minion_lanes[i] if i < enemy.starting_minion_lanes.size() else i
		if lane_index >= 0 and lane_index < LANE_COUNT and state.lanes[lane_index].enemy == null:
			state.lanes[lane_index].enemy = _make_unit(minions[i], false)

	state.deck = CombatDeck.new()
	state.deck.setup(deck_cards, rng)


func is_over() -> bool:
	return state.outcome != CombatState.Outcome.ONGOING


# ================================================================ turn steps

## Once per fight, before the first turn: combat-start relics.
func start_combat() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_fire_relics(RelicData.Trigger.COMBAT_START, {"kind": "none", "lane": -1}, events)
	return events


func start_player_turn() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if is_over():
		return events
	state.turn += 1
	state.hero_stitch = 0
	for i: int in LANE_COUNT:
		var lane: LaneState = state.lanes[i]
		var unit: UnitState = lane.ally
		if unit == null:
			continue
		unit.stitch = 0
		if lane.terrain == Terrain.Type.FROST and unit.affinity == Terrain.Type.FROST:
			unit.stitch += 2
			events.append(_ev("stitch", "ally", i, 2))
		if state.mechanic == CharacterData.Mechanic.ROOTED and unit.affinity != Terrain.Type.BARE \
				and unit.affinity == lane.terrain:
			unit.attack += 1
			unit.max_hp += 1
			unit.hp += 1
			events.append(_ev("rooted", "ally", i, 1))
	state.spark = state.max_spark
	var drawn: int = state.deck.draw(state.hand_size, HAND_LIMIT)
	events.append({"type": "draw", "amount": drawn})
	for i: int in LANE_COUNT:
		var structure: CardData = state.lanes[i].structure
		if structure == null or is_over():
			continue
		if state.mechanic == CharacterData.Mechanic.KINDLE:
			state.lanes[i].lumen += 1
			events.append(_ev("lumen", "lane", i, state.lanes[i].lumen))
		events.append({"type": "structure", "side": "lane", "lane": i, "amount": 0, "name": structure.display_name})
		for effect: EffectData in structure.get_structure_effects():
			_apply_effect(effect, {"kind": "lane", "lane": i}, -1, events)
	_fire_relics(RelicData.Trigger.TURN_START, {"kind": "none", "lane": -1}, events)
	_plan_intent()
	return events


func end_player_turn() -> Array[Dictionary]:
	state.deck.discard_hand()
	var events: Array[Dictionary] = []
	events.append({"type": "discard_hand"})
	return events


func clash_lane(i: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if is_over():
		return events
	var lane: LaneState = state.lanes[i]
	if lane.ally == null:
		return events
	var dmg: int = effective_attack(lane.ally, i)
	events.append(_ev("strike", "ally", i, dmg))
	if dmg > 0:
		if lane.enemy != null:
			_deal_damage("enemy", i, dmg, events)
		else:
			_deal_damage("foe", -1, dmg, events)
	return events


func begin_enemy_phase() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	state.foe_stitch = 0
	for i: int in LANE_COUNT:
		var lane: LaneState = state.lanes[i]
		if lane.enemy == null:
			continue
		lane.enemy.stitch = 0
		if lane.terrain == Terrain.Type.FROST and lane.enemy.affinity == Terrain.Type.FROST:
			lane.enemy.stitch += 2
			events.append(_ev("stitch", "enemy", i, 2))
	return events


func minion_strike(i: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if is_over():
		return events
	var lane: LaneState = state.lanes[i]
	if lane.enemy == null:
		return events
	var dmg: int = effective_attack(lane.enemy, i)
	events.append(_ev("strike", "enemy", i, dmg))
	if dmg > 0:
		if lane.ally != null:
			_deal_damage("ally", i, dmg, events)
		else:
			_deal_damage("hero", -1, dmg, events)
	return events


func foe_action() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var intent: IntentData = state.planned_intent
	if is_over() or intent == null:
		return events
	var lane_index: int = state.planned_lane

	if intent.kind == IntentData.Kind.STRIKE:
		events.append(_ev("foe_strike", "foe", lane_index, intent.amount))
		if lane_index >= 0 and state.lanes[lane_index].ally != null:
			_deal_damage("ally", lane_index, intent.amount, events)
		else:
			_deal_damage("hero", -1, intent.amount, events)
	elif intent.kind == IntentData.Kind.SUMMON:
		if lane_index < 0 or state.lanes[lane_index].enemy != null:
			lane_index = _random_lane(func(l: LaneState) -> bool: return l.enemy == null)
		if lane_index >= 0 and intent.summon != null:
			state.lanes[lane_index].enemy = _make_unit(intent.summon, false)
			events.append(_ev("summon", "enemy", lane_index, 0))
		else:
			state.foe_stitch += SUMMON_FIZZLE_STITCH
			events.append(_ev("stitch", "foe", -1, SUMMON_FIZZLE_STITCH))
	elif intent.kind == IntentData.Kind.STITCH_SELF:
		state.foe_stitch += intent.amount
		events.append(_ev("stitch", "foe", -1, intent.amount))
	elif intent.kind == IntentData.Kind.SHIFT_TERRAIN:
		if lane_index >= 0:
			state.lanes[lane_index].terrain = intent.terrain
			events.append(_ev("terrain", "lane", lane_index, intent.terrain))
	elif intent.kind == IntentData.Kind.RALLY:
		for i: int in LANE_COUNT:
			var unit: UnitState = state.lanes[i].enemy
			if unit != null:
				unit.attack += intent.amount
				events.append(_ev("buff", "enemy", i, intent.amount))

	state.intent_index += 1
	state.planned_intent = null
	state.planned_lane = -1
	return events


func end_of_round() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if is_over():
		return events
	for i: int in LANE_COUNT:
		var lane: LaneState = state.lanes[i]
		for side: String in ["ally", "enemy"]:
			var unit: UnitState = lane.unit_on(side)
			if unit == null:
				continue
			if lane.terrain == Terrain.Type.MEADOW and unit.hp < unit.max_hp:
				unit.hp += 1
				events.append(_ev("heal", side, i, 1))
			elif lane.terrain == Terrain.Type.CINDER and unit.affinity != Terrain.Type.CINDER:
				_deal_damage(side, i, 1, events)
	return events


# ================================================================ playing cards

func can_afford(card: CardData) -> bool:
	return card.cost <= state.spark


func can_play(hand_index: int) -> bool:
	if is_over() or hand_index < 0 or hand_index >= state.deck.hand.size():
		return false
	var card: CardData = state.deck.hand[hand_index]
	return can_afford(card) and has_any_target(card)


func has_any_target(card: CardData) -> bool:
	for target: Dictionary in all_candidate_targets():
		if is_valid_target(card, target):
			return true
	return false


func all_candidate_targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"kind": "none", "lane": -1}, {"kind": "hero", "lane": -1},
		{"kind": "foe", "lane": -1}]
	for i: int in LANE_COUNT:
		out.append({"kind": "ally_slot", "lane": i})
		out.append({"kind": "enemy_slot", "lane": i})
		out.append({"kind": "lane", "lane": i})
	return out


func is_valid_target(card: CardData, target: Dictionary) -> bool:
	var kind: String = str(target.get("kind", ""))
	var lane: int = int(target.get("lane", -1))
	var in_lane: bool = lane >= 0 and lane < LANE_COUNT
	var rule: int = card.target
	if rule == CardData.TargetRule.NONE:
		return kind == "none"
	if rule == CardData.TargetRule.EMPTY_ALLY_SLOT:
		return kind == "ally_slot" and in_lane and state.lanes[lane].ally == null
	if rule == CardData.TargetRule.ENEMY_LANE:
		return kind == "enemy_slot" and in_lane
	if rule == CardData.TargetRule.ALLY_UNIT_OR_HERO:
		return kind == "hero" or (kind == "ally_slot" and in_lane and state.lanes[lane].ally != null)
	if rule == CardData.TargetRule.ALLY_UNIT:
		return kind == "ally_slot" and in_lane and state.lanes[lane].ally != null
	if rule == CardData.TargetRule.ENEMY_UNIT:
		return kind == "enemy_slot" and in_lane and state.lanes[lane].enemy != null
	if rule == CardData.TargetRule.ANY_LANE:
		return kind == "lane" and in_lane
	return false


## Plays a card from hand. Returns events (empty if the play was illegal).
func play_card(hand_index: int, target: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not can_play(hand_index):
		return events
	var card: CardData = state.deck.hand[hand_index]
	if not is_valid_target(card, target):
		return events

	state.spark -= card.cost
	state.deck.hand.remove_at(hand_index)
	events.append({"type": "play", "card": card, "amount": card.cost})

	var summoned_lane: int = -1
	if card.is_creature():
		summoned_lane = int(target["lane"])
		state.lanes[summoned_lane].ally = _make_unit(card, true)
		events.append(_ev("summon", "ally", summoned_lane, 0))
	elif card.card_type == CardData.CardType.STRUCTURE:
		_place_structure(card, int(target["lane"]), events)

	for effect: EffectData in card.get_effects():
		_apply_effect(effect, target, summoned_lane, events)
		if is_over():
			break

	if card.card_type == CardData.CardType.SPELL or card.card_type == CardData.CardType.TERRAIN:
		state.deck.discard.append(card)
	if card.card_type == CardData.CardType.SPELL and state.mechanic == CharacterData.Mechanic.INK \
			and state.ink < MAX_INK:
		state.ink += 1
		events.append(_ev("ink", "hero", -1, 1))
	state.previous_card_type = card.card_type

	if summoned_lane >= 0 and not is_over():
		state.creatures_summoned += 1
		var summon_target: Dictionary = {"kind": "ally_slot", "lane": summoned_lane}
		if state.creatures_summoned == 1:
			_fire_relics(RelicData.Trigger.FIRST_SUMMON, summon_target, events)
		_fire_relics(RelicData.Trigger.ON_SUMMON, summon_target, events)
	var type_count: int = int(state.played_by_type.get(card.card_type, 0)) + 1
	state.played_by_type[card.card_type] = type_count
	var total_count: int = int(state.played_by_type.get(-1, 0)) + 1
	state.played_by_type[-1] = total_count
	if not is_over():
		_fire_card_played_relics(card, type_count, total_count, target, events)
	return events


# ================================================================ previews (for the UI)

func effective_attack(unit: UnitState, lane_index: int) -> int:
	if unit == null:
		return 0
	return maxi(0, unit.attack + Terrain.attack_modifier(state.lanes[lane_index].terrain, unit.affinity))


## Damage that will arrive at your side of this lane during the next enemy turn.
## {"amount": int, "to_hero": bool}
func incoming_preview(lane_index: int) -> Dictionary:
	var lane: LaneState = state.lanes[lane_index]
	var amount: int = effective_attack(lane.enemy, lane_index)
	var intent: IntentData = state.planned_intent
	if intent != null and intent.kind == IntentData.Kind.STRIKE and state.planned_lane == lane_index:
		amount += intent.amount
	return {"amount": amount, "to_hero": lane.ally == null}


func intent_text() -> String:
	var intent: IntentData = state.planned_intent
	if intent == null:
		return "…"
	var lane_name: String = "lane %d" % (state.planned_lane + 1)
	if intent.kind == IntentData.Kind.STRIKE:
		return "Strike %d → %s" % [intent.amount, lane_name]
	if intent.kind == IntentData.Kind.SUMMON:
		var who: String = intent.summon.display_name if intent.summon else "a minion"
		return "Summon %s → %s" % [who, lane_name]
	if intent.kind == IntentData.Kind.STITCH_SELF:
		return "Stitch up %d" % intent.amount
	if intent.kind == IntentData.Kind.SHIFT_TERRAIN:
		return "Turn %s to %s" % [lane_name, Terrain.display_name(intent.terrain)]
	if intent.kind == IntentData.Kind.RALLY:
		return "Rally: minions +%d Attack" % intent.amount
	return "…"


# ================================================================ internals

func _make_unit(card: CardData, player_owned: bool) -> UnitState:
	var unit: UnitState = UnitState.from_card(card, player_owned, _next_uid)
	_next_uid += 1
	return unit


func _ev(type: String, side: String, lane: int, amount: int) -> Dictionary:
	return {"type": type, "side": side, "lane": lane, "amount": amount}


func _plan_intent() -> void:
	var intents: Array[IntentData] = state.enemy.get_intents()
	if intents.is_empty():
		state.planned_intent = null
		state.planned_lane = -1
		return
	var intent: IntentData = intents[state.intent_index % intents.size()]
	state.planned_intent = intent
	state.planned_lane = _pick_lane(intent)


func _pick_lane(intent: IntentData) -> int:
	var rule: int = intent.lane_rule
	if rule == IntentData.LaneRule.FIXED:
		return clampi(intent.fixed_lane, 0, LANE_COUNT - 1)
	if rule == IntentData.LaneRule.STRONGEST_PLAYER_UNIT:
		var best: int = -1
		var best_attack: int = -1
		for i: int in LANE_COUNT:
			var unit: UnitState = state.lanes[i].ally
			if unit != null and effective_attack(unit, i) > best_attack:
				best_attack = effective_attack(unit, i)
				best = i
		return best if best >= 0 else rng.randi_range(0, LANE_COUNT - 1)
	if rule == IntentData.LaneRule.EMPTY_PLAYER_LANE:
		var lane: int = _random_lane(func(l: LaneState) -> bool: return l.ally == null)
		return lane if lane >= 0 else rng.randi_range(0, LANE_COUNT - 1)
	if rule == IntentData.LaneRule.EMPTY_ENEMY_SLOT:
		var lane: int = _random_lane(func(l: LaneState) -> bool: return l.enemy == null)
		return lane if lane >= 0 else rng.randi_range(0, LANE_COUNT - 1)
	return rng.randi_range(0, LANE_COUNT - 1)


## Random lane index satisfying `predicate`, or -1.
func _random_lane(predicate: Callable) -> int:
	var options: Array[int] = []
	for i: int in LANE_COUNT:
		if predicate.call(state.lanes[i]):
			options.append(i)
	if options.is_empty():
		return -1
	return options[rng.randi_range(0, options.size() - 1)]


func _condition_met(effect: EffectData, lane: int) -> bool:
	var condition: int = effect.condition
	if condition == EffectData.Condition.NONE:
		return true
	if condition == EffectData.Condition.INK_AT_LEAST:
		return state.ink >= effect.condition_value
	if condition == EffectData.Condition.NO_ALLY_UNITS:
		for l: LaneState in state.lanes:
			if l.ally != null:
				return false
		return true
	if condition == EffectData.Condition.PREVIOUS_CARD_WAS_CREATURE:
		return state.previous_card_type == CardData.CardType.CREATURE
	if lane < 0 or lane >= LANE_COUNT:
		return false
	if condition == EffectData.Condition.LANE_TERRAIN_IS:
		return state.lanes[lane].terrain == effect.condition_terrain
	if condition == EffectData.Condition.LANE_ENEMY_EMPTY:
		return state.lanes[lane].enemy == null
	if condition == EffectData.Condition.LANE_ALLY_EMPTY:
		return state.lanes[lane].ally == null
	if condition == EffectData.Condition.LUMEN_AT_LEAST:
		return state.lanes[lane].structure != null and state.lanes[lane].lumen >= effect.condition_value
	return false


func _apply_effect(effect: EffectData, target: Dictionary, summoned_lane: int,
		events: Array[Dictionary]) -> void:
	if effect.lane_override >= 0 and effect.lane_override < LANE_COUNT:
		target = {"kind": "lane", "lane": effect.lane_override}
	var lane: int = int(target.get("lane", -1))
	if not _condition_met(effect, lane):
		return
	var kind: int = effect.kind
	if kind == EffectData.Kind.CREATE_CARD:
		if effect.card != null:
			for i: int in effect.amount:
				if state.deck.hand.size() < HAND_LIMIT:
					state.deck.hand.append(effect.card)
				else:
					state.deck.discard.append(effect.card)
				state.cards_created += 1
			events.append({"type": "create", "side": "hero", "lane": -1, "amount": effect.amount,
				"name": effect.card.display_name})
		return
	if kind == EffectData.Kind.GAIN_INK:
		var gained: int = mini(effect.amount, MAX_INK - state.ink)
		state.ink += gained
		events.append(_ev("ink", "hero", -1, gained))
		return
	if kind == EffectData.Kind.SPEND_INK:
		var spent: int = mini(effect.amount, state.ink)
		state.ink -= spent
		events.append(_ev("ink", "hero", -1, -spent))
		return
	if kind == EffectData.Kind.PLACE_STRUCTURE:
		if effect.card != null and lane >= 0 and lane < LANE_COUNT:
			state.cards_created += 1
			_place_structure(effect.card, lane, events)
		return
	if kind == EffectData.Kind.DRAW:
		var drawn: int = state.deck.draw(effect.amount, HAND_LIMIT)
		events.append({"type": "draw", "amount": drawn})
		return
	if kind == EffectData.Kind.GAIN_SPARK:
		state.spark += effect.amount
		events.append(_ev("spark", "hero", -1, effect.amount))
		return
	if kind == EffectData.Kind.SET_TERRAIN:
		if lane >= 0 and lane < LANE_COUNT:
			state.lanes[lane].terrain = effect.terrain
			events.append(_ev("terrain", "lane", lane, effect.terrain))
		return
	for ref: Dictionary in _resolve_targets(effect, target, summoned_lane):
		_apply_to(kind, effect.amount, str(ref["side"]), int(ref["lane"]), events)


func _resolve_targets(effect: EffectData, target: Dictionary, summoned_lane: int) -> Array[Dictionary]:
	var refs: Array[Dictionary] = []
	var kind: String = str(target.get("kind", ""))
	var lane: int = int(target.get("lane", -1))
	var in_lane: bool = lane >= 0 and lane < LANE_COUNT
	var t: int = effect.target

	if t == EffectData.Target.CHOSEN:
		if kind == "hero":
			refs.append({"side": "hero", "lane": -1})
		elif kind == "foe":
			refs.append({"side": "foe", "lane": -1})
		elif kind == "ally_slot" and in_lane and state.lanes[lane].ally != null:
			refs.append({"side": "ally", "lane": lane})
		elif kind == "enemy_slot" and in_lane:
			refs.append({"side": "enemy", "lane": lane} if state.lanes[lane].enemy != null
				else {"side": "foe", "lane": -1})
		elif kind == "lane" and in_lane and state.lanes[lane].ally != null:
			refs.append({"side": "ally", "lane": lane})
	elif t == EffectData.Target.HERO:
		refs.append({"side": "hero", "lane": -1})
	elif t == EffectData.Target.FOE:
		refs.append({"side": "foe", "lane": -1})
	elif t == EffectData.Target.ALL_ENEMY_UNITS:
		for i: int in LANE_COUNT:
			if state.lanes[i].enemy != null:
				refs.append({"side": "enemy", "lane": i})
	elif t == EffectData.Target.ALL_ALLY_UNITS:
		for i: int in LANE_COUNT:
			if state.lanes[i].ally != null:
				refs.append({"side": "ally", "lane": i})
	elif t == EffectData.Target.CHOSEN_LANE_ENEMY and in_lane:
		refs.append({"side": "enemy", "lane": lane} if state.lanes[lane].enemy != null
			else {"side": "foe", "lane": -1})
	elif t == EffectData.Target.CHOSEN_LANE_ALLY and in_lane:
		if state.lanes[lane].ally != null:
			refs.append({"side": "ally", "lane": lane})
	elif t == EffectData.Target.SELF_UNIT:
		if summoned_lane >= 0 and state.lanes[summoned_lane].ally != null:
			refs.append({"side": "ally", "lane": summoned_lane})
	return refs


func _apply_to(kind: int, amount: int, side: String, lane: int, events: Array[Dictionary]) -> void:
	if kind == EffectData.Kind.DAMAGE:
		_deal_damage(side, lane, amount, events)
		return
	if kind == EffectData.Kind.STITCH:
		if side == "hero":
			state.hero_stitch += amount
		elif side == "foe":
			state.foe_stitch += amount
		else:
			var unit: UnitState = state.lanes[lane].unit_on(side)
			if unit == null:
				return
			unit.stitch += amount
		events.append(_ev("stitch", side, lane, amount))
		return
	if kind == EffectData.Kind.HEAL:
		var healed: int = 0
		if side == "hero":
			healed = mini(amount, state.hero_max_hp - state.hero_hp)
			state.hero_hp += healed
		elif side == "foe":
			healed = mini(amount, state.foe_max_hp - state.foe_hp)
			state.foe_hp += healed
		else:
			var unit: UnitState = state.lanes[lane].unit_on(side)
			if unit == null:
				return
			healed = mini(amount, unit.max_hp - unit.hp)
			unit.hp += healed
		events.append(_ev("heal", side, lane, healed))
		return
	if kind == EffectData.Kind.BUFF_ATTACK or kind == EffectData.Kind.BUFF_HEALTH:
		if side != "ally" and side != "enemy":
			return
		var unit: UnitState = state.lanes[lane].unit_on(side)
		if unit == null:
			return
		if kind == EffectData.Kind.BUFF_ATTACK:
			unit.attack += amount
		else:
			unit.max_hp += amount
			unit.hp += amount
		events.append(_ev("buff", side, lane, amount))


## Applies damage through Stitch (and Bog reduction for units). Handles deaths and outcome.
func _deal_damage(side: String, lane: int, amount: int, events: Array[Dictionary]) -> void:
	if amount <= 0:
		return
	var result: Vector2i
	if side == "hero":
		result = _absorb(amount, state.hero_stitch)
		state.hero_stitch = result.x
		state.hero_hp = maxi(0, state.hero_hp - result.y)
	elif side == "foe":
		result = _absorb(amount, state.foe_stitch)
		state.foe_stitch = result.x
		state.foe_hp = maxi(0, state.foe_hp - result.y)
	else:
		var unit: UnitState = state.lanes[lane].unit_on(side)
		if unit == null:
			return
		var reduced: int = maxi(0, amount - Terrain.damage_reduction(state.lanes[lane].terrain, unit.affinity))
		result = _absorb(reduced, unit.stitch)
		unit.stitch = result.x
		unit.hp -= result.y
		events.append({"type": "damage", "side": side, "lane": lane, "amount": result.y,
			"blocked": reduced - result.y})
		if unit.hp <= 0:
			_remove_unit(side, lane, events)
		_check_outcome()
		return
	events.append({"type": "damage", "side": side, "lane": lane, "amount": result.y,
		"blocked": amount - result.y})
	_check_outcome()


## Returns Vector2i(remaining_stitch, damage_to_hp).
func _absorb(amount: int, stitch: int) -> Vector2i:
	var blocked: int = mini(stitch, amount)
	return Vector2i(stitch - blocked, amount - blocked)


func _place_structure(card: CardData, lane: int, events: Array[Dictionary]) -> void:
	var old: CardData = state.lanes[lane].structure
	if old != null:
		state.deck.discard.append(old)
	state.lanes[lane].structure = card
	state.lanes[lane].lumen = 0
	events.append({"type": "structure_placed", "side": "lane", "lane": lane, "amount": 0, "name": card.display_name})


func _fire_relics(trigger: int, target: Dictionary, events: Array[Dictionary]) -> void:
	for relic: RelicData in state.relics:
		if relic.trigger != trigger or is_over():
			continue
		_run_relic(relic, target, events)


func _fire_card_played_relics(card: CardData, type_count: int, total_count: int, target: Dictionary,
		events: Array[Dictionary]) -> void:
	for relic: RelicData in state.relics:
		if relic.trigger != RelicData.Trigger.ON_CARD_PLAYED or is_over():
			continue
		if relic.card_type_filter >= 0 and relic.card_type_filter != card.card_type:
			continue
		var count: int = type_count if relic.card_type_filter >= 0 else total_count
		if count % maxi(1, relic.every_n) == 0:
			_run_relic(relic, target, events)


func _run_relic(relic: RelicData, target: Dictionary, events: Array[Dictionary]) -> void:
	events.append({"type": "relic", "side": "hero", "lane": -1, "amount": 0, "name": relic.display_name})
	for effect: EffectData in relic.get_effects():
		_apply_effect(effect, target, -1, events)
		if is_over():
			return


func _remove_unit(side: String, lane: int, events: Array[Dictionary]) -> void:
	var unit: UnitState = state.lanes[lane].unit_on(side)
	if unit == null:
		return
	if side == "ally":
		state.lanes[lane].ally = null
		state.deck.discard.append(unit.card)  # the creature's card returns to the discard pile
	else:
		state.lanes[lane].enemy = null
	events.append({"type": "death", "side": side, "lane": lane, "amount": 0, "name": unit.display_name})


func _check_outcome() -> void:
	if state.outcome != CombatState.Outcome.ONGOING:
		return
	if state.foe_hp <= 0:
		state.outcome = CombatState.Outcome.VICTORY
	elif state.hero_hp <= 0:
		state.outcome = CombatState.Outcome.DEFEAT
