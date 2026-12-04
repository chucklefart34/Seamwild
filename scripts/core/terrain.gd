class_name Terrain
extends RefCounted
## Lane terrains and their rules. All terrain math lives here so balance changes are one-stop.

enum Type { BARE, MEADOW, BOG, CINDER, FROST }


static func display_name(t: int) -> String:
	if t == Type.MEADOW:
		return "Meadow"
	if t == Type.BOG:
		return "Bog"
	if t == Type.CINDER:
		return "Cinder"
	if t == Type.FROST:
		return "Frost"
	return "Bare"


static func color(t: int) -> Color:
	if t == Type.MEADOW:
		return Palette.MEADOW
	if t == Type.BOG:
		return Palette.BOG
	if t == Type.CINDER:
		return Palette.CINDER
	if t == Type.FROST:
		return Palette.FROST
	return Palette.BARE


static func rule_text(t: int) -> String:
	if t == Type.MEADOW:
		return "End of round: creatures here heal 1. Meadow-born +1 Attack."
	if t == Type.BOG:
		return "Bog-born take 1 less damage from each hit."
	if t == Type.CINDER:
		return "End of round: non-Cinder creatures here take 1. Cinder-born +2 Attack."
	if t == Type.FROST:
		return "Non-Frost creatures here deal 1 less. Frost-born gain 2 Stitch each turn."
	return "No effect."


## Attack change for a creature with `affinity` standing on terrain `t`.
static func attack_modifier(t: int, affinity: int) -> int:
	if t != Type.BARE and affinity == t:
		if t == Type.MEADOW:
			return 1
		if t == Type.CINDER:
			return 2
		return 0
	if t == Type.FROST:
		return -1
	return 0


## Damage reduction per hit for a creature with `affinity` on terrain `t`.
static func damage_reduction(t: int, affinity: int) -> int:
	return 1 if t == Type.BOG and affinity == Type.BOG else 0
