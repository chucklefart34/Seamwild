class_name BaseScreen
extends Control
## Base for every full-screen UI scene. Subclasses override _build() and _go_back().
## Provides: full-rect layout, back handling (Android back / Escape) that respects modals
## and transitions, and small factory helpers for consistent, touch-sized widgets.


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	EventBus.back_requested.connect(_on_back_requested)
	_build()


## Construct the screen's UI here.
func _build() -> void:
	pass


## What "back" means on this screen.
func _go_back() -> void:
	pass


func _on_back_requested() -> void:
	if not is_visible_in_tree() or GameManager.is_transitioning():
		return
	if ConfirmModal.is_any_open(get_tree()):
		return
	_go_back()


# ---------------------------------------------------------------- helpers

func make_button(text: String, variation: StringName = &"", on_pressed: Callable = Callable(),
		min_width: float = 0.0) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = Vector2(min_width, UITheme.TOUCH_MIN)
	if on_pressed.is_valid():
		button.pressed.connect(on_pressed)
	return button


func make_label(text: String, variation: StringName = &"", wrap: bool = false) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = variation
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func make_background() -> StitchedBackground:
	var bg: StitchedBackground = StitchedBackground.new()
	add_child(bg)
	return bg


func make_safe_area(margin: int = 28) -> SafeAreaMargin:
	var safe: SafeAreaMargin = SafeAreaMargin.new()
	safe.base_margin = margin
	add_child(safe)
	return safe


## Fades/slides children in one after another (skipped with reduce motion).
func stagger_in(nodes: Array[Control], delay_step: float = 0.05) -> void:
	if SettingsManager.reduce_motion():
		return
	for i: int in nodes.size():
		var node: Control = nodes[i]
		node.modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_interval(SettingsManager.anim_time(delay_step * i))
		tween.tween_property(node, "modulate:a", 1.0, SettingsManager.anim_time(0.22))
