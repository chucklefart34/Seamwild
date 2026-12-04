extends Node
## Top-level app flow: scene routing with fades, the global theme, back-button routing,
## automatic button feedback (sound + haptics) and saving when the app is paused/closed.

const SCENES: Dictionary = {
	&"main_menu": "res://scenes/menus/main_menu.tscn",
	&"character_select": "res://scenes/menus/character_select.tscn",
	&"settings": "res://scenes/menus/settings_screen.tscn",
	&"map": "res://scenes/run/map_screen.tscn",
	&"combat": "res://scenes/combat/combat_screen.tscn",
	&"rest": "res://scenes/run/rest_screen.tscn",
	&"treasure": "res://scenes/run/treasure_screen.tscn",
	&"shop": "res://scenes/run/shop_screen.tscn",
	&"event": "res://scenes/run/event_screen.tscn",
	&"run_end": "res://scenes/run/run_end_screen.tscn",
}

const FADE_SECONDS: float = 0.18
const BACK_DEBOUNCE_MS: int = 250

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _transitioning: bool = false
var _last_back_ms: int = -BACK_DEBOUNCE_MS
var _current_scene_id: StringName = &"main_menu"
var _return_scene_id: StringName = &"main_menu"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_quit_on_go_back(false)
	get_tree().set_auto_accept_quit(false)
	if not OS.has_feature("mobile"):
		DisplayServer.window_set_min_size(Vector2i(960, 540))

	_build_fade_layer()
	apply_theme()
	EventBus.settings_changed.connect(_on_settings_changed)
	get_tree().node_added.connect(_on_node_added)


# ---------------------------------------------------------------- navigation

func is_transitioning() -> bool:
	return _transitioning


func current_scene_id() -> StringName:
	return _current_scene_id


## Scene to return to from a shared screen such as Settings.
func return_scene_id() -> StringName:
	return _return_scene_id


func goto(scene_id: StringName, remember_return: bool = false) -> void:
	if _transitioning:
		return
	if not SCENES.has(scene_id):
		push_error("GameManager: unknown scene id '%s'" % scene_id)
		return
	if remember_return:
		_return_scene_id = _current_scene_id
	_transitioning = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	var duration: float = SettingsManager.anim_time(FADE_SECONDS)
	var fade_out: Tween = create_tween()
	fade_out.tween_property(_fade_rect, "color:a", 1.0, duration)
	await fade_out.finished

	var err: Error = get_tree().change_scene_to_file(SCENES[scene_id])
	if err != OK:
		push_error("GameManager: failed to load '%s' (error %d)" % [SCENES[scene_id], err])
	else:
		_current_scene_id = scene_id
	# The swap happens at the end of the frame; wait so the new scene is in the tree.
	await get_tree().process_frame
	await get_tree().process_frame

	var fade_in: Tween = create_tween()
	fade_in.tween_property(_fade_rect, "color:a", 0.0, duration)
	await fade_in.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transitioning = false


func quit_game() -> void:
	_flush_all()
	get_tree().quit()


func can_quit() -> bool:
	# iOS apps must not quit themselves; Android uses the back button flow.
	return not OS.has_feature("ios")


# ---------------------------------------------------------------- theme

func apply_theme() -> void:
	var theme: Theme = UITheme.build(SettingsManager.get_float("text_scale"),
		SettingsManager.get_bool("high_contrast"))
	get_tree().root.theme = theme
	EventBus.theme_rebuilt.emit(theme)


func _on_settings_changed(key: String, _value: Variant) -> void:
	if key == "text_scale" or key == "high_contrast":
		apply_theme()


# ---------------------------------------------------------------- input & lifecycle

func request_back() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_back_ms < BACK_DEBOUNCE_MS or _transitioning:
		return
	_last_back_ms = now
	EventBus.back_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		request_back()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			request_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_flush_all()
		NOTIFICATION_WM_CLOSE_REQUEST:
			quit_game()


func _flush_all() -> void:
	SettingsManager.flush()
	RunManager.save_run()


## Every button in the game gets a click sound + light haptic, chosen by its style.
## Set meta "sfx" on a button to override, or meta "no_feedback" to opt out.
func _on_node_added(node: Node) -> void:
	if not (node is BaseButton) or node.has_meta(&"_feedback_hooked") or node.has_meta(&"no_feedback"):
		return
	node.set_meta(&"_feedback_hooked", true)
	var button: BaseButton = node
	button.pressed.connect(_on_button_feedback.bind(button))


func _on_button_feedback(button: BaseButton) -> void:
	var sound: StringName = &"tap"
	if button.has_meta(&"sfx"):
		sound = button.get_meta(&"sfx")
	elif button.theme_type_variation == &"PrimaryButton":
		sound = &"confirm"
	AudioManager.play_ui(sound)
	Haptics.light()


func _build_fade_layer() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(Palette.NIGHT_DEEP, 0.0)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)
