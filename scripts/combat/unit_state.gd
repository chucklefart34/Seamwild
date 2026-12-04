class_name UnitState
extends RefCounted
## A creature on the battlefield (yours or an enemy minion). Mutable combat-only state.

var uid: int = 0
var card: CardData
var is_player: bool = true
var display_name: String = ""
var attack: int = 0
var max_hp: int = 1
var hp: int = 1
var stitch: int = 0
var affinity: int = Terrain.Type.BARE


static func from_card(source: CardData, player_owned: bool, new_uid: int) -> UnitState:
	var unit: UnitState = UnitState.new()
	unit.uid = new_uid
	unit.card = source
	unit.is_player = player_owned
	unit.display_name = source.display_name
	unit.attack = source.attack
	unit.max_hp = maxi(1, source.health)
	unit.hp = unit.max_hp
	unit.affinity = source.affinity
	return unit
