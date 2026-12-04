class_name CombatantPanel
extends Control
## HP/Stitch panel for you (vertical, left column) or the Foe (horizontal, top).
## Optional `subtitle` shows the Foe's intent.

signal pressed(panel: CombatantPanel)

var vertical: bool = false
var title: String = ""
var accent: Color = Palette.PARCHMENT
var hp: int = 1
var max_hp: int = 1
var stitch: int = 0
var subtitle: String = ""
var _targetable: bool = false
var _flash: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_values(new_hp: int, new_max: int, new_stitch: int, new_subtitle: String = "") -> void:
	hp = new_hp
	max_hp = maxi(1, new_max)
	stitch = new_stitch
	subtitle = new_subtitle
	queue_redraw()


func set_targetable(value: bool) -> void:
	if _targetable != value:
		_targetable = value
		queue_redraw()


func flash() -> void:
	var tween: Tween = create_tween()
	tween.tween_method(_set_flash, 1.0, 0.0, SettingsManager.anim_time(0.3))


func _set_flash(value: float) -> void:
	_flash = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
		pressed.emit(self)
		accept_event()


func _draw() -> void:
	var r: Rect2 = Rect2(Vector2.ZERO, size)
	var font: Font = get_theme_default_font()
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(Palette.INDIGO, 0.92)
	bg.border_color = Palette.GOLD if _targetable else Palette.PARCHMENT_DIM
	bg.set_border_width_all(4 if _targetable else 2)
	bg.set_corner_radius_all(18)
	bg.anti_aliasing = true
	bg.draw(get_canvas_item(), r)

	if vertical:
		var emblem_r: float = minf(size.x * 0.28, 52.0)
		var c: Vector2 = Vector2(size.x * 0.5, 18 + emblem_r)
		_emblem(c, emblem_r, font)
		var y: float = c.y + emblem_r + 30
		_text(font, title, Vector2(10, y), size.x - 20, 19, Palette.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		_bar(Rect2(14, y + 14, size.x - 28, 26), font)
		if stitch > 0:
			_text(font, "Stitch %d" % stitch, Vector2(10, y + 66), size.x - 20, 17, Palette.FROST,
				HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var emblem_r: float = minf(size.y * 0.36, 30.0)
		var c: Vector2 = Vector2(14 + emblem_r, size.y * 0.5)
		_emblem(c, emblem_r, font)
		var x: float = c.x + emblem_r + 14
		var w: float = size.x - x - 14
		_text(font, title, Vector2(x, 26), w * 0.5, 19, Palette.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		if stitch > 0:
			_text(font, "Stitch %d" % stitch, Vector2(x + w * 0.5, 26), w * 0.5, 16, Palette.FROST,
				HORIZONTAL_ALIGNMENT_RIGHT)
		_bar(Rect2(x, 36, w, 20), font)
		if subtitle != "":
			_text(font, "Intent: " + subtitle, Vector2(x, size.y - 10), w, 17, Palette.GOLD,
				HORIZONTAL_ALIGNMENT_LEFT)

	if _flash > 0.0:
		var hit: StyleBoxFlat = StyleBoxFlat.new()
		hit.bg_color = Color(Palette.THREAD_RED, 0.45 * _flash)
		hit.set_corner_radius_all(18)
		hit.draw(get_canvas_item(), r)


func _emblem(c: Vector2, radius: float, font: Font) -> void:
	draw_circle(c, radius, accent.darkened(0.25))
	draw_arc(c, radius * 0.88, 0, TAU, 40, Palette.PARCHMENT, 2.0, true)
	_text(font, title.left(1), Vector2(c.x - radius, c.y + radius * 0.36), radius * 2.0, int(radius),
		Palette.PARCHMENT, HORIZONTAL_ALIGNMENT_CENTER)


func _bar(r: Rect2, font: Font) -> void:
	draw_rect(r, Palette.NIGHT_DEEP)
	var ratio: float = clampf(float(hp) / float(max_hp), 0.0, 1.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x * ratio, r.size.y)), Palette.THREAD_RED)
	if stitch > 0:
		draw_rect(r, Palette.FROST, false, 3.0)
	_text(font, "%d / %d" % [hp, max_hp], Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 6),
		r.size.x, 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


func _text(font: Font, text: String, pos: Vector2, width: float, font_size: int, color: Color,
		align: HorizontalAlignment) -> void:
	draw_string(font, pos, text, align, width, font_size, color)
