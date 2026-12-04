extends NodeScreen
## Hearth: rest (heal 30% max HP) or mend (upgrade a card).

const HEAL_FRACTION: float = 0.3


func build_node() -> void:
	add_title("A Hearth")
	add_body("A small fire in a patch of soft moss. Somewhere, a kettle is singing.")
	var heal: int = heal_amount()
	var row: HBoxContainer = add_row()
	var rest: Button = make_button("Rest\nHeal %d HP" % heal, &"PrimaryButton", _on_rest, 300)
	rest.custom_minimum_size.y = 120
	rest.disabled = run.current_hp >= run.max_hp
	row.add_child(rest)
	var mend: Button = make_button("Mend\nUpgrade a card", &"", _on_mend, 300)
	mend.custom_minimum_size.y = 120
	mend.disabled = RunManager.upgradable_indices().is_empty()
	row.add_child(mend)
	if rest.disabled and mend.disabled:
		row.add_child(make_button("Move on", &"GhostButton", finish_and_leave, 220))


func heal_amount() -> int:
	return ceili(run.max_hp * HEAL_FRACTION)


func _on_rest() -> void:
	var before: int = run.current_hp
	RunManager.change_hp(heal_amount())
	Haptics.light()
	show_result("You doze by the fire. +%d HP." % (run.current_hp - before))


func _on_mend() -> void:
	var picker: DeckPicker = DeckPicker.open(self, "Mend: choose a card to upgrade",
		DeckPicker.entries_for_deck(RunManager.upgradable_indices(), true), true)
	picker.picked.connect(func(entry: Dictionary) -> void:
		RunManager.upgrade_card(int(entry["index"]))
		show_result("You stitch %s with care. It's stronger now." % (entry["card"] as CardData).display_name))
