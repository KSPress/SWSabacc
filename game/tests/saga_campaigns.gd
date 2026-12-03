extends "res://tests/campaign_balance.gd"

func _init() -> void:
	lib.load_file("res://ip/data/cards.json")
	lib.load_file("res://data/custom_cards.json", true)
	var args := OS.get_cmdline_user_args()
	var select_episode := args.size() > 1 and args[1].is_valid_int()
	for number in range(1, 7):
		if select_episode and number != int(args[1]):
			continue
		var path := "res://data/campaign/ep%d.json" % number
		var episode: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var chapters: Array = episode["chapters"]
		check(chapters.size() == 3, "Episode %d has three chapters" % number)
		for i in chapters.size():
			var chapter: Dictionary = chapters[i]
			var next: String = chapters[i + 1]["id"] if i + 1 < chapters.size() else ""
			check(chapter.get("next_chapter", "") == next, "%s links to the next chapter" % chapter["id"])
			check_route(chapter)
			if "play_routes" in args and (args.size() < 3 or args[2] == chapter["id"]):
				for leader in chapter["leader_options"]:
					var cleared := 0
					for seed_value in [10, 37, 71]:
						if play_chapter(chapter, leader, episode, seed_value):
							cleared += 1
					print("ROUTES %s / %s: %d/3 clear" % [chapter["id"], leader, cleared])
					check(cleared > 0, "%s / %s clears a full route" % [chapter["id"], leader])
	check_story_objectives()
	check_story_starters()
	print("SAGA CAMPAIGN CHECKS: %d passed, %d failed" % [passes, failures])
	quit(1 if failures else 0)


func check_route(chapter: Dictionary) -> void:
	var seen_routes := {}
	var map_nodes := {}
	for node in chapter["nodes"]:
		map_nodes[node["id"]] = node
		check_cards(node.get("player_deck", []), node )
		var enemy: Dictionary = node.get("enemy", {})
		check_cards(enemy.get("deck", []), node)
		for wave in node.get("objective", {}).get("params", {}).get("reinforcements", []):
			for id in wave["cards"]:
				check(lib.get_card(id).get("type") in ["unit", "token_unit"], "%s spawns a unit in its wave" % node["id"])
		for placed in enemy.get("preplaced", []) + node.get("player_preplaced", []):
			check(lib.get_card(placed["id"]).get("type") in ["unit", "token_unit"],
				"%s has a playable preplaced unit %s" % [node["id"], placed["id"]])
		for leader in [node.get("player_leader", ""), enemy.get("leader", "")]:
			check(leader.is_empty() or lib.get_card(leader).get("type") == "leader", "%s uses a real leader" % node["id"])
	for seed_value in [10, 37, 71, 103, 120, 158]:
		var run := CampaignRun.start(chapter, chapter["leader_options"][0], seed_value)
		var routed := CampaignRun.route(chapter, run)
		seen_routes[str(routed["map"]["rows"])] = true
		check(routed["map"] == CampaignRun.route(chapter, run)["map"], "Rerouting preserves the seed")
		var rows: Array = routed["map"]["rows"]
		check(map_nodes[rows.back()[0]]["type"] == "boss", "Each route ends at the chapter boss")
		for i in range(rows.size() - 1):
			for id in rows[i]:
				var exits: Array = routed["map"]["edges"].get(id, [])
				check(not exits.is_empty() and exits.all(func(next): return next in rows[i + 1]),
					"%s / %s leads to the next row" % [chapter["id"], id])
	check(seen_routes.size() > 1, "%s has seeded route variety" % chapter["id"])


func check_cards(cards: Array, node: Dictionary) -> void:
	for id in cards:
		check(lib.has(id), "%s uses catalog card %s" % [node["id"], id])


func check_story_starters() -> void:
	var chapter := _chapter(1, "ep1_ch1_naboo")
	var run := CampaignRun.start(chapter, "LOF_016", 37)
	var unit_ids: Array = run["deck"].filter(func(id): return lib.get_card(id).get("type") == "unit")
	check(run["deck"].size() == 20 and unit_ids == ["LOF_096", "LOF_096"],
		"Qui-Gon's starter deck contains only Obi-Wan and 18 upgrades and events")
	check(chapter["reward_pool"].all(func(id): return lib.get_card(id).get("type") in ["event", "upgrade"]),
		"Episode I chapter rewards support the two Jedi")
	var meeting := CampaignRun.node_by_id(chapter, "jar_jar")
	for choice in meeting["event"]["choices"]:
		var branch := run.duplicate(true)
		CampaignRun.apply_effect(branch, chapter, CampaignRun.event_effect(branch, meeting, choice))
		check(branch["deck"].count("TWI_202") == 1, "Both swamp routes recruit Jar Jar")

	var older := run.duplicate(true)
	older["starter_revision"] = 0
	older["deck"] = ["LOF_096", "TWI_193", "LOF_247"]
	CampaignRun.complete_node(older, "jar_jar")
	check(CampaignRun.update_starter_deck(older, chapter) and "TWI_202" in older["deck"]
		and "TWI_193" not in older["deck"] and "LOF_247" not in older["deck"],
		"An existing mid-chapter run keeps its route and gains Jar Jar if the old event skipped him")

	chapter = _chapter(2, "ep2_ch1_kamino")
	run = CampaignRun.start(chapter, "TWI_003", 37)
	var anakin: Dictionary = lib.get_card("KYB_005")
	check(anakin.get("type") == "unit" and anakin.get("art") == "TS26_002_b"
		and run["deck"].count("KYB_005") == 2 and "SEC_111" in run["deck"]
		and not ["SEC_201", "LOF_190", "HMW_084"].any(func(id): return id in run["deck"]),
		"The Coruscant deck features Episode II Anakin and Jar Jar")
	var zam := CampaignRun.node_by_id(chapter, "zam")
	CampaignRun.apply_battle_rewards(run, chapter, zam)
	check(not ["KYB_005", "SEC_111", "TWI_192", "TWI_193", "TS26_062"].any(func(id): return id in run["deck"]),
		"Coruscant companions leave before Obi-Wan follows the trail to Kamino")
	run["starter_revision"] = 0
	run["deck"].append_array(["HMW_084", "TWI_192", "TWI_193"])
	CampaignRun.complete_node(run, "zam")
	check(CampaignRun.update_starter_deck(run, chapter) and not ["HMW_084", "SEC_111", "TWI_192", "TWI_193"].any(
		func(id): return id in run["deck"]), "Existing Kamino runs keep moving without the Coruscant allies")


func _chapter(episode: int, id: String) -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/ep%d.json" % episode))
	for chapter in data["chapters"]:
		if chapter["id"] == id:
			return chapter
	return {}


func play_chapter(chapter: Dictionary, leader: String, episode: Dictionary, seed_value: int) -> bool:
	var run := CampaignRun.start(chapter, leader, seed_value)
	var routed := CampaignRun.route(chapter, run)
	if chapter.get("two_leaders", false):
		for support in chapter["leader_options"]:
			if support != leader:
				run["support_leader"] = support
				break
	var path_index := seed_value
	while not CampaignRun.available_nodes(run, routed).is_empty():
		var available := CampaignRun.available_nodes(run, routed)
		var id: String = available[path_index % available.size()]
		path_index += 1
		var node := CampaignRun.node_by_id(routed, id)
		if node.has("enemy"):
			var battle := play_saga_battle(run, routed, node, episode)
			if not CampaignRun.completes_encounter(node, battle):
				print("ROUTE STOP %s / %s / %d at %s (round %d, %s)" %
					[chapter["id"], leader, seed_value, id, battle.round_num, battle.outcome_reason])
				return false
			if node["type"] == "boss":
				return true
			run["credits"] += 50
			run["fights"] += 1
			if not node.has("player_leader"):
				run["base_damage"] = CampaignRun.damage_after_victory(run, routed, battle.players[0].base)
			CampaignRun.apply_battle_rewards(run, routed, node)
			var rewards := CampaignRun.roll_rewards(run, routed, node, lib)
			if not rewards.is_empty():
				run["deck"].append(rewards[0])
			var treasures := CampaignRun.roll_treasures(run, routed)
			if not treasures.is_empty() and int(node.get("reward_tier", 1)) >= 3:
				run["treasures"].append(treasures[0])
		elif node["type"] == "event":
			var choices: Array = node["event"]["choices"]
			var choice: Dictionary = choices[path_index % choices.size()]
			CampaignRun.apply_effect(run, routed, CampaignRun.event_effect(run, node, choice))
		elif node.get("shop", false):
			for offer in node.get("offers", []):
				if offer["id"] in ["repair", "recruit_jawas"]:
					CampaignRun.buy_service(run, routed, node, offer)
		elif node["type"] == "rest":
			CampaignRun.apply_effect(run, routed, {"heal": 8})
		CampaignRun.complete_node(run, id)
	return false


func get_chapter(episode: int, index: int) -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/ep%d.json" % episode))
	return data["chapters"][index]


func scenario(chapter: Dictionary, encounter: Dictionary, leader: String) -> Match:
	var run := CampaignRun.start(chapter, leader, 43)
	var battle := Match.new()
	battle.setup(lib, CampaignRun.match_config(run, chapter, encounter, {}))
	return battle


func marked_targets(match_game: Match) -> Array:
	return match_game.players[1].units.filter(func(card): return card.flags.get("objective_target", false))


func check_story_objectives() -> void:
	var naboo := get_chapter(1, 2)
	var final := CampaignRun.node_by_id(naboo, "boss")
	var battle := scenario(naboo, final, naboo["leader_options"][0])
	var targets := marked_targets(battle)
	check(targets.size() == 2, "Naboo marks both Maul and the Lucrehulk")
	if targets.size() == 2:
		check(targets[0].zone != targets[1].zone, "Maul and the Lucrehulk occupy different arenas")
		battle.round_num = 2
		battle.objective.on_action_start(battle)
		check(battle.players[0].leader.id == "LOF_008", "Obi-Wan succeeds Qui-Gon")
		battle.defeat(targets[0])
		check(battle.objective.check(battle) == -1, "Defeating only one Naboo target cannot win")
		battle.defeat(targets[1])
		check(battle.objective.check(battle) == 0, "Defeating both Naboo targets wins")
	var ep2 := get_chapter(2, 0)
	var zam := CampaignRun.node_by_id(ep2, "zam")
	var run := CampaignRun.start(ep2, ep2["leader_options"][0], 43)
	battle = scenario(ep2, zam, ep2["leader_options"][0])
	var target: String = zam["objective"]["params"]["target"]
	check(not battle.players[1].hand.any(func(card): return card.id == target), "Zam is outside the opening hand")
	var zam_unit: CardInst = null
	battle.objective.on_action_start(battle)
	for card in battle.players[1].deck:
		if card.id == target and card.flags.get("hunt_target", false):
			zam_unit = card
			break
	check(zam_unit != null, "The hunt sets aside the marked target for later")
	if zam_unit:
		check(battle.objective.check(battle) == -1, "The Zam hunt cannot end before the target is defeated")
		battle._put_in_play(zam_unit, "ground", false)
		battle.defeat(zam_unit)
		check(battle.objective.check(battle) == 0, "Defeating Zam finishes the hunt")
	CampaignRun.apply_battle_rewards(run, ep2, zam)
	check("SEC_201" not in run["deck"] and "LOF_190" not in run["deck"], "The Zam victory removes Anakin before Kamino")
	var geonosis := get_chapter(2, 2)
	var arena := CampaignRun.node_by_id(geonosis, "petranaki")
	battle = scenario(geonosis, arena, geonosis["leader_options"][0])
	check(marked_targets(battle).size() == 3, "Petranaki marks all three beasts")
	var clone_run := CampaignRun.start(geonosis, geonosis["leader_options"][0], 43)
	var deck_before: int = clone_run["deck"].size()
	CampaignRun.apply_battle_rewards(clone_run, geonosis, arena)
	check(clone_run["deck"].size() - deck_before == 10, "Petranaki unlocks ten clone and Jedi reinforcements")
	var duel := CampaignRun.node_by_id(geonosis, "boss")
	battle = scenario(geonosis, duel, geonosis["leader_options"][0])
	check(marked_targets(battle).any(func(card): return card.flags.get("ground_duel", false)),
		"Dooku fights in the separate hangar arena")
	var mustafar := get_chapter(3, 2)
	final = CampaignRun.node_by_id(mustafar, "boss")
	battle = scenario(mustafar, final, mustafar["leader_options"][0])
	battle.set_winner(1, "conceded")
	check(not CampaignRun.completes_encounter(final, battle), "Conceding cannot clear Mustafar")
	battle = scenario(mustafar, final, mustafar["leader_options"][0])
	battle.round_num = int(final["objective"]["params"]["rounds"])
	battle.objective.on_round_end(battle)
	check(battle.winner == 1 and CampaignRun.completes_encounter(final, battle), "Surviving the Mustafar duel ends in a story defeat")

	var reactor := get_chapter(6, 2)
	var throne := CampaignRun.node_by_id(reactor, "throne")
	var fleet_run := CampaignRun.start(reactor, "JTL_003", 43)
	fleet_run["base_damage"] = 14
	var throne_config := CampaignRun.match_config(fleet_run, reactor, throne, {})
	check(throne_config["players"][0]["leader"] == "ASH_005" and throne_config["players"][0]["base_damage"] == 0
		and fleet_run["base_damage"] == 14 and fleet_run["leader"] == "JTL_003",
		"The throne-room side battle starts with Luke and preserves the fleet commander")
