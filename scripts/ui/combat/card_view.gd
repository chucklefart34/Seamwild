class_name CardView
extends Control
## A card drawn in code (placeholder art until CardData.art is set).
## Input: tap (press + release without moving) or drag (move past DRAG_THRESHOLD).
## The owner (hand / reward screen) decides what taps and drops mean.

signal tapped(view: CardView)
signal drag_started(view: CardView)
signal drag_moved(view: CardView, global_pos: Vector2)
signal drag_released(view: CardView, global_pos: Vector2)

const CARD_SIZE: Vector2 = Vector2(168, 232)
const DRAG_THRESHOLD: float = 14.0

var card: CardData
var interactive: bool = true
## When false, input still works but also reaches parents (e.g. a ScrollContainer can scroll).
var consume_input: bool = true
var dragging: bool = false
## Offset from the card's top-left to the finger, so the card doesn't jump when dragged.
var grab_offset: Vector2 = Vector2.ZERO

var playable: bool = true:
	set(value):
		playable = value
		queue_redraw()
var selected: bool = false:
	set(value):
		selected = value
		queue_redraw()

var _pressing: bool = false
var _press_pos: Vector2 = Vector2.ZERO


func setup(data: CardData) -> CardView:
	card = data
	return self


func _ready() -> void:
	custom_minimum_size = CARD_SIZE
	size = CARD_SIZE
	pivot_offset = CARD_SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_pressing = true
			_press_pos = mb.global_position
			grab_offset = mb.global_position - global_position
		else:
			if dragging:
				dragging = false
				drag_released.emit(self, mb.global_position)
			elif _pressing:
				tapped.emit(self)
			_pressing = false
		if consume_input:
			accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _pressing:
		if not dragging and motion.global_position.distance_to(_press_pos) > DRAG_THRESHOLD:
			dragging = true
			drag_started.emit(self)
		if dragging:
			drag_moved.emit(self, motion.global_position)
		if consume_input:
			accept_event()


## Cancels an in-progress press/drag (e.g. when the hand is rebuilt).
func reset_input() -> void:
	_pressing = false
	dragging = false


func _draw() -> void:
	if card == null:
		return
	var rect: Rect2 = Rect2(Vector2.ZERO, CARD_SIZE)
	var frame: Color = card.frame_color()
	var font: Font = get_theme_default_font()

	# Frame and parchment body.
	var outer: StyleBoxFlat = StyleBoxFlat.new()
	outer.bg_color = frame.darkened(0.25)
	outer.set_corner_radius_all(16)
	outer.border_color = Palette.GOLD if selected else Palette.INK
	outer.set_border_width_all(5 if selected else 3)
	outer.shadow_color = Color(Palette.GOLD, 0.55) if selected else Color(0, 0, 0, 0.45)
	outer.shadow_size = 14 if selected else 6
	outer.shadow_offset = Vector2(0, 4)
	outer.anti_aliasing = true
	outer.draw(get_canvas_item(), rect)

	var body: StyleBoxFlat = StyleBoxFlat.new()
	body.bg_color = Palette.PARCHMENT
	body.set_corner_radius_all(10)
	body.anti_aliasing = true
	body.draw(get_canvas_item(), rect.grow(-8))

	# Name (shrinks to fit long names).
	var name_width: float = CARD_SIZE.x - 50.0
	var name_size: int = 17
	while name_size > 11 and font.get_string_size(card.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1,
			name_size).x > name_width:
		name_size -= 1
	draw_string(font, Vector2(42, 30), card.display_name, HORIZONTAL_ALIGNMENT_LEFT, name_width, name_size,
		Palette.INK)

	# Art window with stitched border.
	var art_rect: Rect2 = Rect2(14, 40, CARD_SIZE.x - 28, 76)
	draw_rect(art_rect, frame.darkened(0.1))
	if card.art != null:
		draw_texture_rect(card.art, art_rect, false)
	else:
		_draw_placeholder_art(art_rect, frame, font)
	_draw_dashed_rect(art_rect.grow(-4), Color(Palette.PARCHMENT, 0.7))

	# Type line.
	var type_line: String = card.type_name()
	if card.is_creature() and card.affinity != Terrain.Type.BARE:
		type_line += " · " + Terrain.display_name(card.affinity)
	var type_x: float = 34.0 if card.is_creature() else 14.0  # clear the stat badges
	var type_width: float = CARD_SIZE.x - type_x * 2.0
	var type_size: int = 13
	while type_size > 9 and font.get_string_size(type_line, HORIZONTAL_ALIGNMENT_LEFT, -1, type_size).x > type_width:
		type_size -= 1
	draw_string(font, Vector2(type_x, 134), type_line, HORIZONTAL_ALIGNMENT_CENTER if card.is_creature()
		else HORIZONTAL_ALIGNMENT_LEFT, type_width, type_size, Color(Palette.INK, 0.65))

	# Rules text.
	var max_lines: int = int((CARD_SIZE.y - 154.0) / 17.0)
	draw_multiline_string(font, Vector2(14, 156), card.rules_text, HORIZONTAL_ALIGNMENT_LEFT,
		CARD_SIZE.x - 28, 14, maxi(1, max_lines), Palette.INK)

	# Cost button (top-left).
	var cost_center: Vector2 = Vector2(22, 22)
	draw_circle(cost_center, 19, Palette.INK)
	draw_circle(cost_center, 16, Palette.GOLD if playable else Palette.BARE)
	_draw_centered(font, str(card.cost), cost_center, 20, Palette.INK)

	# Creature stats sit on the bottom corners of the art window, leaving the text box free.
	if card.is_creature():
		_draw_badge(font, Vector2(art_rect.position.x + 4, art_rect.end.y - 2), str(card.attack), Palette.THREAD_RED)
		_draw_badge(font, Vector2(art_rect.end.x - 4, art_rect.end.y - 2), str(card.health),
			Palette.MEADOW.darkened(0.2))

	if not playable:
		var dim: StyleBoxFlat = StyleBoxFlat.new()
		dim.bg_color = Color(0, 0, 0, 0.38)
		dim.set_corner_radius_all(16)
		dim.draw(get_canvas_item(), rect)


func _draw_placeholder_art(r: Rect2, frame: Color, font: Font) -> void:
	var center: Vector2 = r.get_center()
	draw_circle(center, r.size.y * 0.36, frame.lightened(0.25))
	var glyph: String = card.display_name.left(1)
	_draw_centered(font, glyph, center, 34, Palette.INK)


func _draw_badge(font: Font, center: Vector2, text: String, color: Color) -> void:
	draw_circle(center, 17, Palette.INK)
	draw_circle(center, 14, color)
	_draw_centered(font, text, center, 18, Color.WHITE)


func _draw_centered(font: Font, text: String, center: Vector2, font_size: int, color: Color) -> void:
	var width: float = 80.0
	var baseline: Vector2 = Vector2(center.x - width * 0.5, center.y + font_size * 0.35)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)


func _draw_dashed_rect(r: Rect2, color: Color) -> void:
	var tl: Vector2 = r.position
	var tr: Vector2 = Vector2(r.end.x, r.position.y)
	var br: Vector2 = r.end
	var bl: Vector2 = Vector2(r.position.x, r.end.y)
	draw_dashed_line(tl, tr, color, 2.0, 6.0)
	draw_dashed_line(tr, br, color, 2.0, 6.0)
	draw_dashed_line(br, bl, color, 2.0, 6.0)
	draw_dashed_line(bl, tl, color, 2.0, 6.0)
