extends NodeScreen
## Peddler: buy cards and relics with Buttons, pay to remove one card. Stock is saved per node.


func build_node() -> void:
	_rebuild()


func _rebuild() -> void:
	clear_content()
	refresh_status()
	var stock: Dictionary = RunManager.shop_stock()
	content.add_theme_constant_override("separation", 10)
	var header: HBoxContainer = HBoxContainer.new()
	content.add_child(header)
	var title: Label = make_label("The Peddler's Wagon", &"HeaderLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(make_button("Leave", &"PrimaryButton", finish_and_leave, 200))

	var cards_row: HBoxContainer = add_row()
	var cards: Array = stock.get("cards", [])
	for i: int in cards.size():
		var item: Dictionary = cards[i]
		var card: CardData = DataRegistry.get_card(StringName(str(item["id"])))
		if card == null:
			continue
		var column: VBoxContainer = VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		cards_row.add_child(column)
		var view: CardView = CardView.new().setup(card)
		view.interactive = false
		view.playable = not bool(item["sold"]) and run.gold >= int(item["price"])
		column.add_child(view)
		var buy: Button = make_button("Sold" if bool(item["sold"]) else "%d Buttons" % int(item["price"]), &"",
			_on_buy.bind("cards", i), CardView.CARD_SIZE.x)
		buy.disabled = bool(item["sold"]) or run.gold < int(item["price"])
		column.add_child(buy)

	var services: HBoxContainer = add_row()
	var relics: Array = stock.get("relics", [])
	for i: int in relics.size():
		var item: Dictionary = relics[i]
		var relic: RelicData = DataRegistry.get_relic(StringName(str(item["id"])))
		if relic == null:
			continue
		var label: String = "%s  ·  %s\n%s" % [relic.display_name,
			"Sold" if bool(item["sold"]) else "%d Buttons" % int(item["price"]), relic.description]
		var button: Button = _tile(label, _on_buy.bind("relics", i))
		button.disabled = bool(item["sold"]) or run.gold < int(item["price"])
		services.add_child(button)
	var remove_label: String = "Remove a card\n%s" % ("Done" if bool(stock["removal_used"])
		else "%d Buttons" % int(stock["removal_price"]))
	var remove: Button = _tile(remove_label, _on_remove)
	remove.custom_minimum_size.x = 220
	remove.disabled = bool(stock["removal_used"]) or run.gold < int(stock["removal_price"]) or run.deck.size() <= 1
	services.add_child(remove)



## Compact shop tile: smaller text so long relic descriptions fit in two or three lines.
func _tile(text: String, on_pressed: Callable) -> Button:
	var button: Button = make_button(text, &"", on_pressed, 330)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", roundi(UITheme.BASE_FONT_SIZE * 0.68 * SettingsManager.get_float("text_scale")))
	button.custom_minimum_size.y = 96
	return button


func _on_buy(list_name: String, index: int) -> void:
	if RunManager.shop_buy(list_name, index):
		AudioManager.play_ui(&"confirm")
		Haptics.light()
	else:
		AudioManager.play_ui(&"error")
	_rebuild()


func _on_remove() -> void:
	var picker: DeckPicker = DeckPicker.open(self, "Choose a card to remove", DeckPicker.entries_for_deck(), true)
	picker.picked.connect(func(entry: Dictionary) -> void:
		RunManager.shop_remove_card(int(entry["index"]))
		_rebuild())
