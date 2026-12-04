extends BaseScreen
## All player settings. Changes apply instantly and are saved automatically.

var _rows: VBoxContainer


func _build() -> void:
	var bg: StitchedBackground = make_background()
	bg.show_moon = false
	var safe: SafeAreaMargin = make_safe_area()

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	safe.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	root.add_child(header)
	var back: Button = make_button("‹ Back", &"GhostButton", _go_back, 160)
	back.set_meta(&"sfx", &"back")
	header.add_child(back)
	var title: Label = make_label("Settings", &"HeaderLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	var reset: Button = make_button("Reset", &"GhostButton", _on_reset, 160)
	header.add_child(reset)

	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(panel)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 14)
	scroll.add_child(_rows)

	_populate()


func _populate() -> void:
	for child: Node in _rows.get_children():
		child.queue_free()

	_section("Audio")
	_slider_row("Master volume", "master_volume")
	_slider_row("Music", "music_volume")
	_slider_row("Sound effects", "sfx_volume")

	_section("Gameplay")
	_segmented_row("Animation speed", "animation_speed",
		[["Normal", 1.0], ["Fast", 1.5], ["Turbo", 2.0]])
	_slider_row("Screen shake", "screen_shake")
	var haptics_label: String = "Haptics" if Haptics.is_supported() else "Haptics (mobile only)"
	_toggle_row(haptics_label, "haptics")

	_section("Accessibility")
	_segmented_row("Text size", "text_scale", [["Standard", 1.0], ["Large", 1.15], ["Huge", 1.3]])
	_toggle_row("High contrast", "high_contrast")
	_toggle_row("Reduce motion", "reduce_motion")


func _section(text: String) -> void:
	var label: Label = make_label(text, &"HeaderLabel")
	_rows.add_child(label)


func _row(label_text: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size = Vector2(0, UITheme.TOUCH_MIN)
	var label: Label = make_label(label_text)
	label.custom_minimum_size = Vector2(320, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	_rows.add_child(row)
	return row


func _slider_row(label_text: String, key: String) -> void:
	var row: HBoxContainer = _row(label_text)
	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = SettingsManager.get_float(key)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 56)
	row.add_child(slider)

	var value_label: Label = make_label(_percent(slider.value))
	value_label.custom_minimum_size = Vector2(100, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value_label)

	slider.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_value(key, v)
		value_label.text = _percent(v))
	slider.drag_ended.connect(func(_changed: bool) -> void:
		AudioManager.play_ui(&"tap")
		if key == "screen_shake":
			Haptics.medium())


func _segmented_row(label_text: String, key: String, options: Array) -> void:
	var row: HBoxContainer = _row(label_text)
	var group: ButtonGroup = ButtonGroup.new()
	var current: float = SettingsManager.get_float(key)
	for option: Array in options:
		var button: Button = Button.new()
		button.text = str(option[0])
		button.toggle_mode = true
		button.button_group = group
		button.theme_type_variation = &"SegmentButton"
		button.custom_minimum_size = Vector2(150, UITheme.TOUCH_MIN - 8)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.button_pressed = is_equal_approx(current, float(option[1]))
		var value: float = float(option[1])
		button.pressed.connect(func() -> void: SettingsManager.set_value(key, value))
		row.add_child(button)


func _toggle_row(label_text: String, key: String) -> void:
	var row: HBoxContainer = _row(label_text)
	var button: Button = Button.new()
	button.toggle_mode = true
	button.theme_type_variation = &"SegmentButton"
	button.custom_minimum_size = Vector2(150, UITheme.TOUCH_MIN - 8)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.button_pressed = SettingsManager.get_bool(key)
	button.text = "On" if button.button_pressed else "Off"
	button.toggled.connect(func(on: bool) -> void:
		button.text = "On" if on else "Off"
		SettingsManager.set_value(key, on))
	row.add_child(button)


func _percent(v: float) -> String:
	return "%d%%" % roundi(v * 100.0)


func _on_reset() -> void:
	var modal: ConfirmModal = ConfirmModal.open(self, "Reset settings?",
		"All settings return to their defaults.", "Reset", "Cancel")
	modal.confirmed.connect(func() -> void:
		SettingsManager.reset_to_defaults()
		_populate())


func _go_back() -> void:
	SettingsManager.flush()
	GameManager.goto(GameManager.return_scene_id())
