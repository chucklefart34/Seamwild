extends Control
## Visual check, run by CI under a virtual display:
##   xvfb-run godot --path . --rendering-driver opengl3 res://tests/screenshot_tour.tscn
## Opens every screen at several window shapes and saves PNGs to $SCREEN_DIR (or user://screens).

const SIZES: Dictionary = {
	"pc_16x9": Vector2i(1600, 900),
	"phone_19x9": Vector2i(1688, 780),
	"ipad_4x3": Vector2i(1440, 1080),
}

var _out_dir: String = ""


func _ready() -> void:
	_out_dir = OS.get_environment("SCREEN_DIR")
	if _out_dir == "":
		_out_dir = ProjectSettings.globalize_path("user://screens")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _tour()
	print("SCREENSHOT TOUR DONE -> " + _out_dir)
	get_tree().quit(0)


func _tour() -> void:
	SettingsManager.set_value("reduce_motion", true)  # static backgrounds, no tweens mid-capture
	var wren: CharacterData = DataRegistry.get_character(&"wren")
	for size_name: String in SIZES.keys():
		get_window().size = SIZES[size_name]
		await _frames(4)
		await _shot("main_menu", size_name)
		await _shot("character_select", size_name)
		await _shot("settings", size_name)

		RunManager.start_new_run(wren, 4242)
		await _shot("map", size_name)
		var map_screen: Node = await _open("map")
		DeckPicker.open(map_screen, "Your deck", DeckPicker.entries_for_deck(), true, false)
		await _capture("map_deck", size_name, map_screen)

		RunManager.enter_node(RunManager.reachable_nodes()[0])
		await _shot("combat", size_name, 1.0)
		RunManager.current_run.gold = 400
		for scene_id: StringName in [&"rest", &"treasure", &"shop", &"event"]:
			await _shot(String(scene_id), size_name)
		RunManager.end_run(true)
		await _shot("run_end", size_name)


func _open(scene_id: String) -> Node:
	for child: Node in get_children():
		child.queue_free()
	await _frames(1)
	var packed: PackedScene = load(GameManager.SCENES[StringName(scene_id)])
	var node: Node = packed.instantiate()
	add_child(node)
	return node


func _shot(scene_id: String, size_name: String, settle: float = 0.4) -> void:
	var node: Node = await _open(scene_id)
	await get_tree().create_timer(settle).timeout
	await _capture(scene_id, size_name, node)


func _capture(label: String, size_name: String, _node: Node) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = _out_dir.path_join("%s__%s.png" % [size_name, label])
	image.save_png(path)
	print("saved " + path)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame
