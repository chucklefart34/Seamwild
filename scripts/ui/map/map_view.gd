class_name MapView
extends Control
## Draws the Quilt Map left-to-right (fits landscape screens without scrolling):
## rows become columns on screen, the boss sits on the far right. Paths are stitched seams.

signal node_pressed(pos: Vector2i)

const NODE_RADIUS: float = 26.0
const HIT_RADIUS: float = 46.0

var map: Dictionary = {}
var current: Vector2i = Vector2i(-1, -1)
var reachable: Array[Vector2i] = []
var visited: Array[Vector2i] = []
var _press_pos: Vector2 = Vector2.ZERO
var _pulse: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func setup(new_map: Dictionary, new_current: Vector2i, new_reachable: Array[Vector2i],
		new_visited: Array[Vector2i]) -> void:
	map = new_map
	current = new_current
	reachable = new_reachable
	visited = new_visited
	queue_redraw()


func _process(delta: float) -> void:
	if reachable.is_empty() or SettingsManager.reduce_motion():
		return
	_pulse = fmod(_pulse + delta * 2.2, TAU)
	queue_redraw()


func node_position(pos: Vector2i) -> Vector2:
	var margin: Vector2 = Vector2(NODE_RADIUS + 18, NODE_RADIUS + 14)
	var usable: Vector2 = size - margin * 2.0 - Vector2(0, 18)
	var x: float = margin.x + usable.x * float(pos.x) / float(QuiltMap.ROWS - 1)
	var y: float = margin.y + usable.y * float(pos.y) / float(QuiltMap.COLS - 1)
	if pos.x == QuiltMap.BOSS_ROW:
		y = margin.y + usable.y * 0.5
	else:
		# Small deterministic wobble so the quilt looks hand-sewn.
		var h: int = absi(hash(Vector2i(pos.x * 31, pos.y * 17)))
		x += float(h % 17) - 8.0
		y += float((h / 17) % 15) - 7.0
	return Vector2(x, y)


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_press_pos = mb.position
		return
	if mb.position.distance_to(_press_pos) > 24.0:
		return
	var best: Vector2i = Vector2i(-1, -1)
	var best_dist: float = HIT_RADIUS
	for pos: Vector2i in reachable:
		var d: float = node_position(pos).distance_to(mb.position)
		if d < best_dist:
			best_dist = d
			best = pos
	if best.x >= 0:
		node_pressed.emit(best)
		accept_event()


func _draw() -> void:
	if map.is_empty():
		return
	var font: Font = get_theme_default_font()
	var nodes: Array[Vector2i] = QuiltMap.all_nodes(map)

	# Seams between nodes.
	for pos: Vector2i in nodes:
		for nxt: Vector2i in QuiltMap.next_of(map, pos):
			var travelled: bool = visited.has(pos) and visited.has(nxt)
			var col: Color = Palette.GOLD if travelled else Color(Palette.PARCHMENT_DIM, 0.45)
			draw_dashed_line(node_position(pos), node_position(nxt), col, 3.0 if travelled else 2.0, 9.0)

	for pos: Vector2i in nodes:
		_draw_node(pos, font)


func _draw_node(pos: Vector2i, font: Font) -> void:
	var t: int = QuiltMap.node_type(map, pos)
	var p: Vector2 = node_position(pos)
	var r: float = NODE_RADIUS * (1.45 if t == QuiltMap.NodeType.BOSS else 1.0)
	var is_reachable: bool = reachable.has(pos)
	var is_visited: bool = visited.has(pos)
	var is_current: bool = pos == current
	var base: Color = QuiltMap.type_color(t)
	var fill: Color = base.darkened(0.45)
	if is_visited:
		fill = base.darkened(0.15)
	if not is_reachable and not is_visited and not is_current:
		fill = Color(fill, 0.7)

	if is_reachable:
		var glow: float = 0.5 + 0.5 * sin(_pulse)
		draw_circle(p, r + 10.0 + glow * 4.0, Color(Palette.GOLD, 0.18 + glow * 0.12))
	draw_circle(p, r, fill)
	var ring: Color = Palette.GOLD if (is_reachable or is_current) else Color(Palette.PARCHMENT, 0.6)
	draw_arc(p, r, 0.0, TAU, 40, ring, 3.0 if is_reachable or is_current else 2.0, true)
	_draw_icon(t, p, r, font)
	if is_visited and not is_current:
		draw_line(p + Vector2(-r * 0.5, -r * 0.5), p + Vector2(r * 0.5, r * 0.5), Color(Palette.INK, 0.6), 3.0)

	var label_col: Color = Palette.TEXT if is_reachable else Palette.TEXT_MUTED
	draw_string(font, Vector2(p.x - 60, p.y + r + 20), QuiltMap.type_name(t), HORIZONTAL_ALIGNMENT_CENTER,
		120, 15, label_col)


func _draw_icon(t: int, p: Vector2, r: float, font: Font) -> void:
	var ink: Color = Palette.PARCHMENT
	var s: float = r * 0.5
	if t == QuiltMap.NodeType.COMBAT or t == QuiltMap.NodeType.ELITE:
		draw_line(p + Vector2(-s, -s), p + Vector2(s, s), ink, 4.0, true)
		draw_line(p + Vector2(s, -s), p + Vector2(-s, s), ink, 4.0, true)
		if t == QuiltMap.NodeType.ELITE:
			draw_arc(p, s * 1.35, 0, TAU, 24, ink, 2.0, true)
	elif t == QuiltMap.NodeType.REST:
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 1.1), p + Vector2(s * 0.8, s * 0.7),
			p + Vector2(-s * 0.8, s * 0.7)]), Palette.GOLD)
	elif t == QuiltMap.NodeType.TREASURE:
		draw_rect(Rect2(p - Vector2(s, s * 0.7), Vector2(s * 2.0, s * 1.4)), Palette.GOLD)
		draw_line(p + Vector2(-s, -s * 0.1), p + Vector2(s, -s * 0.1), Palette.INK, 2.0)
	elif t == QuiltMap.NodeType.SHOP:
		draw_circle(p, s * 0.9, Palette.GOLD)
		draw_circle(p, s * 0.35, Palette.INK)
	elif t == QuiltMap.NodeType.BOSS:
		draw_circle(p + Vector2(-s * 0.45, -s * 0.15), s * 0.3, ink)
		draw_circle(p + Vector2(s * 0.45, -s * 0.15), s * 0.3, ink)
		draw_line(p + Vector2(-s * 0.5, s * 0.55), p + Vector2(s * 0.5, s * 0.55), ink, 3.0)
	else:
		draw_string(font, Vector2(p.x - r, p.y + r * 0.38), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0,
			int(r * 1.05), ink)
