class_name SlotView
extends Control
## One creature slot (ally or enemy side of a lane). Draws the unit, its stats and warnings,
## and reports taps. The combat screen pushes fresh data via show_unit() after every step.

signal pressed(view: SlotView)

var side: String = "ally"   ## "ally" or "enemy"
var lane: int = 0

var _unit: UnitState = null
var _effective_attack: int = 0
var _incoming: int = 0          ## ally slots: damage arriving next enemy turn
var _incoming_to_hero: bool = false
var _targetable: bool = false
var _flash: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0, 120)
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func show_unit(unit: UnitState, effective_attack: int, incoming: int = 0, to_hero: bool = false) -> void:
	_unit = unit
	_effective_attack = effective_attack
	_incoming = incoming
	_incoming_to_hero = to_hero
	queue_redraw()


func set_targetable(value: bool) -> void:
	if _targetable != value:
		_targetable = value
		queue_redraw()


func flash() -> void:
	_flash = 1.0
	var tween: Tween = create_tween()
	tween.tween_method(_set_flash, 1.0, 0.0, SettingsManager.anim_time(0.3))


func get_target() -> Dictionary:
	return {"kind": "ally_slot" if side == "ally" else "enemy_slot", "lane": lane}


func _set_flash(value: float) -> void:
	_flash = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
		pressed.emit(self)
		accept_event()


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size).grow(-6)
	var font: Font = get_theme_default_font()

	if _unit == null:
		var empty_col: Color = Color(Palette.PARCHMENT, 0.35)
		_dashed_round_rect(r, empty_col)
		if side == "ally" and _incoming > 0 and _incoming_to_hero:
			_center_text(font, "Incoming %d" % _incoming, r.get_center() + Vector2(0, -6), 20, Palette.THREAD_RED)
			_center_text(font, "to you", r.get_center() + Vector2(0, 18), 15, Color(Palette.THREAD_RED, 0.85))
	else:
		_draw_unit(r, font)

	if _targetable:
		var glow: StyleBoxFlat = StyleBoxFlat.new()
		glow.bg_color = Color(Palette.GOLD, 0.18)
		glow.border_color = Palette.GOLD
		glow.set_border_width_all(4)
		glow.set_corner_radius_all(16)
		glow.draw(get_canvas_item(), r)
	if _flash > 0.0:
		var hit: StyleBoxFlat = StyleBoxFlat.new()
		hit.bg_color = Color(1, 1, 1, 0.45 * _flash)
		hit.set_corner_radius_all(16)
		hit.draw(get_canvas_item(), r)


func _draw_unit(r: Rect2, font: Font) -> void:
	var accent: Color = Terrain.color(_unit.affinity)
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = Color(Palette.NIGHT, 0.92)
	plate.border_color = Palette.THREAD_RED if side == "enemy" else accent
	plate.set_border_width_all(3)
	plate.set_corner_radius_all(16)
	plate.anti_aliasing = true
	plate.draw(get_canvas_item(), r)

	# Emblem.
	var emblem_r: float = minf(r.size.y * 0.3, 34.0)
	var emblem_c: Vector2 = Vector2(r.position.x + emblem_r + 12, r.position.y + emblem_r + 10)
	draw_circle(emblem_c, emblem_r, accent.darkened(0.2))
	draw_arc(emblem_c, emblem_r, 0, TAU, 32, Palette.PARCHMENT, 2.0, true)
	_center_text(font, _unit.display_name.left(1), emblem_c, int(emblem_r), Palette.PARCHMENT)

	# Name.
	var name_x: float = emblem_c.x + emblem_r + 10
	draw_string(font, Vector2(name_x, r.position.y + 30), _unit.display_name, HORIZONTAL_ALIGNMENT_LEFT,
		r.end.x - name_x - 8, 17, Palette.TEXT)
	if _unit.affinity != Terrain.Type.BARE:
		draw_string(font, Vector2(name_x, r.position.y + 50), Terrain.display_name(_unit.affinity) + "-born",
			HORIZONTAL_ALIGNMENT_LEFT, r.end.x - name_x - 8, 13, Color(accent.lightened(0.3), 0.9))

	# Stats row.
	var y: float = r.end.y - 24
	var atk_color: Color = Palette.THREAD_RED
	if _effective_attack > _unit.attack:
		atk_color = Palette.GOLD.darkened(0.1)
	elif _effective_attack < _unit.attack:
		atk_color = Palette.BARE
	_badge(font, Vector2(r.position.x + 26, y), str(_effective_attack), atk_color)
	_badge(font, Vector2(r.end.x - 26, y), str(_unit.hp), Palette.MEADOW.darkened(0.2))
	if _unit.stitch > 0:
		_badge(font, Vector2(r.end.x - 66, y), str(_unit.stitch), Palette.FROST.darkened(0.15))

	if side == "enemy" and _effective_attack > 0:
		_center_text(font, "Strikes %d" % _effective_attack, Vector2(r.get_center().x, y), 15, Palette.GOLD)
	elif side == "ally" and _incoming > 0:
		_center_text(font, "Incoming %d" % _incoming, Vector2(r.get_center().x, y), 15, Palette.THREAD_RED)


func _badge(font: Font, center: Vector2, text: String, color: Color) -> void:
	draw_circle(center, 17, Palette.INK)
	draw_circle(center, 14, color)
	_center_text(font, text, center, 17, Color.WHITE)


func _center_text(font: Font, text: String, center: Vector2, font_size: int, color: Color) -> void:
	var width: float = maxf(size.x - 12.0, 40.0)
	draw_string(font, Vector2(center.x - width * 0.5, center.y + font_size * 0.35), text,
		HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)


func _dashed_round_rect(r: Rect2, color: Color) -> void:
	var tl: Vector2 = r.position
	var tr: Vector2 = Vector2(r.end.x, r.position.y)
	var br: Vector2 = r.end
	var bl: Vector2 = Vector2(r.position.x, r.end.y)
	for seg: Array in [[tl, tr], [tr, br], [br, bl], [bl, tl]]:
		draw_dashed_line(seg[0], seg[1], color, 2.0, 9.0)
