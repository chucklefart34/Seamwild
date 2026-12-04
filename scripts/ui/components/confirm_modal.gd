class_name ConfirmModal
extends Control
## Touch-friendly confirmation overlay. Usage:
##   var modal := ConfirmModal.open(self, "Title", "Body", "Do it", "Cancel", true)
##   modal.confirmed.connect(_on_yes)
## The Android back button / Escape cancels it (screens ignore back while a modal is open).

signal confirmed
signal cancelled

const GROUP: StringName = &"modal"

var _title: String = ""
var _body: String = ""
var _confirm_text: String = "Confirm"
var _cancel_text: String = "Cancel"
var _destructive: bool = false
var _closing: bool = false
var _panel: PanelContainer


static func open(host: Node, title: String, body: String, confirm_text: String = "Confirm",
		cancel_text: String = "Cancel", destructive: bool = false) -> ConfirmModal:
	var modal: ConfirmModal = ConfirmModal.new()
	modal._title = title
	modal._body = body
	modal._confirm_text = confirm_text
	modal._cancel_text = cancel_text
	modal._destructive = destructive
	host.add_child(modal)
	return modal


static func is_any_open(tree: SceneTree) -> bool:
	return tree.get_node_count_in_group(GROUP) > 0


func _ready() -> void:
	add_to_group(GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(600, 0)
	center.add_child(_panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	_panel.add_child(box)

	var title_label: Label = Label.new()
	title_label.text = _title
	title_label.theme_type_variation = &"HeaderLabel"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title_label)

	var body_label: Label = Label.new()
	body_label.text = _body
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_label.custom_minimum_size = Vector2(540, 0)
	box.add_child(body_label)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)

	var cancel: Button = Button.new()
	cancel.text = _cancel_text
	cancel.theme_type_variation = &"GhostButton"
	cancel.custom_minimum_size = Vector2(220, UITheme.TOUCH_MIN)
	cancel.set_meta(&"sfx", &"back")
	cancel.pressed.connect(_cancel)
	row.add_child(cancel)

	var confirm: Button = Button.new()
	confirm.text = _confirm_text
	confirm.theme_type_variation = &"PrimaryButton" if _destructive else &""
	confirm.custom_minimum_size = Vector2(220, UITheme.TOUCH_MIN)
	confirm.pressed.connect(_confirm)
	row.add_child(confirm)

	EventBus.back_requested.connect(_cancel)

	_panel.modulate.a = 0.0
	dim.modulate.a = 0.0
	var tween: Tween = create_tween().set_parallel(true)
	var duration: float = SettingsManager.anim_time(0.15)
	tween.tween_property(_panel, "modulate:a", 1.0, duration)
	tween.tween_property(dim, "modulate:a", 1.0, duration)
	cancel.grab_focus.call_deferred()


func _confirm() -> void:
	if _closing:
		return
	_closing = true
	confirmed.emit()
	queue_free()


func _cancel() -> void:
	if _closing:
		return
	_closing = true
	cancelled.emit()
	queue_free()
