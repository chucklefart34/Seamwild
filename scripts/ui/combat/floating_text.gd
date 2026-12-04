class_name FloatingText
extends Label
## A short-lived "-6" / "+3 Stitch" popup that drifts up and fades.


static func spawn(parent: Control, at: Vector2, text_value: String, color: Color, font_size: int = 30) -> void:
	var label: FloatingText = FloatingText.new()
	label.text = text_value
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Palette.INK)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 60
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(220, 0)
	parent.add_child(label)
	label.position = at - Vector2(110, 20)
	var duration: float = SettingsManager.anim_time(0.8)
	var rise: float = 0.0 if SettingsManager.reduce_motion() else 56.0
	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - rise, duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, duration).set_delay(duration * 0.45)
	tween.chain().tween_callback(label.queue_free)
