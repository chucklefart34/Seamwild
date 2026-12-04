class_name LaneView
extends VBoxContainer
## A battlefield lane: enemy slot on top, terrain strip in the middle, your slot below.
## Draws a terrain-tinted fabric strip behind its children.

signal slot_pressed(slot: SlotView)

var lane: int = 0
var enemy_slot: SlotView
var ally_slot: SlotView
var _terrain_label: Label
var _terrain: int = Terrain.Type.BARE
var _highlight: bool = false
var _structure_name: String = ""


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 2)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	enemy_slot = SlotView.new()
	enemy_slot.side = "enemy"
	enemy_slot.lane = lane
	enemy_slot.pressed.connect(func(s: SlotView) -> void: slot_pressed.emit(s))
	add_child(enemy_slot)

	_terrain_label = Label.new()
	_terrain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_terrain_label.theme_type_variation = &"CaptionLabel"
	_terrain_label.custom_minimum_size = Vector2(0, 30)
	_terrain_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_terrain_label)

	ally_slot = SlotView.new()
	ally_slot.side = "ally"
	ally_slot.lane = lane
	ally_slot.pressed.connect(func(s: SlotView) -> void: slot_pressed.emit(s))
	add_child(ally_slot)
	set_terrain(_terrain)


func set_terrain(terrain: int, structure_name: String = "") -> void:
	_terrain = terrain
	_structure_name = structure_name
	if _terrain_label:
		var text: String = Terrain.display_name(terrain).to_upper()
		if structure_name != "":
			text += "  ·  " + structure_name
		_terrain_label.text = text
		_terrain_label.tooltip_text = Terrain.rule_text(terrain)
	queue_redraw()


func set_highlight(value: bool) -> void:
	if _highlight != value:
		_highlight = value
		queue_redraw()


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	var base: Color = Terrain.color(_terrain)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(base.darkened(0.55), 0.85)
	sb.set_corner_radius_all(18)
	sb.border_color = Palette.GOLD if _highlight else Color(base.lightened(0.2), 0.6)
	sb.set_border_width_all(4 if _highlight else 2)
	sb.anti_aliasing = true
	sb.draw(get_canvas_item(), r)
	# Seam down the middle of the strip, like a sewn patch.
	var strip_y: float = size.y * 0.5
	draw_dashed_line(Vector2(12, strip_y - 14), Vector2(size.x - 12, strip_y - 14),
		Color(base.lightened(0.4), 0.6), 2.0, 8.0)
	draw_dashed_line(Vector2(12, strip_y + 14), Vector2(size.x - 12, strip_y + 14),
		Color(base.lightened(0.4), 0.6), 2.0, 8.0)
