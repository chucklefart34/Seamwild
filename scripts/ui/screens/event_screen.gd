extends NodeScreen
## Curio: a short story with choices. The event is fixed per node (saved), and resolved on choice.

var _event: EventData


func build_node() -> void:
	_event = RunManager.current_event()
	if _event == null:
		show_result("The patch is quiet. Nothing happens.")
		return
	add_title(_event.title)
	add_body(_event.body)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	content.add_child(column)
	for option: EventOptionData in _event.get_options():
		var button: Button = make_button(option.label, &"", _on_option.bind(option), 720)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.disabled = not RunManager.can_choose_option(option)
		if button.disabled:
			button.tooltip_text = "Needs %d Buttons" % option.min_gold
		column.add_child(button)


func _on_option(option: EventOptionData) -> void:
	if not RunManager.can_choose_option(option):
		AudioManager.play_ui(&"error")
		return
	if option.remove_card and run.deck.size() > 1:
		var picker: DeckPicker = DeckPicker.open(self, "Choose a card to remove", DeckPicker.entries_for_deck(), false)
		picker.picked.connect(func(entry: Dictionary) -> void:
			var removed: String = (entry["card"] as CardData).display_name
			RunManager.remove_card_at(int(entry["index"]))
			_finish_option(option, PackedStringArray(["Removed %s" % removed])))
		return
	_finish_option(option, PackedStringArray())


func _finish_option(option: EventOptionData, extra: PackedStringArray) -> void:
	var notes: PackedStringArray = RunManager.apply_event_option(option)
	notes.append_array(extra)
	var text: String = option.result_text
	if not notes.is_empty():
		text += "\n\n" + "\n".join(notes)
	show_result(text)
