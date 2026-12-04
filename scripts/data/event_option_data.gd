class_name EventOptionData
extends Resource
## One choice in a Curio (event). All fields are optional; they apply in the order listed.

@export var label: String = ""
@export_multiline var result_text: String = ""

@export_group("Requirements")
@export var min_gold: int = 0

@export_group("Outcomes")
@export var gold_delta: int = 0
## Negative = lose HP (never below 1). Positive = heal.
@export var hp_delta: int = 0
@export var heal_percent: int = 0
@export var max_hp_delta: int = 0
@export var add_card_id: StringName = &""
@export var add_random_card: bool = false
@export var upgrade_random_count: int = 0
@export var relic_id: StringName = &""
@export var random_relic: bool = false
## Opens the deck picker so the player removes one card.
@export var remove_card: bool = false
