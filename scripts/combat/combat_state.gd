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

var relics: Array[RelicData] = []
## Mott's Ink (0..MAX_INK).
var ink: int = 0
var hand_size: int = 5
var creatures_summoned: int = 0
## Cards added during combat (CREATE_CARD, relic structures). Keeps card accounting exact.
var cards_created: int = 0
## Cards played this combat, by CardData.CardType (for ON_CARD_PLAYED relics).
var played_by_type: Dictionary = {}
