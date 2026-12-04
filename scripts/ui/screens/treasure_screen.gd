extends NodeScreen
## Trunk: a relic and some Buttons. Contents are fixed per node (seeded), so quitting can't reroll.


func build_node() -> void:
	var pos: Vector2i = RunManager.current_node()
	var rng: RandomNumberGenerator = RunManager.node_rng(pos, 2)
	var gold: int = rng.randi_range(25, 45)
	var choices: Array[RelicData] = RunManager.relic_choices(rng, 1)
	var relic: RelicData = choices[0] if not choices.is_empty() else null

	add_title("A Trunk")
	add_body("An old steamer trunk, stitched shut with silver thread. It opens at your touch.")
	var text: String = "Inside: %d Buttons" % gold
	if relic != null:
		text += " and %s.\n%s" % [relic.display_name, relic.description]
	else:
		text += "."
	add_body(text)
	var row: HBoxContainer = add_row()
	row.add_child(make_button("Take it all", &"PrimaryButton", _on_take.bind(gold, relic.id if relic else &""), 300))


func _on_take(gold: int, relic_id: StringName) -> void:
	RunManager.gain_gold(gold)
	if relic_id != &"":
		RunManager.obtain_relic(relic_id, false)
	Haptics.medium()
	finish_and_leave()
