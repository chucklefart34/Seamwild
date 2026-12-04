class_name RelicData
extends Resource
## A passive run item. One .tres per relic in res://data/relics/.
## A relic either changes a number (passives below) or fires its effects on a trigger.

enum Trigger {
	NONE,            ## Passive only.
	COMBAT_START,    ## Once, before your first turn. Chosen lane = effect.lane_override.
	TURN_START,      ## Start of each of your turns, after drawing.
	FIRST_SUMMON,    ## Your first creature each combat. Chosen lane = that creature's lane.
	ON_SUMMON,       ## Every creature you summon.
	ON_CARD_PLAYED,  ## Every `every_n`-th card of `card_type_filter` played this combat.
}

enum Rarity { STARTER, COMMON, UNCOMMON, RARE }

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var rarity: Rarity = Rarity.COMMON

@export_group("Trigger")
@export var trigger: Trigger = Trigger.NONE
## EffectData list. Untyped for .tres robustness.
@export var effects: Array = []
## For ON_CARD_PLAYED: -1 = any type, otherwise a CardData.CardType value.
@export var card_type_filter: int = -1
@export var every_n: int = 1

@export_group("Passives")
@export var bonus_max_spark: int = 0
@export var bonus_hand_size: int = 0
## Applied once, when the relic is obtained.
@export var bonus_max_hp: int = 0

@export_group("Presentation")
@export var icon: Texture2D
@export var accent_color: Color = Palette.GOLD


func get_effects() -> Array[EffectData]:
	var out: Array[EffectData] = []
	for entry: Variant in effects:
		if entry is EffectData:
			out.append(entry)
	return out
