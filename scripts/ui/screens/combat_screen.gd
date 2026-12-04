extends BaseScreen
## The fight. Presentation only: all rules live in CombatController.
## Cards can be played by dragging onto a target, or by tapping the card then a target.
## Untargeted cards: tap twice, or drag them up onto the battlefield.

const HAND_HEIGHT: float = 244.0
const SELECT_LIFT: float = 30.0
const BEAT: float = 0.32

var controller: CombatController
var run: RunState
var enemy: EnemyData

var _content: VBoxContainer
var _overlay: Control
var _hand_area: Control
var _lanes: Array[LaneView] = []
var _hero_panel: CombatantPanel
var _foe_panel: CombatantPanel
var _spark_label: Label
var _piles_label: Label
var _end_turn: Button
var _card_views: Array[CardView] = []
var _selected: CardView = null
var _dragged: CardView = null
var _busy: bool = false
var _result_shown: bool = false
var _reward_taken: bool = false
var _relic_taken: bool = false
var _victory_rng: RandomNumberGenerator
var _victory_gold: int = 0
var _result_root: Control = null


# ================================================================ build

func _build() -> void:
	run = RunManager.current_run
	enemy = DataRegistry.get_enemy(RunManager.pending_combat_id()) if run != null else null
	var bg: StitchedBackground = make_background()
	bg.show_moon = false
	if run == null or enemy == null:
		_build_missing()
		return

	var safe: SafeAreaMargin = make_safe_area(14)
	_content = VBoxContainer.new()
	_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_content.add_theme_constant_override("separation", 10)
	safe.add_child(_content)

	_build_top_row()
	_build_middle()

	_hand_area = Control.new()
	_hand_area.custom_minimum_size = Vector2(0, HAND_HEIGHT)
	_hand_area.mouse_filter = Control.MOUSE_FILTER_PASS
	_hand_area.resized.connect(func() -> void: _layout_hand(false))
	_content.add_child(_hand_area)

	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)

	var character: CharacterData = run.get_character()
	_hero_panel.title = character.display_name.get_slice(" ", 0)
	_hero_panel.accent = character.accent_color
	_foe_panel.title = enemy.display_name
	_foe_panel.accent = enemy.accent_color

	controller = CombatController.new()
	controller.setup(enemy, DataRegistry.cards_from_ids(run.deck), run.current_hp, run.max_hp,
		character.mechanic, run.run_seed + run.floor_index * 7919 + 17, RunManager.get_relics())
	_refresh_all()
	_open_combat()


func _open_combat() -> void:
	_busy = true
	await get_tree().process_frame
	await _present(controller.start_combat())
	controller.start_player_turn()
	_busy = false
	_refresh_all()
	_check_end()


func _build_top_row() -> void:
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_PASS
	top.custom_minimum_size = Vector2(0, 86)
	top.add_theme_constant_override("separation", 14)
	_content.add_child(top)

	var menu: Button = make_button("Menu", &"GhostButton", _confirm_leave, 130)
	menu.set_meta(&"sfx", &"back")
	menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(menu)

	var left_fill: Control = Control.new()
	left_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(left_fill)

	_foe_panel = CombatantPanel.new()
	_foe_panel.custom_minimum_size = Vector2(600, 86)
	_foe_panel.pressed.connect(func(_p: CombatantPanel) -> void: _on_target_tapped({"kind": "foe", "lane": -1}))
	top.add_child(_foe_panel)

	var right_fill: Control = Control.new()
	right_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(right_fill)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(130, 0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)


func _build_middle() -> void:
	var middle: HBoxContainer = HBoxContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_PASS
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 14)
	_content.add_child(middle)

	_hero_panel = CombatantPanel.new()
	_hero_panel.vertical = true
	_hero_panel.custom_minimum_size = Vector2(180, 0)
	_hero_panel.pressed.connect(func(_p: CombatantPanel) -> void: _on_target_tapped({"kind": "hero", "lane": -1}))
	middle.add_child(_hero_panel)

	var lanes_box: HBoxContainer = HBoxContainer.new()
	lanes_box.mouse_filter = Control.MOUSE_FILTER_PASS
	lanes_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lanes_box.add_theme_constant_override("separation", 12)
	middle.add_child(lanes_box)
	for i: int in CombatController.LANE_COUNT:
		var lane_view: LaneView = LaneView.new()
		lane_view.lane = i
		lane_view.slot_pressed.connect(_on_slot_pressed)
		lanes_box.add_child(lane_view)
		_lanes.append(lane_view)

	var side: VBoxContainer = VBoxContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_PASS
	side.custom_minimum_size = Vector2(180, 0)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 14)
	middle.add_child(side)

	_spark_label = make_label("", &"HeaderLabel")
	_spark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(_spark_label)
	var spark_caption: Label = make_label("Spark", &"CaptionLabel")
	spark_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(spark_caption)

	_end_turn = make_button("End Turn", &"PrimaryButton", _on_end_turn)
	side.add_child(_end_turn)

	_piles_label = make_label("", &"CaptionLabel", true)
	_piles_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(_piles_label)


func _build_missing() -> void:
	var safe: SafeAreaMargin = make_safe_area()
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	safe.add_child(box)
	var label: Label = make_label("There is no fight to resume.", &"HeaderLabel")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	box.add_child(make_button("Back", &"PrimaryButton", _go_menu))


# ================================================================ refresh

func _refresh_all() -> void:
	var s: CombatState = controller.state
	for i: int in _lanes.size():
		var lane: LaneState = s.lanes[i]
		var view: LaneView = _lanes[i]
		var structure_text: String = ""
		if lane.structure != null:
			structure_text = lane.structure.display_name
			if s.mechanic == CharacterData.Mechanic.KINDLE:
				structure_text += " (%d Lumen)" % lane.lumen
		view.set_terrain(lane.terrain, structure_text)
		var preview: Dictionary = controller.incoming_preview(i)
		view.enemy_slot.show_unit(lane.enemy, controller.effective_attack(lane.enemy, i))
		view.ally_slot.show_unit(lane.ally, controller.effective_attack(lane.ally, i),
			int(preview["amount"]), bool(preview["to_hero"]))
	_hero_panel.set_values(s.hero_hp, s.hero_max_hp, s.hero_stitch)
	_foe_panel.set_values(s.foe_hp, s.foe_max_hp, s.foe_stitch,
		controller.intent_text() if not controller.is_over() else "")
	_spark_label.text = "%d / %d" % [s.spark, s.max_spark]
	_piles_label.text = "Draw %d  ·  Discard %d" % [s.deck.draw_pile.size(), s.deck.discard.size()]
	if s.mechanic == CharacterData.Mechanic.INK:
		_piles_label.text = "Ink %d / %d\n" % [s.ink, CombatController.MAX_INK] + _piles_label.text
	_end_turn.disabled = _busy or controller.is_over()
	_sync_hand()
	_refresh_targets()


## Reconciles card views with the hand, reusing views so cards don't all re-animate.
func _sync_hand() -> void:
	var hand: Array[CardData] = controller.state.deck.hand
	var unused: Array[CardView] = []
	unused.append_array(_card_views)
	var next_views: Array[CardView] = []
	for card: CardData in hand:
		var found: CardView = null
		for view: CardView in unused:
			if view.card == card:
				found = view
				break
		if found != null:
			unused.erase(found)
		else:
			found = CardView.new().setup(card)
			found.tapped.connect(_on_card_tapped)
			found.drag_started.connect(_on_card_drag_started)
			found.drag_moved.connect(_on_card_drag_moved)
			found.drag_released.connect(_on_card_drag_released)
			_hand_area.add_child(found)
			found.position = Vector2(_hand_area.size.x + 40.0, 20.0)  # slides in from the right
		next_views.append(found)
	for view: CardView in unused:
		if view == _selected:
			_selected = null
		view.queue_free()
	_card_views = next_views
	for view: CardView in _card_views:
		view.playable = controller.can_play(_card_views.find(view)) and not _busy
		view.selected = view == _selected
	_layout_hand(true)


func _layout_hand(animate: bool) -> void:
	var count: int = _card_views.size()
	if count == 0 or _hand_area == null:
		return
	var width: float = _hand_area.size.x
	var card_w: float = CardView.CARD_SIZE.x
	var spacing: float = card_w + 12.0
	if count > 1:
		spacing = minf(spacing, (width - card_w) / float(count - 1))
	var total: float = card_w + spacing * float(count - 1)
	var start_x: float = (width - total) * 0.5
	for i: int in count:
		var view: CardView = _card_views[i]
		if view.dragging:
			continue
		var target: Vector2 = Vector2(start_x + spacing * float(i), 6.0)
		var target_scale: Vector2 = Vector2.ONE
		view.z_index = i
		if view == _selected:
			target.y -= SELECT_LIFT
			target_scale = Vector2.ONE * 1.12
			view.z_index = 30
		if animate and not SettingsManager.reduce_motion():
			var tween: Tween = view.create_tween().set_parallel(true)
			tween.tween_property(view, "position", target, SettingsManager.anim_time(0.18)) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_property(view, "scale", target_scale, SettingsManager.anim_time(0.12))
		else:
			view.position = target
			view.scale = target_scale


func _refresh_targets() -> void:
	var active: CardView = _dragged if _dragged != null else _selected
	var card: CardData = active.card if active != null else null
	for view: LaneView in _lanes:
		var lane_target: bool = card != null and card.target == CardData.TargetRule.ANY_LANE \
			and controller.is_valid_target(card, {"kind": "lane", "lane": view.lane})
		view.set_highlight(lane_target)
		view.enemy_slot.set_targetable(card != null and controller.is_valid_target(card, view.enemy_slot.get_target()))
		view.ally_slot.set_targetable(card != null and controller.is_valid_target(card, view.ally_slot.get_target()))
	_hero_panel.set_targetable(card != null and controller.is_valid_target(card, {"kind": "hero", "lane": -1}))
	_foe_panel.set_targetable(card != null and controller.is_valid_target(card, {"kind": "foe", "lane": -1}))


# ================================================================ input: tap

func _on_card_tapped(view: CardView) -> void:
	if _busy or controller.is_over():
		return
	if view == _selected:
		if view.card.target == CardData.TargetRule.NONE:
			_play(view, {"kind": "none", "lane": -1})
		else:
			_deselect()
		return
	if not controller.can_play(_card_views.find(view)):
		AudioManager.play_ui(&"error")
		_nudge(view)
		return
	_selected = view
	AudioManager.play_ui(&"select")
	Haptics.light()
	for v: CardView in _card_views:
		v.selected = v == _selected
	_layout_hand(true)
	_refresh_targets()


func _on_slot_pressed(slot: SlotView) -> void:
	if _selected == null:
		return
	var card: CardData = _selected.card
	var target: Dictionary = slot.get_target()
	if card.target == CardData.TargetRule.ANY_LANE:
		target = {"kind": "lane", "lane": slot.lane}
	elif card.target == CardData.TargetRule.NONE:
		target = {"kind": "none", "lane": -1}
	_on_target_tapped(target)


func _on_target_tapped(target: Dictionary) -> void:
	if _selected == null or _busy:
		return
	if controller.is_valid_target(_selected.card, target):
		_play(_selected, target)
	else:
		AudioManager.play_ui(&"error")


func _gui_input(event: InputEvent) -> void:
	# Tapping empty space cancels a selection.
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _selected != null:
		_deselect()


func _deselect() -> void:
	_selected = null
	for v: CardView in _card_views:
		v.selected = false
	_layout_hand(true)
	_refresh_targets()


# ================================================================ input: drag

func _on_card_drag_started(view: CardView) -> void:
	if _busy or controller.is_over() or not controller.can_play(_card_views.find(view)):
		view.reset_input()
		if not _busy:
			AudioManager.play_ui(&"error")
		return
	_dragged = view
	_selected = null
	view.z_index = 50
	view.scale = Vector2.ONE * 1.05
	for v: CardView in _card_views:
		v.selected = false
	_refresh_targets()


func _on_card_drag_moved(view: CardView, global_pos: Vector2) -> void:
	if view != _dragged:
		return
	view.global_position = global_pos - view.grab_offset


func _on_card_drag_released(view: CardView, global_pos: Vector2) -> void:
	if view != _dragged:
		return
	_dragged = null
	var target: Dictionary = _target_at(view.card, global_pos)
	if not target.is_empty() and controller.is_valid_target(view.card, target):
		_play(view, target)
	else:
		_layout_hand(true)
		_refresh_targets()


## Finds the target under a drop point for this card, or {} if none.
func _target_at(card: CardData, global_pos: Vector2) -> Dictionary:
	if card.target == CardData.TargetRule.NONE:
		return {"kind": "none", "lane": -1} if global_pos.y < _hand_area.global_position.y else {}
	if _hero_panel.get_global_rect().has_point(global_pos):
		return {"kind": "hero", "lane": -1}
	if _foe_panel.get_global_rect().has_point(global_pos):
		return {"kind": "foe", "lane": -1}
	for lane_view: LaneView in _lanes:
		if not lane_view.get_global_rect().has_point(global_pos):
			continue
		if card.target == CardData.TargetRule.ANY_LANE:
			return {"kind": "lane", "lane": lane_view.lane}
		if lane_view.enemy_slot.get_global_rect().has_point(global_pos):
			return lane_view.enemy_slot.get_target()
		if lane_view.ally_slot.get_global_rect().has_point(global_pos):
			return lane_view.ally_slot.get_target()
	return {}


# ================================================================ actions

func _play(view: CardView, target: Dictionary) -> void:
	var index: int = _card_views.find(view)
	var events: Array[Dictionary] = controller.play_card(index, target)
	if events.is_empty():
		AudioManager.play_ui(&"error")
		_layout_hand(true)
		return
	_selected = null
	_busy = true
	AudioManager.play_ui(&"confirm")
	Haptics.light()
	await _present(events, 0.15)
	_busy = false
	_refresh_all()
	_check_end()


func _on_end_turn() -> void:
	if _busy or controller.is_over():
		return
	_busy = true
	_selected = null
	_refresh_all()
	await _present(controller.end_player_turn(), 0.0)
	for i: int in CombatController.LANE_COUNT:
		await _present(controller.clash_lane(i))
	if not controller.is_over():
		await _present(controller.begin_enemy_phase(), 0.0)
		for i: int in CombatController.LANE_COUNT:
			await _present(controller.minion_strike(i))
		await _present(controller.foe_action())
		await _present(controller.end_of_round())
		await _present(controller.start_player_turn(), 0.0)
	_busy = false
	_refresh_all()
	_check_end()


## Shows the results of one step: refresh the board, pop numbers, flash, sound, then pause.
func _present(events: Array[Dictionary], beat: float = BEAT) -> void:
	if events.is_empty() or not is_inside_tree():
		return
	_refresh_all()
	for event: Dictionary in events:
		_show_event(event)
	if beat > 0.0:
		await get_tree().create_timer(SettingsManager.anim_time(beat)).timeout


func _show_event(event: Dictionary) -> void:
	var type: String = str(event.get("type", ""))
	var side: String = str(event.get("side", ""))
	var lane: int = int(event.get("lane", -1))
	var amount: int = int(event.get("amount", 0))
	var at: Vector2 = _anchor(side, lane)
	match type:
		"damage":
			var blocked: int = int(event.get("blocked", 0))
			if amount > 0:
				FloatingText.spawn(_overlay, at, "-%d" % amount, Palette.THREAD_RED, 34)
			elif blocked > 0:
				FloatingText.spawn(_overlay, at, "Blocked", Palette.FROST, 24)
			_flash(side, lane)
			if side == "hero" and amount > 0:
				_shake(minf(14.0, 4.0 + amount))
				Haptics.medium()
		"heal":
			if amount > 0:
				FloatingText.spawn(_overlay, at, "+%d" % amount, Palette.MEADOW.lightened(0.2))
		"stitch":
			FloatingText.spawn(_overlay, at, "+%d Stitch" % amount, Palette.FROST, 24)
		"buff":
			FloatingText.spawn(_overlay, at, "+%d Attack" % amount, Palette.GOLD, 24)
		"rooted":
			FloatingText.spawn(_overlay, at, "Rooted +1/+1", Palette.MEADOW.lightened(0.3), 22)
		"summon":
			AudioManager.play_ui(&"select")
		"strike", "foe_strike":
			AudioManager.play_ui(&"tap")
		"death":
			FloatingText.spawn(_overlay, at, "%s unravels" % str(event.get("name", "")), Palette.PARCHMENT, 20)
			AudioManager.play_ui(&"back")
		"relic":
			FloatingText.spawn(_overlay, at + Vector2(0, -40), str(event.get("name", "")), Palette.GOLD, 24)
		"structure_placed":
			FloatingText.spawn(_overlay, _anchor("lane", lane), str(event.get("name", "")), Palette.GOLD, 22)
		"create":
			FloatingText.spawn(_overlay, at, "+%d %s" % [amount, str(event.get("name", ""))], Palette.PARCHMENT, 22)
		"ink":
			if amount != 0:
				FloatingText.spawn(_overlay, at + Vector2(0, 30), "%+d Ink" % amount, Palette.BOG.lightened(0.35), 22)
		"lumen":
			FloatingText.spawn(_overlay, _anchor("lane", lane), "Lumen %d" % amount, Palette.GOLD, 20)
		"spark":
			FloatingText.spawn(_overlay, at, "+%d Spark" % amount, Palette.GOLD, 24)
		"terrain":
			FloatingText.spawn(_overlay, _anchor("lane", lane), Terrain.display_name(amount),
				Terrain.color(amount).lightened(0.3), 26)


func _anchor(side: String, lane: int) -> Vector2:
	var node: Control = null
	if side == "hero":
		node = _hero_panel
	elif side == "foe":
		node = _foe_panel
	elif lane >= 0 and lane < _lanes.size():
		if side == "ally":
			node = _lanes[lane].ally_slot
		elif side == "enemy":
			node = _lanes[lane].enemy_slot
		else:
			node = _lanes[lane]
	if node == null:
		return size * 0.5
	return node.get_global_rect().get_center() - _overlay.global_position


func _flash(side: String, lane: int) -> void:
	if side == "hero":
		_hero_panel.flash()
	elif side == "foe":
		_foe_panel.flash()
	elif lane >= 0 and lane < _lanes.size():
		if side == "ally":
			_lanes[lane].ally_slot.flash()
		elif side == "enemy":
			_lanes[lane].enemy_slot.flash()


func _shake(strength: float) -> void:
	var amount: float = strength * SettingsManager.get_float("screen_shake")
	if amount <= 0.5 or SettingsManager.reduce_motion():
		return
	var base: Vector2 = _content.position
	var tween: Tween = create_tween()
	for i: int in 5:
		var offset: Vector2 = Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
		tween.tween_property(_content, "position", base + offset, 0.035)
	tween.tween_property(_content, "position", base, 0.05)


func _nudge(view: CardView) -> void:
	if SettingsManager.reduce_motion():
		return
	var tween: Tween = view.create_tween()
	tween.tween_property(view, "rotation", 0.06, 0.05)
	tween.tween_property(view, "rotation", -0.06, 0.08)
	tween.tween_property(view, "rotation", 0.0, 0.05)


# ================================================================ end of combat

func _check_end() -> void:
	if not controller.is_over() or _result_shown:
		return
	_result_shown = true
	_end_turn.disabled = true
	if controller.state.outcome == CombatState.Outcome.VICTORY:
		_show_victory()
	else:
		_show_defeat()


func _show_victory() -> void:
	_victory_rng = RandomNumberGenerator.new()
	_victory_rng.seed = run.run_seed + run.floor_index * 104729 + 3
	_victory_gold = _victory_rng.randi_range(enemy.gold_min, maxi(enemy.gold_min, enemy.gold_max))
	var node_type: int = RunManager.current_node_type()
	Haptics.heavy()
	if node_type == QuiltMap.NodeType.BOSS:
		RunManager.complete_combat(controller.state.hero_hp, _victory_gold)
		RunManager.end_run(true)
		GameManager.goto(&"run_end")
		return
	RunManager.complete_combat(controller.state.hero_hp, _victory_gold)
	var intro: String = "%s is unstitched. +%d Buttons." % [enemy.display_name, _victory_gold]
	if node_type == QuiltMap.NodeType.ELITE:
		var choices: Array[RelicData] = RunManager.relic_choices(_victory_rng, 2)
		if not choices.is_empty():
			_show_relic_step(intro, choices)
			return
	_show_card_step(intro)


func _show_relic_step(intro: String, choices: Array[RelicData]) -> void:
	var box: VBoxContainer = _result_panel("Victory!", intro + "\nA relic glints in the seams. Choose one.")
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	for relic: RelicData in choices:
		var button: Button = make_button("%s\n%s" % [relic.display_name, relic.description], &"",
			_on_relic_chosen.bind(relic.id), 320)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 150
		row.add_child(button)


func _on_relic_chosen(relic_id: StringName) -> void:
	if _relic_taken:
		return
	_relic_taken = true
	RunManager.obtain_relic(relic_id)
	_show_card_step("Relic gained.")


func _show_card_step(intro: String) -> void:
	var box: VBoxContainer = _result_panel("Victory!",
		intro + " Add a card to your deck, or upgrade one you already have.")
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	for card: CardData in _pick_rewards(_victory_rng, 3):
		var view: CardView = CardView.new().setup(card)
		view.tapped.connect(_on_reward_chosen)
		row.add_child(view)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	box.add_child(buttons)
	if not RunManager.upgradable_indices().is_empty():
		buttons.add_child(make_button("Upgrade a card instead", &"", _show_upgrade_step, 320))
	buttons.add_child(make_button("Skip", &"GhostButton", _on_reward_skipped, 200))


func _show_upgrade_step() -> void:
	var box: VBoxContainer = _result_panel("Upgrade a card", "Tap a card to see it upgraded for good.")
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid: HFlowContainer = HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	var seen: Dictionary = {}
	for index: int in RunManager.upgradable_indices():
		var card_id: StringName = run.deck[index]
		if seen.has(card_id):
			continue
		seen[card_id] = true
		var upgraded: CardData = DataRegistry.get_card(DataRegistry.get_card(card_id).upgraded_id)
		var view: CardView = CardView.new().setup(upgraded)
		view.consume_input = false
		view.set_meta(&"deck_index", index)
		view.tapped.connect(_on_upgrade_chosen)
		grid.add_child(view)
	var back: Button = make_button("Back", &"GhostButton", _show_card_step.bind("Changed your mind?"), 200)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(back)


func _on_upgrade_chosen(view: CardView) -> void:
	if _reward_taken:
		return
	_reward_taken = true
	RunManager.upgrade_card(int(view.get_meta(&"deck_index")))
	GameManager.goto(&"map")


func _show_defeat() -> void:
	RunManager.end_run(false)
	Haptics.heavy()
	await get_tree().create_timer(SettingsManager.anim_time(0.8)).timeout
	GameManager.goto(&"run_end")


func _on_reward_chosen(view: CardView) -> void:
	if _reward_taken:
		return
	_reward_taken = true
	RunManager.add_card_to_deck(view.card.id)
	GameManager.goto(&"map")


func _on_reward_skipped() -> void:
	if _reward_taken:
		return
	_reward_taken = true
	GameManager.goto(&"map")


func _go_menu() -> void:
	GameManager.goto(&"main_menu")


func _pick_rewards(rng: RandomNumberGenerator, count: int) -> Array[CardData]:
	var pool: Array[CardData] = DataRegistry.reward_pool(run.character_id)
	var picks: Array[CardData] = []
	while picks.size() < count and not pool.is_empty():
		var index: int = rng.randi_range(0, pool.size() - 1)
		picks.append(pool[index])
		pool.remove_at(index)
	return picks


func _result_panel(title: String, body: String) -> VBoxContainer:
	if _result_root != null:
		_result_root.queue_free()
	var dim: ColorRect = ColorRect.new()
	_result_root = dim
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 0)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var title_label: Label = make_label(title, &"HeaderLabel")
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title_label)
	var body_label: Label = make_label(body, &"", true)
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body_label)
	return box


# ================================================================ leaving

func _confirm_leave() -> void:
	if _result_shown or _busy:
		return
	var modal: ConfirmModal = ConfirmModal.open(self, "Leave this fight?",
		"You'll return to the map. The fight restarts from the beginning when you resume it.",
		"Leave", "Stay")
	modal.confirmed.connect(func() -> void: GameManager.goto(&"map"))


func _go_back() -> void:
	if controller == null:
		GameManager.goto(&"main_menu")
		return
	if _selected != null:
		_deselect()
		return
	_confirm_leave()
