extends Node
## Optional vibration feedback. No-ops on desktop or when disabled in settings.
## Android: enable the VIBRATE permission in the export preset.

const LIGHT_MS: int = 12
const MEDIUM_MS: int = 25
const HEAVY_MS: int = 45


func light() -> void:
	_vibrate(LIGHT_MS, 0.35)


func medium() -> void:
	_vibrate(MEDIUM_MS, 0.6)


func heavy() -> void:
	_vibrate(HEAVY_MS, 1.0)


func is_supported() -> bool:
	return OS.has_feature("mobile")


func _vibrate(duration_ms: int, amplitude: float) -> void:
	if not is_supported() or not SettingsManager.get_bool("haptics"):
		return
	Input.vibrate_handheld(duration_ms, amplitude)
