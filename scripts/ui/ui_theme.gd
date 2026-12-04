class_name UITheme
extends RefCounted
## Builds the global Theme in code (applied to the root Window by GameManager), so text size
## and high-contrast settings can rebuild it instantly. Type variations:
##   Buttons: PrimaryButton, GhostButton, SegmentButton
##   Labels:  DisplayLabel, HeaderLabel, CaptionLabel
##   Panels:  CardPanel

const BASE_FONT_SIZE: int = 28
## Minimum touch-target height at the 1280x720 base resolution (~44pt on phones).
const TOUCH_MIN: int = 76


static func build(text_scale: float, high_contrast: bool) -> Theme:
	var t: Theme = Theme.new()
	var fs: int = roundi(BASE_FONT_SIZE * text_scale)
	t.default_font_size = fs

	var text: Color = Color.WHITE if high_contrast else Palette.TEXT
	var muted: Color = Color(0.92, 0.92, 0.92) if high_contrast else Palette.TEXT_MUTED
	var panel_bg: Color = Color(0.02, 0.02, 0.04, 0.97) if high_contrast else Color(Palette.INDIGO, 0.93)
	var panel_border: Color = Color.WHITE if high_contrast else Palette.PARCHMENT_DIM
	var button_bg: Color = Color.WHITE if high_contrast else Palette.PARCHMENT
	var accent: Color = Palette.GOLD

	# ---- Labels
	t.set_color("font_color", "Label", text)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.5))
	t.set_constant("shadow_offset_x", "Label", 0)
	t.set_constant("shadow_offset_y", "Label", 2)

	t.set_type_variation("DisplayLabel", "Label")
	t.set_font_size("font_size", "DisplayLabel", roundi(fs * 3.0))
	t.set_color("font_color", "DisplayLabel", Palette.PARCHMENT if not high_contrast else Color.WHITE)
	t.set_color("font_outline_color", "DisplayLabel", Palette.INK)
	t.set_constant("outline_size", "DisplayLabel", 14)
	t.set_constant("shadow_offset_y", "DisplayLabel", 6)

	t.set_type_variation("HeaderLabel", "Label")
	t.set_font_size("font_size", "HeaderLabel", roundi(fs * 1.5))
	t.set_color("font_outline_color", "HeaderLabel", Palette.INK)
	t.set_constant("outline_size", "HeaderLabel", 6)

	t.set_type_variation("CaptionLabel", "Label")
	t.set_font_size("font_size", "CaptionLabel", roundi(fs * 0.8))
	t.set_color("font_color", "CaptionLabel", muted)

	# ---- Panels
	var panel: StyleBoxFlat = _box(panel_bg, panel_border, 2, 18, 24, 20)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	t.set_type_variation("CardPanel", "PanelContainer")
	t.set_stylebox("panel", "CardPanel", _box(Color(Palette.NIGHT, 0.95), panel_border, 2, 22, 16, 16))

	# ---- Buttons (default = parchment with ink text)
	var ink: Color = Color.BLACK if high_contrast else Palette.INK
	_style_button(t, "Button", button_bg, ink, Palette.PARCHMENT_DIM, accent, fs)

	t.set_type_variation("PrimaryButton", "Button")
	_style_button(t, "PrimaryButton", Palette.THREAD_RED, Color.WHITE,
		Color.WHITE if high_contrast else Palette.PARCHMENT, accent, fs)

	t.set_type_variation("GhostButton", "Button")
	_style_button(t, "GhostButton", Color(0, 0, 0, 0.0), text, panel_border, accent, fs)

	t.set_type_variation("SegmentButton", "Button")
	_style_button(t, "SegmentButton", Color(Palette.NIGHT, 0.9), text, panel_border, accent, fs)
	var seg_on: StyleBoxFlat = _box(accent, Palette.INK, 3, 14, 18, 12)
	t.set_stylebox("pressed", "SegmentButton", seg_on)
	t.set_stylebox("hover_pressed", "SegmentButton", seg_on)
	t.set_color("font_pressed_color", "SegmentButton", Palette.INK)
	t.set_color("font_hover_pressed_color", "SegmentButton", Palette.INK)

	# ---- Sliders (thick track, large grabber for thumbs)
	var track: StyleBoxFlat = _box(Color(Palette.NIGHT_DEEP, 0.9), panel_border, 2, 8, 0, 7)
	track.shadow_size = 0
	var fill: StyleBoxFlat = _box(accent, Color(0, 0, 0, 0), 0, 8, 0, 7)
	fill.shadow_size = 0
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var grabber: Texture2D = _circle_texture(40, button_bg, Palette.INK)
	t.set_icon("grabber", "HSlider", grabber)
	t.set_icon("grabber_highlight", "HSlider", _circle_texture(44, accent, Palette.INK))
	t.set_icon("grabber_disabled", "HSlider", grabber)

	# ---- Scrollbars (thin but visible)
	var bar: StyleBoxFlat = _box(Color(1, 1, 1, 0.08), Color(0, 0, 0, 0), 0, 6, 6, 6)
	bar.shadow_size = 0
	var grab: StyleBoxFlat = _box(Color(panel_border, 0.6), Color(0, 0, 0, 0), 0, 6, 6, 6)
	grab.shadow_size = 0
	t.set_stylebox("scroll", "VScrollBar", bar)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)

	return t


static func _style_button(t: Theme, type_name: String, bg: Color, fg: Color, border: Color,
		focus: Color, fs: int) -> void:
	var normal: StyleBoxFlat = _box(bg, border, 3, 14, 26, 14)
	var hover: StyleBoxFlat = _box(bg.lightened(0.08), border, 3, 14, 26, 14)
	var pressed: StyleBoxFlat = _box(bg.darkened(0.15), border, 3, 14, 26, 14)
	pressed.shadow_size = 1
	pressed.shadow_offset = Vector2(0, 1)
	var disabled: StyleBoxFlat = _box(Color(bg, maxf(bg.a * 0.45, 0.0)), Color(border, 0.4), 3, 14, 26, 14)
	disabled.shadow_size = 0
	var focus_box: StyleBoxFlat = _box(Color(0, 0, 0, 0), focus, 4, 16, 26, 14)
	focus_box.draw_center = false
	focus_box.shadow_size = 0
	focus_box.set_expand_margin_all(4)

	t.set_stylebox("normal", type_name, normal)
	t.set_stylebox("hover", type_name, hover)
	t.set_stylebox("pressed", type_name, pressed)
	t.set_stylebox("hover_pressed", type_name, pressed)
	t.set_stylebox("disabled", type_name, disabled)
	t.set_stylebox("focus", type_name, focus_box)
	t.set_color("font_color", type_name, fg)
	t.set_color("font_hover_color", type_name, fg)
	t.set_color("font_pressed_color", type_name, fg)
	t.set_color("font_hover_pressed_color", type_name, fg)
	t.set_color("font_focus_color", type_name, fg)
	t.set_color("font_disabled_color", type_name, Color(fg, 0.45))
	t.set_font_size("font_size", type_name, fs)


static func _box(bg: Color, border: Color, border_width: int, radius: int, pad_h: int,
		pad_v: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	sb.anti_aliasing = true
	return sb


static func _circle_texture(diameter: int, fill: Color, outline: Color) -> ImageTexture:
	var img: Image = Image.create_empty(diameter, diameter, false, Image.FORMAT_RGBA8)
	var r: float = diameter * 0.5
	var center: Vector2 = Vector2(r, r)
	for y: int in diameter:
		for x: int in diameter:
			var d: float = Vector2(x + 0.5, y + 0.5).distance_to(center)
			var c: Color = Color(0, 0, 0, 0)
			if d <= r - 3.0:
				c = fill
			elif d <= r - 0.5:
				c = outline
			elif d <= r:
				c = Color(outline, r - d)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)
