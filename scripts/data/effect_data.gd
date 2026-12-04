class_name EffectData
extends Resource
## One building block of a card. Cards combine several EffectData entries; new cards need
## no new code unless they introduce a genuinely new Kind/Target/Condition.

enum Kind {
	DAMAGE,       ## Deal `amount` damage (Stitch absorbs first).
	STITCH,       ## Give `amount` Stitch (temporary armor).
	HEAL,         ## Restore `amount` HP (not above max).
	DRAW,         ## Draw `amount` cards.
	GAIN_SPARK,   ## Gain `amount` Spark this turn.
	SET_TERRAIN,  ## Change the chosen lane's terrain to `terrain`.
	BUFF_ATTACK,  ## Permanently give +`amount` Attack.
	BUFF_HEALTH,  ## Permanently give +`amount` max HP (and heal that much).
	CREATE_CARD,  ## Add `amount` copies of `card` to your hand.
	PLACE_STRUCTURE,  ## Put structure `card` into your fixture slot of the lane.
	GAIN_INK,     ## Mott: gain `amount` Ink (max 5).
	SPEND_INK,    ## Mott: spend `amount` Ink.
}

enum Target {
	CHOSEN,             ## Whatever the player targeted (enemy slot falls through to the Foe).
	HERO,               ## You.
	FOE,                ## The enemy leader.
	ALL_ENEMY_UNITS,
	ALL_ALLY_UNITS,
	CHOSEN_LANE_ENEMY,  ## Enemy creature in the chosen lane, or the Foe if none.
	CHOSEN_LANE_ALLY,   ## Your creature in the chosen lane (nothing if empty).
	SELF_UNIT,          ## The creature this card just summoned.
}

enum Condition {
	NONE,
	LANE_TERRAIN_IS,             ## Chosen lane's terrain == condition_terrain.
	PREVIOUS_CARD_WAS_CREATURE,  ## "Follow-up": the card played before this was a creature.
	LANE_ENEMY_EMPTY,            ## Chosen lane has no enemy creature.
	LANE_ALLY_EMPTY,             ## Chosen lane has no ally creature.
	NO_ALLY_UNITS,               ## You control no creatures at all.
	INK_AT_LEAST,                ## Mott: Ink >= condition_value ("Flourish").
	LUMEN_AT_LEAST,              ## Hesper: this lane's structure has >= condition_value Lumen.
}

@export var kind: Kind = Kind.DAMAGE
@export var amount: int = 0
@export var target: Target = Target.CHOSEN
@export var terrain: Terrain.Type = Terrain.Type.BARE
@export var condition: Condition = Condition.NONE
@export var condition_terrain: Terrain.Type = Terrain.Type.BARE
@export var condition_value: int = 0
## Card used by CREATE_CARD and PLACE_STRUCTURE.
@export var card: CardData
## If 0-2, the effect uses this lane instead of the chosen one (e.g. relics: "middle lane").
@export_range(-1, 2) var lane_override: int = -1
