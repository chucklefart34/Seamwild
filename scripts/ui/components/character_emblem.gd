class_name CharacterEmblem
extends Control
## Placeholder portrait: a stitched patch in the character's accent color with their initial.
## Shows the real portrait texture instead when CharacterData.portrait is set.

var accent: Color = Color.WHITE:
	set(value):
		accent = value
		queue_redraw()
var letter: String = "?":
	set(value):
		letter = value
		queue_redraw()
var locked: bool = false:
	set(value):
		locked = value
		queue_redraw()
var portrait: Texture2D:
	set(value):
		portrait = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.45
	if radius <= 2.0:
		return
	var base: Color = accent.darkened(0.55) if locked else accent.darkened(0.15)

	draw_circle(center, radius, base)
	if locked:
		pass  # the padlock is drawn below
	elif portrait != null:
		var rect: Rect2 = Rect2(center - Vector2(radius, radius) * 0.85, Vector2(radius, radius) * 1.7)
		draw_texture_rect(portrait, rect, false)
	else:
		var font: Font = get_theme_default_font()
		var font_size: int = int(radius * 1.05)
		var text_color: Color = Color(Palette.PARCHMENT, 0.35) if locked else Palette.PARCHMENT
		var baseline: Vector2 = Vector2(center.x - radius, center.y + font_size * 0.36)
		draw_string_outline(font, baseline, letter, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0,
			font_size, 10, Palette.INK)
		draw_string(font, baseline, letter, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, font_size,
			text_color)

	# Dashed stitch ring.
	var segments: int = 36
	var ring_color: Color = Color(Palette.PARCHMENT, 0.4 if locked else 0.85)
	for i: int in segments:
		if i % 2 == 0:
			var a0: float = TAU * float(i) / float(segments)
			var a1: float = TAU * float(i + 1) / float(segments)
			draw_arc(center, radius * 0.9, a0, a1, 4, ring_color, maxf(2.0, radius * 0.035), true)

	if locked:
		_draw_padlock(center, radius * 0.42)


func _draw_padlock(center: Vector2, s: float) -> void:
	var body: Rect2 = Rect2(center + Vector2(-s * 0.6, -s * 0.05), Vector2(s * 1.2, s * 0.9))
	draw_arc(center + Vector2(0, -s * 0.05), s * 0.38, PI, TAU, 16, Palette.GOLD, s * 0.16, true)
	draw_rect(body, Palette.GOLD)
	draw_circle(body.get_center(), s * 0.12, Palette.INK)
