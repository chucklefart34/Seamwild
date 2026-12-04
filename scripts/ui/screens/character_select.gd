extends BaseScreen
## Choose a Wanderer. Locked characters are visible with their unlock hint.

var _selected: CharacterData
var _cards: Array[CharacterCardView] = []
var _detail_name: Label
var _detail_body: Label
var _begin: Button


func _build() -> void:
	var bg: StitchedBackground = make_background()
	bg.show_moon = false
	var safe: SafeAreaMargin = make_safe_area()

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	safe.add_child(root)

	# Header
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	root.add_child(header)
	var back: Button = make_button("‹ Back", &"GhostButton", _go_back, 160)
	back.set_meta(&"sfx", &"back")
	header.add_child(back)
	var title: Label = make_label("Choose your Wanderer", &"HeaderLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)

	# Character tiles
	var tiles: HBoxContainer = HBoxContainer.new()
	tiles.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tiles.add_theme_constant_override("separation", 20)
	root.add_child(tiles)

	var animated: Array[Control] = []
	for character: CharacterData in DataRegistry.characters():
		var card: CharacterCardView = CharacterCardView.new()
		card.setup(character, SaveManager.is_character_unlocked(character))
		card.tapped.connect(_on_card_tapped)
		tiles.add_child(card)
		_cards.append(card)
		animated.append(card)

	# Details + begin
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 20)
	root.add_child(bottom)

	var details: PanelContainer = PanelContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(details)
	var detail_box: VBoxContainer = VBoxContainer.new()
	detail_box.add_theme_constant_override("separation", 4)
	details.add_child(detail_box)
	_detail_name = make_label("", &"")
	detail_box.add_child(_detail_name)
	_detail_body = make_label("", &"CaptionLabel", true)
	detail_box.add_child(_detail_body)

	_begin = make_button("Begin Journey", &"PrimaryButton", _on_begin, 300)
	_begin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(_begin)

	if _cards.is_empty():
		_detail_name.text = "No Wanderers found"
		_detail_body.text = "Add CharacterData resources to res://data/characters/."
		_begin.disabled = true
	else:
		_select(_cards[0].character)
	stagger_in(animated, 0.07)


func _on_card_tapped(character: CharacterData) -> void:
	if character == _selected:
		return
	AudioManager.play_ui(&"select")
	Haptics.light()
	_select(character)


func _select(character: CharacterData) -> void:
	_selected = character
	for card: CharacterCardView in _cards:
		card.set_selected(card.character == character)
	var unlocked: bool = SaveManager.is_character_unlocked(character)
	if unlocked:
		_detail_name.text = "%s — %s" % [character.display_name, character.playstyle]
		var relic: RelicData = DataRegistry.get_relic(character.starting_relic_id)
		var relic_name: String = relic.display_name if relic else character.starting_relic_name
		var relic_text: String = relic.description if relic else character.starting_relic_text
		_detail_body.text = "%s: %s\nStarting relic — %s: %s" % [character.mechanic_name,
			character.mechanic_text, relic_name, relic_text]
		_begin.text = "Begin Journey"
		_begin.disabled = false
	else:
		_detail_name.text = "Locked Wanderer"
		_detail_body.text = character.unlock_hint
		_begin.text = "Locked"
		_begin.disabled = true


func _on_begin() -> void:
	if _selected == null or not SaveManager.is_character_unlocked(_selected):
		AudioManager.play_ui(&"error")
		return
	RunManager.start_new_run(_selected)
	GameManager.goto(&"run_overview")


func _go_back() -> void:
	GameManager.goto(&"main_menu")
