extends BaseScreen
## Shown after a run ends (boss defeated, or HP reached 0).


func _build() -> void:
	make_background()
	var safe: SafeAreaMargin = make_safe_area()
	var center: CenterContainer = CenterContainer.new()
	safe.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)

	var result: Dictionary = RunManager.last_result
	var victory: bool = bool(result.get("victory", false))
	var title: Label = make_label("The Unraveling Recedes" if victory else "Your Thread Snaps", &"HeaderLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var story: String = ("Grandmother Gloam lets go of the thread. Somewhere above, the moon-button holds a little tighter."
		if victory else "The quilt folds over you, soft and final. Another Wanderer will pick up where you left off.")
	var body: Label = make_label(story, &"", true)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)

	var stats: String = "%s  ·  Floor %d  ·  Score %d\nDeck %d cards  ·  %d relics" % [
		str(result.get("character", "")), int(result.get("floor", 0)), int(result.get("score", 0)),
		int(result.get("deck_size", 0)), int(result.get("relics", 0))]
	var unlocked: Array = result.get("unlocked", [])
	for id: Variant in unlocked:
		var who: CharacterData = DataRegistry.get_character(StringName(str(id)))
		if who != null:
			stats += "\nNew Wanderer unlocked: %s!" % who.display_name
	var stats_label: Label = make_label(stats, &"CaptionLabel", true)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(stats_label)

	var button: Button = make_button("Main Menu", &"PrimaryButton", _go_back, 300)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(button)
	button.grab_focus.call_deferred()


func _go_back() -> void:
	GameManager.goto(&"main_menu")
