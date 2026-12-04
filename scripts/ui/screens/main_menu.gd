extends BaseScreen
## Title screen: Continue (if a run is saved), New Run, Settings, Quit (desktop/Android).


func _build() -> void:
	make_background()
	var safe: SafeAreaMargin = make_safe_area()

	var root: VBoxContainer = VBoxContainer.new()
	safe.add_child(root)

	var main_row: HBoxContainer = HBoxContainer.new()
	main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(main_row)

	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size = Vector2(480, 0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	main_row.add_child(column)

	var animated: Array[Control] = []

	var title: Label = make_label("SEAMWILD", &"DisplayLabel")
	column.add_child(title)
	var subtitle: Label = make_label("A patchwork roguelike of lanes, cards & curious creatures",
		&"CaptionLabel", true)
	subtitle.custom_minimum_size = Vector2(480, 0)
	column.add_child(subtitle)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 18)
	column.add_child(spacer)

	if RunManager.has_active_run():
		var run: RunState = RunManager.current_run
		var who: CharacterData = run.get_character()
		var label: String = "Continue  ·  %s" % (who.display_name.get_slice(" ", 0) if who else "Run")
		var cont: Button = make_button(label, &"PrimaryButton", _on_continue)
		column.add_child(cont)
		animated.append(cont)
		cont.grab_focus.call_deferred()

	var new_run: Button = make_button("New Run",
		&"" if RunManager.has_active_run() else &"PrimaryButton", _on_new_run)
	column.add_child(new_run)
	animated.append(new_run)
	if not RunManager.has_active_run():
		new_run.grab_focus.call_deferred()

	var settings: Button = make_button("Settings", &"", _on_settings)
	column.add_child(settings)
	animated.append(settings)

	if GameManager.can_quit() and not OS.has_feature("web"):
		var quit: Button = make_button("Quit", &"GhostButton", _confirm_quit)
		quit.set_meta(&"sfx", &"back")
		column.add_child(quit)
		animated.append(quit)

	var filler: Control = Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_row.add_child(filler)

	var footer: HBoxContainer = HBoxContainer.new()
	root.add_child(footer)
	var stats: Label = make_label(_stats_text(), &"CaptionLabel")
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(stats)
	var version: Label = make_label("v%s · Milestone 1" % ProjectSettings.get_setting(
		"application/config/version", "0.0.0"), &"CaptionLabel")
	footer.add_child(version)

	stagger_in(animated)


func _stats_text() -> String:
	var runs: int = SaveManager.get_stat("runs_started")
	if runs == 0:
		return "The quilt is waiting."
	var best: int = SaveManager.get_stat("best_floor")
	return "Runs %d  ·  Wins %d  ·  Best floor %s" % [runs, SaveManager.get_stat("runs_won"),
		str(best) if best > 0 else "—"]


func _on_continue() -> void:
	GameManager.goto(&"run_overview")


func _on_new_run() -> void:
	if not RunManager.has_active_run():
		GameManager.goto(&"character_select")
		return
	var modal: ConfirmModal = ConfirmModal.open(self, "Abandon current run?",
		"Starting a new run ends your current one. It will count as a loss.",
		"Abandon", "Keep it", true)
	modal.confirmed.connect(func() -> void:
		RunManager.abandon_run()
		GameManager.goto(&"character_select"))


func _on_settings() -> void:
	GameManager.goto(&"settings", true)


func _confirm_quit() -> void:
	var modal: ConfirmModal = ConfirmModal.open(self, "Leave Seamwild?",
		"Your progress is saved.", "Quit", "Stay", true)
	modal.confirmed.connect(GameManager.quit_game)


func _go_back() -> void:
	if GameManager.can_quit():
		_confirm_quit()
