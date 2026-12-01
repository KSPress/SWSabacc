extends "res://tests/shots.gd"
## Exercise the GUI input pipeline rather than emitting button signals.
var checks := 0
var failures := 0


func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", description)


func _button(root: Node, text: String) -> Button:
	for node in root.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and node.text.begins_with(text):
			return node
	return null


func _click(control: Control, fraction := Vector2(0.5, 0.5)) -> void:
	var at := control.get_global_transform_with_canvas() * (control.size * fraction)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	await _wait(0.08)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)
		await get_tree().process_frame
	await _wait(0.65)


func _run() -> void:
	Save.data = Save.default_data()
	Sabacc.settings["anim_speed"] = 1.0
	Sabacc.settings["perf_mode"] = false
	if only == "aspect-arena":
		await _test_aspect_arena()
		print("ASPECT AND ARENA INPUT: %d checks, %d failed" % [checks, failures])
		if failures:
			get_tree().quit(1)
			await get_tree().process_frame
		return
	if only in ["conquest", "conquest-duel", "conquest-raiders"]:
		if only == "conquest":
			await _test_conquest()
		elif only == "conquest-duel":
			await _size(390, 844)
			await _test_conquest_duel()
		else:
			await _test_raider_map()
		print("CONQUEST INPUT: %d checks, %d failed" % [checks, failures])
		if failures:
			get_tree().quit(1)
			await get_tree().process_frame
		return
	if only == "daily-stats":
		await _test_daily_activity()
		print("DAILY STATS INPUT: %d checks, %d failed" % [checks, failures])
		if failures:
			get_tree().quit(1)
			await get_tree().process_frame
		return
	if only == "campaign-command":
		await _test_campaign_command_board()
		print("CAMPAIGN COMMAND INPUT: %d checks, %d failed" % [checks, failures])
		if failures:
			get_tree().quit(1)
			await get_tree().process_frame
		return
	if only == "sabacc_war":
		await _test_sabacc_war()
		print("SABACC WAR INPUT: %d checks, %d failed" % [checks, failures])
		if failures:
			get_tree().quit(1)
			await get_tree().process_frame
		return
	if only == "campaign_update":
		await _test_campaign_update()
		print("CAMPAIGN UPDATE: %d checks, %d failed" % [checks, failures])
		if failures:
			get_tree().quit(1)
			await get_tree().process_frame
		return
	if only == "trigger_picker":
		await _test_trigger_picker()
		print("TRIGGER PICKER INPUT: %d checks, %d failed" % [checks, failures])
		if failures:
			get_tree().quit(1)
			await get_tree().process_frame
		return
	if only == "tie_advanced":
		await _test_tie_advanced_target_picker()
		print("TIE ADVANCED INPUT: %d checks, %d failed" % [checks, failures])
		if failures:
			get_tree().quit(1)
			await get_tree().process_frame
		return
	await _go("res://ui/screens/boot.tscn")
	await _wait(4.5)
	var welcome := get_tree().current_scene
	check(welcome.scene_file_path.ends_with("welcome.tscn"), "Fresh save reaches the welcome screen")
	check(Progression.starting_sets().size() == 9, "All nine main booster sets are offered")
	if welcome.scene_file_path.ends_with("welcome.tscn"):
		await _shot("welcome")
		var homeworlds := _button(welcome, "Homeworlds")
		welcome._scroll.ensure_control_visible(homeworlds)
		await _wait(0.3)
		await _click(homeworlds)
		await _click(_button(welcome, "Choose this set"))
	check(get_tree().current_scene.scene_file_path.ends_with("main_menu.tscn"), "Choosing a set reaches the menu")
	check(Progression.credits() == 1000 and Progression.packs().size() == 3 and Progression.packs().all(func(pack): return pack["set"] == "HMW"), "Welcome grants three matching packs and 1,000 credits")
	check(CardDB.official_pair("HMW").all(Progression.deck_owned), "Both selected official decks are unlocked")
	check(not Progression.claim_starting_set("SOR"), "The starter gift can only be collected once")
	Save.load_save()
	check(not Progression.needs_welcome(), "Welcome choice survives save reload")
	Save.data = Save.default_data()
	Progression.ensure_account()
	check(not Router._busy and Router._fade.mouse_filter == Control.MOUSE_FILTER_IGNORE, "splash transition releases input")
	Cosmetics.set_gm(true)
	Cosmetics.equip("background", "emblem")
	Cosmetics.set_gm(false)
	Progression.award_credits("stats-test", 1200)
	Progression.buy_pack("ASH")
	Cosmetics.record_match(true, "stats-win", 0, ["command", "command", "heroism"], "SOR_017", {"aggression": 5})
	Cosmetics.record_match(false, "stats-loss", 1, ["command", "villainy"], "SOR_017")
	Cosmetics.record_match(false, "stats-draw", 2, ["aggression"], "SOR_009")
	Save.load_save()
	var stats := Progression.account_stats()
	check(stats["matches"] == 3 and stats["wins"] == 1 and stats["draws"] == 1, "Account preserves wins, losses and draws")
	check(stats["aspects"]["command"] == 2 and stats["leaders"]["SOR_017"] == 2, "Favorites count a deck aspect once per match")
	check(stats["boosters"]["ASH"] == 1 and stats["credits_earned"] == 1200 and Progression.credits() == 200, "Stats retain gross credits and paid boosters")
	var stats_menu := get_tree().current_scene
	await _click(stats_menu._stats_button)
	check(get_tree().current_scene.scene_file_path.ends_with("account_stats.tscn"), "Main menu stats icon opens Account Stats")
	var stats_screen := get_tree().current_scene
	await _shot("account-stats")
	var wallet := stats_screen.get_node("AccountCredits")
	check(wallet._amount.text == "200", "Account Stats shows the shared balance without a suffix")
	check(stats["played_aspects"].get("aggression", 0) == 5 and not stats["played_aspects"].has("command"),
		"Favorite aspect uses cards played rather than the leader and base")
	Progression.award_credits("wallet-million-test", 1000100)
	check(wallet._amount.text == "1m", "Wallet abbreviates seven-digit balances")
	await _click(wallet)
	check(wallet._amount.text == "1000300", "Wallet tap shows the exact balance")
	await _click(wallet)
	check(wallet._amount.text == "1m", "Wallet tap collapses the balance")
	await _go("menu")
	var routes := [["PLAY", "play_carousel"], ["Collection Vault", "collection"], ["Customization", "customization"], ["Settings", "settings_screen"], ["Profile", "customization"]]
	for dims in [[360, 640], [540, 1200], [1280, 720], [2560, 1080]]:
		await _size(dims[0], dims[1])
		await _go("menu")
		var menu := get_tree().current_scene
		var bounds: Array[Rect2] = []
		for button in menu._buttons.get_children():
			var rect: Rect2 = button.get_global_rect()
			check(menu.get_viewport_rect().encloses(rect), "menu button stays in view %s %s" % [button.text, dims])
			check(not bounds.any(func(previous): return previous.intersects(rect)), "menu button stays separate %s %s" % [button.text, dims])
			bounds.append(rect)
		for route in routes:
			await _go("menu")
			var scene := get_tree().current_scene
			var button := _button(scene, route[0])
			check(button != null, "button exists " + route[0])
			if button == null:
				continue
			await _click(button)
			check(get_tree().current_scene.scene_file_path.ends_with(route[1] + ".tscn"), "pointer navigation %s %s" % [route[0], dims])
			check(not Router._busy and Router._fade.mouse_filter == Control.MOUSE_FILTER_IGNORE, "navigation releases input")
		await _go("menu")
		var scene := get_tree().current_scene
		await _click(scene._floaters[1])
		var overlays := scene.find_children("*", "InspectOverlay", true, false)
		check(overlays.size() == 1, "showcase pointer opens inspector %s" % [dims])
		if overlays.size():
			var overlay: InspectOverlay = overlays[0]
			await _click(overlay._card)
			check(is_instance_valid(overlay._expanded), "pointer expands anatomy")
			if is_instance_valid(overlay._expanded):
				var action := _button(overlay._expanded, "Back to card")
				check(overlay.get_viewport_rect().encloses(action.get_global_rect()), "expanded close always on screen")
				check(not overlay._expanded._scroll.is_ancestor_of(action), "expanded close outside scroll content")
				await _click(_button(overlay._expanded, "Back to card"))
				check(not is_instance_valid(overlay._expanded), "expanded modal removed")
			await _click(overlay._card)
			Router._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
			await _wait(0.3)
			check(is_instance_valid(overlay) and not is_instance_valid(overlay._expanded), "Android Back closes only expanded dossier")
			await _click(_button(overlay, "Close"))
			check(scene.find_children("*", "InspectOverlay", true, false).is_empty(), "inspector removed")
		await _click(_button(scene, "PLAY"))
		check(get_tree().current_scene.scene_file_path.ends_with("play_carousel.tscn"), "PLAY clickable after inspect close")
		var carousel := get_tree().current_scene
		check(carousel._open.text == "Campaigns", "Campaigns is selected first")
		var center: Vector2 = carousel._stage.get_global_rect().get_center()
		await _drag(center, center + Vector2(-100, 0))
		check(carousel._open.text == "Battles", "swiping the cards selects Battles")
		await _drag(center, center + Vector2(-100, 0))
		check(carousel._open.text == "Galactic Conquest" and not carousel._open.disabled, "Conquest is available from PLAY")
		var cancel := InputEventKey.new()
		cancel.keycode = KEY_ESCAPE
		cancel.pressed = true
		get_viewport().push_input(cancel, true)
		await _wait(0.65)
		check(get_tree().current_scene.scene_file_path.ends_with("main_menu.tscn"), "Escape returns to menu")
		print("INPUT RATIO COMPLETE ", dims)
	await _test_tie_advanced_target_picker()
	print("INTERACTION: %d checks, %d failed" % [checks, failures])
	if failures:
		get_tree().quit(1)
		await get_tree().process_frame


func _test_daily_activity() -> void:
	var today := Progression.today()
	var yesterday := Progression.play_date(today, -1)
	var before: int = Progression.credits()
	Progression.record_play_time("campaign", 300.0, yesterday)
	Progression.record_play_time("conquest", 600.0, today)
	Progression.record_play_time("conquest", 300.0, today)
	check(Progression.daily_streak() == 0 and Progression.credits() == before, "Time records leave the daily completion reward available")
	check(Progression.record_play("campaign", {"command": 3, "heroism": 2}, yesterday) == 100
		and Progression.record_play("conquest", {"aggression": 2, "villainy": 3}) == 100
		and Progression.record_play("conquest", {"aggression": 2, "villainy": 1}) == 0
		and Progression.record_play("quick", {"cunning": 2}) == 0, "Each played local date grants exactly 100 credits")
	check(Progression.daily_streak() == 2 and Progression.credits() == before + 200, "Two adjacent days form a two-day streak")
	var saved := JSON.stringify(Save.data)
	Save.data = JSON.parse_string(saved)
	check(Progression.record_play("quick", {}) == 0 and Progression.credits() == before + 200,
		"Reloading preserves the daily claim")
	Progression.record_play("conquest", {"villainy": 2})
	await _size(360, 640)
	await _go("stats")
	var screen := get_tree().current_scene
	var cells := screen.find_children("*", "Button", true, false).filter(func(item): return item.get("today") == true)
	var cell: Button = cells.front() if not cells.is_empty() else null
	check(cell != null and cell.mode_tint == screen.MODE_COLORS["conquest"]
		and cell.aspect_tint == screen.ASPECT_COLORS["aggression"] and cell.polarity == -1,
		"The square uses split Conquest and Aggression colors with a Villainy shadow")
	var recorded := screen.find_children("*", "Button", true, false).filter(func(item): return item.has_method("fill_opacity"))
	check(recorded.size() == 2 and cell != null and is_equal_approx(cell.fill_opacity(), 1.0) and cell.glow_strength() > 0.0,
		"Only played days are drawn and the fifteen-minute square is fully opaque and glowing")
	if recorded.size() == 2:
		var other: Button = recorded[0] if recorded[1] == cell else recorded[1]
		check(is_equal_approx(other.fill_opacity(), 0.5) and is_zero_approx(other.glow_strength()),
			"The five-minute square is half opaque without a time glow")
	if cell:
		var recorded_seconds: float = cell.play_seconds
		var initial_glow: float = cell.glow_strength()
		cell.play_seconds = 600.0
		check(is_equal_approx(cell.fill_opacity(), 1.0) and is_zero_approx(cell.glow_strength()), "Ten minutes is exactly full opacity")
		cell.play_seconds = 1200.0
		check(cell.glow_strength() > initial_glow, "Each additional five-minute tier makes the glow brighter")
		cell.play_seconds = recorded_seconds
		await _click(cell)
	await _shot("account-daily-streak-portrait")
	await _size(1280, 720)
	await _shot("account-daily-streak-landscape")


func _test_campaign_command_board() -> void:
	await _size(390, 844)
	for scenario in [["ep4_ch2_deathstar", "tractor_beam", ""], ["ep5_ch3_cloud_city", "boss", "ASH_243"],
			["ep4_ch2_deathstar", "garbage_compactor", "HMW_155"]]:
		var chapter := CardDB.chapter(scenario[0])
		var node := CampaignRun.node_by_id(chapter, scenario[1])
		var run := CampaignRun.start(chapter, chapter["leader_options"][0], 420)
		if scenario[2].is_empty():
			run["support_leader"] = "SOR_005"
		var cfg := CampaignRun.match_config(run, chapter, node, {})
		cfg["first"] = 0
		cfg["rules"].allow_mulligan = false
		cfg["rules"].starting_resources = 0
		cfg["players"][1]["ai"] = false
		await _go("match", {"mode": "campaign", "title": node["title"], "cfg": cfg,
			"chapter_id": chapter["id"], "node_id": node["id"]})
		var screen := get_tree().current_scene
		await _wait_for_conquest_turn(screen)
		var m: Match = screen.m
		var commander: UnitToken = screen.tokens.get(m.players[0].leader.uid)
		check(commander != null and screen._command_slots[0].has_point(commander.center_global())
			and not screen.hud[0].base_view.visible, "The player's horizontal commander replaces the base in the battle HUD")
		if not scenario[2].is_empty():
			var boss: CardInst = screen.hud[1].command_token()
			var token: UnitToken = screen.tokens.get(boss.uid) if boss else null
			check(token != null and boss.id == scenario[2] and screen._command_slots[1].has_point(token.center_global())
				and not screen.hud[1].base_view.visible, "The encounter commander appears in the boss slot")
			await _shot("campaign-boss-" + scenario[1])
			continue
		check(screen.hud[1].base_view.visible and screen.hud[1].base_view.campaign_command
			and is_equal_approx(screen.hud[1].base_view.get_global_rect().get_center().x, get_viewport().get_visible_rect().size.x * 0.5),
			"A leaderless campaign base fills the horizontal opposing commander slot")
		m.players[0].credits = 3
		screen._sync()
		check(screen.hud[0]._credit_tokens.visible and screen.hud[0]._credit_tokens.get_node("Amount").text == "3"
			and screen.hud[0]._credit_tokens.get_child(1).texture == TableTokens.texture("credit"),
			"Card-generated credits appear with the new Credit artwork and quantity")
		var has_intel: bool = screen.tray.get_children().any(func(token):
			return token is TableTokens.TokenButton and token.label == "Intel" and token.tex == TableTokens.texture("intel"))
		check(has_intel, "Intel appears with its new art in the encounter token tray")
		await _click(commander, UnitToken.FACE_CENTER / commander.size)
		check(screen.menu_popup == null, "Tapping a campaign commander leaves the actions closed")
		await _click(commander, UnitToken.HEALTH_BADGE / commander.size)
		check(screen.menu_popup != null and _button(screen.menu_popup, "Luke Skywalker ·") != null,
			"Support leader actions remain accessible from the campaign commander")
		await _shot("campaign-base-command")
	await _test_chewbacca_touch_action()


func _test_chewbacca_touch_action() -> void:
	var chapter := CardDB.chapter("ep4_ch2_deathstar")
	var node := CampaignRun.node_by_id(chapter, "tractor_beam")
	var run := CampaignRun.start(chapter, "SOR_003", 41)
	var cfg := CampaignRun.match_config(run, chapter, node, {})
	cfg["first"] = 0
	cfg["rules"].allow_mulligan = false
	cfg["rules"].starting_resources = 0
	cfg["players"][1]["ai"] = false
	await _go("match", {"mode": "campaign", "cfg": cfg, "chapter_id": chapter["id"], "node_id": node["id"]})
	var screen := get_tree().current_scene
	await _wait_for_conquest_turn(screen)
	var match_game: Match = screen.m
	var chewbacca: CardInst = match_game.players[0].leader
	var commander: UnitToken = screen.tokens[chewbacca.uid]
	var recruit := match_game._new_inst("SOR_095", 0)
	recruit.zone = "hand"
	match_game.players[0].hand.append(recruit)
	while match_game.players[0].ready_resources() < recruit.cost():
		match_game.move_to_resources(0, match_game._new_inst("SOR_095", 0))
	var badge := commander.get_global_transform() * UnitToken.HEALTH_BADGE
	await _touch_commander(badge, badge)
	await _wait(0.35)
	check(chewbacca.exhausted and not chewbacca.deployed and match_game.history.any(func(entry):
		var action: Dictionary = entry["a"]
		return action["a"] == "ability" and action.get("uid") == chewbacca.uid and action.get("idx") == 0),
		"Tapping the blue badge activates Chewbacca's printed action before Epic deployment")


func _test_conquest() -> void:
	await _size(360, 640)
	await _go("play", {"selected": 2})
	await _click(_button(get_tree().current_scene, "Galactic Conquest"))
	var screen := get_tree().current_scene
	check(Appearance.color_at() == ConquestGalaxy.FACTIONS[0]["color"], "Empire starts with a white Conquest UI")
	await _click(_button(screen, "Hutts"))
	check(screen.title_label.get_theme_color("font_color") == ConquestGalaxy.FACTIONS[2]["color"], "Choosing Hutts tints Conquest green immediately")
	await _click(_button(screen, "Menu"))
	var menu := screen._menu as Control
	check(menu._panel.get_theme_stylebox("panel").border_color == ConquestGalaxy.FACTIONS[2]["color"],
		"Conquest overlays follow the selected faction")
	check(_button(menu, "Save / Load") != null and _button(menu, "Options") != null
		and _button(menu, "New game") != null and _button(menu, "Concede conquest").disabled
		and _button(menu, "Return to game modes") != null, "Conquest consolidates navigation and disables surrender before a game starts")
	await _shot("conquest-main-menu")
	await _click(_button(menu, "Options"))
	check(get_tree().current_scene._back_target == "conquest", "Conquest options return to the galaxy")
	check(Appearance.color_at() == ConquestGalaxy.FACTIONS[2]["color"], "Conquest settings keep the current faction color")
	Router.handle_back()
	await _wait(0.65)
	screen = get_tree().current_scene
	await _click(_button(screen, "Rebels"))
	check(screen.title_label.get_theme_color("font_color") == ConquestGalaxy.FACTIONS[1]["color"], "Choosing Rebels tints Conquest orange immediately")
	check(screen._starter == ConquestGalaxy.FACTIONS[1]["leader"] and not "JTL_012" in Conquest.starter_commanders(1),
		"Rebels can start with default Luke before unlocking another printing")
	Save.unlock(["JTL_012"])
	screen._update_setup()
	await _wait(0.2)
	await _click(_button(screen, "16 planets"))
	check(get_viewport().get_visible_rect().encloses(_button(screen, "Start conquest").get_global_rect()),
		"Faction setup fits a compact portrait screen")
	var variant: Button = screen._starter_tiles.get("JTL_012")
	check(variant != null and variant.is_visible_in_tree() and _button(screen, "Commander variants") == null,
		"Unlocked horizontal Sabacc cards are visible without a dropdown")
	if variant:
		var scroll: ScrollContainer = screen._setup.get_parent().get_parent()
		scroll.ensure_control_visible(variant)
		await _wait(0.25)
		await _hold_at(variant, true)
		var inspections := get_tree().get_nodes_in_group("back_dismissible").filter(func(node): return node is InspectOverlay)
		check(not inspections.is_empty() and screen._starter == "SOR_005", "A hold inspects the variant without switching it")
		if not inspections.is_empty():
			await _click(_button(inspections[0], "Close"))
		var center := variant.get_global_rect().get_center()
		_conquest_touch(0, center, true)
		await get_tree().process_frame
		_conquest_touch(0, center, false)
		await _wait(0.25)
		check(screen._starter == "JTL_012" and variant._sentinel != null and variant.button_pressed
			and not screen._starter_tiles["SOR_005"].button_pressed, "The last tapped leader is selected and receives the Sentinel marker")
	await _shot("conquest-starter-variants")
	await _shot("conquest-faction")
	var launch := _button(screen, "Start conquest")
	var setup_scroll: ScrollContainer = screen._setup.get_parent().get_parent()
	setup_scroll.ensure_control_visible(launch)
	await _wait(0.2)
	await _click(launch)
	var base_picker: Control = get_tree().get_nodes_in_group("conquest_pause").back()
	await _click(_button(base_picker, "Start conquest"))
	for side in Conquest.run.state["factions"]:
		side["next_order"] = 9999
	Conquest.run.state["next_income"] = 9999
	check(Conquest.run.state["worlds"].size() == 16 and Conquest.run.state["player"] == 1, "Create the selected galaxy")
	check(Conquest.run.fleet(1)["leader"] == "JTL_012", "The chosen leader printing commands the first fleet")
	check(screen._map._inactive_worlds.size() == 16 and Conquest.run.state["randomized_map"],
		"The live setup displays the other sixteen planets as inactive")
	var inactive: String = screen._map._inactive_worlds[0]
	check(screen._map._world_at(ConquestGalaxy.WORLDS[inactive]).is_empty() and not Conquest.run.can_order(1, inactive),
		"Inactive planets reject selection and fleet orders")
	await _shot("conquest-randomized-galaxy")
	# The existing scripted tour uses specific named planets.
	Conquest.run = ConquestRun.start(CardDB.lib, 1, 16, 42, "JTL_012", false, "", false)
	for side in Conquest.run.state["factions"]:
		side["next_order"] = 9999
	Conquest.run.state["next_income"] = 9999
	Conquest.persist()
	screen._show_galaxy()
	await _wait(0.3)
	_test_shared_orbit(screen._map)
	check(screen._map._planet_art.has("Mandalore") and screen._map._planet_art.has("Hoth"), "Supplied cutouts load on the galaxy map")
	var deployed_art := Art.get_now(CardDB.card("JTL_012")["art"], true)
	check(deployed_art != Art.placeholder and screen._map._deployed_leader_art("JTL_012") == deployed_art,
		"The fleet displays its selected leader's deployed artwork")
	await _click(_button(screen, "Inspect fleet deck"))
	await _shot("conquest-fleet-deck")
	var time: float = Conquest.run.state["time"]
	var fleet_size: int = Conquest.run.fleet(1)["cards"].size()
	var funds: int = Conquest.run.state["factions"][1]["credits"]
	await _wait(0.35)
	check(is_equal_approx(time, float(Conquest.run.state["time"])), "Fleet inspection pauses campaign time")
	var sell := _button(screen, "Sell 1")
	check(sell != null, "The fleet card stacks offer to sell a single copy")
	if sell:
		var parent: Node = sell
		while parent and not parent is ScrollContainer:
			parent = parent.get_parent()
		parent.ensure_control_visible(sell)
		await _wait(0.2)
		await _click(sell)
	check(Conquest.run.fleet(1)["cards"].size() == fleet_size - 1 and int(Conquest.run.state["factions"][1]["credits"]) > funds,
		"Selling from fleet inspection removes one card and pays the fleet's faction")
	Router.handle_back()
	await _wait(0.3)
	_check_conquest_layout(screen, true)
	await _shot("conquest-compact-portrait")
	await _size(540, 960)
	await _test_factory_catalog(screen)
	await _test_orbit_reserves(screen)
	await _shot("conquest-portrait")
	var map_top := Vector2(get_viewport().get_visible_rect().size.x * 0.5, screen.header.position.y - 8.0)
	var top_offset: float = screen._map.camera_offset.x
	await _drag(map_top, map_top - Vector2(65, 0))
	check(screen._map.camera_offset.x < top_offset, "Drag input works above the header")
	await _click(_button(screen, "Locate fleet"))
	var center: Vector2 = screen._map.get_global_rect().get_center()
	var initial_x: float = screen._map.camera_offset.x
	await _drag(center, center - Vector2(115, 0))
	check(screen._map.camera_offset.x < initial_x, "Dragging pans the strategic galaxy map")
	await _click(_button(screen, "Locate fleet"))
	var initial_zoom: float = screen._map.zoom
	var anchor := center + Vector2(50, 30)
	var anchor_local: Vector2 = screen._map.get_global_transform().affine_inverse() * anchor
	var coordinate: Vector2 = (anchor_local - screen._map.camera_offset) / screen._map.zoom
	for button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var wheel := InputEventMouseButton.new()
		wheel.pressed = true
		wheel.button_index = button
		wheel.position = anchor
		wheel.global_position = anchor
		get_viewport().push_input(wheel, true)
		if button == MOUSE_BUTTON_WHEEL_UP:
			check(screen._map.zoom > initial_zoom and (coordinate * screen._map.zoom + screen._map.camera_offset).distance_to(anchor_local) < 2.0,
				"Mouse wheel zooms in around the cursor")
		wheel.pressed = false
		get_viewport().push_input(wheel, true)
	check(is_equal_approx(screen._map.zoom, initial_zoom), "Mouse wheel zooms back out")
	var selected: String = screen._selected
	_conquest_touch(0, center - Vector2(55, 0), true)
	_conquest_touch(1, center + Vector2(55, 0), true)
	var pinch := InputEventScreenDrag.new()
	pinch.index = 1
	pinch.position = center + Vector2(110, 0)
	get_viewport().push_input(pinch, true)
	check(screen._map.zoom > initial_zoom, "Spreading two fingers zooms in")
	pinch.position = center + Vector2(55, 0)
	get_viewport().push_input(pinch, true)
	check(is_equal_approx(screen._map.zoom, initial_zoom), "Pinching two fingers zooms out")
	_conquest_touch(1, center + Vector2(55, 0), false)
	_conquest_touch(0, center - Vector2(55, 0), false)
	check(screen._selected == selected, "Releasing a pinch does not select a planet")
	var pan_before: Vector2 = screen._map.camera_offset
	_conquest_touch(0, center, true)
	pinch.index = 0
	pinch.position = center - Vector2(70, 0)
	get_viewport().push_input(pinch, true)
	_conquest_touch(0, pinch.position, false)
	check(screen._map.camera_offset.x < pan_before.x and screen._selected == selected, "One-finger dragging pans without selecting")
	await _click(_button(screen, "Locate fleet"))
	var target: Vector2 = screen._map.get_global_transform() * screen._map.world_position("Mandalore")
	_conquest_touch(0, target, true)
	_conquest_touch(0, target, false)
	check(screen._selected == "Mandalore", "Tap a neighbor to select the marked planet")
	check(is_instance_valid(screen._planet_view) and screen._planet_view.world == "Mandalore",
		"A map tap opens the planet's dedicated view")
	if screen._planet_view:
		screen._planet_view.request_back()
	await _size(1280, 720)
	_check_conquest_layout(screen, false)
	for edge in ["Dathomir", "Hoth", "Kamino"]:
		screen._map.center_on(edge)
		check(screen._map._camera_region.has_point(screen._map.world_position(edge)),
			"Centering %s clears the command overlays" % edge)
	var map_center: Vector2 = screen._map.size * 0.5
	var map_zoom: float = screen._map.zoom
	check(screen._map._symbols.has("mandalore") and screen._map._symbols.has("rebels"),
		"Special worlds and factions load the supplied transparent icons")
	var colors := {
		"Coruscant": ["Empire", Color.WHITE], "Yavin": ["Rebels", Color("#ff9d41")],
		"Nal Hutta": ["Hutts", Color("#63d88c")], "Kamino": ["Republic", Color("#f0525e")],
		"Geonosis": ["Separatists", Color("#68a5ff")],
	}
	for world in colors:
		screen._selected = world
		screen._refresh()
		check(colors[world][0] in screen._world_info.text
			and screen._world_info.get_theme_color("font_color") == colors[world][1],
			"Planet control panel uses %s colors" % colors[world][0])
	var kamino: Dictionary = Conquest.run.state["worlds"]["Kamino"]
	kamino["owner"] = 1
	screen._selected = "Kamino"
	screen._refresh()
	check("Rebels" in screen._world_info.text and screen._world_info.get_theme_color("font_color") == colors["Yavin"][1],
		"Capturing a local territory gives it the victor's color")
	kamino["owner"] = -1
	screen._selected = "Mandalore"
	screen._refresh()
	screen._map.zoom_at(0.75 / map_zoom, map_center, map_center)
	screen._map.center_on("Nal Hutta")
	var worlds: Dictionary = Conquest.run.state["worlds"]
	for pair in [["Corellia", 0], ["Mandalore", 1], ["Kashyyyk", 2]]:
		worlds[pair[0]]["owner"] = pair[1]
	await get_tree().process_frame
	await _shot("conquest-faction-colors")
	for world in ["Corellia", "Mandalore", "Kashyyyk"]:
		worlds[world]["owner"] = -1
	screen._map.zoom_at(map_zoom / screen._map.zoom, map_center, map_center)
	screen._map.center_on("Mandalore")
	await get_tree().process_frame
	await _shot("conquest-landscape")
	await _conquest_drag_commander(screen, "Mandalore")
	var task := Conquest.run.fleet(1)
	check(task["route"] == ["Mandalore"] and Conquest.run.player_battle().is_empty(), "Attack sends the fleet through hyperspace")
	task["arrival"] = Conquest.run.state["time"]
	await _wait(0.55)
	check(screen._battle.visible, "Arrival prepares the battle")
	await _size(390, 844)
	_check_conquest_layout(screen, true)
	await _shot("conquest-battle-ready-portrait")
	await _click(screen._battle)
	var match_screen := get_tree().current_scene
	check(match_screen.params.get("mode") == "conquest" and match_screen.m.players[1].leader == null,
		"Militia battle opens in the actual match scene with a leaderless defender")
	check(match_screen.params.get("battle_world") == "Mandalore", "Battle loads the selected planet backdrop")
	check(match_screen.theme_bg._planet == ConquestGalaxy.supplied_planet("Mandalore"), "The battle uses the same supplied planet art")
	check(match_screen.hud[1].base_view.inst.name() == "Mandalore"
		and match_screen.hud[1].base_view._tex == Art.get_now("TWI_020"), "Local command uses the artwork of Mandalore's Sundari base")
	var match_time: float = Conquest.run.state["time"]
	await _wait(0.45)
	check(is_equal_approx(match_time, float(Conquest.run.state["time"])), "The galaxy pauses during a player card battle")
	check(match_screen.m.players[0].base.max_hp() == 30 and match_screen.m.players[0].base.name() == "Luke Skywalker",
		"The match HUD uses 30 HP command instead of a base card")
	await _wait_for_conquest_turn(match_screen)
	var commander: CardInst = match_screen.m.players[0].base
	var token: UnitToken = match_screen.tokens.get(commander.uid)
	check(token != null and token.inst == match_screen.m.players[0].leader and commander.in_play() and not commander.deployed
		and not match_screen.hud[0].leader_view.visible and not match_screen.hud[0].base_view.visible
		and match_screen._command_slots[0].has_point(token.center_global()),
		"One Sabacc commander occupies the command slot on its leader side")
	_check_commander_slot(match_screen, token)
	await _size(1280, 720)
	_check_commander_slot(match_screen, token)
	await _shot("conquest-commander-landscape")
	await _size(390, 844)
	await _wait(0.8)
	await _shot("conquest-battle-background")
	if token:
		var local_command: Control = match_screen.hud[1].base_view
		await _touch_commander(token.power_badge_global(), local_command.get_global_rect().get_center())
		await _wait(0.8)
		check(commander.exhausted and match_screen.m.players[1].base.damage > 0,
			"Touch-dragging the portrait power badge attacks the opposing local command")
	await _wait_for_conquest_turn(match_screen)
	check(not match_screen.retreat_btn.disabled, "The commander can retreat during their action")
	await _click(match_screen.retreat_btn)
	var withdraw := _button(match_screen, "Withdraw to Yavin 4")
	check(withdraw != null, "Retreat confirms the departure world")
	if withdraw:
		await _click(withdraw)
		await _click(_button(match_screen, "Return to galaxy"))
		await _wait(0.3)
		screen = get_tree().current_scene
		check(task["retreating"] and task["route"] == ["Yavin"] and task["leader_alive"], "Retreat returns a living commander through hyperspace")
		task["arrival"] = Conquest.run.state["time"]
		await _wait(0.45)
		check(task["world"] == "Yavin" and not task["retreating"], "The fleet arrives back at its departure world")
		screen._selected = "Mandalore"
		screen._refresh()
		await _conquest_drag_commander(screen, "Mandalore", true)
		check(task["route"] == ["Mandalore"], "A touch drag sends the commander to the destination")
		task["arrival"] = Conquest.run.state["time"]
		await _wait(0.55)
		await _click(screen._battle)
		match_screen = get_tree().current_scene
		await _wait_for_conquest_turn(match_screen)
	match_screen.m.set_winner(0, "Conquest smoke test")
	match_screen._game_over()
	await _wait(0.4)
	await _click(_button(match_screen, "Return to galaxy"))
	await _wait(0.4)
	screen = get_tree().current_scene
	check(Conquest.run.state["worlds"]["Mandalore"]["owner"] == 1 and Progression.credits() == 100,
		"Capturing the planet pays Conquest credits and the first daily reward")
	await _click(_button(screen, "Planet production"))
	var world_view: Control = screen._planet_view
	var garrison: Button = world_view._tiles["garrison"]
	check(garrison != null and not garrison.disabled, "Production offers a garrison on a captured world")
	if garrison:
		var owner: Node = garrison
		while owner and not owner is ScrollContainer:
			owner = owner.get_parent()
		if owner:
			owner.ensure_control_visible(garrison)
			await _wait(0.2)
		await _click(garrison)
	check(Conquest.run.construction_seconds("Mandalore", "garrison") > 0, "Garrison countdown persists through the real UI")
	Conquest.run.state["factions"][1]["credits"] = 300
	Conquest.persist()
	var training_center: Button = world_view._tiles["training"]
	check(training_center != null and not training_center.disabled, "Planet production offers a Training Center")
	if training_center:
		var training_scroll: Node = training_center
		while training_scroll and not training_scroll is ScrollContainer:
			training_scroll = training_scroll.get_parent()
		if training_scroll:
			training_scroll.ensure_control_visible(training_center)
			await _wait(0.2)
		await _click(training_center)
	Conquest.run.tick(60.0)
	Conquest.persist()
	await _click(world_view._manage)
	var training_button := _button(screen, "Train selected fleet")
	check(training_button != null and not training_button.disabled, "Stationed fleets can use the Training Center")
	if training_button:
		await _click(training_button)
		var health := _button(screen, "Command endurance")
		check(health != null and not health.disabled, "The Training Center offers command endurance")
		if health:
			await _click(health)
	check(Conquest.run.command_max_hp(Conquest.run.fleet(1)) == 35, "A UI training purchase adds five command HP")
	await _shot("conquest-training")
	check(Conquest.save_slot(1, "Mandalore captured"), "Write a named slot")
	check(Conquest.save_slot(1, "Mandalore checkpoint"), "Overwrite a named slot")
	Conquest.run.state["worlds"]["Mandalore"]["owner"] = -1
	check(Conquest.load_slot(1) and Conquest.run.state["worlds"]["Mandalore"]["owner"] == 1,
		"Loading restores the saved map and overwrites only the autosave")
	var run := Conquest.run
	run._begin_battle(0, "Corellia")
	var bot_battle: String = run.state["battles"].keys()[0]
	run.tick(149.0)
	for step in 24:
		Conquest._step_bot_battles()
	check(run.state["battles"].has(bot_battle), "A simulated battle cannot resolve before two and a half minutes")
	run.tick(1.1)
	Conquest._step_bot_battles()
	check(not run.state["battles"].has(bot_battle), "The simulated battle resolves at its deadline")
	await _test_conquest_duel()


func _test_shared_orbit(map: Control) -> void:
	var run: ConquestRun = map.run
	var nearby := "Yavin"
	var originals := []
	for side in run.state["factions"]:
		originals.append([side["fleet"], side["extra_fleets"]])
		side["fleet"] = side["fleet"].duplicate(true)
		side["fleet"]["world"] = nearby
		side["extra_fleets"] = [side["fleet"].duplicate(true), side["fleet"].duplicate(true)]
	var previous_zoom: float = map.zoom
	map.zoom = map.ZOOM_MIN
	map._layout_fleets(1)
	check(map._fleet_positions.size() == 3 * ConquestGalaxy.FACTIONS.size(), "All allied and enemy fleets are visible at the same orbit")
	var boxes: Array[Rect2] = []
	for key in map._fleet_positions:
		var center: Vector2 = map._fleet_positions[key][1]
		var box: Rect2 = map._fleet_hit_box(center)
		check(not boxes.any(func(other): return other.intersects(box)), "Fleet %s stays clear at minimum zoom" % str(key))
		boxes.append(box)
		if key.x == 1:
			check(map._fleet_at(center * map.zoom + map.camera_offset) == key.y, "Each allied commander has its own hit target")
	for i in originals.size():
		run.state["factions"][i]["fleet"] = originals[i][0]
		run.state["factions"][i]["extra_fleets"] = originals[i][1]
	map.zoom = previous_zoom
	map._layout_fleets(1)


func _conquest_drag_commander(screen: Control, world: String, touch := false) -> void:
	var map: Control = screen._map
	var task := Conquest.run.fleet(1)
	var commander: Vector2 = map._fleet_placement(1, task, 0)[1]
	var destination: Vector2 = ConquestGalaxy.WORLDS[world]
	map._set_offset(map.camera_center() - (commander + destination) * 0.5 * map.zoom)
	var start: Vector2 = map.get_global_transform() * (commander * map.zoom + map.camera_offset)
	var finish: Vector2 = map.get_global_transform() * map.world_position(world)
	if touch:
		_conquest_touch(0, start, true)
		var motion := InputEventScreenDrag.new()
		motion.index = 0
		motion.position = finish
		get_viewport().push_input(motion, true)
		_conquest_touch(0, finish, false)
	else:
		await _drag(start, finish)
	await _wait(0.2)


func _test_raider_map() -> void:
	await _size(1280, 720)
	var galaxy := ConquestGalaxy
	Conquest.run = ConquestRun.start(CardDB.lib, 0, 8, 381, "", false, "", false)
	var run := Conquest.run
	for faction in galaxy.PLAYER_FACTIONS:
		run.state["factions"][faction]["next_order"] = 9999
	for faction in [galaxy.SHADOW_COLLECTIVE, galaxy.ANCIENT_SITH]:
		run.state["factions"][faction]["raid_at"] = 0.0
	run.tick(0.01)
	var shadow := run.fleet(galaxy.SHADOW_COLLECTIVE)
	var sith := run.fleet(galaxy.ANCIENT_SITH)
	if shadow["route"].is_empty() or sith["route"].is_empty():
		check(false, "Both raiders spawn")
		return
	var target: String = shadow["route"][0]
	run.state["worlds"][target]["owner"] = 0
	Conquest.persist()
	await _go("conquest")
	var screen := get_tree().current_scene
	var map: Control = screen._map
	map.center_on(target)
	await _wait(0.55)
	check(map._fleet_positions.has(Vector2i(galaxy.SHADOW_COLLECTIVE, 0))
		and map._fleet_positions.has(Vector2i(galaxy.ANCIENT_SITH, 0)), "Originless raids are visible on the map")
	check(map._symbols.get("shadow-raiders") is Texture2D and map._symbols.get("ancient-sith") is Texture2D,
		"Both raider fleets render the supplied insignia")
	await _shot("conquest-hyperspace-raiders")
	run.tick(ConquestRun.RAIDER_APPROACH_TIME)
	Conquest.persist()
	await _wait(0.35)
	var alert: Control = screen._attack_alert
	var key := run.incoming_attack()
	check(not key.is_empty() and run.state["battles"][key]["attacker"] == galaxy.SHADOW_COLLECTIVE
		and alert != null and _button(alert, "Defend planet") != null,
		"A pirate attack on the player opens the normal defense prompt")
	await _shot("conquest-raider-incoming")


func _test_conquest_duel() -> void:
	Save.unlock(["JTL_012"])
	Conquest.run = ConquestRun.start(CardDB.lib, 1, 32, 13, "JTL_012", true, "", false)
	Conquest.persist()
	var run := Conquest.run
	for side in run.state["factions"]:
		side["next_order"] = 9999
	await _go("conquest")
	var map: Control = get_tree().current_scene._map
	var positions: Dictionary = map._planet_icon_centers
	check(positions.size() == run.state["worlds"].size(), "Every world reserves an anchored emblem spot before its ownership changes")
	var markers_clear := true
	for world in positions:
		var center: Vector2 = positions[world]
		var planet: Vector2 = ConquestGalaxy.WORLDS[world]
		var marker := Rect2(center - Vector2.ONE * 17.0, Vector2.ONE * 34.0)
		markers_clear = markers_clear and marker.end.y < planet.y - map._planet_radius(world)
		for neighbor in run.state["worlds"]:
			var radius: float = map._planet_radius(neighbor)
			var point: Vector2 = ConquestGalaxy.WORLDS[neighbor]
			var body := Rect2(point - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
			markers_clear = markers_clear and not marker.intersects(body) and not marker.intersects(map._world_label_rect(neighbor))
	check(markers_clear, "The enlarged special badges clear other planets and their names")
	map.center_on("Geonosis")
	await _shot("conquest-world-insignia")
	await _test_planet_focus(get_tree().current_scene, run)
	await _test_commission_fleet(get_tree().current_scene, run)
	await _test_fleet_trade(get_tree().current_scene, run)
	await _test_local_card_purchase(get_tree().current_scene, run)
	run.fleet(0)["cards"] = ["SOR_128", "SOR_128", "SOR_128", "ASH_143", "ASH_143", "ASH_143", "SOR_046", "SOR_046", "SOR_046"]
	run._begin_battle(0, "Yavin")
	Conquest.persist()
	var incoming := run.incoming_attack()
	var alert := get_tree().current_scene._attack_alert as Control
	check(alert != null and _button(alert, "Concede planet") != null and _button(alert, "Hold out") != null,
		"An incoming attack opens the immediate-response prompt")
	var paused_time: float = run.state["time"]
	await _wait(0.5)
	check(is_equal_approx(paused_time, float(run.state["time"])) and run.incoming_attack() == incoming,
		"The galaxy waits for the player to respond to the attack")
	if alert:
		await _click(_button(alert, "Defend planet"))
	var battle := get_tree().current_scene
	check(battle.get("m") is Match, "A fleet battle opens the live match board")
	if not battle.get("m") is Match:
		return
	await _wait_for_conquest_turn(battle)
	await _wait(0.55)
	var enemy = battle.m.players[1].base
	var opponent: UnitToken = battle.tokens.get(enemy.uid)
	var player: UnitToken = battle.tokens.get(battle.m.players[0].base.uid)
	check(opponent != null and opponent.inst == battle.m.players[1].leader and enemy.in_play() and not enemy.deployed
		and enemy.max_hp() == 30 and not battle.hud[1].base_view.visible and not battle.hud[1].leader_view.visible,
		"The opposing leader occupies the same command slot on its leader side")
	if not player or not opponent:
		return
	_check_commander_pair(battle, player, opponent)
	await _shot("conquest-commanders-portrait")
	await _mouse(true, player.center_global())
	await _wait(UnitToken.LONG_PRESS + 0.35)
	var inspection: Node
	for layer in battle.get_children():
		if layer is CanvasLayer:
			for item in layer.get_children():
				if item is InspectOverlay:
					inspection = item
	check(inspection != null, "Holding the commander opens inspection before mouse release")
	await _mouse(false, player.center_global())
	if inspection:
		var face: TextureButton = inspection._leader_face_preview
		check(face.visible, "Inspection shows the other leader face in the hologram carousel")
		var back: bool = inspection._back
		await _shot("leader-face-carousel-portrait")
		await _click(face, Vector2(0.12, 0.5))
		check(inspection._back != back, "Tapping the exposed hologram rotates the alternate leader face into view")
		var center: Vector2 = inspection._card.get_global_rect().get_center()
		await _drag(center, center + Vector2(95, 0))
		await _wait(0.28)
		check(inspection._back == back, "Dragging across the inspected leader rotates back")
		inspection.close_overlay()
		await _wait(0.45)
	await _size(1280, 720)
	_check_commander_pair(battle, player, opponent)
	await _shot("conquest-commanders-landscape")
	await _click(player, UnitToken.FACE_CENTER / player.size)
	check(battle.menu_popup == null and player.inst.power() == 1 and opponent.inst.power() == 1,
		"Tapping the commander keeps the menu closed and both commanders start with one power")
	check(Appearance.color_at() == ConquestGalaxy.FACTIONS[1]["color"], "Conquest battles use the player's faction UI accent")
	var before: int = enemy.damage
	await _drag(player.center_global(), opponent.center_global())
	check(enemy.damage == before, "Dragging the commander's artwork does not attack")
	await _drag(player.power_badge_global(), opponent.center_global())
	await _wait(0.7)
	check(enemy.damage == before + 1, "Dragging the red power badge deals one opening combat damage")
	await _wait_for_conquest_turn(battle)
	var game: Match = battle.m
	var boost_cost := game.command_boost_cost(player.inst)
	while game.players[0].resources.size() < boost_cost:
		game.move_to_resources(0, game._new_inst("SOR_095", 0))
	player.inst.damage = 10
	var hp := player.inst.remaining_hp()
	await _click(player, UnitToken.HEALTH_BADGE / player.size)
	var epic := _button(battle.menu_popup, "Epic Action") if battle.menu_popup else null
	check(epic != null and not epic.disabled, "The printed threshold unlocks the commander's Epic Action")
	if epic and not epic.disabled:
		await _shot("conquest-epic-command")
		await _click(epic)
		check(player.inst.deployed and player.inst.power() == player.inst.printed_power() and game.players[0].base == player.inst
			and player.inst.remaining_hp() == hp + int(player.inst.data["leader_unit"]["hp"]),
			"The blue badge opens Epic deployment, which adds printed power and battle HP")
	await _test_replacement_recruitment()


func _touch_commander(start: Vector2, finish: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = _to_screen(start)
	Input.parse_input_event(touch)
	await get_tree().process_frame
	if start != finish:
		var motion := InputEventScreenDrag.new()
		motion.position = _to_screen(finish)
		motion.relative = motion.position - touch.position
		Input.parse_input_event(motion)
		await get_tree().process_frame
	var release := InputEventScreenTouch.new()
	release.position = _to_screen(finish)
	Input.parse_input_event(release)
	await get_tree().process_frame


func _test_replacement_recruitment() -> void:
	Conquest.run = ConquestRun.start(CardDB.lib, 1, 8, 71, "", false, "", false)
	var run := Conquest.run
	for side in run.state["factions"]:
		side["next_order"] = 9999
	var faction: Dictionary = run.state["factions"][1]
	faction["milestones"] = [3]
	for world in ["Yavin", "Corellia", "Mandalore"]:
		run.state["worlds"][world]["owner"] = 1
	var fleet := run.fleet(1)
	fleet["leader_alive"] = false
	run._retire_leader(1, fleet["leader"])
	Conquest.persist()
	await _size(390, 844)
	await _go("conquest")
	var screen := get_tree().current_scene
	await _click(screen._production)
	var view: Control = screen._planet_view
	await _click(view._fleets)
	var panes := get_tree().get_nodes_in_group("conquest_pause").filter(func(node): return node is ModalPanel)
	var recruitment := panes.back() as ModalPanel if not panes.is_empty() else null
	check(recruitment != null and recruitment.box.get_child(1).text.begins_with("Recruit a replacement"),
		"The normal planet Fleets button opens replacement recruitment when Luke dies")
	if not recruitment:
		return
	var candidates := recruitment.find_children("*", "Button", true, false).filter(func(card):
		return card.get_script() == preload("res://ui/kit/conquest_factory_card.gd") and card.card["id"] == "SOR_009")
	if not candidates.is_empty():
		recruitment._scroll.ensure_control_visible(candidates[0])
		await _wait(0.2)
		await _click(candidates[0])
	var recruit := _button(recruitment, "Recruit replacement")
	check(recruit != null and run.available_milestone(1) == 0, "Leia can be recruited before the five-planet unlock")
	if recruit:
		await _shot("conquest-recruit-replacement")
		await _click(recruit)
		check(fleet["leader"] == "SOR_009" and fleet["leader_alive"] and faction["milestones"] == [3],
			"Confirming the replacement puts Leia in Luke's fleet without spending a milestone")


func _test_planet_focus(screen: Control, run: ConquestRun) -> void:
	screen._map.center_on("Yavin")
	var at: Vector2 = screen._map.world_position("Yavin")
	await _click(screen._map, at / screen._map.size)
	var view: Control = screen._planet_view
	check(is_instance_valid(view), "Clicking the Rebel homeworld opens the visual planet view")
	if not is_instance_valid(view):
		return
	check(view.art == ConquestGalaxy.supplied_planet("Yavin") and view._focus > 0.99 and view._orbit.visible
		and view._orbit.tooltip_text.begins_with("Luke Skywalker"), "The focused planet shows its cutout and orbiting leader")
	var site: Dictionary = run.state["worlds"]["Yavin"]
	var credits: int = run.state["factions"][1]["credits"]
	await _click(view._tiles["troopers"])
	check("troopers" in site["construction"] and run.state["factions"][1]["credits"] == credits - run.price("troopers")
		and not view._tiles["troopers"].built, "Touching a visual facility tile starts construction")
	await _shot("conquest-planet-construction")
	run.tick(60.0)
	Conquest.persist()
	var planet_center := get_viewport().get_visible_rect().get_center()
	var start := planet_center + Vector2(100, 0)
	var finish := planet_center - Vector2(100, 0)
	_conquest_touch(0, start, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = finish
	drag.relative = finish - start
	get_viewport().push_input(drag, true)
	_conquest_touch(0, finish, false)
	await _wait(0.45)
	check(view._cards_open and view._hologram > 0.99 and view._focus > 0.99 and not view._cards.is_empty(),
		"Swiping the centered world reveals cards and fades the planet to a hologram")
	if not view._cards.is_empty():
		var id: String = view._cards.keys()[0]
		var card: Button = view._cards[id]
		var copies: int = site["cards"].count(id)
		credits = run.state["factions"][1]["credits"]
		await _click(card)
		check(site["cards"].count(id) == copies + 1 and run.state["factions"][1]["credits"] == credits - run.manufacture_price(id),
			"Purchasing directly from the planet adds the exact card to its reserves")
	await _size(1280, 720)
	check(get_viewport().get_visible_rect().encloses(view._dock.get_global_rect()) and view._cards_open,
		"The visual catalog fits in landscape and preserves its active tab")
	await _shot("conquest-planet-cards")
	planet_center = get_viewport().get_visible_rect().get_center()
	await _drag(planet_center - Vector2(100, 0), planet_center + Vector2(100, 0))
	await _wait(0.35)
	check(not view._cards_open and view._hologram < 0.01, "Dragging back restores the centered construction view")
	await _click(view._header.get_child(0))
	check(not is_instance_valid(screen._planet_view), "Back returns to the galaxy map")
	await _size(390, 844)


func _test_local_card_purchase(screen: Control, run: ConquestRun) -> void:
	var world: Dictionary = run.state["worlds"]["Lothal"]
	world["owner"] = 1
	world["cards"] = []
	screen._selected = "Lothal"
	screen._refresh()
	await _click(_button(screen, "Planet production"))
	await _click(screen._planet_view._manage)
	await _click(_button(screen, "Local card catalog"))
	var event: Button
	for button in screen.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.get_script() == preload("res://ui/kit/conquest_factory_card.gd") and button.card["type"] == "event":
			event = button
			break
	check(event != null, "The Rebel Lothal catalog shows an event as a purchasable card")
	if event:
		var id: String = event.card["id"]
		var credits: int = run.state["factions"][1]["credits"]
		var catalog := get_tree().get_nodes_in_group("back_dismissible").filter(func(node): return node is ModalPanel).pop_back() as ModalPanel
		catalog._scroll.ensure_control_visible(event)
		await _wait(0.2)
		await _click(event)
		check(world["cards"] == [id] and run.state["factions"][1]["credits"] == credits - run.manufacture_price(id),
			"Buying a local event stores that exact card in reserves")
	await _click(_button(screen, "Back"))
	await _click(_button(screen, "Back"))
	await _click(screen._planet_view._header.get_child(0))


func _test_commission_fleet(screen: Control, run: ConquestRun) -> void:
	for world in ["Kamino", "Corellia"]:
		run.state["worlds"][world]["owner"] = 1
	run.state["factions"][1]["credits"] = 180
	Conquest.persist()
	screen._selected = "Yavin"
	screen._refresh()
	await _click(screen._production)
	var view: Control = screen._planet_view
	await _click(view._fleets)
	var modal := get_tree().get_nodes_in_group("back_dismissible").filter(func(node): return node is ModalPanel).pop_back() as ModalPanel
	if not modal:
		check(false, "Fleet recruitment opens from the planet view")
		return
	var leader: Button
	for child in modal.find_children("*", "Button", true, false):
		if child.get_script() == preload("res://ui/kit/conquest_factory_card.gd") and child.card["id"] == "SOR_009":
			leader = child
			break
	check(leader != null and not leader.disabled, "An unlocked Yavin fleet offers Leia for purchase")
	if leader and not leader.disabled:
		modal._scroll.ensure_control_visible(leader)
		await _wait(0.2)
		await _click(leader)
		var confirm := _button(modal, "Commission fleet")
		check(confirm != null and run.fleets(1).size() == 1, "Commissioning opens inspection before spending")
		if confirm:
			await _shot("conquest-commission-inspection")
			await _click(confirm)
		check(run.fleets(1).size() == 2 and run.fleet(1, 1)["leader"] == "SOR_009"
			and run.fleet(1, 1)["world"] == "Yavin" and run.fleet(1, 1)["cards"].size() == 8
			and run.available_milestone(1) == 0, "Buying a leader commissions a separate fleet from local reserves")
	await _click(view._header.get_child(0))


func _test_fleet_trade(screen: Control, run: ConquestRun) -> void:
	if run.fleets(1).size() < 2:
		return
	var map: Control = screen._map
	var first := run.fleet(1, 0)
	var second := run.fleet(1, 1)
	var left: Vector2 = map._fleet_placement(1, first, 0)[1]
	var right: Vector2 = map._fleet_placement(1, second, 1)[1]
	map._set_offset(map.camera_center() - (left + right) * 0.5 * map.zoom)
	await get_tree().process_frame
	var start: Vector2 = map.get_global_transform() * (left * map.zoom + map.camera_offset)
	var finish: Vector2 = map.get_global_transform() * (right * map.zoom + map.camera_offset)
	await _drag(start, finish)
	await _wait(0.35)
	var panels := get_tree().get_nodes_in_group("conquest_pause").filter(func(node): return node is ModalPanel)
	var trade := panels.back() as ModalPanel if not panels.is_empty() else null
	check(trade != null and _button(trade, "Transfer 1") != null and first["route"].is_empty(),
		"Dragging one commander onto another opens a trade window")
	if not trade:
		return
	await _shot("conquest-fleet-trade")
	var count: int = first["cards"].size()
	var received: int = second["cards"].size()
	var action: Button
	for button in trade.find_children("*", "Button", true, false):
		if button.text == "Transfer 1" and not button.disabled:
			action = button
			break
	if action:
		trade._scroll.ensure_control_visible(action)
		await _wait(0.15)
		await _click(action)
	check(first["cards"].size() == count - 1 and second["cards"].size() == received + 1,
		"Transfer moves one copy between fleet decks")
	await _click(_button(trade, "Back"))


func _check_commander_pair(screen: Control, player: UnitToken, opponent: UnitToken) -> void:
	_check_commander_slot(screen, player)
	_check_commander_slot(screen, opponent)
	check(is_equal_approx(opponent.scale.x, player.scale.x)
		and absf(opponent.center_global().x - player.center_global().x) < 2.0,
		"Both commander cards share a scale and centerline")
	check(screen.tokens.values().all(func(token: UnitToken):
		if token.inst.is_commander():
			return true
		var lane: Rect2 = screen.arena_rects[token.inst.zone + "_" + str(token.inst.controller)]
		return lane.has_point(token.center_global())), "Deployed units stay in their lanes after rotation")


func _wait_for_conquest_turn(screen: Control) -> void:
	for attempt in 20:
		if screen.m.can_act(0) and not screen.busy:
			return
		if not screen.busy and screen.m.phase == "setup":
			_resolve_setup(screen)
		await _wait(0.25)


func _check_commander_slot(screen: Control, token: UnitToken) -> void:
	# The slot reserves the card at rest. Exhaustion tilts the face about its pivot.
	var rect := Rect2(token.home_pos + token.pivot_offset * (Vector2.ONE - token.scale), token.size * token.scale)
	var arena: Rect2 = screen._arena_area
	if not screen.portrait:
		var side: SideHud = screen.hud[token.inst.controller]
		check(side.get_global_rect().encloses(rect) and rect.end.x < arena.position.x
			and not rect.intersects(side.res_view.get_global_rect()),
			"The horizontal commander fits beside the arenas and clears the resources")
		check(is_equal_approx(arena.position.y, 50.0) and is_equal_approx(arena.end.y, screen._hand_top - 10.0),
			"The landscape arenas use the full height between the objective and hand")
		return
	var center := get_viewport().get_visible_rect().get_center().x
	check(absf(token.center_global().x - center) < 2.0 and token.scale.x > 1.25,
		"The enlarged horizontal commander is centered (position %s, scale %s)" % [token.center_global(), token.scale])
	if token.inst.controller == 0:
		check(rect.position.y >= arena.end.y and rect.end.y <= screen._hand_top
			and not rect.intersects(screen.retreat_btn.get_global_rect()),
			"The commander fits between the arena and hand without covering Retreat")
	else:
		check(rect.end.y <= arena.position.y and get_viewport().get_visible_rect().encloses(rect)
			and not rect.intersects(screen.tracker.get_global_rect()),
			"The opposing card fits above the arena and clears the objective")


func _conquest_touch(index: int, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.position = at
	touch.pressed = down
	get_viewport().push_input(touch, true)


func _check_conquest_layout(screen: Control, stacked: bool) -> void:
	var viewport := get_viewport().get_visible_rect()
	var panel: Rect2 = screen._command_panel.get_global_rect()
	var buttons: Rect2 = screen._command_scroll.get_global_rect().grow(1.0)
	check(screen._map.get_global_rect().is_equal_approx(viewport), "The map reaches all four screen edges")
	check(viewport.encloses(panel) and viewport.encloses(screen.header.get_global_rect()) and
		viewport.encloses(screen._toolbar.get_global_rect()), "Map controls fit inside the screen")
	check(screen._command_grid.columns == (2 if stacked else 1)
		and screen._command_grid.get_children().all(func(control):
			return not control.visible or buttons.encloses(control.get_global_rect())),
		"Visible commands fit the %s panel" % ("portrait" if stacked else "landscape"))


func _test_orbit_reserves(screen: Control) -> void:
	var run := Conquest.run
	var site: Dictionary = run.state["worlds"]["Mandalore"]
	var prior_cards: Array = site["cards"]
	site["owner"] = 1
	site["cards"] = ["SOR_239"]
	var map: Control = screen._map
	map.center_on("Mandalore")
	Conquest.persist()
	await _wait(0.20)
	check(map._reserve_faces.has("Mandalore"), "A world without a commander shows its reserves in orbit")
	if map._reserve_faces.has("Mandalore"):
		await _shot("conquest-orbiting-reserves")
		var seat: Rect2 = map._reserve_faces["Mandalore"]
		check(not seat.grow(-4.0).intersects(map._world_label_rect("Mandalore")), "Orbiting cards clear the planet name")
		var center: Vector2 = map.get_global_transform_with_canvas() * (seat.get_center() * map.zoom + map.camera_offset)
		_conquest_touch(0, center, true)
		_conquest_touch(0, center, false)
		await _wait(0.30)
		var panels := get_tree().get_nodes_in_group("back_dismissible").filter(func(node): return node is ModalPanel)
		var reserves := panels.back() as ModalPanel if not panels.is_empty() else null
		var load_card := _button(reserves, "Load Rebel Pathfinder") if reserves else null
		check(load_card != null and load_card.disabled,
			"Tapping orbiting reserves opens pickup and requires a fleet in the same orbit")
		if reserves:
			await _click(_button(reserves, "Back"))
	site["owner"] = -1
	site["cards"] = prior_cards
	screen._selected = "Yavin"
	map.selected = "Yavin"
	map.center_on("Yavin")
	Conquest.persist()


func _test_factory_catalog(screen: Control) -> void:
	await _click(_button(screen, "Planet production"))
	var view: Control = screen._planet_view
	var barracks: Button = view._tiles["troopers"]
	var scroller: Node = barracks.get_parent()
	while scroller and not scroller is ScrollContainer:
		scroller = scroller.get_parent()
	if scroller:
		scroller.ensure_control_visible(barracks)
		await _wait(0.2)
	var run := Conquest.run
	var starting_balance: int = run.state["factions"][1]["credits"]
	check(view._treasury.get_node("Amount").text == str(starting_balance)
		and view._treasury.get_child(0).texture.resource_path.ends_with("/rebels.png")
		and view._treasury.get_child(2).texture == UIKit.CREDIT_SYMBOL, "Planet header shows the faction emblem, numeric amount and trailing symbol")
	await _hold_at(barracks)
	var factory_script := preload("res://ui/kit/conquest_factory_card.gd")
	var modal := get_tree().get_nodes_in_group("back_dismissible").filter(func(node): return node is ModalPanel).pop_back() as ModalPanel
	check(modal != null and run.state["factions"][1]["credits"] == starting_balance
		and run.construction_seconds("Yavin", "troopers") == 0, "Holding a factory previews its catalog without starting construction")
	if not modal:
		return
	var cards := modal.find_children("*", "Button", true, false).filter(func(button):
		return button.is_visible_in_tree() and button.get_script() == factory_script)
	check(not cards.is_empty(), "Factory preview shows manufacture choices as Sabacc cards")
	if cards.is_empty():
		return
	await _shot("conquest-factory-preview")
	await _click(_button(modal, "Back"))
	await _click(barracks)
	check(run.construction_seconds("Yavin", "troopers") > 0, "Tapping the same factory starts construction")
	run.tick(60.0)
	Conquest.persist()
	await _click(view._cards_tab)
	var choice: Button = view._cards.values()[0]
	var id: String = choice.card["id"]
	var credits: int = run.state["factions"][1]["credits"]
	var reserve: Array = run.state["worlds"]["Yavin"]["cards"]
	var copies := reserve.count(id)
	await _hold_at(choice, true)
	var inspectors := get_tree().get_nodes_in_group("back_dismissible").filter(func(node): return node is InspectOverlay)
	check(not inspectors.is_empty() and inspectors[0]._id == id and reserve.count(id) == copies
		and int(run.state["factions"][1]["credits"]) == credits, "Holding a horizontal card by touch inspects it without buying")
	if not inspectors.is_empty():
		await _click(_button(inspectors[0], "Close"))
	await _shot("conquest-factory-cards")
	await _click(choice)
	check(reserve.count(id) == copies + 1 and int(run.state["factions"][1]["credits"]) == credits - choice.credits,
		"Tapping a priced factory card adds the exact choice to planetary reserves")
	check(choice._production != null and view._treasury.has_meta("spend_animation")
		and int(view._treasury.get_node("Amount").text) == credits - choice.credits,
		"Production animates the card and counts down to the new balance")
	await _click(view._fleets)
	var locked := get_tree().get_nodes_in_group("conquest_pause").filter(func(node): return node is ModalPanel).pop_back() as ModalPanel
	if locked:
		var tile: Button = locked.find_children("*", "Button", true, false).filter(func(button): return button.get_script() == factory_script)[0]
		await _click(tile)
		var inspections := get_tree().get_nodes_in_group("back_dismissible").filter(func(node): return node is InspectOverlay)
		check(not inspections.is_empty() and _button(locked, "Commission fleet") == null,
			"Locked fleets can still be inspected without purchasing")
		if not inspections.is_empty():
			await _click(_button(inspections[0], "Close"))
		await _click(_button(locked, "Back"))
	for world in ["Mandalore", "Corellia"]:
		run.state["worlds"][world]["owner"] = 1
	Conquest.persist()
	check(run.state["announced_milestones"] == [3] and screen._notice_busy, "Three planets display the new fleet banner")
	await _shot("conquest-fleet-unlock")
	await _click(view._fleets)
	modal = get_tree().get_nodes_in_group("back_dismissible").filter(func(node): return node is ModalPanel).pop_back() as ModalPanel
	check(modal != null, "The planet view opens a dedicated fleet recruitment window")
	if modal:
		var leaders := modal.find_children("*", "Button", true, false).filter(func(button): return button.get_script() == factory_script)
		check(leaders.any(func(leader): return leader.card["name"] == "Leia Organa")
			and leaders.all(func(leader): return leader.card["name"] != "Wedge Antilles"),
			"Yavin offers core Rebel leaders and leaves Wedge on Hoth")
		await _shot("conquest-fleet-recruitment")
		await _click(_button(modal, "Back"))
	for world in ["Mandalore", "Corellia"]:
		run.state["worlds"][world]["owner"] = -1
	Conquest.persist()
	await _click(view._header.get_child(0))


func _hold_at(control: Control, touch := false) -> void:
	var at := control.get_global_transform_with_canvas() * (control.size * Vector2(0.5, 0.32))
	for down in [true, false]:
		if touch:
			_conquest_touch(0, at, down)
		else:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.position = at
			event.global_position = at
			get_viewport().push_input(event, true)
		await _wait(0.58 if down else 0.35)


func _test_sabacc_war() -> void:
	var war := preload("res://engine/cantina_war.gd")
	await _size(540, 960)
	await _go("play")
	var carousel := get_tree().current_scene
	for i in 3:
		var center: Vector2 = carousel._stage.get_global_rect().get_center()
		await _drag(center, center + Vector2(-100, 0))
	check(carousel._open.text == "Mini Games" and carousel._cards.size() == 4, "Swipe through the fourth Play card")
	await _click(carousel._open)
	var menu := get_tree().current_scene
	check(_button(menu, "Sabacc War").disabled, "New accounts see a locked Sabacc War option")
	await _shot("mini-games-locked")
	Save.clear_chapter("ep1_ch1_naboo")
	await _go("mini_games")
	check(_button(get_tree().current_scene, "Sabacc War").disabled, "Episode I Chapter 1 does not unlock Sabacc War")
	Save.clear_chapter(war.UNLOCK_CHAPTER)
	var progress := Progression.state()
	progress["sabacc_war"] = {"version": war.TABLE_VERSION, "decks": [[8, 2, 3, 4, 6, 1, 5, 7], [8, 1, 2, 3, 4, 6, 5, 7]], "shuffle": 1, "seed": 81}
	Save.data["credits"] = 20
	await _go("mini_games")
	menu = get_tree().current_scene
	check(not _button(menu, "Sabacc War").disabled, "Episode IV Chapter 1 unlocks the standalone table")
	Sabacc.settings["music_enabled"] = true
	Music._apply()
	var old_track := Music.current_path
	await _click(_button(menu, "Sabacc War"))
	var table := get_tree().current_scene
	check(table.bg._location == "saga_cantina" and Music.current_path.ends_with("cantina_band.mp3") and Music.player.playing,
		"War switches to the Cantina background and soundtrack")
	await _click(table._deal)
	check(table._dealing and table._deal.disabled and table._back.disabled, "The hand settles once while cards animate")
	await _wait(5.0)
	check(table._remaining == [13, 3] and table._burned.size() == 6 and Progression.credits() == 170
		and table._amount.text == "170" and table._delta.text == "+50", "A tie reveals the War pile, transfers the cards, and credits five opposing captures")
	await _shot("sabacc-war-portrait")
	await _size(1280, 720)
	await _shot("sabacc-war-landscape")
	var deck_top: TextureRect = table._decks[0][12]
	var table_state: Dictionary = table._table_state
	var expected := war.resolve(table_state["decks"][0], table_state["decks"][1], int(table_state["seed"]) + int(table_state["shuffle"]) * 7919)
	await _drag(deck_top.get_global_rect().get_center(), table.body.global_position + table._face_centers[0])
	await _wait(0.40)
	check(table._waiting_flip and table._cards[0].visible, "Dragging from the player deck deals face down and waits for a tap")
	await _click(table._cards[0])
	await _wait(1.0)
	var account_after := 170 + int(expected["delta"])
	check(table._remaining == expected["decks"].map(func(deck): return deck.size()) and Progression.credits() == account_after
		and table._amount.text == str(account_after), "The next hand continues with the shuffled captured cards and pays only for new captures")
	table._table_state["decks"] = [[8], [1]]
	table._remaining = [1, 1]
	table._layout_decks()
	await _click(table._deal)
	await _wait(1.2)
	account_after += 10
	check(table._remaining == [2, 0] and table._deal.text == "New game" and Progression.credits() == account_after,
		"Taking the last card ends the game and pays the final capture")
	await _click(table._back)
	check(Music.current_path == old_track and get_tree().current_scene.scene_file_path.ends_with("mini_games.tscn")
		and Progression.sabacc_war_table().is_empty(),
		"Calling the game clears the finished session, keeps the earnings, and resumes the soundtrack")

	await _size(540, 960)
	var chapter := CardDB.chapter("ep4_ch1_tatooine")
	var run := CampaignRun.start(chapter, "SEC_015", 82)
	for seed_value in 100:
		run = CampaignRun.start(chapter, "SEC_015", seed_value)
		if "cantina_war" in CampaignRun.route(chapter, run)["map"]["edges"]:
			break
	run["current"] = "cantina_duel"
	run["credits"] = 30
	run["war_table"] = {"version": war.TABLE_VERSION, "decks": [[6, 1], [4, 2]]}
	Save.set_run(run)
	await _go("chapter", {"chapter_id": chapter["id"]})
	var chapter_map := get_tree().current_scene
	await _click(chapter_map._nodes["cantina_war"])
	table = get_tree().current_scene
	await _click(table._deal)
	await _wait(1.0)
	check(int(Save.run()["credits"]) == 40 and Progression.credits() == account_after and table._amount.text == "40",
		"The campaign table pays into the run wallet only")
	await _click(table._back)
	check(Save.run()["current"] == "cantina_war" and get_tree().current_scene.scene_file_path.ends_with("chapter_map.tscn"),
		"Leaving the Tatooine table completes the node and returns to the chapter map")
	for answer in ["Yes", "No"]:
		chapter_map = get_tree().current_scene
		var choice_node := CampaignRun.node_by_id(chapter, "black_sphere")
		if not chapter_map._nodes.has("black_sphere"):
			chapter_map._nodes["black_sphere"] = preload("res://ui/screens/chapter_map.gd").NodeButton.new()
			chapter_map.body.add_child(chapter_map._nodes["black_sphere"])
		chapter_map._nodes["black_sphere"].state = "available"
		chapter_map._open_node(choice_node)
		await _wait(0.85)
		var card := chapter_map._panel.find_child(answer + "Card", true, false) as TextureButton
		check(card != null and not card.disabled, "%s artwork is an active card" % answer)
		if card:
			if answer == "Yes":
				await _shot("sabacc-event-choices")
				await _size(1280, 720)
				await _shot("sabacc-event-choices-landscape")
			await _click(card)
			await _wait(1.4)
			check(Save.run()["current"] == "black_sphere", "%s card resolves the event by pointer input" % answer)
			var advance := _button(chapter_map, "Continue")
			check(advance != null, "The flipped card announces its consequence until dismissed")
			if advance:
				await _shot("sabacc-event-outcome-" + answer.to_lower())
				await _click(advance)


func _test_campaign_update() -> void:
	await _size(570, 1080)
	Sabacc.settings["music_volume"] = 0.5
	Sabacc.settings["music_enabled"] = true
	Music._apply()
	var quiet := Music.player.volume_db
	var track := Music.current_path
	await _go("res://ui/screens/boot.tscn")
	var boot := get_tree().current_scene
	check(boot.scene_file_path.ends_with("boot.tscn") and Music.player.volume_db >= quiet + 15.0
		and Music.current_path == track, "The logo boosts the current track without restarting it")
	await _click(boot)
	await _wait(0.8)
	check(get_tree().current_scene.scene_file_path.ends_with("welcome.tscn") and is_equal_approx(Music.player.volume_db, quiet),
		"Skipping the logo fades to the regular menu level")
	Sabacc.settings["music_enabled"] = false
	Music._apply()
	check(not Music.player.playing, "The startup boost respects the music setting")
	check(SpotlightFlow.start("sor_luke").is_empty(), "An unowned Spotlight deck cannot start a run")
	check(Progression.claim_starting_set("SOR"), "Selecting Spark of Rebellion grants the Spotlight pair")

	var chapter := CardDB.chapter("ep4_ch1_tatooine")
	var boss: Dictionary = chapter["nodes"].filter(func(node): return node["type"] == "boss")[0]
	var on_route: Array = chapter["map"]["edges"].keys().filter(func(id): return boss["id"] in chapter["map"]["edges"][id])
	var rewards := {}
	for size in [8, 12]:
		for seed_value in range(40):
			var saga := CampaignRun.start(chapter, chapter["leader_options"][0], seed_value)
			if CampaignRun.completion_pack_size(saga, chapter) != size:
				continue
			saga["current"] = on_route[0]
			Save.set_run(saga)
			var battle := Match.new()
			battle.setup(CardDB.lib, CampaignRun.match_config(saga, chapter, boss, {}))
			battle.set_winner(0, "test")
			var result := CampaignFlow.on_match_end({"chapter_id": chapter["id"], "node_id": boss["id"]}, battle)
			var scenes: Array = result.get("backgrounds", [])
			check(scenes.size() == (2 if size == 8 else 1) and ("saga_docking_94_icon" in scenes) == (size == 8)
				and scenes.all(func(id): return Cosmetics.unlocked("background:" + id)),
				"Each Tatooine victory earns a different scene and only the first grants the Docking Bay icon")
			rewards[size] = result.get("pack", "")
			break
	for size in [8, 12]:
		var id: String = rewards.get(size, "")
		var packs := Progression.packs().filter(func(pack): return pack["id"] == id)
		check(packs.size() == 1 and packs[0]["cards"].size() == size and packs[0]["cards"].all(func(cid):
			return CardDB.card(cid).get("set") == packs[0]["set"]), "Saga granted a %d-card pack from a single set" % size)
		if packs.size() == 1:
			Progression.tear(id)
			for index in packs[0]["cards"].size():
				Progression.reveal(id, index)
			check(packs[0]["revealed"].size() == size, "The %d-card Saga pack reveals every slot" % size)

	var run := SpotlightFlow.start("sor_luke")
	check(not run.is_empty() and SpotlightRun.deck_size(run) == 20, "An owned Spotlight starts with an abbreviated deck")
	var first: String = SpotlightRun.available_nodes(run)[0]
	SpotlightRun.on_battle_end(run, first, true, 0, CardDB.lib)
	run["pending_reward"] = {}
	SpotlightFlow.save_run(run)
	await _go("spotlight_run", {"deck_id": run["deck_id"]})
	var screen := get_tree().current_scene
	var shops := SpotlightRun.available_nodes(run).filter(func(id): return SpotlightRun.node(run, id)["type"] == "shop")
	check(not shops.is_empty(), "The opening battle unlocks a market route")
	if shops.is_empty():
		return
	await _click(screen._nodes[shops[0]])
	var trade := _button(screen, "Trade one card")
	check(trade != null and not trade.disabled, "The generated market offers a card exchange")
	if not trade or trade.disabled:
		return
	var count := SpotlightRun.deck_size(run)
	await _click(trade)
	await _click(_find_card(screen))
	await _click(_find_card(screen))
	check(shops[0] in run.get("shop_traded", []) and SpotlightRun.deck_size(run) == count,
		"A portrait market trade swaps cards without changing deck size")


func _test_trigger_picker() -> void:
	await _size(570, 1280)
	var options := range(18)
	var labels := options.map(func(i): return "Ability %02d · Choose a friendly unit and give it an Experience token" % i)
	var choice := ChoicePanel.open(self, Match.new(), {"kind": "option", "op": "_ordered_triggers", "min": 1,
		"prompt": "Choose the next attack ability to resolve", "options": options, "labels": labels})
	var submitted: Array = []
	choice.submitted.connect(func(selection): submitted.assign(selection))
	await _wait(0.3)
	var scroll: ScrollContainer = choice.find_children("*", "ScrollContainer", true, false).front()
	var final_button := _button(choice, "Ability 17")
	check(scroll.get_v_scroll_bar().visible and final_button != null, "Long trigger lists can scroll on portrait layouts")
	if final_button:
		scroll.ensure_control_visible(final_button)
		await _wait(0.3)
		await _click(final_button)
	check(submitted == [17], "A player can scroll and select the last trigger")


func _test_tie_advanced_target_picker() -> void:
	for scenario in ["portrait", "landscape", "no_target"]:
		var portrait: bool = scenario != "landscape"
		var no_target: bool = scenario == "no_target"
		await _size(570 if portrait else 1280, 1280 if portrait else 720)
		var rules := RuleSet.premier()
		rules.aspect_penalties = false
		rules.allow_mulligan = false
		rules.starting_hand = 0
		rules.starting_resources = 0
		var preplaced: Array = [{"id": "SOR_237"}]
		if not no_target:
			preplaced.append_array([{"id": "SOR_128", "ready": false}, {"id": "SOR_225"}])
		await _go("match", {"cfg": {"rules": rules, "seed": 31, "first": 0, "players": [
			{"leader": "SOR_010", "base": "SOR_023", "ai": false, "bonus_hand": ["SOR_231"],
				"deck": ["SOR_225", "SOR_225", "SOR_225", "SOR_225"], "extra_resources": 4,
				"preplaced": preplaced},
			{"leader": "SOR_005", "base": "SOR_029", "ai": false},
		]}})
		var screen := get_tree().current_scene
		var battle: Match = screen.m
		var tie: CardInst = battle.players[0].hand[0]
		for _i in 18:
			if not screen.busy and screen.hand.cards.has(tie.uid):
				break
			await _wait(0.1)
		check(not screen.busy and screen.hand.cards.has(tie.uid), "TIE Advanced match can accept input")
		if screen.busy or not screen.hand.cards.has(tie.uid):
			continue
		var card: CardView = screen.hand.cards[tie.uid]
		await _wait(0.45)
		await _drag_hand_card_to_board(card)
		if no_target:
			var notice: Label
			for _i in 18:
				notice = screen.fx_layer.find_children("*", "Label", true, false).filter(func(label):
					return label.text == "TIE ADVANCED: NO OTHER FRIENDLY IMPERIAL UNIT IN PLAY.").front() if screen.fx_layer.find_children("*", "Label", true, false).any(func(label):
					return label.text == "TIE ADVANCED: NO OTHER FRIENDLY IMPERIAL UNIT IN PLAY.") else null
				if notice:
					break
				await _wait(0.1)
			check(tie.in_play() and not screen.prompt_bar.visible and battle.pending.is_empty() and battle.active == 1,
				"With no eligible unit, TIE Advanced plays and the turn continues")
			check(notice != null, "The board explains why no Experience was granted")
			if notice and DisplayServer.get_name() != "headless":
				await _wait(0.35)
				await _shot("tie-advanced-no-eligible-imperial")
			continue
		for _i in 18:
			if screen.prompt_bar.visible:
				break
			await _wait(0.1)
		check(tie.in_play() and screen.prompt_bar.visible, "Dragging TIE Advanced onto the board opens its required target prompt")
		if not screen.prompt_bar.visible:
			continue
		var rebel: CardInst = battle.players[0].units[0]
		var ground: CardInst = battle.players[0].units[1]
		var space: CardInst = battle.players[0].units[2]
		check(screen.tokens[ground.uid].highlight == UnitToken.Hi.TARGET and screen.tokens[space.uid].highlight == UnitToken.Hi.TARGET
			and screen.tokens[rebel.uid].highlight == UnitToken.Hi.NONE, "Board highlights eligible Imperials in both arenas")
		if DisplayServer.get_name() != "headless":
			await _shot("tie-advanced-%s-targets" % ("portrait" if portrait else "landscape"))
		await _click(screen.tokens[rebel.uid], Vector2(0.5, 0.35))
		check(screen.prompt_bar.visible and rebel.upgrades.is_empty(), "Tapping a non-Imperial leaves the prompt open")
		var target := ground if portrait else space
		await _click(screen.tokens[target.uid], Vector2(0.5, 0.35))
		check(battle.pending.is_empty() and not screen.prompt_bar.visible and target.upgrades.size() == 2,
			"Selecting a highlighted Imperial gives it both Experience tokens")


func _drag_hand_card_to_board(card: CardView) -> void:
	var start := card.get_global_transform_with_canvas() * (card.size * Vector2(0.5, 0.22))
	var finish := get_viewport().get_visible_rect().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = start
	press.global_position = start
	get_viewport().push_input(press, true)
	await get_tree().process_frame
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = finish
	motion.global_position = finish
	motion.relative = finish - start
	get_viewport().push_input(motion, true)
	await get_tree().process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = finish
	release.global_position = finish
	get_viewport().push_input(release, true)

func _test_aspect_arena() -> void:
	await _size(390, 844)
	Conquest.run = null
	Save.data["conquest"] = {}
	await _go("conquest")
	var setup := get_tree().current_scene
	var icons: HBoxContainer = setup._base_icons
	check(icons.get_child_count() == 6, "Conquest setup shows all six base aspect icons")
	var red := icons.get_child(2) as AspectIcon
	var at := red.get_global_rect().get_center()
	await _mouse(true, at)
	await _mouse(false, at)
	check(setup._starter_aspect == "aggression", "Clicking the aggression icon selects the base color")
	await _shot("conquest-aspect-setup")
	await _click(_button(setup, "Start conquest"))
	check(Conquest.run != null and Conquest.run.fleet(0)["base_aspect"] == "aggression",
		"The game starts with the selected aspect")
	if Conquest.run == null:
		return
	var run := Conquest.run
	var neutral: Array = run.state["worlds"].keys().filter(func(world): return run.state["worlds"][world]["owner"] == -1)
	for world in neutral.slice(0, 2):
		run.state["worlds"][world]["owner"] = 0
	setup._show_commanders("Coruscant")
	var recruit: ModalPanel = get_tree().get_nodes_in_group("conquest_pause").back()
	var option: Button
	for item in recruit.find_children("*", "Button", true, false):
		if item.get_script() == preload("res://ui/kit/conquest_factory_card.gd"):
			option = item
			break
	check(option != null, "The fleet recruitment dialog offers local commanders")
	if option != null:
		recruit._scroll.ensure_control_visible(option)
		await _wait(0.25)
		await _click(option)
		var inspect := _button(recruit, "Commission fleet")
		check(inspect != null, "Commission first opens the leader inspection")
		if inspect != null:
			await _click(inspect)
			var chooser: ModalPanel = get_tree().get_nodes_in_group("conquest_pause").back()
			var rows := chooser.box.get_children().filter(func(child):
				return child is HBoxContainer and child.get_child_count() == 6 and child.get_child(0) is AspectIcon)
			check(not rows.is_empty() and chooser != recruit, "Commissioning opens a six-aspect popup")
			if not rows.is_empty():
				var blue: AspectIcon = rows[0].get_child(0)
				at = blue.get_global_rect().get_center()
				await _mouse(true, at)
				await _mouse(false, at)
				await _shot("conquest-commission-aspect")
				await _click(_button(chooser, "Commission fleet"))
				check(run.fleets(0).size() == 2 and run.fleet(0, 1)["base_aspect"] == "vigilance"
					and run.production_aspects("Coruscant", 0).back() == "vigilance",
					"The new fleet uses its chosen color and sets the shared planet's production palette")

	await _size(1280, 720)
	await _go("hub", {"section": "battles"})
	var hub := get_tree().current_scene
	var arena := _button(hub, "Arena")
	check(arena != null, "Arena is available under Battles")
	if arena == null:
		return
	await _click(arena)
	var lobby := get_tree().current_scene
	check(_button(lobby, "Enter Arena").disabled, "Arena requires a saved player-made Premier deck")
	var opponent := ArenaLadder.rival(CardDB.lib, CardDB.spotlight_for_mode("traditional"), 2)
	check(not opponent.is_empty(), "Published Premier deck pool contains a legal rival")
	if opponent.is_empty():
		return
	var own := {"id": "arena_input_deck", "name": "Arena input deck", "leader": opponent["leader"],
		"base": opponent["base"], "cards": opponent["cards"].duplicate()}
	Save.data["decks"] = [own]
	Save.unlock(Save.deck_list(own) + [own["leader"], own["base"]])
	Save.data["arena"]["wins"] = 2
	await _go("quick", {"arena": true})
	lobby = get_tree().current_scene
	await _shot("arena-lobby")
	var start := _button(lobby, "Enter Arena")
	check(start != null and not start.disabled, "Arena accepts an owned legal player-made deck")
	if start == null or start.disabled:
		return
	await _click(start)
	var match_screen := get_tree().current_scene
	check(Router.params.get("mode") == "arena" and match_screen.m.players[1].ai_level == 0
		and match_screen.m.rules.deck_min == 50 and match_screen.m.rules.aspect_penalties,
		"Arena launches the selected deck against a ranked bot with Premier rules")
	match_screen.m.set_winner(0, "Promotion test")
	match_screen._game_over()
	await _wait(0.45)
	check(Save.data["arena"]["wins"] == 3 and ArenaLadder.tier(3) == 1,
		"An Arena win saves progress and promotes Bronze to Silver")
	var next := _button(match_screen, "Return to Arena")
	if next:
		await _click(next)
		lobby = get_tree().current_scene
		check("Silver" in lobby._arena_info.text and ArenaLadder.rival(CardDB.lib, CardDB.spotlight_for_mode("traditional"), 3)["id"] != opponent["id"],
			"Promotion changes the opponent and the next rank shown")
	var previous := -INF
	for level in ArenaLadder.RANKS.size():
		var wins := level * ArenaLadder.WINS_PER_RANK
		var rival := ArenaLadder.rival(CardDB.lib, CardDB.spotlight_for_mode("traditional"), wins)
		var strength := ArenaLadder.deck_strength(CardDB.lib, rival)
		check(strength >= previous, "Arena promotes to more consistent Premier decks")
		previous = strength
		var rng := RandomNumberGenerator.new()
		rng.seed = 420 + level
		var config := QuickMatch.config_for(own, rival, RuleSet.premier(), ArenaLadder.PROFILES[level], rng)
		config["players"][1]["ai_level"] = level
		var simulation := Match.new()
		simulation.setup(CardDB.lib, config)
		for action in 750:
			if simulation.winner >= 0:
				break
			if simulation.pending.is_empty():
				AiBot.act(simulation)
			else:
				AiBot.choose(simulation)
			simulation.events.clear()
		check(simulation.winner >= 0, "A Premier match completes with the %s Arena bot" % ArenaLadder.RANKS[level])
