class_name CharacterCardView
extends PanelContainer
## Tappable character tile for the character select screen.

signal tapped(character: CharacterData)

var character: CharacterData
var unlocked: bool = true
var _selected: bool = false
var _emblem: CharacterEmblem


func setup(data: CharacterData, is_unlocked: bool) -> void:
	character = data
	unlocked = is_unlocked


func _ready() -> void:
	theme_type_variation = &"CardPanel"
	custom_minimum_size = Vector2(300, 330)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP

	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	_emblem = CharacterEmblem.new()
	_emblem.custom_minimum_size = Vector2(0, 160)
	_emblem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_emblem.accent = character.accent_color
	_emblem.letter = character.display_name.left(1)
	_emblem.locked = not unlocked
	_emblem.portrait = character.portrait
	box.add_child(_emblem)

	var name_label: Label = Label.new()
	name_label.text = character.display_name if unlocked else "???"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name_label)

	var title_label: Label = Label.new()
	title_label.text = character.title if unlocked else character.unlock_hint
	title_label.theme_type_variation = &"CaptionLabel"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title_label)

	_refresh_style()
	resized.connect(func() -> void: pivot_offset = size * 0.5)


func set_selected(value: bool) -> void:
	_selected = value
	_refresh_style()


func _gui_input(event: InputEvent) -> void:
	# Mouse events also arrive from touches (emulate_mouse_from_touch), so handle only those.
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_press_feedback(0.96)
	else:
		_press_feedback(1.0)
		if get_global_rect().has_point(mb.global_position):
			tapped.emit(character)
	accept_event()


func _press_feedback(target_scale: float) -> void:
	if SettingsManager.reduce_motion():
		return
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * target_scale, SettingsManager.anim_time(0.08))


func _refresh_style() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(Palette.NIGHT, 0.95) if unlocked else Color(Palette.NIGHT_DEEP, 0.95)
	box.set_corner_radius_all(22)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 16
	box.content_margin_bottom = 16
	box.anti_aliasing = true
	if _selected:
		box.border_color = Palette.GOLD
		box.set_border_width_all(5)
		box.shadow_color = Color(Palette.GOLD, 0.35)
		box.shadow_size = 14
	else:
		box.border_color = Color(Palette.PARCHMENT_DIM, 0.5)
		box.set_border_width_all(2)
		box.shadow_color = Color(0, 0, 0, 0.35)
		box.shadow_size = 5
	add_theme_stylebox_override("panel", box)
