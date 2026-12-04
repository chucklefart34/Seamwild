class_name IntentData
extends Resource
## One step of an enemy leader's action pattern. Planned (with a concrete lane) at the start of
## your turn and shown on screen; executed exactly as shown on the enemy turn.

enum Kind {
	STRIKE,         ## Deal `amount` to your creature in the lane, or to you if the lane is empty.
	SUMMON,         ## Summon `summon` into an empty enemy slot.
	STITCH_SELF,    ## Foe gains `amount` Stitch.
	SHIFT_TERRAIN,  ## Change the lane's terrain to `terrain`.
	RALLY,          ## All enemy creatures gain +`amount` Attack.
}

enum LaneRule {
	RANDOM,
	FIXED,                  ## Use fixed_lane (0-2).
	STRONGEST_PLAYER_UNIT,  ## Lane holding your highest-Attack creature.
	EMPTY_PLAYER_LANE,      ## A lane with no creature of yours (hits you directly).
	EMPTY_ENEMY_SLOT,       ## A lane with no enemy creature (for summons).
}

@export var kind: Kind = Kind.STRIKE
@export var amount: int = 0
@export var lane_rule: LaneRule = LaneRule.RANDOM
@export_range(0, 2) var fixed_lane: int = 0
@export var summon: CardData
@export var terrain: Terrain.Type = Terrain.Type.BARE
