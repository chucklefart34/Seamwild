extends BaseScreen
## The Quilt Map: run status bar + the act's branching map. Tap a glowing node to travel.

var _map_view: MapView
var _hint: Label


func _build() -> void:
	var run: RunState = RunManager.current_run
	var bg: StitchedBackground = make_background()
	bg.show_moon = false
	if run == null:
		GameManager.call_deferred("goto", &"main_menu")
		return
	var safe: SafeAreaMargin = make_safe_area(20)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	safe.add_child(root)

	# Status bar
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 18)
	root.add_child(bar)
	var menu: Button = make_button("Menu", &"GhostButton", _on_menu, 130)
	menu.set_meta(&"sfx", &"back")
	bar.add_child(menu)
	var character: CharacterData = run.get_character()
	var status: Label = make_label("%s   ·   HP %d / %d   ·   %d Buttons   ·   Act %d, floor %d" % [
		character.display_name.get_slice(" ", 0), run.current_hp, run.max_hp, run.gold, run.act,
		run.floor_index])
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(status)
	bar.add_child(make_button("Deck (%d)" % run.deck.size(), &"", _on_deck, 170))

	if not RunManager.is_node_done() and RunManager.current_node().x >= 0:
		var t: int = RunManager.current_node_type()
		var resume: Button = make_button("Resume: %s" % QuiltMap.type_name(t), &"PrimaryButton", _on_resume, 240)
		bar.add_child(resume)
		resume.grab_focus.call_deferred()

	# Relics strip
	var names: PackedStringArray = PackedStringArray()
	for relic: RelicData in RunManager.get_relics():
		names.append(relic.display_name)
	var relics: Label = make_label("Relics: " + (", ".join(names) if not names.is_empty() else "none"),
		&"CaptionLabel")
	relics.tooltip_text = "\n".join(_relic_descriptions())
	relics.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(relics)

	# Map
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(panel)
	_map_view = MapView.new()
	_map_view.node_pressed.connect(_on_node_pressed)
	panel.add_child(_map_view)
	_map_view.setup(RunManager.get_map(), RunManager.current_node(), RunManager.reachable_nodes(),
		RunManager.visited_nodes())

	_hint = make_label(_default_hint(), &"CaptionLabel")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hint)


func _default_hint() -> String:
	if not RunManager.is_node_done():
		return "Finish what you started: tap Resume."
	return "Tap a glowing patch to travel. Fights (X), Snags (X in a ring), Hearths (flame), Trunks, Peddlers, Curios (?)."


func _relic_descriptions() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for relic: RelicData in RunManager.get_relics():
		out.append("%s: %s" % [relic.display_name, relic.description])
	return out


func _on_node_pressed(pos: Vector2i) -> void:
	var t: int = QuiltMap.node_type(RunManager.get_map(), pos)
	var scene: StringName = RunManager.enter_node(pos)
	if scene == &"":
		AudioManager.play_ui(&"error")
		return
	_hint.text = QuiltMap.type_hint(t)
	AudioManager.play_ui(&"confirm")
	Haptics.light()
	GameManager.goto(scene)


func _on_resume() -> void:
	GameManager.goto(RunManager.scene_for_current_node())


func _on_deck() -> void:
	DeckPicker.open(self, "Your deck", DeckPicker.entries_for_deck(), true, false)


func _on_menu() -> void:
	RunManager.save_run()
	GameManager.goto(&"main_menu")


func _go_back() -> void:
	_on_menu()
