extends Node
## Player settings: validated, broadcast via EventBus.settings_changed, saved with a short debounce
## (so dragging a slider doesn't write to disk every frame).

const DEFAULTS: Dictionary = {
	"master_volume": 0.9,
	"music_volume": 0.7,
	"sfx_volume": 0.9,
	"animation_speed": 1.0,   # multiplier: 1.0 normal, 1.5 fast, 2.0 turbo
	"screen_shake": 0.7,      # 0 = off
	"haptics": true,
	"text_scale": 1.0,        # 1.0 / 1.15 / 1.3
	"high_contrast": false,
	"reduce_motion": false,
}

const RANGES: Dictionary = {
	"master_volume": Vector2(0.0, 1.0),
	"music_volume": Vector2(0.0, 1.0),
	"sfx_volume": Vector2(0.0, 1.0),
	"animation_speed": Vector2(0.5, 3.0),
	"screen_shake": Vector2(0.0, 1.0),
	"text_scale": Vector2(0.8, 1.6),
}

const SAVE_DEBOUNCE_SEC: float = 0.5

var _values: Dictionary = {}
var _save_timer: Timer


func _ready() -> void:
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DEBOUNCE_SEC
	_save_timer.timeout.connect(flush)
	add_child(_save_timer)

	_values = DEFAULTS.duplicate(true)
	var stored: Dictionary = SaveManager.load_dict(SaveManager.KEY_SETTINGS)
	for raw_key: Variant in stored.keys():
		var key: String = str(raw_key)
		if DEFAULTS.has(key):
			_values[key] = _sanitize(key, stored[raw_key])


func get_value(key: String) -> Variant:
	if not _values.has(key):
		push_warning("SettingsManager: unknown setting '%s'" % key)
		return null
	return _values[key]


func get_float(key: String) -> float:
	return float(_values.get(key, 0.0))


func get_bool(key: String) -> bool:
	return bool(_values.get(key, false))


func set_value(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		push_warning("SettingsManager: unknown setting '%s'" % key)
		return
	var clean: Variant = _sanitize(key, value)
	if _values[key] == clean:
		return
	_values[key] = clean
	EventBus.settings_changed.emit(key, clean)
	_save_timer.start()


func reset_to_defaults() -> void:
	for key: String in DEFAULTS.keys():
		set_value(key, DEFAULTS[key])
	flush()


## Writes immediately. Called on debounce timeout and when the app is paused/closed.
func flush() -> void:
	_save_timer.stop()
	SaveManager.save_dict(SaveManager.KEY_SETTINGS, _values)


# Convenience accessors used by gameplay/presentation code.
func animation_speed() -> float:
	return get_float("animation_speed")


func reduce_motion() -> bool:
	return get_bool("reduce_motion")


## Scales a base duration by animation speed (0 when reduce motion is on and `skippable`).
func anim_time(base_seconds: float, skippable: bool = false) -> float:
	if skippable and reduce_motion():
		return 0.0
	return base_seconds / maxf(animation_speed(), 0.01)


func _sanitize(key: String, value: Variant) -> Variant:
	var default_value: Variant = DEFAULTS[key]
	var value_type: int = typeof(value)
	var is_number: bool = value_type == TYPE_INT or value_type == TYPE_FLOAT
	match typeof(default_value):
		TYPE_BOOL:
			if value_type == TYPE_BOOL or is_number:
				return bool(value)
		TYPE_FLOAT:
			if is_number:
				var r: Vector2 = RANGES.get(key, Vector2(-INF, INF))
				return clampf(float(value), r.x, r.y)
	return default_value
