class_name DeckPicker
extends Control
## Full-screen overlay showing cards in a scrollable grid. Used to view the deck, pick a card
## to upgrade, remove, etc. Emits picked(entry_index) with the index into `entries`.
##   var picker := DeckPicker.open(self, "Remove a card", entries, true)
##   picker.picked.connect(func(i: int) -> void: ...)
## Each entry: {"card": CardData, "index": int (deck index, passed back via get_entry())}

signal picked(entry: Dictionary)
signal closed

var _title: String = ""
var _entries: Array[Dictionary] = []
var _can_cancel: bool = true
var _pickable: bool = true
var _done: bool = false


static func open(host: Node, title: String, entries: Array[Dictionary], can_cancel: bool = true,
		pickable: bool = true) -> DeckPicker:
	var picker: DeckPicker = DeckPicker.new()
	picker._title = title
	picker._entries = entries
	picker._can_cancel = can_cancel
	picker._pickable = pickable
	host.add_child(picker)
	return picker


## Builds entries for every card in the current run's deck.
static func entries_for_deck(only_indices: Array[int] = [], show_upgraded: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var run: RunState = RunManager.current_run
	if run == null:
		return out
	for i: int in run.deck.size():
		if not only_indices.is_empty() and not only_indices.has(i):
			continue
		var card: CardData = DataRegistry.get_card(run.deck[i])
		if card == null:
			continue
		if show_upgraded and card.upgraded_id != &"":
			var up: CardData = DataRegistry.get_card(card.upgraded_id)
			if up != null:
				card = up
		out.append({"card": card, "index": i})
	return out


func _ready() -> void:
	add_to_group(ConfirmModal.GROUP)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.NIGHT_DEEP, 0.96)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var safe: SafeAreaMargin = SafeAreaMargin.new()
	add_child(safe)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	safe.add_child(box)

	var header: HBoxContainer = HBoxContainer.new()
	box.add_child(header)
	var title: Label = Label.new()
	title.text = _title
	title.theme_type_variation = &"HeaderLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var count: Label = Label.new()
	count.text = "%d cards" % _entries.size()
	count.theme_type_variation = &"CaptionLabel"
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(count)
	if _can_cancel:
		var close: Button = Button.new()
		close.text = "Close" if not _pickable else "Cancel"
		close.theme_type_variation = &"GhostButton"
		close.custom_minimum_size = Vector2(170, UITheme.TOUCH_MIN)
		close.set_meta(&"sfx", &"back")
		close.pressed.connect(_cancel)
		header.add_child(close)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid: HFlowContainer = HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)

	for i: int in _entries.size():
		var view: CardView = CardView.new().setup(_entries[i]["card"])
		view.consume_input = false
		view.set_meta(&"entry", i)
		if _pickable:
			view.tapped.connect(_on_tapped)
		grid.add_child(view)

	EventBus.back_requested.connect(_on_back)


func _on_tapped(view: CardView) -> void:
	if _done:
		return
	_done = true
	picked.emit(_entries[int(view.get_meta(&"entry"))])
	queue_free()


func _on_back() -> void:
	if _can_cancel:
		_cancel()


func _cancel() -> void:
	if _done:
		return
	_done = true
	closed.emit()
	queue_free()
