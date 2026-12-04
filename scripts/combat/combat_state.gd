class_name CombatState
extends RefCounted
## Snapshot-able data for one fight. Mutated only by CombatController.

enum Outcome { ONGOING, VICTORY, DEFEAT }

var enemy: EnemyData
var lanes: Array[LaneState] = []
var deck: CombatDeck

var hero_hp: int = 1
var hero_max_hp: int = 1
var hero_stitch: int = 0
var spark: int = 0
var max_spark: int = 3

var foe_hp: int = 1
var foe_max_hp: int = 1
var foe_stitch: int = 0

var intent_index: int = 0
var planned_intent: IntentData = null
var planned_lane: int = -1

var turn: int = 0
var mechanic: int = CharacterData.Mechanic.NONE
## Type of the most recently played card this combat (-1 = none yet). Used by Follow-up.
var previous_card_type: int = -1
var outcome: Outcome = Outcome.ONGOING
