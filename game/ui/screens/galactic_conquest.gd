extends ScreenBase

const GALAXY := preload("res://engine/conquest_galaxy.gd")
const MAP_VIEW := preload("res://ui/kit/conquest_map.gd")
const FACTORY_CARD := preload("res://ui/kit/conquest_factory_card.gd")
const PLANET_VIEW := preload("res://ui/kit/conquest_planet_view.gd")

var _faction := 0
var _map_size := 8
var _starter := ""
var _starter_aspect := ""
var _base_icons: HBoxContainer
var _fleet_index := 0
var _selected := ""
var _root := VBoxContainer.new()
var _setup: VBoxContainer
var _faction_buttons: Array[Button] = []
var _map_buttons: Array[Button] = []
var _leader_name: Label
var _leader_choices: VBoxContainer
var _starter_tiles := {}
var _shown_variants: Array = []
var _fleet_picker: OptionButton
var _scout: Button
var _status: Label
var _treasury: HBoxContainer
var _notice_busy := false
var _world_info: Label
var _report: Label
var _production: Button
var _battle: Button
var _fleet_deck: Button
var _map: Control
var _toolbar: HBoxContainer
var _command_panel: PanelContainer
var _command_scroll: ScrollContainer
var _commands: VBoxContainer
var _command_grid: GridContainer
var _overlay_layout_queued := false
var _planet_view: Control
var _attack_alert: ModalPanel
var _menu: ModalPanel
var _trade_rendezvous := Vector2i(-1, -1)


func build() -> void:
	_faction = maxi(0, Appearance.conquest_faction)
	set_header("Galactic Conquest", "")
	_account_credit.hide()
	var menu := SabaccButton.make("Menu", SabaccButton.Style.GHOST)
	menu.pressed.connect(_show_menu)
	header.add_child(menu)
	bg.set_location("space")
	Conquest.restore()
	_root.add_theme_constant_override("separation", 9)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_root)
	Conquest.changed.connect(_refresh)
	Progression.changed.connect(func():
		if is_instance_valid(_setup):
			_update_setup())
	if Conquest.run:
		_show_galaxy()
	else:
		_show_setup()


func request_screen_back() -> bool:
	if Conquest.run and not Conquest.run.incoming_attack().is_empty():
		return true
	_show_menu()
	return true


func _leave_conquest() -> void:
	if Conquest.run:
		Conquest.persist()
	Router.go("play", {"selected": 2})


func _show_menu() -> void:
	if is_instance_valid(_menu):
		return
	var modal := _conquest_modal(460)
	_menu = modal
	modal.add_to_group("conquest_pause")
	modal.text("Galactic Conquest", 28)
	var actions := [
		["Save / Load", _show_saves],
		["Options", func():
			if Conquest.run:
				Conquest.persist()
			Router.go("settings", {"return_to": "conquest"})],
		["New game", _confirm_new if Conquest.run else _show_setup],
		["Concede conquest", _confirm_concede],
		["Return to game modes", _leave_conquest],
	]
	for entry in actions:
		var button := _button(modal.box, entry[0], func():
			modal.close()
			entry[1].call())
		button.disabled = entry[0] == "Concede conquest" and (not Conquest.run or Conquest.run.state["status"] != "active")
	modal.add_action(SabaccButton.make("Close", SabaccButton.Style.GHOST)).pressed.connect(modal.close)


func _confirm_concede() -> void:
	var modal := _conquest_modal(470)
	modal.add_to_group("conquest_pause")
	modal.text("Concede this conquest?", 26)
	modal.text("This ends the current campaign. Named save slots remain available.", 19)
	var concede := SabaccButton.make("Concede conquest", SabaccButton.Style.EMPIRE)
	modal.add_action(concede).pressed.connect(func():
		if Conquest.run and Conquest.run.concede():
			Conquest.persist()
		modal.close())
	modal.add_action(SabaccButton.make("Cancel", SabaccButton.Style.GHOST)).pressed.connect(modal.close)


func relayout(in_portrait: bool, rect: Rect2) -> void:
	_root.position = Vector2.ZERO
	_root.size = rect.size
	if is_instance_valid(_map) or is_instance_valid(_setup):
		var top_padding := header.position.y - safe_rect().position.y
		header.position.y -= top_padding
		body.position.y -= top_padding
		body.size.y += top_padding
		_root.size = body.size
	if is_instance_valid(_map):
		_command_grid.columns = 2 if in_portrait else 1
		_queue_overlay_layout()
	if _setup:
		_setup.custom_minimum_size.x = minf(590, rect.size.x)
	if is_instance_valid(_planet_view):
		_planet_view.safe_area = safe_rect()
		_planet_view._layout()


func _queue_overlay_layout() -> void:
	if not _overlay_layout_queued:
		_overlay_layout_queued = true
		_layout_overlays.call_deferred()


func _layout_overlays() -> void:
	_overlay_layout_queued = false
	if not is_instance_valid(_map) or not is_instance_valid(_command_panel):
		return
	var toolbar_bottom := _toolbar.get_rect().end.y
	var available := maxf(1.0, body.size.y - toolbar_bottom - 12.0)
	var panel_width := body.size.x if portrait else clampf(body.size.x * 0.30, 310.0, 360.0)
	var panel_decoration := _command_panel.get_theme_stylebox("panel").get_minimum_size().y
	var panel_height := minf(_commands.get_combined_minimum_size().y + panel_decoration, available * (0.48 if portrait else 1.0))
	_command_panel.size = Vector2(panel_width, panel_height)
	_command_panel.position = Vector2(0.0, body.size.y - _command_panel.size.y) if portrait else Vector2(body.size.x - panel_width, toolbar_bottom + 12.0)
	var focus_start := body.position + Vector2(12.0, toolbar_bottom + 12.0)
	var focus_end := body.position + Vector2(body.size.x - 12.0, _command_panel.position.y - 16.0) if portrait \
		else body.position + Vector2(_command_panel.position.x - 16.0, body.size.y - 12.0)
	_map.set_camera_region(Rect2(focus_start, (focus_end - focus_start).max(Vector2.ONE)))


func _clear() -> void:
	_trade_rendezvous = Vector2i(-1, -1)
	_close_planet()
	if is_instance_valid(_treasury):
		header.remove_child(_treasury)
		_treasury.queue_free()
		_treasury = null
	for overlay in [_map, _command_panel]:
		if is_instance_valid(overlay):
			overlay.get_parent().remove_child(overlay)
			overlay.queue_free()
	for node in _root.get_children():
		_root.remove_child(node)
		node.queue_free()
	_map = null
	_command_panel = null
	_toolbar = null
	_setup = null
	_status = null
	_shown_variants.clear()
	_starter_tiles.clear()


func _show_setup() -> void:
	_clear()
	_set_faction_theme(_faction)
	_faction_buttons.clear()
	_map_buttons.clear()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_setup = VBoxContainer.new()
	_setup.add_to_group("conquest_pause")
	_setup.add_theme_constant_override("separation", 16)
	center.add_child(_setup)
	_setup.add_child(UIKit.title("Choose your faction", 31, Sabacc.C_TEXT))
	_treasury = UIKit.conquest_treasury(_faction, 120)
	_treasury.name = "ConquestTreasury"
	header.add_child(_treasury)
	var choices := HBoxContainer.new()
	_setup.add_child(choices)
	for i in GALAXY.PLAYER_FACTIONS:
		var side: Dictionary = GALAXY.FACTIONS[i]
		var button := SabaccButton.make(side["name"], SabaccButton.Style.PRIMARY)
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func():
			if _faction != i:
				_starter = ""
			_faction = i
			_update_setup())
		choices.add_child(button)
		_faction_buttons.append(button)
	_leader_name = UIKit.label("", 21, Sabacc.C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_setup.add_child(_leader_name)
	_leader_choices = VBoxContainer.new()
	_leader_choices.add_theme_constant_override("separation", 5)
	_setup.add_child(_leader_choices)
	_setup.add_child(UIKit.title("Fleet base aspect", 22, Sabacc.C_TEXT))
	_base_icons = _aspect_picker(func(aspect):
		_starter_aspect = aspect
		_update_setup())
	_setup.add_child(_base_icons)
	_setup.add_child(UIKit.title("Galaxy size", 24, Sabacc.C_TEXT))
	var sizes := HBoxContainer.new()
	_setup.add_child(sizes)
	for count in ConquestRun.SIZES:
		var button := SabaccButton.make("%d planets" % count, SabaccButton.Style.GHOST)
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func():
			_map_size = count
			_update_setup())
		sizes.add_child(button)
		_map_buttons.append(button)
	var launch := SabaccButton.make("Start conquest", SabaccButton.Style.GOLD, "play", true)
	launch.pressed.connect(func():
		if _starter_aspect.is_empty():
			_show_commander_aspect(_starter, "Start conquest", _start_aspect_conquest)
		else:
			_start_aspect_conquest(_starter_aspect))
	_setup.add_child(launch)
	if Conquest.run:
		var resume := SabaccButton.make("Return to saved galaxy", SabaccButton.Style.GHOST)
		resume.pressed.connect(_show_galaxy)
		_setup.add_child(resume)
	_update_setup()
	_on_resize()


func _start_aspect_conquest(aspect: String) -> void:
	Conquest.start(_faction, _map_size, _starter, aspect)
	_fleet_index = 0
	_selected = ""
	_show_galaxy()


func _set_faction_theme(faction: int) -> void:
	Appearance.set_conquest_faction(faction)
	theme = UIKit.build_theme()
	var color := Appearance.color_at()
	title_label.add_theme_color_override("font_color", color)
	var subtitle := title_label.get_parent().get_child(1) as Label
	subtitle.add_theme_color_override("font_color", Color(color, 0.58))


func _update_setup() -> void:
	_set_faction_theme(_faction)
	_leader_name.add_theme_color_override("font_color", Appearance.color_at())
	var emblem := _treasury.get_child(0) as TextureRect
	emblem.texture = load("res://assets/conquest/icons/%s.png" % GALAXY.FACTION_ICONS[_faction])
	emblem.modulate = GALAXY.FACTIONS[_faction]["color"]
	_treasury.get_node("Amount").add_theme_color_override("font_color", emblem.modulate)
	for index in _faction_buttons.size():
		_faction_buttons[index].set_pressed_no_signal(index == _faction)
	for index in _map_buttons.size():
		_map_buttons[index].set_pressed_no_signal(ConquestRun.SIZES[index] == _map_size)
	var side: Dictionary = GALAXY.FACTIONS[_faction]
	var variants := Conquest.starter_commanders(_faction)
	if not _starter in variants:
		_starter = side["leader"]
	_leader_name.text = "Homeworld · %s" % GALAXY.display_name(side["home"])
	if _shown_variants != variants:
		_show_starter_variants(variants)
	var aspect := ConquestRun.default_base_aspect(CardDB.card(_starter).get("aspects", []), _starter_aspect)
	_select_aspect_icon(_base_icons, aspect)
	for id in _starter_tiles:
		var tile = _starter_tiles[id]
		tile.base_aspect = aspect if id == _starter else ""
		tile.set_selected(id == _starter)
		tile.queue_redraw()


func _aspect_picker(selected: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	for aspect in AspectIcon.ORDER:
		var icon := AspectIcon.make(aspect, 54.0, true)
		icon.dim_when_off = false
		if selected.is_valid():
			icon.pressed.connect(selected)
		row.add_child(icon)
	return row


func _select_aspect_icon(row: HBoxContainer, selected: String) -> void:
	for icon in row.get_children():
		icon.on = icon.aspect == selected


func _display_card(id: String, leader := false, copies := 0) -> Button:
	var tile := FACTORY_CARD.new()
	tile.card = CardDB.card(id)
	tile.show_variant = leader
	tile.show_subtitle = copies > 0
	tile.show_cost = not leader
	tile.copies = copies
	if leader:
		tile.card_extent = Vector2(248, 116)
	tile.pressed.connect(func():
		if not tile.hold_fired:
			InspectOverlay.open(self, id, tile.get_global_rect()))
	return tile


func _show_starter_variants(variants: Array) -> void:
	_shown_variants = variants
	_starter_tiles.clear()
	for child in _leader_choices.get_children():
		_leader_choices.remove_child(child)
		child.queue_free()
	var index := 0
	for id in variants:
		var center := CenterContainer.new()
		_leader_choices.add_child(center)
		var inset := MarginContainer.new()
		center.add_child(inset)
		var tile := FACTORY_CARD.new()
		tile.card = CardDB.card(id)
		tile.show_variant = true
		tile.show_cost = false
		tile.card_extent = Vector2(210, 91)
		tile.toggle_mode = true
		tile.pressed.connect(func():
			if not tile.hold_fired:
				_starter = id
			_update_setup())
		inset.add_child(tile)
		_starter_tiles[id] = tile
		var edge := "margin_left" if index % 2 == 0 else "margin_right"
		tile.modulate.a = 0.0
		var tween := tile.create_tween().set_parallel()
		tween.tween_property(tile, "modulate:a", 1.0, Sabacc.anim(0.25)).set_delay(Sabacc.anim(index * 0.05))
		tween.tween_method(func(n: int): inset.add_theme_constant_override(edge, n), 48, 32, Sabacc.anim(0.28)) \
			.set_delay(Sabacc.anim(index * 0.05)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		index += 1


func _show_galaxy() -> void:
	_clear()
	var run := Conquest.run
	var faction := int(run.state["player"])
	_set_faction_theme(faction)
	_fleet_index = mini(_fleet_index, run.fleets(faction).size() - 1)
	if not run.state["worlds"].has(_selected):
		_selected = run.fleet(faction)["world"]
		if _selected.is_empty():
			_selected = GALAXY.FACTIONS[faction]["home"]
	_treasury = UIKit.conquest_treasury(faction, int(run.state["factions"][faction]["credits"]))
	_treasury.name = "ConquestTreasury"
	header.add_child(_treasury)
	_toolbar = HBoxContainer.new()
	_toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toolbar.add_theme_constant_override("separation", 10)
	_root.add_child(_toolbar)
	_toolbar.resized.connect(_queue_overlay_layout)
	_status = UIKit.label("", 20, Appearance.color_at())
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toolbar.add_child(_status)
	for factor in [1.0 / 1.2, 1.2]:
		var zoom := SabaccButton.make("−" if factor < 1.0 else "+", SabaccButton.Style.GHOST)
		zoom.tooltip_text = "Zoom out" if factor < 1.0 else "Zoom in"
		zoom.custom_minimum_size.x = 48
		zoom.pressed.connect(func():
			var anchor: Vector2 = _map.camera_center()
			_map.zoom_at(factor, anchor, anchor))
		_toolbar.add_child(zoom)
	var center := SabaccButton.make("Locate fleet", SabaccButton.Style.GHOST)
	center.pressed.connect(func():
		var world: String = run.fleet(faction, _fleet_index)["world"]
		_map.center_on(world if not world.is_empty() else _selected))
	_toolbar.add_child(center)
	_map = MAP_VIEW.new()
	_map.run = run
	_map.fleet_index = _fleet_index
	_map.selected = _selected
	_map.world_selected.connect(func(world: String):
		_selected = world
		_map.selected = world
		_open_planet())
	_map.fleet_selected.connect(func(index: int):
		_fleet_index = index
		_map.fleet_index = index
		_refresh()
		_show_fleet(index))
	_map.fleet_dropped.connect(func(index: int, world: String):
		if run.order(faction, world, index):
			_selected = world
			_fleet_index = index
			_map.selected = world
			_map.fleet_index = index
			Conquest.persist()
		else:
			_report.text = "This fleet cannot reach %s from its current orbit." % GALAXY.display_name(world))
	_map.fleet_traded.connect(_show_trade)
	_map.reserve_selected.connect(func(world: String):
		_selected = world
		_map.selected = world
		_refresh()
		_show_production())
	add_child(_map)
	move_child(_map, body.get_index())
	UIKit.fill_rect(_map)
	_command_panel = UIKit.panel(Color("#0c1925"), Color(Appearance.color_at(), 0.72), 12, 10)
	_command_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	body.add_child(_command_panel)
	_command_scroll = ScrollContainer.new()
	_command_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_command_panel.add_child(_command_scroll)
	_commands = VBoxContainer.new()
	_commands.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_command_scroll.add_child(_commands)
	_commands.minimum_size_changed.connect(_queue_overlay_layout)
	_world_info = UIKit.label("", 21, Sabacc.C_TEXT)
	_world_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_commands.add_child(_world_info)
	_report = UIKit.label("", 17, Sabacc.C_DIM)
	_report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_commands.add_child(_report)
	_fleet_picker = OptionButton.new()
	_fleet_picker.fit_to_longest_item = false
	_fleet_picker.custom_minimum_size.y = 44
	_fleet_picker.item_selected.connect(func(index: int):
		_fleet_index = index
		_map.fleet_index = index
		_refresh())
	_commands.add_child(_fleet_picker)
	_command_grid = GridContainer.new()
	_commands.add_child(_command_grid)
	_production = _button(_command_grid, "Planet production", _open_planet)
	_scout = _button(_command_grid, "Send probe", _show_probe_origins)
	_fleet_deck = _button(_command_grid, "Inspect fleet deck", _show_fleet)
	_battle = _button(_command_grid, "Enter battle", func(): Conquest.play_battle(_available_battle()))
	for button in _command_grid.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_on_resize()
	_refresh()
	await get_tree().process_frame
	_layout_overlays()
	_map.center_on(_selected)


func _open_planet() -> void:
	_close_planet()
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var view := PLANET_VIEW.new()
	_planet_view = view
	view.run = Conquest.run
	view.world = _selected
	view.art = GALAXY.supplied_planet(_selected)
	if not view.art:
		view.art = _map._planet_art.get(_selected)
	view.map_position = _map.get_global_transform() * _map.world_position(_selected)
	view.map_diameter = 28.0 * _map.zoom if view.art else 12.0 * _map.zoom
	view.safe_area = safe_rect()
	view.dismissed.connect(_close_planet)
	view.manage_requested.connect(_show_production)
	view.commanders_requested.connect(func(): _show_fleet_recruitment(view.world))
	view.factory_preview_requested.connect(func(id): _show_factory(view.world, 0, false, id))
	view.fleet_requested.connect(_show_fleet)
	view.scout_requested.connect(_show_probe_origins)
	view.battle_requested.connect(func(): _battle.pressed.emit())
	layer.add_child(view)
	UIKit.fill_rect(view)
	header.hide()
	body.hide()
	_refresh()


func _close_planet() -> void:
	if is_instance_valid(_planet_view):
		_planet_view.hide()
		_planet_view.set_process_input(false)
		_planet_view.get_parent().queue_free()
		header.show()
		body.show()
	_planet_view = null


func _button(parent: Container, text: String, call: Callable) -> Button:
	var button := SabaccButton.make(text, SabaccButton.Style.GHOST)
	button.pressed.connect(call)
	parent.add_child(button)
	return button


func _refresh() -> void:
	if not _status or not Conquest.run:
		return
	var run := Conquest.run
	var faction := int(run.state["player"])
	var side: Dictionary = run.state["factions"][faction]
	var sites: Dictionary = run.state["worlds"]
	if not sites.has(_selected):
		return
	var world: Dictionary = sites[_selected]
	var holder := int(world["owner"])
	var territory := GALAXY.territory_identity(_selected, holder)
	var held := sites.values().filter(func(site): return int(site["owner"]) == faction).size()
	_status.text = "%d/%d planets" % [held, sites.size()]
	UIKit.update_conquest_treasury(_treasury, int(side["credits"]))
	_show_fleet_notice(run, faction)
	_show_incoming_attack(run)
	if _trade_rendezvous.x >= 0 and not is_instance_valid(_attack_alert):
		var source := _trade_rendezvous.x
		var target := _trade_rendezvous.y
		if run.can_trade(faction, source, target):
			_trade_rendezvous = Vector2i(-1, -1)
			_show_trade.call_deferred(source, target)
		elif run.fleet(faction, source)["route"].is_empty():
			_trade_rendezvous = Vector2i(-1, -1)
	var specialty: String = GALAXY.SPECIALTIES.get(_selected, "")
	var visible := run.visible_to(faction, _selected)
	var detail := "Reconnaissance needed"
	if visible:
		var structures: Array = world["facilities"].map(func(item): return ConquestRun.FACILITIES[item][0])
		detail = "%d reserve cards%s" % [world["cards"].size(), " · " + ", ".join(structures) if not structures.is_empty() else ""]
		for item in world["construction"]:
			detail += "\n%s · %ds" % [ConquestRun.FACILITIES[item][0], run.construction_seconds(_selected, item)]
		if not world["orbital_cards"].is_empty():
			detail += "\n%d orbital defenders" % world["orbital_cards"].size()
	_world_info.text = "%s · %s%s\n%s" % [GALAXY.display_name(_selected), territory["name"],
		" · " + specialty.capitalize() if not specialty.is_empty() else "", detail]
	_world_info.add_theme_color_override("font_color", territory["color"])
	if not _fleet_picker.get_popup().visible:
		_fleet_picker.clear()
		for task in run.fleets(faction):
			var name: String = CardDB.card(task["leader"]).get("name", "Fleet") if task["leader_alive"] else "Defense-only fleet"
			_fleet_picker.add_item("%s · %d cards" % [name, task["cards"].size()])
		_fleet_picker.select(_fleet_index)
	_fleet_picker.visible = _fleet_picker.item_count > 1
	var fleet := run.fleet(faction, _fleet_index)
	var route := run.path(faction, fleet["world"], _selected) if run.idle(fleet) else []
	var pending := _available_battle()
	var active: bool = run.state["status"] == "active"
	_production.disabled = not active or holder != faction
	_scout.visible = active and holder != faction
	_fleet_deck.disabled = fleet["cards"].is_empty()
	_battle.visible = not pending.is_empty()
	if not pending.is_empty():
		var battle: Dictionary = run.state["battles"][pending]
		_battle.text = "%s %s" % ["Defend" if int(battle["defender"]) == faction else "Battle for", GALAXY.display_name(battle["world"])]
	var report: String = run.state["report"]
	if not fleet["route"].is_empty():
		report = "%s to %s · %ds" % ["Retreating" if fleet["retreating"] else "Fleet",
			GALAXY.display_name(fleet["route"][0]), ceili(maxf(0.0, float(fleet["arrival"]) - float(run.state["time"])))]
	elif not fleet["leader_alive"] and not fleet["world"].is_empty() and pending.is_empty():
		report = "Defense only at %s. Recruit a replacement from Fleets on a planet you control." % GALAXY.display_name(fleet["world"])
	elif fleet["leader_alive"] and int(fleet["command_damage"]) > 0 and pending.is_empty():
		var hp := run.command_max_hp(fleet)
		report = "Commander at %d/%d HP · restores 10 HP every minute outside battle" % [hp - int(fleet["command_damage"]), hp]
	elif not fleet["world"].is_empty() and route.is_empty() and fleet["world"] != _selected and pending.is_empty():
		report = "Drag your commander to a planet connected through friendly territory."
	elif fleet["world"].is_empty() and pending.is_empty():
		report = "Recruit a replacement from Fleets on a planet you control."
	for battle in run.state["battles"].values():
		if battle["world"] == _selected and battle.has("resolve_at") and visible:
			var remaining := ceili(maxf(0.0, float(battle["resolve_at"]) - float(run.state["time"])))
			report = "Battle in progress · %d:%02d" % [remaining / 60, remaining % 60]
	var siege := run.incoming_attack("holding")
	if not siege.is_empty():
		var battle: Dictionary = run.state["battles"][siege]
		var remaining := ceili(maxf(0.0, float(battle["next_loss"]) - float(run.state["time"])))
		report = "%s holding out · %d reserve cards · next loss in %ds" % [GALAXY.display_name(battle["world"]), run.holdout_reserves(siege).size(), remaining]
	if not active:
		report = {"won": "The galaxy is yours.", "conceded": "You conceded this conquest."}.get(run.state["status"], "Your faction has been defeated.")
	_report.text = report
	if is_instance_valid(_planet_view):
		_planet_view.set_orders(_scout.visible, _battle.visible)
		_planet_view.refresh()


func _available_battle() -> String:
	var run := Conquest.run
	var siege := run.incoming_attack("holding")
	return siege if not siege.is_empty() else run.player_battle(true)


func _show_incoming_attack(run: ConquestRun) -> void:
	var key := run.incoming_attack()
	if key.is_empty() or is_instance_valid(_attack_alert):
		return
	var battle: Dictionary = run.state["battles"][key]
	var world := GALAXY.display_name(battle["world"])
	var modal := _conquest_modal(470)
	_attack_alert = modal
	modal.remove_from_group("back_dismissible")
	modal.get_parent().layer = 55
	modal.text("%s is under attack" % world, 26, Sabacc.C_EMPIRE)
	modal.text("%s has arrived in orbit." % GALAXY.FACTIONS[int(battle["attacker"])]["name"], 18)
	var reserves := run.holdout_reserves(key).size()
	modal.text("%d reserve cards · Hold out sacrifices one every 10 seconds." % reserves, 17, Sabacc.C_DIM)
	var respond := func(action: String):
		_attack_alert = null
		modal.close()
		match action:
			"concede":
				if run.concede_attack(key):
					Conquest.persist()
			"holding":
				if run.hold_out(key):
					_close_planet()
					_selected = battle["world"]
					_map.selected = _selected
					_map.center_on(_selected)
					Conquest.persist()
			"defend":
				Conquest.play_battle(key)
	var defend := SabaccButton.make("Defend planet", SabaccButton.Style.GOLD)
	modal.add_action(defend).pressed.connect(respond.bind("defend"))
	var hold := SabaccButton.make("Hold out", SabaccButton.Style.PRIMARY)
	hold.disabled = reserves == 0
	modal.add_action(hold).pressed.connect(respond.bind("holding"))
	var concede := SabaccButton.make("Concede planet", SabaccButton.Style.GHOST)
	modal.add_action(concede).pressed.connect(respond.bind("concede"))


func _show_fleet_notice(run: ConquestRun, faction: int) -> void:
	if _notice_busy or run.state["status"] != "active":
		return
	var announced: Array = run.state["announced_milestones"]
	for milestone in run.unlocked_milestones(faction):
		if milestone in announced:
			continue
		announced.append(milestone)
		_notice_busy = true
		var layer := CanvasLayer.new()
		layer.layer = 42
		add_child(layer)
		var banner := UIKit.panel(Color("#142b3b"), Appearance.color_at(), 12, 10)
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.add_child(UIKit.label("New fleet available · %d planets" % milestone, 20, Sabacc.C_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
		layer.add_child(banner)
		banner.reset_size()
		var slide := func(progress: float):
			var frame := safe_rect()
			var center := frame.get_center().x - banner.size.x * 0.5
			banner.position = Vector2(center + progress * (frame.size.x + banner.size.x), frame.position.y + 115)
		slide.call(-1.0)
		var animation := create_tween()
		animation.tween_method(slide, -1.0, 0.0, Sabacc.anim(0.4)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		animation.tween_interval(2.4)
		animation.tween_method(slide, 0.0, 1.0, Sabacc.anim(0.4)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		animation.tween_callback(func():
			layer.queue_free()
			_notice_busy = false)
		break


func _conquest_modal(width: float) -> ModalPanel:
	var modal := ModalPanel.open(self, width, Appearance.color_at())
	var run := Conquest.run
	var faction := int(run.state["player"]) if run else _faction
	var balance := UIKit.conquest_treasury(faction, int(run.state["factions"][faction]["credits"]) if run else 120)
	modal.add(balance)
	if run:
		var refresh := func(): UIKit.update_conquest_treasury(balance, int(run.state["factions"][faction]["credits"]))
		Conquest.changed.connect(refresh)
		modal.tree_exiting.connect(func(): Conquest.changed.disconnect(refresh))
		refresh.call()
	return modal


func _priced_button(parent: Container, title: String, amount: int, action: Callable) -> Button:
	var button := _button(parent, "%s · %d" % [title, amount], action)
	button.icon = UIKit.CREDIT_SYMBOL
	button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.add_theme_constant_override("icon_max_width", 20)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return button


func _catalog_grid(modal: ModalPanel) -> GridContainer:
	var grid := GridContainer.new()
	modal.add(grid)
	var layout := func():
		var width := minf(modal.max_width, modal.size.x * 0.92)
		grid.columns = clampi(floori((width - 42.0) / 165.0), 1, 3)
	modal.resized.connect(layout)
	layout.call()
	return grid


func _show_fleet(index := -1) -> void:
	var run := Conquest.run
	var faction := int(run.state["player"])
	var inspected := _fleet_index if index < 0 else index
	var fleet := run.fleet(faction, inspected)
	var modal := _conquest_modal(620)
	modal.add_to_group("conquest_pause")
	var heading := modal.text("Fleet deck · %d cards" % fleet["cards"].size(), 26)
	var leader := CardDB.card(fleet["leader"])
	if fleet["leader_alive"]:
		var hp := run.command_max_hp(fleet)
		modal.text("%s · %d/%d HP" % [leader["name"], hp - int(fleet["command_damage"]), hp], 19)
		var center := CenterContainer.new()
		modal.add(center)
		center.add_child(_display_card(fleet["leader"], true))
	else:
		modal.text("Defense only until a replacement commander arrives", 19)
	var grid := _catalog_grid(modal)
	for id in _counts(fleet["cards"]):
		var stack := VBoxContainer.new()
		grid.add_child(stack)
		var tile := _display_card(id, false, fleet["cards"].count(id))
		stack.add_child(tile)
		var sell := _priced_button(stack, "Sell 1", run.sale_price(id), func():
			if run.sell_fleet_card(inspected, id):
				var count: int = fleet["cards"].count(id)
				if count > 0:
					tile.set("copies", count)
				else:
					grid.remove_child(stack)
					stack.queue_free()
				heading.text = "Fleet deck · %d cards" % fleet["cards"].size()
				Conquest.persist())
		sell.disabled = run.state["status"] != "active" or not fleet["engagement"].is_empty()
	modal.add_action(SabaccButton.make("Back", SabaccButton.Style.GHOST)).pressed.connect(modal.close)


func _show_trade(source: int, target: int) -> void:
	var run := Conquest.run
	var faction := int(run.state["player"])
	var modal := _conquest_modal(680)
	modal.add_to_group("conquest_pause")
	modal.text("Fleet trade", 26)
	modal.add_action(SabaccButton.make("Back", SabaccButton.Style.GHOST)).pressed.connect(modal.close)
	if not run.can_trade(faction, source, target):
		var other := run.fleet(faction, target)
		var destination: String = other["world"]
		modal.text("Both fleets must share a friendly orbit to exchange cards.", 18)
		if run.idle(other) and int(run.state["worlds"][destination]["owner"]) == faction \
				and run.can_order(faction, destination, source):
			_button(modal.box, "Rendezvous at " + GALAXY.display_name(destination), func():
				if run.order(faction, destination, source):
					_trade_rendezvous = Vector2i(source, target)
					Conquest.persist()
					modal.close())
		return
	var selector := HBoxContainer.new()
	modal.add(selector)
	var summary := modal.text("", 18)
	var grid := _catalog_grid(modal)
	var fleet_tabs: Array[Button] = []
	for index in [source, target]:
		var task := run.fleet(faction, index)
		var caption: String = CardDB.card(task["leader"]).get("name", "Defense fleet") if task["leader_alive"] else "Defense fleet"
		var tab := SabaccButton.make("%d · %s" % [index + 1, caption], SabaccButton.Style.GHOST)
		tab.toggle_mode = true
		tab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		selector.add_child(tab)
		fleet_tabs.append(tab)
	var populate := _populate_trade.bind(grid, summary, run, faction)
	for i in fleet_tabs.size():
		var first := source if i == 0 else target
		var second := target if i == 0 else source
		fleet_tabs[i].pressed.connect(func():
			for j in fleet_tabs.size():
				fleet_tabs[j].set_pressed_no_signal(i == j)
			populate.call(first, second))
	fleet_tabs[0].set_pressed_no_signal(true)
	populate.call(source, target)


func _populate_trade(source: int, target: int, grid: GridContainer, summary: Label, run: ConquestRun, faction: int) -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	var from := run.fleet(faction, source)
	var to := run.fleet(faction, target)
	summary.text = "Fleet %d · %d cards  →  Fleet %d · %d/%d cards" % [
		source + 1, from["cards"].size(), target + 1, to["cards"].size(), ConquestRun.FLEET_LIMIT]
	for id in _counts(from["cards"]):
		var stack := VBoxContainer.new()
		stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(stack)
		stack.add_child(_display_card(id, false, from["cards"].count(id)))
		var send := _button(stack, "Transfer 1", func():
			if run.trade_card(faction, source, target, id):
				Conquest.persist()
				_populate_trade(source, target, grid, summary, run, faction))
		send.disabled = run.transfer_candidates(faction, target, [id]).is_empty()
		if send.disabled:
			send.tooltip_text = "Fleet or card copy limit reached"


func _counts(cards: Array) -> Array:
	var unique := []
	for id in cards:
		if not id in unique:
			unique.append(id)
	unique.sort_custom(func(a, b): return CardDB.card(a)["name"] < CardDB.card(b)["name"])
	return unique


func _show_production() -> void:
	var run := Conquest.run
	var faction := int(run.state["player"])
	var world := _selected
	var planet: Dictionary = run.state["worlds"][world]
	var modal := _conquest_modal(550)
	modal.text(GALAXY.display_name(world) + " · Production", 26)
	var info := modal.text("", 19)
	var items := {}
	var local_recruits := GALAXY.native_recruits(world, faction)
	for id in local_recruits:
		items[id] = "Recruit " + str(local_recruits[id])
	var catalog := _button(modal.box, "Factory catalog", func():
		modal.close()
		_show_factory(world))
	if not local_recruits.is_empty():
		_button(modal.box, "Local card catalog", func():
			modal.close()
			_show_factory(world, 0, true))
	if "garrison" in planet["facilities"]:
		items["troops"] = "Replenish garrison"
	if "orbital" in planet["facilities"]:
		items["repair_orbit"] = "Replenish defense fleet"
	items["probe"] = "Build probe droid"
	var replacement := _priced_button(modal.box, "Recruit replacement commander", run.price("commission"), func():
		modal.close()
		_show_commanders(world, _fleet_index))
	var training := _button(modal.box, "Train selected fleet", func():
		modal.close()
		_show_training(world))
	var options := {}
	for item in items:
		var button := _priced_button(modal.box, items[item], run.price(item), func():
			if run.buy(faction, world, item):
				Conquest.persist()
				modal.close()
				_show_production())
		options[item] = button
	var transfers := VBoxContainer.new()
	modal.add(transfers)
	var transfer_buttons := {}
	for id in _counts(planet["cards"]):
		var button := _button(transfers, "Load %s · %d in reserve" % [CardDB.card(id)["name"], planet["cards"].count(id)], func():
			if run.transfer(faction, world, [id], _fleet_index):
				Conquest.persist()
				modal.close()
				_show_production())
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		transfer_buttons[id] = button
	var refresh := func():
		info.text = "%d reserves · %d probes\n%d / 2 building slots" % [
			planet["cards"].size(), planet["probes"], planet["facilities"].size() + planet["construction"].size()]
		for item in options:
			options[item].disabled = not run.can_buy(faction, world, item)
		catalog.visible = not run._factory(world).is_empty()
		catalog.disabled = not run._can_manage(faction, world)
		var task := run.fleet(faction, _fleet_index)
		replacement.visible = not task["leader_alive"]
		training.visible = "training" in planet["facilities"]
		training.disabled = not run.idle(task) or task["world"] != world or int(planet["owner"]) != faction or run._contested(world)
		var reachable: bool = run.idle(task) and task["world"] == world
		var eligible := run.transfer_candidates(faction, _fleet_index, planet["cards"])
		for id in transfer_buttons:
			var button: Button = transfer_buttons[id]
			button.disabled = not reachable or not id in eligible or int(planet["owner"]) != faction or run._contested(world)
			button.tooltip_text = "Bring a fleet into this orbit to load reserves" if not reachable else (
				"Fleet or card copy limit reached" if not id in eligible else "")
	Conquest.changed.connect(refresh)
	modal.tree_exiting.connect(func():
		if Conquest.changed.is_connected(refresh):
			Conquest.changed.disconnect(refresh))
	refresh.call()
	modal.add_action(SabaccButton.make("Back", SabaccButton.Style.GHOST)).pressed.connect(modal.close)


func _show_factory(world: String, page := 0, local := false, preview_factory := "") -> void:
	var run := Conquest.run
	var faction := int(run.state["player"])
	var preview_only := not preview_factory.is_empty()
	var cards := run.factory_catalog(faction, world, local, preview_factory)
	var factory := preview_factory
	var modal := _conquest_modal(650)
	var factory_name: String = ConquestRun.FACILITIES[factory][0] if not factory.is_empty() else "Factory"
	if local:
		factory_name = "Local card catalog"
	modal.text("%s · %s" % [GALAXY.display_name(world), factory_name], 25)
	var info := modal.text("", 17)
	if cards.is_empty():
		modal.text("No cards available from this factory.", 17)
	var buttons := {}
	var grid := _catalog_grid(modal)
	for id in cards.slice(page * 10, (page + 1) * 10):
		var preview := FACTORY_CARD.new()
		preview.card = CardDB.card(id)
		preview.credits = run.manufacture_price(id)
		preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		preview.pressed.connect(func():
			if not preview.hold_fired and not preview_only and run.manufacture(faction, world, id, local):
				preview.play_production()
				Conquest.persist())
		grid.add_child(preview)
		buttons[id] = preview
	var refresh := func():
		info.text = "Production preview · Hold a card to inspect" if preview_only else "%d/%d reserves · Tap to buy · Hold to inspect" % [
			run.state["worlds"][world]["cards"].size(), ConquestRun.RESERVE_LIMIT]
		for id in buttons:
			buttons[id].disabled = not preview_only and not run.can_manufacture(faction, world, id, local)
			buttons[id].queue_redraw()
	Conquest.changed.connect(refresh)
	modal.tree_exiting.connect(func():
		if Conquest.changed.is_connected(refresh):
			Conquest.changed.disconnect(refresh))
	refresh.call()
	var navigation := HBoxContainer.new()
	modal.add_action(navigation)
	for delta in [-1, 1]:
		var button := _button(navigation, "Previous" if delta < 0 else "Next", func():
			modal.close()
			_show_factory(world, page + delta, local, preview_factory))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = page + delta < 0 or (page + delta) * 10 >= cards.size()
	var back := _button(navigation, "Back", func():
		modal.close()
		if not preview_only:
			_show_production())
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _show_training(world: String, perk := "", unit_id := "") -> void:
	var run := Conquest.run
	var faction := int(run.state["player"])
	var task := run.fleet(faction, _fleet_index)
	var modal := _conquest_modal(550)
	modal.text("Training Center · " + GALAXY.display_name(world), 26)
	if perk.is_empty():
		for key in ConquestRun.TRAINING:
			var item: Array = ConquestRun.TRAINING[key]
			var cost := run.price(key)
			if key in ["experience", "shield", "opening", "equipment"]:
				_priced_button(modal.box, item[0], cost, func():
					modal.close()
					_show_training(world, key)).disabled = run.training_rank(task, key) >= int(item[2])
			else:
				_priced_button(modal.box, "%s · %d/%d" % [item[0], run.training_rank(task, key), item[2]], cost, func():
					if run.train(faction, world, _fleet_index, key):
						Conquest.persist()
						modal.close()
						_show_training(world)).disabled = not run.can_train(faction, world, _fleet_index, key)
	elif perk == "equipment" and not unit_id.is_empty():
		modal.text("Equipment for " + str(CardDB.card(unit_id)["name"]), 19)
		for id in run.equipment_for(unit_id):
			var equipment := CardDB.card(id)
			_button(modal.box, "%s · %+d power · %+d HP" % [equipment["name"], equipment.get("power", 0), equipment.get("hp", 0)], func():
				if run.train(faction, world, _fleet_index, perk, unit_id, id):
					Conquest.persist()
					modal.close()
					_show_training(world)).disabled = not run.can_train(faction, world, _fleet_index, perk, unit_id)
	else:
		modal.text(str(ConquestRun.TRAINING[perk][0]), 19)
		for id in _counts(task["cards"]):
			var card := CardDB.card(id)
			if card.get("type") != "unit":
				continue
			_button(modal.box, str(card["name"]) + " · " + str(card.get("subtitle", card.get("arena", ""))), func():
				if perk == "equipment":
					modal.close()
					_show_training(world, perk, id)
				elif run.train(faction, world, _fleet_index, perk, id):
					Conquest.persist()
					modal.close()
					_show_training(world)).disabled = not run.can_train(faction, world, _fleet_index, perk, id)
	modal.add_action(SabaccButton.make("Back", SabaccButton.Style.GHOST)).pressed.connect(func():
		modal.close()
		if perk.is_empty():
			_show_production()
		elif not unit_id.is_empty():
			_show_training(world, perk)
		else:
			_show_training(world))


func _show_fleet_recruitment(world: String) -> void:
	var run := Conquest.run
	var faction := int(run.state["player"])
	var missing: Array[int] = []
	for index in run.fleets(faction).size():
		if not run.fleet(faction, index)["leader_alive"]:
			missing.append(index)
	if missing.size() <= 1:
		_show_commanders(world, missing[0] if missing.size() == 1 else -1)
		return
	var modal := _conquest_modal(510)
	modal.add_to_group("conquest_pause")
	modal.text("Recruit a commander · " + GALAXY.display_name(world), 26)
	for index in missing:
		var task := run.fleet(faction, index)
		var leader: String = CardDB.card(task["leader"]).get("name", "")
		var title := "Replace commander · Fleet %d" % (index + 1)
		if not leader.is_empty():
			title += " · " + leader
		var recruit := _button(modal.box, title, func():
			modal.close()
			_show_commanders(world, index))
		recruit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal.add_action(SabaccButton.make("Commission additional fleet", SabaccButton.Style.GHOST)).pressed.connect(func():
		modal.close()
		_show_commanders(world))
	modal.add_action(SabaccButton.make("Back", SabaccButton.Style.GHOST)).pressed.connect(modal.close)


func _show_commanders(world: String, replacement_index := -1) -> void:
	var run := Conquest.run
	var faction := int(run.state["player"])
	var replacing := replacement_index >= 0
	var modal := _conquest_modal(620)
	modal.add_to_group("conquest_pause")
	modal.text(("Recruit a replacement at " if replacing else "Commission a fleet at ") + GALAXY.display_name(world), 26)
	var info := modal.text("", 17)
	var leaders := run.replacement_commanders(faction, world) if replacing else run.eligible_commanders(faction, world)
	if leaders.is_empty():
		modal.text("No commanders available at this planet.", 18)
	var grid := _catalog_grid(modal)
	var cost := run.price("commission")
	for id in leaders:
		var preview := FACTORY_CARD.new()
		preview.card = CardDB.card(id)
		preview.credits = cost
		preview.show_variant = true
		preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		preview.pressed.connect(func():
			if preview.hold_fired:
				return
			var ready := run.can_send_replacement(faction, world, replacement_index) if replacing else run.can_build_commander(faction, world)
			var commission := func():
				var purchase := func(aspect: String):
					var built := run.send_replacement(faction, world, replacement_index, id, aspect) if replacing else run.build_commander(faction, world, id, aspect)
					if built:
						_fleet_index = replacement_index if replacing else run.fleets(faction).size() - 1
						_map.fleet_index = _fleet_index
						Conquest.persist()
						modal.close()
				if run.uses_aspects():
					_show_commander_aspect(id, "Recruit replacement" if replacing else "Commission fleet", purchase)
				else:
					purchase.call("")
			InspectOverlay.open(modal, id, preview.get_global_rect(), null,
				"Recruit replacement" if replacing else "Commission fleet", commission if ready else Callable()))
		grid.add_child(preview)
	var refresh := func():
		if replacing:
			var blocker := run.replacement_blocker(faction, world, replacement_index)
			info.text = "Fleet %d · Tap a commander to inspect" % (replacement_index + 1)
			if not blocker.is_empty():
				info.text += "\n" + blocker
		elif run.available_milestone(faction) > 0 and run.uses_aspects():
			info.text = "20 cards · 20 HP · Tap a commander to inspect"
		elif run.available_milestone(faction) > 0:
			info.text = "%d/%d eligible reserve cards · Tap a commander to inspect" % [
				run.commissioning_cards(world).size(), ConquestRun.MIN_FLEET]
		else:
			var unlocked := run.unlocked_milestones(faction).size()
			info.text = "Next fleet unlocks at %d planets" % ConquestRun.MILESTONES[unlocked] if unlocked < ConquestRun.MILESTONES.size() else "All fleet unlocks used"
			info.text += "\nTap a commander to inspect"
	Conquest.changed.connect(refresh)
	modal.tree_exiting.connect(func(): Conquest.changed.disconnect(refresh))
	refresh.call()
	if replacing:
		modal.add_action(SabaccButton.make("Commission additional fleet", SabaccButton.Style.GHOST)).pressed.connect(func():
			modal.close()
			_show_commanders(world))
	modal.add_action(SabaccButton.make("Back", SabaccButton.Style.GHOST)).pressed.connect(modal.close)


func _show_commander_aspect(id: String, action: String, purchase: Callable) -> void:
	var modal := _conquest_modal(505)
	modal.add_to_group("conquest_pause")
	modal.text("Choose a base aspect", 25)
	var tile = _display_card(id, true)
	var center := CenterContainer.new()
	modal.box.add_child(center)
	center.add_child(tile)
	var row := _aspect_picker(Callable())
	for icon in row.get_children():
		icon.pressed.connect(func(aspect):
			tile.base_aspect = aspect
			tile.queue_redraw()
			_select_aspect_icon(row, aspect))
	tile.base_aspect = ConquestRun.default_base_aspect(CardDB.card(id).get("aspects", []))
	_select_aspect_icon(row, tile.base_aspect)
	modal.box.add_child(row)
	modal.add_action(SabaccButton.make(action, SabaccButton.Style.PRIMARY)).pressed.connect(func():
		modal.close()
		purchase.call(tile.base_aspect))
	modal.add_action(SabaccButton.make("Back", SabaccButton.Style.GHOST)).pressed.connect(modal.close)


func _show_probe_origins() -> void:
	var run := Conquest.run
	var faction := int(run.state["player"])
	var goal := _selected
	var modal := _conquest_modal(510)
	modal.text("Reconnaissance · " + GALAXY.display_name(goal), 24)
	var offered := false
	for world in run.state["worlds"]:
		var site: Dictionary = run.state["worlds"][world]
		if int(site["owner"]) != faction or int(site["probes"]) <= 0 or run.path(faction, world, goal).is_empty():
			continue
		offered = true
		_button(modal.box, "Launch from " + GALAXY.display_name(world), func():
			if run.launch_probe(faction, world, goal):
				Conquest.persist()
				modal.close())
	if not offered:
		modal.text("Build a probe droid on a connected friendly planet first.", 19)
	modal.add_action(SabaccButton.make("Back", SabaccButton.Style.GHOST)).pressed.connect(modal.close)


func _show_saves() -> void:
	var modal := _conquest_modal(550)
	modal.add_to_group("conquest_pause")
	modal.text("Conquest saves", 28)
	var title := LineEdit.new()
	title.placeholder_text = "Save name"
	title.max_length = 50
	modal.add(title)
	var status := modal.text("Choose a slot to save or load.", 18)
	for slot in [1, 2, 3]:
		var saved := Conquest.get_slot(slot)
		var caption := modal.text("Slot %d · %s" % [slot, saved.get("title", "Empty")], 19)
		var row := HBoxContainer.new()
		modal.add(row)
		var load_button := _button(row, "Load slot %d" % slot, func():
			modal.close()
			if Conquest.load_slot(slot):
				_selected = ""
				_fleet_index = 0
				_show_galaxy())
		load_button.disabled = saved.is_empty()
		var save_button := _button(row, "Save to slot %d" % slot, func():
			var label := title.text.strip_edges()
			if label.is_empty():
				label = "Conquest %d" % slot
			if Conquest.save_slot(slot, label):
				caption.text = "Slot %d · %s" % [slot, label]
				load_button.disabled = false
				status.text = "Saved to slot %d." % slot
			else:
				status.text = "The save could not be written.")
		save_button.disabled = Conquest.run == null
	modal.add_action(SabaccButton.make("Back", SabaccButton.Style.GHOST)).pressed.connect(modal.close)


func _confirm_new() -> void:
	var modal := _conquest_modal(510)
	modal.add_to_group("conquest_pause")
	modal.text("Start another conquest?", 26)
	modal.text("Launching a new galaxy replaces this campaign save.", 19)
	var yes := SabaccButton.make("Choose a new faction", SabaccButton.Style.PRIMARY)
	yes.pressed.connect(func():
		modal.close()
		_show_setup())
	modal.add(yes)
	modal.add_action(SabaccButton.make("Cancel", SabaccButton.Style.GHOST)).pressed.connect(modal.close)
