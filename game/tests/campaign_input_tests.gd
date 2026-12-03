extends "res://tests/interaction_tests.gd"
## Drives the campaign token and Pilot choices through the live portrait board.


func _run() -> void:
	Save.data = Save.default_data()
	if only == "saga-campaigns":
		await _test_saga_menu_and_completion()
		await _test_deathstar_backgrounds()
		await _test_gm_chapter_access()
		print("SAGA INPUT: %d checks, %d failed" % [checks, failures])
		if failures:
			get_tree().quit(1)
			await get_tree().process_frame
		return
	await _size(570, 1280)
	var pack_id := Progression.grant("Input test", "pack-input-test")
	Progression.tear(pack_id)
	var initial_pack: Dictionary = Progression.packs()[0]
	Save.unlock([initial_pack["cards"][0]])
	await _go("menu")
	var menu := get_tree().current_scene
	check(menu._buttons.get_child(0).get_script().resource_path.ends_with("/menu_button.gd"),
		"Portrait menu uses the redesigned menu buttons")
	check(_button(menu, "Card Packs") == null and _button(menu, "Deck Builder") == null,
		"Card Packs and Deck Builder live inside the Collection Vault")
	await _click(_button(menu, "Collection Vault"))
	var vault := get_tree().current_scene
	check(_button(vault, "Deck Builder") != null, "Collection Vault exposes Deck Builder")
	await _click(_button(vault, "Card Packs"))
	check(_button(vault, "Buy pack").disabled, "Insufficient credits disable pack purchases")
	await _click(_button(vault, "Open packs"))
	var pack_screen := get_tree().current_scene
	var slots: Array = pack_screen._slots.duplicate()
	for slot in slots:
		await _click(slot)
	check(not pack_screen._done.disabled and pack_screen._pack["revealed"].size() == 10,
		"All portrait pack rewards reveal through their artwork and enable collection")
	check(slots[0].get_child(1).text == "Duplicate" and int(initial_pack["refunds"]["0"]) >= 50,
		"An owned card completes its animation as a credit refund")
	await _go("collection")
	vault = get_tree().current_scene
	Progression.award_credits("input-test-funds", 1000)
	var before_purchase := Progression.credits()
	await _click(_button(vault, "Card Packs"))
	await _shot("booster-shop")
	var hoth := _button(vault, "Buy pack · Intro Battle: Hoth")
	var scroll := hoth.get_parent().get_parent() as ScrollContainer
	scroll.ensure_control_visible(hoth)
	await _wait(0.2)
	await _click(hoth)
	var purchased := get_tree().current_scene
	check(purchased._pack["source"] == "Purchased pack" and purchased._pack["set"] == "IBH"
		and purchased._pack["id"] != pack_id and Progression.credits() == before_purchase - Progression.PACK_PRICE,
		"Portrait Vault purchases and opens the selected set pack")
	check(purchased._foil.get_child(0).art != null, "Opening uses the selected set wrapper")
	var chapter := CardDB.chapter("ep4_ch1_tatooine")
	_test_tatooine_route(chapter)
	var node := CampaignRun.node_by_id(chapter, "tusken_raid")
	var run := CampaignRun.start(chapter, "SEC_015", 212)
	run["base_damage"] = 15
	var config := CampaignRun.match_config(run, chapter, node, {})
	config["first"] = 0
	config["players"][1]["ai"] = false
	config["players"][1]["preplaced"] = []
	config["rules"].allow_mulligan = false
	config["rules"].starting_resources = 0
	await _go("match", {"mode": "quick", "title": node["title"], "cfg": config})
	var screen := get_tree().current_scene
	await _finish_setup(screen)
	var m: Match = screen.m
	var krayt := _button(screen.tray, "Krayt Call")
	check(krayt != null and krayt.disabled, "Krayt Call is disabled until an enemy Tusken is in play")
	var tusken := m._new_inst("HMW_224", 1)
	m._put_in_play(tusken, "ground", false)
	for i in 3:
		var trooper := m._new_inst("SOR_128", 1)
		m._put_in_play(trooper, "ground", false)
	screen._sync()
	var four_unit_scale: float = screen.tokens[tusken.uid].scale.x
	var fifth := m._new_inst("SOR_128", 1)
	m._put_in_play(fifth, "ground", false)
	screen._sync()
	check(screen.tokens[fifth.uid].home_pos.y > screen.tokens[tusken.uid].home_pos.y + 40.0,
		"The fifth portrait unit starts a second row in the same arena")
	check(is_equal_approx(screen.tokens[tusken.uid].scale.x, four_unit_scale),
		"Wrapping five units preserves their size on a portrait campaign board")
	for i in 8:
		var trooper := m._new_inst("SOR_128", 1)
		m._put_in_play(trooper, "ground", false)
	screen.coin.holder = 1
	screen.coin.position = screen.coin_pos(1)
	screen._sync()
	await _wait(0.45)
	krayt = _button(screen.tray, "Krayt Call")
	check(krayt != null and not krayt.disabled and krayt.autowrap_mode == TextServer.AUTOWRAP_OFF,
		"Krayt Call is enabled and stays on one line")
	check(screen.tokens.values().all(func(token): return get_viewport().get_visible_rect().encloses(token.get_global_rect())),
		"All units on the crowded board stay on-screen")
	if only == "capture":
		await _shot("krayt-call-button")
	await _click(krayt)
	for i in 40:
		if not screen.busy:
			break
		await _wait(0.15)
	check(screen.prompt_bar.visible and screen.prompt_label.text.begins_with("Krayt Call"),
		"Clicking Krayt Call prompts for the Tusken")
	check(not screen.prompt_bar.get_global_rect().intersects(screen.coin.get_global_rect()),
		"The prompt clears the initiative token")
	if only == "capture":
		await _shot("krayt-call-target")
	screen._submit_targets([m.players[1].base.uid])
	check(screen.prompt_bar.visible and not m.pending.is_empty(), "An invalid target leaves the prompt available")
	await _click(screen.tokens[tusken.uid])
	check(tusken.zone == "hand" and m.pending.is_empty() and m.active == 1, "Clicking the Tusken returns it to hand and hands over the turn")

	await _go("match")
	screen = get_tree().current_scene
	await _finish_setup(screen)
	m = screen.m
	m.active = 0
	m.players[1].is_ai = false
	m.rules.aspect_penalties = false
	var host := m._new_inst("SOR_237", 0)
	m._put_in_play(host, m.arena_for(host), false)
	var pilot := m._new_inst("JTL_058", 0)
	pilot.zone = "hand"
	m.players[0].hand.append(pilot)
	for resource in m.players[0].resources:
		resource.exhausted = false
	screen._sync()
	await _wait(0.45)
	var pilot_card: CardView
	for child in screen.hand.get_children():
		if child is CardView and child.inst == pilot:
			pilot_card = child
			break
	check(pilot_card != null, "Pilot appears in hand")
	if pilot_card:
		await _click(pilot_card)
		var pilot_button := _button(screen, "Play as Pilot")
		check(pilot_button != null, "Clicking a Pilot offers its upgrade action")
		if pilot_button:
			await _click(pilot_button)
			await _wait(0.6)
			await _click(screen.tokens[host.uid])
			check(pilot.attached_to == host and host.has_kw("sentinel"), "Selecting the Vehicle attaches the Pilot")
	if pilot.attached_to == host:
		var turret := m._new_inst("JTL_172", 0)
		m.attach_upgrade(turret, host)
		screen._sync()
		await _wait(0.4)
		var token: UnitToken = screen.tokens[host.uid]
		check(token._attachments == [pilot, turret], "The Vehicle previews both attached cards")
		if only == "capture":
			await _shot("pilot-and-upgrade-board")
		await _click(token)
		var inspectors := get_tree().get_nodes_in_group("back_dismissible").filter(func(c): return c is InspectOverlay)
		check(inspectors.size() == 1, "Clicking the Vehicle opens the inspection overlay")
		if inspectors.size() == 1:
			var inspector: InspectOverlay = inspectors[0]
			var selector := inspector._attachment_picker
			check(selector != null and selector.item_count == 3 and inspector._inst == host,
				"Inspection starts on the Vehicle and lists both attachments")
			if selector and selector.item_count == 3:
				check(inspector._carousel_previews.all(func(preview): return preview.visible and preview.texture != null),
					"Host inspection shows both holographic neighbors")
				var center := inspector._card.home_pos + inspector._card.base_size() * inspector._card.home_scale * 0.5
				await _drag(center, center - Vector2(130, 0))
				await _wait(0.35)
				check(inspector._inst == pilot, "Dragging left moves from host to Pilot")
				await _click(inspector._carousel_arrows[1])
				check(inspector._inst == turret, "Next arrow moves from Pilot to upgrade")
				await _click(inspector._carousel_arrows[1])
				check(inspector._inst == host, "The carousel wraps back to the host")
				var finger_down := InputEventScreenTouch.new()
				finger_down.index = 3
				finger_down.position = center
				finger_down.pressed = true
				get_viewport().push_input(finger_down, true)
				var duplicate_press := InputEventMouseButton.new()
				duplicate_press.button_index = MOUSE_BUTTON_LEFT
				duplicate_press.position = center
				duplicate_press.pressed = true
				get_viewport().push_input(duplicate_press, true)
				var finger_drag := InputEventScreenDrag.new()
				finger_drag.index = 3
				finger_drag.position = center + Vector2(88, 0)
				finger_drag.relative = Vector2(88, 0)
				get_viewport().push_input(finger_drag, true)
				var finger_up := InputEventScreenTouch.new()
				finger_up.index = 3
				finger_up.position = center + Vector2(130, 0)
				get_viewport().push_input(finger_up, true)
				duplicate_press.pressed = false
				duplicate_press.position = finger_up.position
				get_viewport().push_input(duplicate_press, true)
				await _wait(0.35)
				check(inspector._inst == turret, "Touch swipe navigates once with mouse emulation active")
				await _click(inspector._carousel_arrows[1])
				var preview_edge: Vector2 = inspector._card.get_global_rect().get_center()
				preview_edge.x = inspector._card.get_global_rect().end.x + 18
				await _drag(preview_edge, preview_edge - Vector2(130, 0))
				await _wait(0.35)
				check(inspector._inst == pilot, "Dragging from the edge of a background card advances the carousel")
				await _click(selector)
				check(selector.get_popup().visible, "The attachment selector opens via portrait input")
				if only == "capture":
					await _shot("pilot-and-upgrade-selector")
				selector.get_popup().hide()
				selector.select(1)
				selector.item_selected.emit(1)
				check(inspector._inst == pilot and "Attached unit gains Sentinel" in _printed_ability(inspector),
					"Pilot inspection displays the active Piloting text")
				if only == "capture":
					await _shot("attached-pilot-inspection")
				selector.select(2)
				selector.item_selected.emit(2)
				check(inspector._inst == turret and "Deal 1 damage" in _printed_ability(inspector),
					"Upgrade inspection displays its printed ability")
				selector.select(0)
				selector.item_selected.emit(0)
				check(inspector._inst == host, "The attachment selector returns to the host")
			await _click(_button(inspector, "Close"))
		m.active = 0
		m.push_frame([{"op": "defeat", "t": {"s": "choose", "kind": "upgrade"}}], {"ctl": 0})
		m.pump()
		screen._step()
		await _wait(0.6)
		var pickers := screen.find_children("*", "ChoicePanel", true, false)
		check(pickers.size() == 1, "An upgrade target opens a card picker")
		if pickers.size() == 1:
			var picker: ChoicePanel = pickers[0]
			await _click(picker._views[pilot.uid])
			await _click(_button(picker, "Confirm"))
			check(pilot.zone == "discard" and not host.has_kw("sentinel"), "The chosen upgrade is removed")
			check(screen.tokens[host.uid]._attachments == [turret],
				"The attachment previews update when the Pilot is defeated")
	m.active = 0
	var base := m._new_inst("LOF_028", 0)
	base.zone = "base"
	m.players[0].base = base
	screen.hud[0].bind(m.players[0])
	var payer := m._new_inst("SOR_095", 0)
	m._put_in_play(payer, "ground", false)
	m.players[0].force_token = false
	screen._sync()
	await _wait(0.35)
	var tile: Control = screen.hud[0].base_view
	var from := tile.get_global_rect().get_center()
	await _drag(from, from + Vector2(0, -45))
	await _wait(0.4)
	var use := _button(screen, "Action [exhaust a friendly unit]")
	check(use != null and not use.disabled, "Dragging the base opens its legal action")
	if use:
		await _click(use)
		await _click(screen.tokens[payer.uid])
		check(payer.exhausted and m.players[0].force_token, "Tomb of Eilram exhausts the chosen unit and grants the Force")
	m.active = 0
	var drag_pilot := m._new_inst("JTL_058", 0)
	drag_pilot.zone = "hand"
	m.players[0].hand.append(drag_pilot)
	for resource in m.players[0].resources:
		resource.exhausted = false
	screen._sync()
	await _wait(0.45)
	for child in screen.hand.get_children():
		if child is CardView and child.inst == drag_pilot:
			await _drag(child.get_global_rect().get_center(), screen.tokens[host.uid].get_global_rect().get_center())
			break
	await _wait(0.55)
	check(drag_pilot.attached_to == host and m.pending.is_empty(), "Dragging a hand Pilot onto a Vehicle attaches without a picker")
	if drag_pilot.is_pilot_upgrade():
		m.defeat(drag_pilot)
		m.pump()
	m.active = 0
	var leader := m._new_inst("JTL_006", 0)
	leader.zone = "leader"
	m.players[0].leader = leader
	for i in 6 - m.players[0].resources.size():
		m.move_to_resources(0, m.players[0].deck[0])
	screen.hud[0].bind(m.players[0])
	screen._sync()
	await _wait(0.5)
	await _drag(screen.hud[0].leader_view.get_global_rect().get_center(), screen.tokens[host.uid].get_global_rect().get_center())
	for i in 50:
		if not screen.busy:
			break
		await _wait(0.15)
	check(leader.attached_to == host and host.is_leader_unit(), "Dragging the leader tile deploys it directly onto a Vehicle")
	if leader.attached_to == host:
		var leader_inspect := InspectOverlay.open(screen, leader.id, Rect2(), leader)
		check(leader_inspect._back and not leader_inspect._leader_face_preview.visible and "Create 2 TIE Fighter tokens" in _printed_ability(leader_inspect),
			"A deployed Pilot leader shows its printed upgrade face and ability")
		await _wait(0.4)
		await _click(_button(leader_inspect, "Close"))
		check(not is_instance_valid(leader_inspect), "Close dismisses the deployed Pilot inspector")
	m.active = 0
	for i in 6 - m.players[0].resources.size():
		m.move_to_resources(0, m.players[0].deck[0])
	for resource in m.players[0].resources:
		resource.exhausted = false
	for held in m.players[0].hand.duplicate():
		m._remove_from_zones(held)
		held.zone = "discard"
		m.players[0].discard.append(held)
	var fortification := m._new_inst("HMW_095", 0)
	fortification.zone = "hand"
	m.players[0].hand.append(fortification)
	screen._sync()
	await _wait(0.5)
	check(not screen.busy and not screen._legal_for(fortification.uid, "play").is_empty(), "Fortification can be played before dragging")
	for child in screen.hand.get_children():
		if child is CardView and child.inst == fortification:
			var grab: Vector2 = child.get_global_transform_with_canvas() * (child.size * Vector2(0.5, 0.3))
			if only == "capture":
				await _shot("fortification-before-drag")
			await _drag(grab, tile.get_global_rect().get_center())
			break
	for i in 50:
		if not screen.busy:
			break
		await _wait(0.15)
	var tab: Button = screen.hud[0].fortification_tab
	check(fortification.attached_to == base, "Dragging Fortify onto the base attaches it")
	check(tab.visible and tab.text == fortification.name(), "The base displays the named Fortification attachment")
	if tab.visible:
		m.active = 0
		screen._sync()
		await _click(tab)
		check(_button(screen, "Inspect " + fortification.name()) != null, "Fortification tab opens the attached card")

		var fort_action := _button(screen, "Action [defeat this upgrade]")
		check(fort_action != null and not fort_action.disabled, "Fortification tab offers its printed action")
		if fort_action:
			await _click(fort_action)
			await _wait(0.5)
			await _click(screen.tokens[payer.uid])
			check(fortification.zone == "discard" and payer.flags.get("skip_regroup_ready", false) and not tab.visible,
				"Using the Fortification action applies its effect and removes the tab")

	var cantina_run := CampaignRun.start(chapter, chapter["leader_options"][0], 616)
	cantina_run["credits"] = 50
	cantina_run["base_damage"] = 10
	cantina_run["current"] = "tusken_raid"
	var routed := CampaignRun.route(chapter, cantina_run)
	var bypass: Array = CampaignRun.available_nodes(cantina_run, routed).filter(func(id): return id.begins_with("bypass_"))
	check(bypass.size() == 1, "The first Tatooine event can be bypassed")
	if not bypass.is_empty():
		CampaignRun.complete_node(cantina_run, bypass[0])
	Save.set_run(cantina_run)
	var wallet_before := Progression.credits()
	await _go("chapter", {"chapter_id": chapter["id"]})
	var map := get_tree().current_scene
	if only == "capture":
		await _shot("tatooine-route")
	await _click(map._nodes["sandcrawler"])
	if only == "capture":
		await _shot("tatooine-sandcrawler")
	var repair := _button(map, "Repair up to 8 base damage")
	check(repair != null and not repair.disabled, "Sandcrawler offers a repair for run credits")
	if repair:
		await _click(repair)
		await _wait(1.5)
		check(Save.run()["credits"] == 30 and Save.run()["base_damage"] == 2
			and "sandcrawler" not in Save.run()["visited"] and Progression.credits() == wallet_before,
			"Sandcrawler spends 20 from the run and keeps the shop open")
		var recruit := _button(map, "Recruit the five-card Jawa crew")
		if recruit:
			await _click(recruit)
		check(Save.run()["credits"] == 5 and Save.run()["deck"].size() == 25, "Recruit the full Jawa package after repairing")
		await _click(_button(map, "Continue"))
		await _wait(1.5)
		check("sandcrawler" in Save.run()["visited"] and "homestead" in routed["map"]["edges"][CampaignRun.available_nodes(Save.run(), routed)[0]],
			"Continuing leaves the shop for the branch before the homestead")

	var deck: Dictionary = CardDB.spotlight_for_mode("traditional")[0]
	var crowded := QuickMatch.config_for(deck, deck, RuleSet.premier(), "tempo", RandomNumberGenerator.new())
	crowded["rules"].allow_mulligan = false
	crowded["players"][1]["ai"] = false
	await _go("match", {"mode": "quick", "cfg": crowded})
	screen = get_tree().current_scene
	await _finish_setup(screen)
	for player in 2:
		for _i in 5:
			var ground: CardInst = screen.m._new_inst("SOR_128", player)
			var space: CardInst = screen.m._new_inst("SOR_237", player)
			screen.m._put_in_play(ground, "ground", false)
			screen.m._put_in_play(space, "space", false)
	screen._sync()
	await _wait(0.6)
	for token: UnitToken in screen.tokens.values():
		var key := token.inst.zone + "_" + str(token.inst.controller)
		check(screen.arena_rects[key].encloses(token.get_global_rect()), "Crowded portrait unit stays in its own arena and side")
	if only == "capture":
		await _shot("portrait-crowded-arenas")
	await _test_search_budget(screen)

	print("CAMPAIGN INPUT: %d checks, %d failed" % [checks, failures])
	if failures:
		get_tree().quit(1)


func _test_search_budget(screen) -> void:
	var m: Match = screen.m
	var choices: Array[CardInst] = []
	for id in ["SOR_049", "SOR_095", "SOR_225"]:
		var unit := m._new_inst(id, 0)
		unit.zone = "deck"
		choices.append(unit)
		m.players[0].deck.push_front(unit)
	var reinforcement := m._new_inst("SOR_104", 0)
	m.push_ability(reinforcement, reinforcement.abilities_with("event")[0])
	m.pump()
	for node in screen.find_children("*", "Control", true, false):
		if node is ChoicePanel:
			node.get_parent().queue_free()
	await get_tree().process_frame
	screen._choice_open = false
	check(m.pending.get("kind") == "search" and m.pending.get("src") == reinforcement.uid,
		"U-Wing Reinforcement queues the expected live search")
	if m.pending.get("kind") != "search":
		return
	screen._show_pending()
	await _wait(0.35)
	var panel: ChoicePanel
	for node in screen.find_children("*", "Control", true, false):
		if node is ChoicePanel and node.pending.get("src") == reinforcement.uid:
			panel = node
			break
	check(panel != null, "U-Wing Reinforcement shows the portrait search picker")
	if panel == null:
		return
	var shown := choices.all(func(card): return panel._views.has(card.uid))
	check(shown, "The three staged reinforcement cards appear in the live picker")
	if not shown:
		return
	await _click(panel._views[choices[0].uid])
	await _click(panel._views[choices[1].uid])
	check(panel._confirm.disabled and "8/7" in panel._count.text, "The picker shows the cost and blocks an over-budget group")
	if only == "capture":
		await _shot("search-combined-cost")
	await _click(panel._views[choices[0].uid])
	await _click(panel._views[choices[2].uid])
	check(not panel._confirm.disabled and "3/7" in panel._count.text, "Removing a card enables a valid search group")
	await _click(panel._confirm)
	check(choices[1].in_play() and choices[2].in_play() and choices[0].zone == "deck", "Tapping Confirm plays the selected reinforcements")


func _printed_ability(inspector: InspectOverlay) -> String:
	return inspector._panels[1].get_child(0).get_child(0).get_child(1).text


func _test_tatooine_route(chapter: Dictionary) -> void:
	var run := CampaignRun.start(chapter, "SEC_015", 212)
	check(run["deck"].size() == 20 and CampaignRun.available_nodes(run, chapter) == ["tusken_raid"], "20-card deck starts on the mandatory raid")
	var legacy := run.duplicate()
	legacy.erase("route_version")
	check(CampaignFlow.needs_new_route(legacy, chapter) and not CampaignFlow.needs_new_route(run, chapter),
		"Old saves restart on the new route")
	var raid := CampaignRun.node_by_id(chapter, "tusken_raid")
	var cfg := CampaignRun.match_config(run, chapter, raid, {})
	check(cfg["players"][0]["deck"].size() == 18 and not cfg["rules"].aspect_penalties, "Opening allies come from the deck and aspects cost nothing")
	var m := Match.new()
	m.setup(CardDB.lib, cfg)
	var luke: CardInst = m.players[0].units.filter(func(card): return card.id == "HMW_208")[0]
	m.exhaust(luke, false)
	check(luke.exhausted and m.attack_targets(luke).is_empty(), "Luke remains incapacitated")
	check(m.deal_damage(m.players[1].base, 99, luke) == 0, "Enemy base cannot bypass the survival objective")
	m.round_num = 4
	m.end_round()
	check(m.winner == -1 and luke.exhausted, "Luke stays exhausted entering round five")
	m.end_round()
	check(m.winner == 0 and m.round_num == 5, "Raid clears only at the end of round five")
	Save.set_run(run)
	var params := {"chapter_id": chapter["id"], "node_id": raid["id"], "run_id": run["reward_id"]}
	var result := CampaignFlow.on_match_end(params, m)
	check(result.get("pickups") == ["HMW_261", "SOR_053"] and run["credits"] == 50 and run["deck"].size() == 22,
		"Raid awards Ben, the lightsaber and battle credits")
	CampaignFlow.on_match_end(params, m)
	check(run["credits"] == 50 and run["deck"].size() == 22, "The result cannot award its rewards twice")
	var shop := CampaignRun.node_by_id(chapter, "sandcrawler")
	var offers: Array = shop["offers"]
	check(CampaignRun.buy_service(run, chapter, shop, offers[1], "HMW_208") and run["deck"].count("HMW_208") == 2,
		"Sandcrawler duplicates a selected card")
	check(not CampaignRun.buy_service(run, chapter, shop, offers[1], "HMW_208"), "Duplication cannot be charged twice")
	check(CampaignRun.buy_service(run, chapter, shop, offers[3], "HMW_261"), "Sandcrawler buys permanent Experience")
	var homestead := CampaignRun.node_by_id(chapter, "homestead")
	m = Match.new()
	m.setup(CardDB.lib, CampaignRun.match_config(run, chapter, homestead, {}))
	var survivor: CardInst = m.players[0].units.filter(func(card): return card.id == "HMW_261")[0]
	check(survivor.upgrades.size() == 1, "Experience carries into the next battle on a starting unit")
	var duel := CampaignRun.node_by_id(chapter, "cantina_duel")
	m = Match.new()
	m.setup(CardDB.lib, CampaignRun.match_config(run, chapter, duel, {}))
	while not m.pending.is_empty():
		AiBot.choose(m)
	m.defeat(m.players[1].units[0])
	m.pump()
	while not m.pending.is_empty():
		AiBot.choose(m)
	check(m.winner == 0, "Defeating the deployed Greedo wins the duel")
	m = Match.new()
	m.setup(CardDB.lib, CampaignRun.match_config(run, chapter, duel, {}))
	while not m.pending.is_empty():
		AiBot.choose(m)
	m.defeat(m.players[0].units[0])
	m.pump()
	check(m.winner == 1, "Losing Han loses the duel")
	var finale := CampaignRun.node_by_id(chapter, "docking_bay")
	m = Match.new()
	m.setup(CardDB.lib, CampaignRun.match_config(run, chapter, finale, {}))
	var first_wave_count: int = m.players[1].units.size()
	for round_index in range(1, 8):
		m.end_round()
		check(m.winner == -1 and m.round_num == round_index + 1, "Docking Bay holds until the end of round eight")
	check(m.players[1].units.size() == first_wave_count + 7, "Four scripted waves enter the ground arena")
	m.end_round()
	check(m.winner == 0 and m.round_num == 8, "Eight rounds clear the escape")
	run["current"] = "mos_eisley_escape"
	params["node_id"] = finale["id"]
	var reward := CampaignFlow.on_match_end(params, m)
	check(run["status"] == "won" and Save.is_cleared(chapter["id"]) and not str(reward.get("pack", "")).is_empty(),
		"The escape clears the chapter and grants a booster")
	check(CampaignFlow.can_continue(run, chapter["next_chapter"]) and is_equal_approx(CampaignFlow.multiplier(run), 1.5),
		"The escape unlocks the next chapter and the consecutive-run multiplier")


func _finish_setup(screen: Control) -> void:
	for i in 12:
		_resolve_setup(screen)
		if not screen.m.pending.is_empty() and screen.m.pending["player"] == 1:
			AiBot.choose(screen.m)
			screen._step()
		await _wait(0.5)
		if screen.m.phase == "action" and screen.m.pending.is_empty() and not screen.busy:
			break
	check(screen.m.phase == "action" and not screen.busy, "Battle setup reaches the action phase")



func _test_saga_menu_and_completion() -> void:
	await _go("episodes")
	var episodes := get_tree().current_scene
	for number in range(6):
		var tile: Button = episodes._grid.get_child(number)
		check(not tile.disabled, "Episode %d is selectable" % (number + 1))
	await _click(episodes._grid.get_child(1))
	check(_button(episodes, "Chapter 1 · The Assassin’s Trail") != null, "Episode II lists its first chapter")
	var chapter_three := _button(episodes, "Chapter 3 · The Battle of Geonosis")
	check(chapter_three != null and chapter_three.disabled, "The Geonosis chapter is gated by the earlier chapters")
	var chapter := CardDB.chapter("ep3_ch3_mustafar")
	var leader: String = chapter["leader_options"][0]
	var run := CampaignRun.start(chapter, leader, 71)
	var routed := CampaignRun.route(chapter, run)
	var rows: Array = routed["map"]["rows"]
	run["current"] = rows[rows.size() - 2][0]
	Save.set_run(run)
	var finale := CampaignRun.node_by_id(routed, "boss")
	var battle := Match.new()
	battle.setup(CardDB.lib, CampaignRun.match_config(run, routed, finale, CampaignFlow.treasures_for(chapter)))
	battle.round_num = int(finale["objective"]["params"]["rounds"])
	battle.objective.on_round_end(battle)
	var result := CampaignFlow.on_match_end({"chapter_id": chapter["id"], "node_id": finale["id"],
		"run_id": run["reward_id"]}, battle)
	check(result.get("story_defeat", false) and Save.is_cleared(chapter["id"]),
		"The Mustafar story defeat clears and saves the chapter")
	var pack_id: String = result.get("pack", "")
	var packs := Progression.packs().filter(func(pack): return pack["id"] == pack_id)
	check(packs.size() == 1 and packs[0]["cards"].all(func(card): return card in chapter["reward_pool"]),
		"The chapter earns an official-card booster drawn from its theme")
	await _go("reward", result)
	var rewards := get_tree().current_scene
	check(_button(rewards, "Campaign pack earned") != null, "The story completion screen links to the earned pack")


func _test_deathstar_backgrounds() -> void:
	var chapter := CardDB.chapter("ep4_ch2_deathstar")
	var route_params := {"chapter_id": chapter["id"]}
	Save.set_run({})
	await _go("chapter", route_params)
	check(get_tree().current_scene.bg._location == "saga_deathstar_hangar",
		"The Death Star chapter opens on the hangar")

	var run := CampaignRun.start(chapter, chapter["leader_options"][0], 37)
	var routed := CampaignRun.route(chapter, run)
	var edges: Dictionary = routed["map"]["edges"]
	for predecessor in edges:
		if "garbage_compactor" in edges[predecessor]:
			run["current"] = predecessor
			break
	Save.set_run(run)
	await _go("chapter", route_params)
	var screen := get_tree().current_scene
	screen._open_node(CampaignRun.node_by_id(routed, "garbage_compactor"))
	check(screen.bg._location == "saga_deathstar_hangar", "Previewing the compactor keeps the map in the hangar")
	await _wait(0.5)
	var engage := _button(screen, "Engage")
	check(engage != null, "Filthy Dianoga encounter can be entered from the map")
	if engage == null:
		return
	await _click(engage)
	await _wait(0.5)
	var battle := get_tree().current_scene
	check(Router.params.get("theme") == "saga_ep4_trash_compactor"
		and battle.theme_bg._film.texture == Cosmetics.background_texture("saga_ep4_trash_compactor")
		and battle.theme_bg._film.texture != null,
		"The Filthy Dianoga battle uses the trash compactor art")

	run["current"] = "garbage_compactor"
	Save.set_run(run)
	await _go("chapter", route_params)
	check(get_tree().current_scene.bg._location == "saga_deathstar_hangar",
		"The Death Star chapter returns to the hangar after the compactor fight")


func _test_gm_chapter_access() -> void:
	var normal_run := Save.run().duplicate(true)
	await _go("settings")
	get_tree().current_scene._commit_gm(true)
	check(Save.run().is_empty(), "GM mode starts with its own campaign save")
	await _go("episodes")
	var screen := get_tree().current_scene
	for number in CardDB.episodes:
		screen._show_episode(number)
		await get_tree().process_frame
		for chapter in CampaignFlow.episode_data(number)["chapters"]:
			var button := _button(screen._detail, "Chapter %d ·" % int(chapter["number"]))
			check(button != null and not button.disabled, "GM mode opens %s" % chapter["id"])

	var chapter := CardDB.chapter("ep2_ch3_geonosis")
	Save.clear_chapter(chapter["id"])
	CampaignFlow.start_run(chapter, chapter["leader_options"][0])
	await _go("settings")
	get_tree().current_scene._commit_gm(false)
	check(Save.run() == normal_run and not Save.is_cleared(chapter["id"]) and not CampaignFlow.chapter_unlocked(chapter),
		"Normal campaign progress resumes when GM testing ends")
