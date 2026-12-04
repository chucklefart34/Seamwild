class_name SafeAreaMargin
extends MarginContainer
## Full-screen margin container that keeps content out of notches, rounded corners and
## home indicators on mobile, plus a base padding everywhere. Updates on resize/rotation.

@export var base_margin: int = 28


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().root.size_changed.connect(_update_margins)
	_update_margins()


func _update_margins() -> void:
	var left: int = base_margin
	var top: int = base_margin
	var right: int = base_margin
	var bottom: int = base_margin

	if OS.has_feature("mobile"):
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var screen: Vector2i = DisplayServer.screen_get_size()
		var view: Vector2 = get_viewport_rect().size
		if screen.x > 0 and screen.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			# Convert from physical screen pixels to canvas units (stretch mode = canvas_items).
			var sx: float = view.x / float(screen.x)
			var sy: float = view.y / float(screen.y)
			left += roundi(safe.position.x * sx)
			top += roundi(safe.position.y * sy)
			right += roundi((screen.x - safe.end.x) * sx)
			bottom += roundi((screen.y - safe.end.y) * sy)

	add_theme_constant_override("margin_left", left)
	add_theme_constant_override("margin_top", top)
	add_theme_constant_override("margin_right", right)
	add_theme_constant_override("margin_bottom", bottom)
