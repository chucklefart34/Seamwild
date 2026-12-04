class_name StitchedBackground
extends Control
## Placeholder art drawn in code: a night sky over quilted hills sewn with dashed stitches,
## a moon that is literally a sewn-on button, and drifting lantern motes.
## Static when "reduce motion" is on. Replace with a TextureRect + art later if desired.

@export var seed_value: int = 7
@export var show_moon: bool = true
@export var mote_count: int = 26

var _time: float = 0.0
## Each mote: Vector4(x 0..1, y 0..1, speed, radius); phase derived from index.
var _motes: Array[Vector4] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value + 101
	for i: int in mote_count:
		_motes.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(0.015, 0.05), rng.randf_range(1.5, 3.5)))


func _process(delta: float) -> void:
	if SettingsManager.reduce_motion():
		return
	_time += delta
	for i: int in _motes.size():
		var m: Vector4 = _motes[i]
		m.y -= m.z * delta
		m.x += sin(_time * 0.7 + i) * 0.004 * delta
		if m.y < -0.05:
			m.y = 1.05
		_motes[i] = m
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var s: Vector2 = size
	if s.x <= 0.0 or s.y <= 0.0:
		return

	# Sky gradient (per-vertex colors).
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]),
		PackedColorArray([Palette.NIGHT_DEEP, Palette.NIGHT_DEEP, Palette.INDIGO, Palette.INDIGO]))

	# Stars.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in 80:
		var p: Vector2 = Vector2(rng.randf() * s.x, rng.randf() * s.y * 0.6)
		var twinkle: float = 0.5 + 0.5 * sin(_time * 1.4 + float(i) * 1.7)
		draw_circle(p, rng.randf_range(0.8, 2.2), Color(1.0, 0.95, 0.85, 0.2 + 0.5 * twinkle))

	if show_moon:
		_draw_button_moon(Vector2(s.x * 0.76, s.y * 0.28), minf(s.x, s.y) * 0.16)

	_draw_hill(s, 0.60, Palette.BOG.darkened(0.6), 1.1, 0.4)
	_draw_hill(s, 0.71, Palette.FROST.darkened(0.62), 1.7, 1.9)
	_draw_hill(s, 0.83, Palette.MEADOW.darkened(0.5), 2.4, 3.1)

	for m: Vector4 in _motes:
		var p: Vector2 = Vector2(m.x * s.x, m.y * s.y)
		draw_circle(p, m.w * 4.0, Color(Palette.GOLD, 0.06))
		draw_circle(p, m.w * 2.0, Color(Palette.GOLD, 0.14))
		draw_circle(p, m.w, Color(Palette.GOLD, 0.85))


func _draw_hill(s: Vector2, base: float, color: Color, freq: float, phase: float) -> void:
	var steps: int = 64
	var top: PackedVector2Array = PackedVector2Array()
	for i: int in steps + 1:
		var t: float = float(i) / float(steps)
		var y: float = s.y * base + sin(t * TAU * freq * 0.5 + phase) * s.y * 0.035 \
			+ sin(t * TAU * freq * 1.35 + phase * 2.0) * s.y * 0.012
		top.append(Vector2(t * s.x, y))
	var poly: PackedVector2Array = top.duplicate()
	poly.append(Vector2(s.x, s.y))
	poly.append(Vector2(0, s.y))
	draw_colored_polygon(poly, color)
	# Seam just below the ridge.
	var seam_color: Color = Color(color.lightened(0.45), 0.7)
	for i: int in steps:
		draw_dashed_line(top[i] + Vector2(0, 12), top[i + 1] + Vector2(0, 12), seam_color, 2.0, 7.0)


func _draw_button_moon(center: Vector2, radius: float) -> void:
	for i: int in 4:
		draw_circle(center, radius * (1.6 - i * 0.15), Color(Palette.PARCHMENT, 0.03))
	draw_circle(center, radius, Palette.PARCHMENT)
	draw_arc(center, radius * 0.8, 0.0, TAU, 72, Palette.PARCHMENT_DIM, maxf(2.0, radius * 0.05))
	var hole_offset: float = radius * 0.24
	var holes: Array[Vector2] = [
		center + Vector2(-hole_offset, -hole_offset), center + Vector2(hole_offset, -hole_offset),
		center + Vector2(-hole_offset, hole_offset), center + Vector2(hole_offset, hole_offset),
	]
	for h: Vector2 in holes:
		draw_circle(h, radius * 0.085, Palette.NIGHT)
	var thread_w: float = maxf(2.0, radius * 0.06)
	draw_line(holes[0], holes[3], Palette.THREAD_RED, thread_w, true)
	draw_line(holes[1], holes[2], Palette.THREAD_RED, thread_w, true)
