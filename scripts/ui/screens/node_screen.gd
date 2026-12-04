class_name NodeScreen
extends BaseScreen
## Shared layout for non-combat map nodes (Hearth, Trunk, Peddler, Curio):
## background, status line, a centered content column, and helpers to finish the node.

var run: RunState
var content: VBoxContainer
var _status: Label
var _finished: bool = false


func _build() -> void:
	run = RunManager.current_run
	var bg: StitchedBackground = make_background()
	bg.show_moon = false
	if run == null:
		GameManager.call_deferred("goto", &"main_menu")
		return
	var safe: SafeAreaMargin = make_safe_area(24)
	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	safe.add_child(root)
	_status = make_label("", &"CaptionLabel")
	root.add_child(_status)
	refresh_status()
	var center: CenterContainer = CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(900, 0)
	center.add_child(panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	panel.add_child(content)
	build_node()


## Override: fill `content`.
func build_node() -> void:
	pass


func refresh_status() -> void:
	if _status != null and run != null:
		_status.text = "HP %d / %d   ·   %d Buttons   ·   Deck %d" % [run.current_hp, run.max_hp, run.gold,
			run.deck.size()]


func clear_content() -> void:
	for child: Node in content.get_children():
		child.queue_free()


func add_title(text: String) -> void:
	var label: Label = make_label(text, &"HeaderLabel")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(label)


func add_body(text: String) -> Label:
	var label: Label = make_label(text, &"", true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(label)
	return label


func add_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	content.add_child(row)
	return row


## Marks the node complete and returns to the map. Safe to call more than once.
func finish_and_leave() -> void:
	if _finished:
		return
	_finished = true
	RunManager.finish_node()
	GameManager.goto(&"map")


## Shows an outcome. The node counts as resolved from here on (no repeat rewards after a quit).
func show_result(text: String) -> void:
	RunManager.finish_node()
	clear_content()
	refresh_status()
	add_body(text)
	var row: HBoxContainer = add_row()
	row.add_child(make_button("Continue", &"PrimaryButton", finish_and_leave, 260))


func _go_back() -> void:
	# Leaving keeps the node unresolved; the map offers "Resume".
	RunManager.save_run()
	GameManager.goto(&"map")
