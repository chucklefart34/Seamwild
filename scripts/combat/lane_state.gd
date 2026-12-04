class_name LaneState
extends RefCounted
## One battlefield lane: its terrain and the creature on each side (null when empty).

var terrain: int = Terrain.Type.BARE
var ally: UnitState = null
var enemy: UnitState = null
## Your structure in this lane's fixture slot (null when empty).
var structure: CardData = null
## Hesper's Kindle: Lumen stored in this lane's structure.
var lumen: int = 0


func unit_on(side: String) -> UnitState:
	return ally if side == "ally" else enemy
