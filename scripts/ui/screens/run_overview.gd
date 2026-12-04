extends BaseScreen
## Milestone 1 run hub: shows the saved run (proves start/save/continue/abandon work).
## Milestone 4 replaces this with the Quilt Map; Milestone 2 adds a "fight" entry point here.


func _build() -> void:
	var bg: StitchedBackground = make_background()
	bg.show_moon = false
	var safe: SafeAreaMargin = make_safe_area()

	var run: RunState = RunManager.current_run
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	safe.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	root.add_child(header)
	var menu: Button = make_button("‹ Menu", &"GhostButton", _go_back, 160)
	menu.set_meta(&"sfx", &"back")
	header.add_child(menu)
	var title: Label = make_label("The Journey So Far", &"HeaderLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)

	if run == null:
		root.add_child(make_label("No run in progress.", &""))
		return

	var character: CharacterData = run.get_character()
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	root.add_child(body)

	# Left: who and vitals
	var left: PanelContainer = PanelContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	body.add_child(left)
	var left_box: VBoxContainer = VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 8)
	left.add_child(left_box)
	var emblem: CharacterEmblem = CharacterEmblem.new()
	emblem.custom_minimum_size = Vector2(0, 170)
	emblem.accent = character.accent_color
	emblem.letter = character.display_name.left(1)
	emblem.portrait = character.portrait
	left_box.add_child(emblem)
	var name_label: Label = make_label(character.display_name)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_box.add_child(name_label)
	left_box.add_child(make_label("HP  %d / %d" % [run.current_hp, run.max_hp]))
	left_box.add_child(make_label("Buttons  %d" % run.gold))
	left_box.add_child(make_label("Act %d  ·  Floor %d" % [run.act, run.floor_index]))
	left_box.add_child(make_label("Seed %d" % run.run_seed, &"CaptionLabel"))

	# Right: deck and relics
	var right: PanelContainer = PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var right_box: VBoxContainer = VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 10)
	right.add_child(right_box)
	right_box.add_child(make_label("Deck (%d cards)" % run.deck.size(), &""))
	var chips: HFlowContainer = HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 10)
	chips.add_theme_constant_override("v_separation", 10)
	right_box.add_child(chips)
	for entry: Array in _group_cards(run.deck):
		chips.add_child(_chip("%s ×%d" % [entry[0], entry[1]]) if entry[1] > 1 else _chip(entry[0]))

	right_box.add_child(make_label("Relics", &""))
	var relic_text: String = "%s — %s" % [character.starting_relic_name, character.starting_relic_text] \
		if run.relics.has(character.starting_relic_id) else ", ".join(_names(run.relics))
	right_box.add_child(make_label(relic_text, &"CaptionLabel", true))

	var filler: Control = Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_box.add_child(filler)
	right_box.add_child(make_label(
		"Milestone 4 replaces this screen with the Quilt Map. For now, each fight is one floor.",
		&"CaptionLabel", true))

	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(footer)
	footer.add_theme_constant_override("separation", 20)
	var abandon: Button = make_button("Abandon Run", &"GhostButton", _on_abandon, 260)
	abandon.set_meta(&"sfx", &"back")
	footer.add_child(abandon)

	var fight_label: String = ""
	if RunManager.has_pending_combat():
		var pending: EnemyData = DataRegistry.get_enemy(RunManager.pending_combat_id())
		fight_label = "Resume Fight: %s" % (pending.display_name if pending else "?")
	else:
		var upcoming: EnemyData = RunManager.pick_skirmish()
		fight_label = ("Fight: %s" % upcoming.display_name) if upcoming else ""
	if fight_label != "":
		var fight: Button = make_button(fight_label, &"PrimaryButton", _on_fight, 360)
		footer.add_child(fight)
		fight.grab_focus.call_deferred()


func _group_cards(deck: Array[StringName]) -> Array:
	var counts: Dictionary = {}
	var order: Array[StringName] = []
	for id: StringName in deck:
		if not counts.has(id):
			counts[id] = 0
			order.append(id)
		counts[id] = int(counts[id]) + 1
	var out: Array = []
	for id: StringName in order:
		out.append([String(id).capitalize(), counts[id]])
	return out


func _names(ids: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for id: StringName in ids:
		out.append(String(id).capitalize())
	return out


func _chip(text: String) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(Palette.PARCHMENT, 0.95)
	box.set_corner_radius_all(12)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	chip.add_theme_stylebox_override("panel", box)
	var label: Label = make_label(text, &"CaptionLabel")
	label.add_theme_color_override("font_color", Palette.INK)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	chip.add_child(label)
	return chip


func _on_fight() -> void:
	if not RunManager.has_pending_combat():
		RunManager.begin_combat(RunManager.pick_skirmish())
	if RunManager.has_pending_combat():
		GameManager.goto(&"combat")


func _on_abandon() -> void:
	var modal: ConfirmModal = ConfirmModal.open(self, "Abandon this run?",
		"The run ends as a loss. You keep progress for floors reached.", "Abandon", "Keep going", true)
	modal.confirmed.connect(func() -> void:
		RunManager.abandon_run()
		GameManager.goto(&"main_menu"))


func _go_back() -> void:
	RunManager.save_run()
	GameManager.goto(&"main_menu")
