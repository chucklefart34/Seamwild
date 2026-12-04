class_name CardData
extends Resource
## Definition of a card (also used for enemy minions). One .tres per card under res://data/cards/.

enum CardType { CREATURE, SPELL, STRUCTURE, TERRAIN }
enum Rarity { STARTER, COMMON, UNCOMMON, RARE, MINION }

enum TargetRule {
	NONE,               ## No target: tap the card twice, or drag it onto the battlefield.
	EMPTY_ALLY_SLOT,    ## An empty slot on your side (creatures).
	ENEMY_LANE,         ## Any enemy slot; hits the creature there, or the Foe if empty.
	ALLY_UNIT_OR_HERO,
	ALLY_UNIT,
	ENEMY_UNIT,
	ANY_LANE,           ## A whole lane (terrain cards).
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var card_type: CardType = CardType.SPELL
@export var rarity: Rarity = Rarity.COMMON
@export var cost: int = 1
@export var target: TargetRule = TargetRule.NONE
@export_multiline var rules_text: String = ""
@export_multiline var flavor: String = ""
## False for starters and minions: they never appear as card rewards.
@export var collectible: bool = true
## Wanderer id whose rewards/shops can offer this card ("" = everyone).
@export var character_pool: StringName = &""

@export_group("Creature")
@export var attack: int = 0
@export var health: int = 0
@export var affinity: Terrain.Type = Terrain.Type.BARE

@export_group("Structure")
## Structures only: EffectData resolved at the start of each of your turns, using the
## structure's lane as the chosen lane.
@export var structure_effects: Array = []

@export_group("Upgrade")
## Id of the upgraded version ("" = cannot be upgraded). Upgraded cards are separate .tres files.
@export var upgraded_id: StringName = &""

@export_group("Effects")
## EffectData resources, resolved in order when played (after summoning, for creatures).
## Kept as an untyped Array so hand-written .tres files always load; entries are type-checked.
@export var effects: Array = []

@export_group("Presentation")
## Optional final art. When null, a generated placeholder is drawn.
@export var art: Texture2D


func is_creature() -> bool:
	return card_type == CardType.CREATURE


func get_effects() -> Array[EffectData]:
	var out: Array[EffectData] = []
	for entry: Variant in effects:
		if entry is EffectData:
			out.append(entry)
		elif entry != null:
			push_warning("CardData '%s': ignoring non-EffectData entry." % id)
	return out


func get_structure_effects() -> Array[EffectData]:
	var out: Array[EffectData] = []
	for entry: Variant in structure_effects:
		if entry is EffectData:
			out.append(entry)
	return out


func is_upgraded() -> bool:
	return String(id).ends_with("+")


func type_name() -> String:
	if card_type == CardType.CREATURE:
		return "Creature"
	if card_type == CardType.STRUCTURE:
		return "Structure"
	if card_type == CardType.TERRAIN:
		return "Terrain"
	return "Spell"


## The color that frames the card: affinity for creatures, target terrain for terrain cards.
func frame_color() -> Color:
	if card_type == CardType.CREATURE:
		return Terrain.color(affinity)
	if card_type == CardType.TERRAIN:
		for effect: EffectData in get_effects():
			if effect.kind == EffectData.Kind.SET_TERRAIN:
				return Terrain.color(effect.terrain)
	if card_type == CardType.STRUCTURE:
		return Palette.GOLD.darkened(0.2)
	return Color("5b7bd5")
