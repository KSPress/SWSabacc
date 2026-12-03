extends SceneTree

var lib := CardLibrary.new()
var checks := 0
var failures := 0


func _init() -> void:
	lib.load_file("res://ip/data/cards.json")
	lib.load_file("res://data/custom_cards.json", true)
	for count in ConquestRun.SIZES:
		var campaign := _fixed_run(0, count, 41)
		check(campaign.state["worlds"].size() == count, "world count %d" % count)
		check(campaign.fleet(0)["cards"].size() == 22, "starting fleet")
		for faction in ConquestGalaxy.PLAYER_FACTIONS:
			var cards: Array = campaign.fleet(faction)["cards"]
			check(campaign._fitted_cards([], cards) == cards, "starting fleet obeys duplicate caps")
			check(cards.count(["SOR_136", "SOR_053", "TWI_256"][faction]) == 1, "starter has its faction weapon")
		var found := {"Coruscant": true}
		var pending := ["Coruscant"]
		while not pending.is_empty():
			for name in campaign.neighbors(pending.pop_front()):
				if not found.has(name):
					found[name] = true
					pending.append(name)
		check(found.size() == count, "world routes remain connected")

	var run := _fixed_run(0, 8, 72)
	check(not run.order(0, "Kamino") and run.order(0, "Corellia"), "routes require friendly intermediate worlds")
	check(run.fleet(0)["world"] == "Coruscant" and run.player_battle().is_empty(), "orders require travel time")
	run.tick(1)
	check(run.travel_progress(run.fleet(0)) > 0 and run.travel_progress(run.fleet(0)) < 1, "fleet moves along lane")
	run.tick(21)
	var key := run.player_battle()
	check(not key.is_empty() and run.state["battles"][key]["world"] == "Corellia", "arrival creates an invasion battle")
	check(not run.fleet(1)["route"].is_empty() and not run.fleet(2)["route"].is_empty(), "bots issue real-time travel orders")
	check(run.state["factions"][0]["credits"] == 120 + ConquestRun.INCOME_PER_WORLD, "holding a planet generates income")

	var cfg := run.battle_config(key, true)
	check(cfg["players"][0]["leader"] == "SOR_010" and cfg["players"][1]["leader"].is_empty()
		and cfg["players"][1]["deck"].size() == 8, "unoccupied planet fights with a small militia")
	var m := Match.new()
	m.setup(lib, cfg)
	var lost: CardInst = m.players[0].hand[0]
	var before: int = run.fleet(0)["cards"].count(lost.id)
	m.players[0].hand.erase(lost)
	m._put_in_play(lost, lost.arena(), false)
	m.defeat(lost)
	m.players[0].discard.erase(lost)
	m._put_in_play(lost, lost.arena(), false)
	m.defeat(lost)
	check(m.roster_losses[0] == [lost.id], "the same defeated copy only counts once even if revived")
	var credits: int = run.state["factions"][0]["credits"]
	m.set_winner(0, "test conquest")
	var result := run.finish_battle(key, m, true)
	check(result["captured"] and run.state["worlds"]["Corellia"]["owner"] == 0, "victory captures the world")
	check(run.fleet(0)["cards"].count(lost.id) == before - 1 and run.finish_battle(key, m, true).is_empty(),
		"settlement removes one copy and cannot pay twice")
	check(int(run.state["factions"][0]["credits"]) == credits + ConquestRun.WIN_REWARD, "win pays conquest wallet")
	check(run.buy(0, "Corellia", "garrison"), "garrisons can start construction after capture")
	finish_construction(run, "Corellia")
	check(run.state["worlds"]["Corellia"]["cards"].size() == 6, "completed garrisons add a defensive reserve")
	var local_cards: Array = run.state["worlds"]["Coruscant"]["cards"]
	check(not run.transfer(0, "Coruscant", [local_cards[0]]) and run.state["shipments"].is_empty(),
		"reserves cannot travel on their own")
	var fleet_size: int = run.fleet(0)["cards"].size()
	var available := run.transfer_candidates(0, 0, run.state["worlds"]["Corellia"]["cards"])
	check(not available.is_empty() and run.transfer(0, "Corellia", [available[0]])
		and run.fleet(0)["cards"].size() == fleet_size + 1, "reserves join a fleet in the same orbit")
	var restored := ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	check(restored.player_battle() == run.player_battle() and restored.fleet(0)["cards"] == run.fleet(0)["cards"], "save round trip preserves campaign")

	run = _fixed_run(0, 8, 82)
	for world in ["Geonosis", "Kamino", "Mandalore"]:
		var planet: Dictionary = run.state["worlds"][world]
		planet["owner"] = 0
		planet["cards"] = []
		run.state["factions"][0]["credits"] = 200
		check(run.buy(0, world, "garrison"), world + " can construct a garrison")
		finish_construction(run, world)
		check(run.buy(0, world, "troops"), world + " can recruit local troops")
		var local: String = ConquestRun.GALAXY.SPECIALTIES[world]
		check(planet["cards"].all(func(id):
			var card := lib.get_card(id)
			return local in card["traits"] or (world == "Kamino" and ConquestGalaxy.native_match(card, "native_republic_vehicle"))
		), world + " uses the lore card pool")
	check(run.buy(0, "Mandalore", "frigates"), "dockyard can start construction")
	finish_construction(run, "Mandalore")
	check(run.buy(0, "Mandalore", "produce"), "dockyard builds a space reinforcement pack")
	check(run.state["worlds"]["Mandalore"]["cards"].slice(-4).all(func(id): return lib.get_card(id)["arena"] == "space"), "dockyard builds space units")
	check(not run.can_buy(0, "Mandalore", "satellite"), "two occupied slots block construction")
	run.state["factions"][0]["credits"] = 250
	check(run.buy(0, "Kamino", "droids") and not run.can_buy(0, "Kamino", "troopers"), "second card factory is blocked")

	run = _fixed_run(0, 8, 112)
	check(run.order(1, "Coruscant"), "enemy can attack player home")
	run.tick(40)
	key = run.player_battle()
	cfg = run.battle_config(key, true)
	check(cfg["players"][0]["leader"] == "SOR_010" and not cfg["players"][0]["ai"], "human takes the defender seat")
	check(cfg["players"][1]["leader"] == "SOR_005", "the attacking fleet keeps its own leader")

	run = _fixed_run(0, 8, 87)
	check(run.order(1, "Mandalore"), "bot can attack a neutral world")
	run.tick(float(run.fleet(1)["arrival"]) + 0.1)
	var ai_key: String = run.state["battles"].keys()[0]
	m = Match.new()
	m.setup(lib, run.battle_config(ai_key, false))
	for i in 500:
		if m.winner >= 0:
			break
		if m.pending.is_empty():
			AiBot.act(m)
		else:
			AiBot.choose(m)
	check(m.winner >= 0 and not run.finish_battle(ai_key, m, false).is_empty(), "a bot-only invasion plays to a result in the card engine")
	test_expanded_conquest()
	test_construction_timer()
	test_era_production()
	test_fleet_copy_limits()
	test_factory_catalog()
	test_playable_commander()
	test_command_boost()
	test_replacement_without_milestone()
	test_command_training()
	test_command_retreat()
	test_voluntary_withdrawal()
	test_local_catalogs()
	test_themed_worlds()
	test_raider_arrivals()
	test_fleet_aspects()
	test_dathomir_commanders()
	test_kamino_commanders()
	test_official_conquest_save()
	test_final_capture()
	test_attack_responses()
	test_fleet_sales()
	test_attack_reservations()
	test_reserve_defense_and_trade()
	test_randomized_maps()
	test_temporary_command_health()
	test_hunt_deck_position()
	print("CONQUEST: %d checks, %d failed" % [checks, failures])
	quit(1 if failures else 0)


func test_temporary_command_health() -> void:
	var card := CardInst.new(1, "SOR_005", lib.get_card("SOR_005"), 0)
	card.command_hp = 34
	card.mods.append({"h": 8, "dur": "permanent"})
	var chapter := {"base_hp_override": 30}
	var run := {"leader": "SOR_005", "base_hp_bonus": 2, "base_damage": 6, "leader_mods": {"SOR_005": ["leader_armor"]}}
	check(CampaignRun.max_base_hp(run, chapter) == 34, "A purchased armor upgrade contributes to persistent health")
	card.damage = 0
	check(card.remaining_hp() == 42 and card.carryover_damage(34, 0) == 0,
		"A healthy commander starts the next match at the persistent max")
	card.damage = 11
	check(CampaignRun.damage_after_victory(run, chapter, card) == 6,
		"Temporary HP absorbs new damage without healing existing campaign wounds")
	card.damage = 17
	check(CampaignRun.damage_after_victory(run, chapter, card) == 9,
		"Damage beyond temporary HP becomes a campaign wound")
	card.damage = 2
	check(CampaignRun.damage_after_victory(run, chapter, card) == 6 and card.carryover_damage(34, 6) == 2,
		"Campaigns keep old wounds while Conquest retains its battle healing")


func test_hunt_deck_position() -> void:
	var ep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/ep4.json"))
	var chapter: Dictionary = ep["chapters"].filter(func(ch): return ch["id"] == "ep4_ch2_deathstar")[0]
	var prison := CampaignRun.node_by_id(chapter, "prison_escape")
	var run := CampaignRun.start(chapter, chapter["leader_options"][0], 83)
	var m := Match.new()
	m.setup(lib, CampaignRun.match_config(run, chapter, prison, {}))
	while not m.pending.is_empty():
		AiBot.choose(m)
	var enemy: PlayerState = m.players[1]
	var buried := enemy.deck.find_custom(func(card): return card.id == "SOR_035")
	check(buried >= floori((enemy.deck.size() - 1) * 0.55) and buried <= floori((enemy.deck.size() - 1) * 0.75)
		and not enemy.hand.any(func(card): return card.id == "SOR_035") and enemy.units.is_empty(),
		"The Detention Block hunt has no opening target and draws Childsen late")
	if buried < 0:
		return
	for i in range(1 + buried):
		m.draw(1, 1)
	var target: CardInst = enemy.hand.back()
	m.push_frame([{"op": "_regroup_resource", "p": 1}], {"ctl": 1})
	m.pump()
	check(target.flags.get("hunt_target", false) and target.uid not in m.pending.get("options", []),
		"The enemy keeps the drawn hunt target out of resource choices")
	if not m.pending.is_empty():
		m.submit_choice([])
	m._put_in_play(target, "ground", false)
	check(target.max_hp() == 6, "The hunt target retains the encounter HP when played")
	m.defeat(target)
	m.pump()
	check(m.objective.check(m) == 0, "Defeating the delayed hunt target completes the mission")


func _fixed_run(player: int, size: int, seed_value: int, leader := "") -> ConquestRun:
	return ConquestRun.start(lib, player, size, seed_value, leader, false, "", false)


func test_randomized_maps() -> void:
	var galaxy := ConquestGalaxy
	var homeworlds := ["Coruscant", "Yavin", "Nal Hutta"]
	for size in [8, 16]:
		var layouts := {}
		var mandalore_open := false
		var made_connector := false
		var kashyyyk_without_mandalore := false
		for seed_value in 64:
			var worlds := galaxy.roll_worlds(size, seed_value)
			layouts[worlds] = true
			mandalore_open = mandalore_open or "Mandalore" in worlds
			kashyyyk_without_mandalore = kashyyyk_without_mandalore or ("Kashyyyk" in worlds and "Mandalore" not in worlds)
			var links := galaxy.playable_lanes(worlds)
			var adj := {}
			for world in worlds:
				adj[world] = []
			var complete: bool = worlds.size() == size and homeworlds.all(func(home): return home in worlds)
			for link in links:
				if not adj.has(link[0]) or not adj.has(link[1]):
					complete = false
					continue
				adj[link[0]].append(link[1])
				adj[link[1]].append(link[0])
				var path := galaxy.points_between(link[0], link[1], links)
				complete = complete and path.size() >= 2 and path[0] == galaxy.WORLDS[link[0]] and path[-1] == galaxy.WORLDS[link[1]]
				made_connector = made_connector or link not in galaxy.LANES
			var reached := {"Coruscant": true}
			var frontier := ["Coruscant"]
			while not frontier.is_empty():
				var origin: String = frontier.pop_back()
				for next in adj[origin]:
					if not reached.has(next):
						reached[next] = true
						frontier.append(next)
			var opening := homeworlds.all(func(home): return adj[home].any(func(neighbor): return neighbor not in homeworlds))
			var specials := worlds.filter(func(world): return not galaxy.planet_icon(world, -1).is_empty())
			check(complete and reached.size() == size and opening and specials.size() >= 2,
				"Random %d-planet map %d is connected and gives each faction a neutral opening" % [size, seed_value])
		check(layouts.size() > 55 and mandalore_open and kashyyyk_without_mandalore and made_connector,
			"Random %d-planet maps vary their worlds, including Kashyyyk with Mandalore inactive" % size)
		var run := ConquestRun.start(lib, 1, size, 13)
		var restored := ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
		var inactive: Array = galaxy.worlds_for_size(32).filter(func(world): return not run.state["worlds"].has(world))
		check(restored.state["worlds"].keys().size() == size and restored.lanes() == run.lanes()
			and galaxy.roll_worlds(size, 13) == run.state["worlds"].keys(),
			"Saving and resuming keeps the rolled planets and exact lanes")
		check(not run.order(1, inactive[0]) and run.neighbors(inactive[0]).is_empty(),
			"An inactive planet cannot be routed to, captured, or counted")
	var full := ConquestRun.start(lib, 1, 32, 13)
	check(full.state["worlds"].keys() == galaxy.worlds_for_size(32) and not full.state["randomized_map"],
		"The 32-planet map keeps its existing full layout")


func test_reserve_defense_and_trade() -> void:
	var run := _fixed_run(1, 8, 75)
	var site: Dictionary = run.state["worlds"]["Mandalore"]
	site["owner"] = 1
	site["cards"] = ["SOR_239", "SOR_244"]
	run.state["factions"][1]["credits"] = 200
	check(run.buy(1, "Mandalore", "troopers") and run.buy(1, "Mandalore", "droids")
		and not run.can_buy(1, "Mandalore", "training"), "Mandalore can queue two different factories")
	finish_construction(run, "Mandalore")
	var droids := run.factory_catalog(1, "Mandalore", false, "droids")
	check(not droids.is_empty() and run.manufacture(1, "Mandalore", droids[0]), "Mandalore can produce cards from its second factory")
	site["cards"] = ["SOR_239", "SOR_244"]
	var primary := run.fleet(1)
	primary["world"] = "Mandalore"
	primary["cards"] = ["SOR_239", "SOR_239", "SOR_239"]
	var secondary := run._new_fleet("Yavin", ["SOR_239", "SOR_231"], "SOR_009")
	run.state["factions"][1]["extra_fleets"].append(secondary)
	check(not run.trade_card(1, 1, 0, "SOR_231"), "card trades require a shared orbit")
	secondary["world"] = "Mandalore"
	check(not run.trade_card(1, 1, 0, "SOR_239") and run.trade_card(1, 1, 0, "SOR_231")
		and secondary["cards"] == ["SOR_239"] and primary["cards"].count("SOR_231") == 1,
		"trades move exactly one card and enforce the recipient's copy limit")
	check(run.trade_card(1, 0, 1, "SOR_239"), "trades work in both directions")
	run._begin_battle(0, "Mandalore")
	var key := run.incoming_attack()
	var config := run.battle_config(key, true)
	check(config["players"][0]["reserve_cards"] == ["SOR_239", "SOR_244"], "local reserves reinforce a defending fleet")
	check(not run.trade_card(1, 1, 0, "SOR_239"), "combat locks trades")
	var battle := Match.new()
	battle.setup(lib, config)
	var reserve_losses := 0
	for card in battle.by_uid.values():
		var source: Variant = battle._tracked_roster.get(card.uid)
		if card.owner == 0 and source is String and source == "reserve":
			battle._record_roster_loss(card)
			reserve_losses += 1
	check(reserve_losses == 2, "reserves retain per-copy origin records through the shuffle")
	battle.set_winner(0, "defended")
	run.finish_battle(key, battle, true)
	check(site["cards"].is_empty() and primary["cards"].count("SOR_239") == 2,
		"defeated reserve copies never remove copies from the field fleet")
	check(run._local_command_art("Mandalore", 1, ["SOR_244"]) == "TWI_020"
		and run._local_command_art("Nal Hutta", 2, ["SOR_239", "SOR_231", "SOR_244"]) == "SOR_244",
		"local command uses a planetary base or the highest-cost ground unit")
	site["cards"] = ["SOR_239"]
	primary["world"] = "Yavin"
	secondary["world"] = "Yavin"
	site["orbital_cards"] = ["SOR_231"]
	run._begin_battle(0, "Mandalore")
	key = run.incoming_attack()
	config = run.battle_config(key, true)
	check(config["players"][0]["reserve_cards"] == ["SOR_239"] and "ground" in config["rules"].arenas,
		"ground reserves can defend with a Defense Fleet")


func test_attack_responses() -> void:
	var run := _fixed_run(0, 8, 85)
	for side in run.state["factions"]:
		side["next_order"] = 9999
	check(run.order(1, "Mandalore"), "A rival can send its fleet to a neutral world")
	check(is_equal_approx(float(run.fleet(1)["arrival"]), run.travel_duration("Yavin", "Mandalore") / 0.75),
		"Rival fleets travel at 75 percent speed")
	run.tick(float(run.fleet(1)["arrival"]) + 0.1)
	var bot_key: String = run.state["battles"].keys()[0]
	var deadline: float = run.state["battles"][bot_key]["resolve_at"]
	check(is_equal_approx(deadline - float(run.state["time"]), 150.0), "Rival battles reserve two and a half minutes")
	run = ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	for side in run.state["factions"]:
		side["next_order"] = 9999
	check(is_equal_approx(run.state["battles"][bot_key]["resolve_at"], deadline), "A save retains the rival battle deadline")
	run.state["worlds"]["Corellia"]["owner"] = 0
	run.fleet(0)["world"] = "Corellia"
	run._begin_battle(2, "Coruscant")
	var attack := run.incoming_attack()
	check(not attack.is_empty() and run.player_battle(true).is_empty(), "An incoming attack waits for a decision")
	var cfg := run.battle_config(attack, true)
	check(cfg["players"][0]["command_world"] == "Coruscant" and cfg["players"][0]["command_name"] == "Coruscant",
		"A local defender represents the attacked world")
	var original := run.holdout_reserves(attack).size()
	check(run.hold_out(attack), "The player can hold out with reserves")
	run.tick(9.9)
	check(run.holdout_reserves(attack).size() == original, "The first reserve survives nine seconds")
	run = ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	run.tick(0.2)
	check(run.incoming_attack("holding") == attack and run.holdout_reserves(attack).size() == original - 1,
		"A restored holdout loses exactly one reserve at the ten-second mark")
	check(run.order(0, "Coruscant"), "A relief fleet can be sent to a contested friendly planet")
	run.tick(float(run.fleet(0)["arrival"]) - float(run.state["time"]) + 0.1)
	var siege: Dictionary = run.state["battles"][attack]
	check(run.incoming_attack() == attack and siege["fleet_defense"] and run.fleet(0)["engagement"] == attack,
		"Relief fleet reaches orbit and takes over defense")
	check(run.concede_attack(attack) and int(run.state["worlds"]["Coruscant"]["owner"]) == 2
		and not run.state["battles"].has(attack), "Conceding hands over the planet and clears the battle")

	run = _fixed_run(0, 8, 85)
	run.fleet(0)["world"] = "Corellia"
	run.state["worlds"]["Coruscant"]["cards"].resize(1)
	run._begin_battle(2, "Coruscant")
	check(run.hold_out(run.incoming_attack()), "One reserve can hold out")
	run.tick(10)
	check(int(run.state["worlds"]["Coruscant"]["owner"]) == 2, "The last reserve's loss ends a holdout without a relief fleet")


func test_fleet_sales() -> void:
	var run := _fixed_run(0, 8, 85)
	var task := run.fleet(0)
	var card: String = task["cards"][0]
	task["cards"] = [card, card]
	task["training"]["opening"] = card
	var starting_balance: int = run.state["factions"][0]["credits"]
	check(run.sell_fleet_card(0, card) and task["cards"] == [card] and task["training"]["opening"] == card,
		"A fleet sale removes one copy and preserves training on the remaining copy")
	check(run.sell_fleet_card(0, card) and not run.sell_fleet_card(0, card) and not task["training"].has("opening")
		and int(run.state["factions"][0]["credits"]) == starting_balance + run.sale_price(card) * 2,
		"Selling the last copy pays once and clears its training")


func test_attack_reservations() -> void:
	var run := _fixed_run(0, 8, 85)
	for side in run.state["factions"]:
		side["next_order"] = 9999
	run.state["worlds"]["Naboo"]["owner"] = 1
	run.fleet(1)["world"] = "Naboo"
	run.state["factions"][0]["extra_fleets"].append(run._new_fleet("Coruscant", ["SOR_128"], "HMW_007"))
	check(run.order(0, "Corellia") and not run.order(0, "Corellia", 1) and not run.order(1, "Corellia"),
		"A hostile destination is reserved by its first attacker across factions and fleet slots")
	run.tick(float(run.fleet(0)["arrival"]) + 0.1)
	check(run.state["battles"].size() == 1 and not run.order(1, "Corellia"), "The reservation persists throughout the battle")
	run._begin_battle(1, "Corellia")
	check(run.state["battles"].size() == 1 and run.fleet(1)["engagement"].is_empty(),
		"Two fleets cannot start separate battles at the same planet")
	check(run.concede() and not run.concede() and run.state["status"] == "conceded", "The campaign can be conceded once")


func test_expanded_conquest() -> void:
	for options in [[0, "JTL_006", "Coruscant"], [1, "JTL_012", "Yavin"], [2, "SEC_002", "Nal Hutta"]]:
		var run := _fixed_run(options[0], 16, 12, options[1])
		check(run.fleet(options[0])["leader"] == options[1] and run.fleet(options[0])["world"] == options[2], "selected printing starts at home")
	var run := _fixed_run(0, 16, 17)
	var worlds: Dictionary = run.state["worlds"]
	for name in ["Corellia", "Mandalore", "Geonosis"]:
		worlds[name]["owner"] = 0
	check(run.available_milestone(0) == 3 and run.eligible_commanders(0, "Mandalore").has("SHD_007"), "Imperial Mandalore unlocks Gideon")
	check("SOR_006" in run.eligible_commanders(0, "Coruscant") and not "SOR_006" in run.eligible_commanders(0, "Geonosis"),
		"Palpatine recruits from the Imperial homeworld")
	check("SOR_009" in run.eligible_commanders(1, "Yavin") and not "SOR_009" in run.eligible_commanders(1, "Hoth")
		and "JTL_008" in run.eligible_commanders(1, "Hoth") and not "JTL_008" in run.eligible_commanders(1, "Yavin"),
		"Rebel leaders are split between their homeworld and regional worlds")
	check(run.build_commander(0, "Mandalore", "SHD_007") and run.available_milestone(0) == 0,
		"milestone builds one independent fleet from local reserves")
	run = ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	worlds = run.state["worlds"]
	check(run.available_milestone(0) == 0 and run.fleets(0).size() == 2,
		"reloading a JSON save does not unlock the same milestone a second time")
	check(run.fleet(0, 1)["leader"] == "SHD_007" and run.order(0, "Dathomir", 1), "second fleet accepts independent orders")
	for name in ["Kamino", "Naboo", "Kuat", "Kashyyyk"]:
		worlds[name]["owner"] = 0
	check(run.available_milestone(0) == 5, "second milestone unlocks at five")
	worlds["Kamino"]["cards"] = ["TWI_240", "TWI_205", "TWI_241", "TWI_242", "TWI_207", "TWI_229", "TWI_230", "TWI_243"]
	check(run.build_commander(0, "Kamino", "HMW_003"), "second milestone commissions Hemlock on Imperial Kamino")
	for name in ["Tatooine", "Hoth", "Endor", "Scarif"]:
		worlds[name]["owner"] = 0
	check(run.available_milestone(0) == 7 and run.unlocked_milestones(0) == [3, 5, 7, 9],
		"the third and fourth milestones unlock at seven and nine")
	run.state["factions"][0].erase("peak_worlds")
	run.state["factions"][0]["milestones"] = [4, 8]
	run = ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	check(run.state["factions"][0]["milestones"] == [3, 5] and run.available_milestone(0) == 7,
		"earlier saves keep already commissioned fleets without awarding their slots twice")

	run = _fixed_run(0, 8, 119)
	check(not run.visible_to(0, "Yavin") and run.buy(0, "Coruscant", "probe"), "enemy locations begin concealed and probes cost credits")
	check(run.launch_probe(0, "Coruscant", "Yavin") and not run.visible_to(0, "Yavin"), "probes travel before revealing intel")
	for side in run.state["factions"]:
		side["next_order"] = 9999
	run.tick(40)
	check(run.visible_to(0, "Yavin") and run.state["probes"].is_empty(), "enemy fleet intercepts the scout after a brief reveal")
	run.tick(16)
	check(not run.visible_to(0, "Yavin") and run.buy(0, "Coruscant", "satellite") and not run.visible_to(0, "Yavin"),
		"probe intelligence expires and pending satellites provide no intel")
	finish_construction(run, "Coruscant")
	check(run.visible_to(0, "Yavin"), "completed satellite intelligence covers connected worlds")

	run = _fixed_run(0, 8, 85)
	run.state["factions"][1]["credits"] = 300
	check(run.buy(1, "Yavin", "orbital"), "build an orbital defense fleet")
	finish_construction(run, "Yavin")
	run.state["worlds"]["Yavin"]["cards"].clear()
	check(run.order(1, "Mandalore") and run.order(0, "Yavin"),
		"orbital defenses remain when a fleet departs")
	run.tick(40)
	var key := run.player_battle()
	var cfg := run.battle_config(key, true)
	check(cfg["rules"].arenas == ["space"] and cfg["players"][1]["deck"].size() == 8,
		"defense fleet fights with its persistent space-only roster")


func test_construction_timer() -> void:
	var run := _fixed_run(1, 8, 74)
	for side in run.state["factions"]:
		side["next_order"] = 9999
	var home := "Yavin"
	var price := run.price("troopers")
	var catalog := run.factory_catalog(1, home, false, "troopers")
	check(not catalog.is_empty() and run.factory_catalog(1, home).is_empty(), "preview catalog is available before construction")
	check(run.buy(1, home, "troopers") and run.state["factions"][1]["credits"] == 120 - price
		and run.construction_seconds(home, "troopers") == 60, "construction charges once and starts at one minute")
	check(not run.can_buy(1, home, "droids") and not run.can_buy(1, home, "satellite")
		and not run.manufacture(1, home, catalog[0]), "pending factory reserves the slot and cannot produce")
	run.tick(35)
	run = ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	check(run.construction_seconds(home, "troopers") == 25, "construction countdown survives a save")
	run.tick(24)
	check(run._factory(home).is_empty() and run.construction_seconds(home, "troopers") == 1,
		"factory is still inactive with one second remaining")
	run.tick(1)
	check(run.construction_seconds(home, "troopers") == 0 and run.factory_catalog(1, home) == catalog
		and run.manufacture(1, home, catalog[0]), "factory produces its previewed cards at exactly one minute")


func finish_construction(run: ConquestRun, world: String) -> void:
	var pending: Dictionary = run.state["worlds"][world]["construction"]
	for item in pending:
		pending[item] = run.state["time"]
	run._finish_construction()


func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + description)


func test_fleet_copy_limits() -> void:
	var run := _fixed_run(1, 16, 71)
	var world := "Yavin"
	var sibling := "Coruscant"
	var sites: Dictionary = run.state["worlds"]
	sites[sibling]["owner"] = 1
	for side in run.state["factions"]:
		side["next_order"] = 9999
	var task := run.fleet(1)
	task["cards"] = ["SOR_239", "SOR_239", "SOR_196"]
	sites[world]["cards"] = ["SEC_250", "SEC_250", "SOR_196"]
	sites[sibling]["cards"] = ["SOR_239"]
	check(not run.transfer(1, world, ["SOR_196"]), "a unique card has a one-copy fleet cap")
	check(run.transfer(1, world, ["SEC_250"]), "a reprint can fill the third non-unique spot")
	check(not run.transfer(1, world, ["SEC_250"]) and not run.transfer(1, sibling, ["SOR_239"]),
		"the reprint counts toward the same three-copy limit")
	check(sites[world]["cards"] == ["SEC_250", "SOR_196"], "blocked transfers leave reserves alone")
	check(task["cards"].size() == 4 and task["cards"].back() == "SEC_250", "the legal reserve joins the fleet")
	run.state["shipments"].append({"faction": 1, "fleet": 0, "world": world, "cards": ["SOR_239"], "route": []})
	run._deliver(run.state["shipments"][0])
	check(task["cards"].size() == 4 and sites[world]["cards"].count("SOR_239") == 1,
		"excess copies from legacy shipments stay in planetary reserve")
	task["cards"].append_array(["SOR_239", "SOR_196"])
	var saved_reserve: int = sites[world]["cards"].size()
	run = ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	check(run.fleet(1)["cards"].size() == 4 and run.state["worlds"][world]["cards"].size() == saved_reserve + 2,
		"existing saves move excess copies to planetary reserves")
	run.state["worlds"][world]["cards"] = ["SOR_239", "SOR_239", "SEC_250", "SEC_250",
		"SOR_196", "SOR_196", "SOR_095", "SOR_095", "SOR_095"]
	check(run.commissioning_cards(world).size() == 7, "commissioning counts only roster-eligible copies")


func test_factory_catalog() -> void:
	var run := _fixed_run(0, 8, 74)
	var home := "Coruscant"
	check(run.factory_catalog(0, home).is_empty() and not run.manufacture(0, home, "SOR_128"),
		"Manufacturing requires a factory")
	check(run.buy(0, home, "troopers"), "Build a barracks for direct manufacturing")
	finish_construction(run, home)
	var catalog := run.factory_catalog(0, home)
	check(not catalog.is_empty() and catalog.all(func(id): return run._fits_factory(lib.get_card(id), "troopers")),
		"The catalog contains the factory's actual products")
	var reserves: Array = run.state["worlds"][home]["cards"]
	var count := reserves.size()
	var credits: int = run.state["factions"][0]["credits"]
	var id: String = catalog[0]
	check(not run.manufacture(0, home, "SOR_231") and not run.manufacture(1, home, id),
		"Out-of-catalog and foreign factory purchases are rejected")
	check(run.manufacture(0, home, id) and reserves.size() == count + 1 and reserves.back() == id
		and int(run.state["factions"][0]["credits"]) == credits - run.manufacture_price(id),
		"Manufacturing adds the selected card and charges its listed price")
	run.state["factions"][0]["credits"] = 0
	check(not run.manufacture(0, home, id), "Cannot manufacture without enough credits")
	run.state["factions"][0]["credits"] = 1000
	reserves.resize(ConquestRun.RESERVE_LIMIT)
	check(not run.manufacture(0, home, id), "A full reserve blocks manufacturing")


func test_playable_commander() -> void:
	var run := _fixed_run(0, 8, 74)
	run._begin_battle(0, "Yavin")
	var m := Match.new()
	m.setup(lib, run.battle_config(run.player_battle(), false))
	while not m.pending.is_empty():
		AiBot.choose(m)
	var vader: CardInst = m.players[0].leader
	var luke: CardInst = m.players[1].leader
	check(vader == m.players[0].base and vader.in_play() and not vader.deployed and not vader.exhausted,
		"The primary commander starts ready on its leader side as the only base")
	check(m.trigger_sources().count(vader) == 1 and m.all_units().count(vader) == 1
		and Effects.candidates(m, {"kind": "unit_or_base"}, {"ctl": 0}).count(vader) == 1,
		"The command card is a single source and choice target")
	check(vader.abilities_with("action").size() == 1 and vader.abilities_with("on_attack").is_empty()
		and not {"a": "deploy"} in m.legal_actions(0), "Only the leader-side action is enabled before Vader deploys")
	var foe := m._new_inst("SOR_046", 1)
	m._put_in_play(foe, "ground", false)
	var shot := {"a": "attack", "uid": vader.uid, "target": foe.uid}
	check(shot in m.legal_actions(0) and m.do_action(shot), "Commanders can attack a normal unit")
	if not m.pending.is_empty():
		m.submit_choice([])
	check(vader.exhausted and vader.damage == foe.power() and foe.damage == 1,
		"Opening commanders swing for one while receiving normal combat damage")
	var xwing := m._new_inst("SOR_237", 1)
	m._put_in_play(xwing, "space", false)
	check(vader.uid in m.attack_targets(xwing) and vader.uid in m.attack_targets(foe),
		"Both arenas can attack the commander as their opposing base")
	var armor := m._new_inst("SOR_069", 0)
	check(vader in Effects.upgrade_targets(m, 0, armor), "A regular upgrade can target the commander")
	var max_hp := vader.max_hp()
	m.attach_upgrade(armor, vader, {"pre_equipped": true})
	check(armor.attached_to == vader and armor in vader.upgrades and vader.max_hp() == max_hp + armor.printed_hp(),
		"Attached upgrades modify the same health used by the base")
	var before := vader.damage
	var counter := vader.power()
	m.begin_attack(xwing, vader)
	m.pump()
	check(vader.damage == before + xwing.printed_power() and xwing.damage == counter and luke.damage == 0,
		"A space unit can attack the opposing ground commander and takes defensive retaliation")
	m.attach_token(vader, "shield")
	check(m.deal_damage(m.players[0].base, 4, null) == 0 and vader.shield_count() == 0,
		"A shield attached to the unit protects it from base damage")
	m = Match.new()
	m.setup(lib, run.battle_config(run.player_battle(), false))
	while not m.pending.is_empty():
		AiBot.choose(m)
	vader = m.players[0].leader
	luke = m.players[1].leader
	var trooper := m._new_inst("SOR_128", 0)
	trooper.zone = "hand"
	m.players[0].hand.append(trooper)
	check(m.do_action({"a": "play", "uid": trooper.uid}) and m.do_action({"a": "pass"}),
		"A Villainy card primes the commander's front-side action")
	check(m.do_action({"a": "ability", "uid": vader.uid, "idx": 0})
		and m.submit_choice([luke.uid]) and m.submit_choice([luke.uid])
		and vader.exhausted and luke.damage == 2,
		"The front-side action resolves from the base slot against both unit and base roles")


func test_command_boost() -> void:
	var run := _fixed_run(1, 8, 85)
	run._begin_battle(1, "Coruscant")
	var m := Match.new()
	m.setup(lib, run.battle_config(run.player_battle(), true))
	_ready_to_act(m)
	var ps: PlayerState = m.players[0]
	var luke := ps.leader
	var uid := luke.uid
	check(luke.power() == 1 and m.players[1].leader.power() == 1, "Both commanders begin with one base power")
	var saber := m._new_inst("SOR_053", 0)
	check(luke in Effects.upgrade_targets(m, 0, saber), "Luke can equip his saber in his command slot")
	m.attach_upgrade(saber, luke, {"pre_equipped": true})
	check(luke.power() == 1 + saber.printed_power(), "Equipment increases the restricted power")
	var epic := {"a": "deploy"}
	var threshold := m.command_boost_cost(luke)
	while ps.resources.size() < threshold - 1:
		m.move_to_resources(0, m._new_inst("SOR_095", 0))
	check(epic not in m.legal_actions(0), "The printed resource requirement gates the boost")
	m.move_to_resources(0, m._new_inst("SOR_095", 0), true)
	m.deal_damage(luke, 12, null)
	var max_hp := luke.max_hp()
	luke.exhausted = true
	check(epic in m.legal_actions(0) and m.do_action(epic), "The commander can take the Epic Action with the required resources")
	check(luke.uid == uid and ps.base == luke and luke.exhausted and luke.upgrades.has(saber)
		and luke.power() == 4 + saber.printed_power() and luke.damage == 12 and luke.max_hp() == max_hp + 7,
		"The boost adds seven battle HP and restores printed power without readying or replacing Luke")
	check(m.command_boost_cost(luke) < 0 and m.all_units().count(luke) == 1, "The boost can only be used once per battle")
	m = Match.new()
	m.setup(lib, run.battle_config(run.player_battle(), true))
	check(m.players[0].leader.power() == 1, "The next battle starts at one base power again")


func test_replacement_without_milestone() -> void:
	var run := _fixed_run(1, 8, 85)
	for world in ["Yavin", "Corellia", "Geonosis"]:
		run.state["worlds"][world]["owner"] = 1
	var side: Dictionary = run.state["factions"][1]
	side["milestones"] = [3]
	var fleet := run.fleet(1)
	fleet["leader_alive"] = false
	run._retire_leader(1, fleet["leader"])
	check(run.available_milestone(1) == 0 and not run.can_build_commander(1, "Yavin"), "The next fleet unlock is still locked")
	check(run.send_replacement(1, "Yavin", 0, "SOR_009") and fleet["leader"] == "SOR_009"
		and fleet["leader_alive"] and side["milestones"] == [3] and run.fleets(1).size() == 1,
		"Leia replaces Luke at three worlds without adding a fleet or using an unlock")
	fleet["leader_alive"] = false
	run._retire_leader(1, fleet["leader"])
	fleet["world"] = ""
	fleet["cards"] = []
	run.state["worlds"]["Geonosis"]["cards"] = ["SOR_095"]
	var choices := run.replacement_commanders(1, "Geonosis")
	check(not choices.is_empty() and run.send_replacement(1, "Geonosis", 0, choices[0])
		and fleet["world"] == "Geonosis" and fleet["cards"] == ["SOR_095"]
		and run.state["worlds"]["Geonosis"]["cards"].is_empty() and side["milestones"] == [3],
		"A lost fleet can reform at a controlled planet with the reserves available there")


func test_command_training() -> void:
	var run := _fixed_run(0, 8, 72)
	for side in run.state["factions"]:
		side["next_order"] = 9999
	var home := "Coruscant"
	var task := run.fleet(0)
	task["cards"] = ["SOR_231", "SOR_231"] + run.fleet(0)["cards"]
	run.state["factions"][0]["credits"] = 1000
	check(not run.can_train(0, home, 0, "health") and run.buy(0, home, "training"), "a Training Center is required")
	check(not run.can_buy(0, home, "armory"), "the Training Center occupies a normal building slot")
	finish_construction(run, home)
	for perk in ["health", "resources"]:
		check(run.train(0, home, 0, perk) and run.train(0, home, 0, perk)
			and not run.train(0, home, 0, perk), perk + " purchases respect their caps")
	check(run.train(0, home, 0, "command_shield"), "training adds a recurring command shield")
	check(run.train(0, home, 0, "command_power") and not run.train(0, home, 0, "command_power"),
		"commander power training adds one permanent rank")
	for perk in ["opening", "shield", "experience"]:
		check(run.train(0, home, 0, perk, "SOR_231") and not run.train(0, home, 0, perk, "SOR_231"),
			perk + " is purchased once for the TIE Advanced")
	check(not run.train(0, home, 0, "equipment", "SOR_231", "SHD_174")
		and run.train(0, home, 0, "equipment", "SOR_231", "SOR_121"), "permanent equipment enforces printed vehicle requirements")
	var total := run.price("training") + 2 * run.price("health") + 2 * run.price("resources")
	for perk in ["command_shield", "command_power", "opening", "shield", "experience", "equipment"]:
		total += run.price(perk)
	check(run.state["factions"][0]["credits"] == 1000 - total, "the wallet is charged only for valid purchases")
	run = ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	task = run.fleet(0)
	run._begin_battle(0, "Corellia")
	var key := run.player_battle()
	var cfg := run.battle_config(key, false)
	check(not cfg["players"][0].has("base") and not cfg["rules"].aspect_penalties and not cfg["rules"].hero_villain_gate,
		"Conquest supplies no base cards or aspect restrictions")
	check(cfg["players"][0]["deck"].count("SOR_231") == task["cards"].count("SOR_231") - 1,
		"the preplayed unit uses a real fleet copy")
	var m := Match.new()
	m.setup(lib, cfg)
	var ps: PlayerState = m.players[0]
	while not m.pending.is_empty():
		AiBot.choose(m)
	var tie: CardInst = ps.units.filter(func(unit): return unit.id == "SOR_231")[0]
	check(ps.base.max_hp() == 40 and ps.leader.max_hp() == 40 and ps.resources.size() == 4,
		"training health and starting resources persist across save and setup")
	check(ps.leader.power() == 2, "trained commander power applies from the opening of the next battle")
	check(tie.id == "SOR_231" and not tie.exhausted and tie.shield_count() == 1
		and tie.upgrades.any(func(up): return up.id == "SOR_121") and tie.power() > tie.printed_power(),
		"opening unit starts ready with attached equipment, Experience and Shield")
	check(m.deal_damage(ps.base, 5, null) == 0 and ps.base.damage == 0, "trained command shield absorbs the first hit")
	m.deal_damage(ps.base, 16, null)
	check(ps.leader.in_play() and ps.leader.remaining_hp() == 24, "The deployed commander uses live base health")
	m.deal_damage(ps.leader, 3, null)
	m.heal(ps.leader, 2)
	check(ps.base.damage == 17 and ps.leader.damage == 17, "deployed commander damage and healing use the same pool")
	m.defeat(tie)
	check(m.roster_losses[0] == ["SOR_231"], "preplayed copies are permanently lost when defeated")
	m.set_winner(0, "test victory")
	run.finish_battle(key, m, false)
	check(task["command_damage"] == 17, "surviving commander retains damage after battle")
	run.tick(59)
	check(task["command_damage"] == 17, "recovery waits a full minute")
	run._begin_battle(0, "Naboo")
	run.tick(3)
	check(task["command_damage"] == 17, "engaged commanders do not heal on the strategic clock")
	key = run.player_battle()
	cfg = run.battle_config(key, true)
	check(cfg["players"][0]["base_damage"] == 17, "the next battle starts with existing wounds")
	m = Match.new()
	m.setup(lib, cfg)
	m.set_winner(0, "test victory")
	run.finish_battle(key, m, true)
	run.tick(60)
	check(task["command_damage"] == 7, "ambient recovery heals ten HP per minute after battle")
	run.tick(60)
	check(task["command_damage"] == 0, "recovery stops at full health")


func test_command_retreat() -> void:
	var run := _fixed_run(0, 8, 72)
	for side in run.state["factions"]:
		side["next_order"] = 9999
	run.state["worlds"]["Corellia"]["owner"] = 0
	run.fleet(0)["world"] = "Corellia"
	check(run.order(0, "Naboo"), "a living commander can invade")
	run.tick(40)
	var key := run.player_battle()
	var m := Match.new()
	m.setup(lib, run.battle_config(key, false))
	check(m.players[0].base.max_hp() == 30 and m.players[0].base.is_commander(),
		"untrained fleet command starts at 30 HP")
	m.deal_damage(m.players[0].base, 30, null)
	m._state_based()
	check(m.winner == 1 and m.roster_leader_lost[0], "Depleting commander health ends the match")
	var survivors: Array = run.fleet(0)["cards"].duplicate()
	var result := run.finish_battle(key, m, true)
	check(result["leader_lost"] and run.fleet(0)["retreating"] and run.fleet(0)["route"] == ["Corellia"],
		"the survivors retreat along the nearest route even when the capital is held")
	run = ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	run.tick(40)
	var task := run.fleet(0)
	check(run.idle(task) and task["world"] == "Corellia" and task["cards"] == survivors,
		"retreat and surviving roster persist across save and reload")
	check(not run.order(0, "Naboo") and not run.order(0, "Coruscant") and run._defender_index(0, "Corellia") == 0,
		"leaderless fleet is available to defend and cannot attack or move")
	var commander: String = run.eligible_commanders(0, "Coruscant")[0]
	check(not run.eligible_commanders(0, "Coruscant").has("SOR_010"), "a defeated character cannot be recommissioned")
	check(run.send_replacement(0, "Coruscant", 0, commander) and not task["leader_alive"]
		and not run.can_send_replacement(0, "Coruscant", 0), "new commander travels separately and cannot be ordered twice")
	run = ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	run.tick(40)
	task = run.fleet(0)
	check(task["leader"] == commander and task["leader_alive"] and task["command_damage"] == 0
		and run.order(0, "Naboo"), "delivery restores an existing fleet to active command")
	run.tick(40)
	m = Match.new()
	m.setup(lib, run.battle_config(run.player_battle(), false))
	m.defeat(m.players[0].leader)
	m._state_based()
	check(m.winner == 1 and m.roster_leader_lost[0], "direct defeat of the deployed commander also ends battle")


func test_era_production() -> void:
	var campaign := _fixed_run(0, 32, 73)
	var worlds: Dictionary = campaign.state["worlds"]
	var funds: Dictionary = campaign.state["factions"][0]
	for group in [["Coruscant", "officers"], ["Corellia", "government"], ["Naboo", "armory"]]:
		var world: String = group[0]
		var factory: String = group[1]
		worlds[world]["owner"] = 0
		worlds[world]["cards"] = []
		funds["credits"] = 200
		var price := campaign.price(factory) + campaign.price("produce")
		check(campaign.buy(0, world, factory), "new factories take credits")
		finish_construction(campaign, world)
		check(campaign.buy(0, world, "produce"), "completed factories produce reserves")
		var cards: Array = worlds[world]["cards"]
		check(cards.size() == 4 and funds["credits"] == 200 - price and cards.all(func(id): return campaign._fits_factory(lib.get_card(id), factory)),
			"%s produces only its category" % factory)
		check(campaign.can_buy(0, world, "troopers") == (world != "Coruscant"),
			"new factories each count as one slot alongside existing facilities")
	var equipment := campaign._factory_pool("Naboo", 0, "armory")
	for item_type in ["weapon", "armor", "modification"]:
		check(equipment.any(func(id): return item_type in lib.get_card(id)["traits"]), "Armory includes " + item_type)
	check(equipment.has("SOR_121") and not equipment.has("LOF_238"), "Armory supports era equipment and excludes Revan's blades")

	for world in ConquestGalaxy.NATIVE_RECRUITS:
		worlds[world]["owner"] = 0
		worlds[world]["facilities"] = ["fortification", "satellite"]
		for entry in ConquestGalaxy.NATIVE_RECRUITS[world]:
			worlds[world]["cards"] = []
			funds["credits"] = 200
			check(campaign.buy(0, world, entry), "native procurement works with both building slots occupied")
			var cards: Array = worlds[world]["cards"]
			check(cards.size() == 4 and cards.all(func(id): return ConquestGalaxy.native_match(lib.get_card(id), entry)), entry + " recruits its own units")
	for faction in 3:
		check(campaign.eligible_commanders(faction, "Tatooine").has("HMW_018"), "Tatooine recruits the Tusken leader")
		check(campaign.eligible_commanders(faction, "Kashyyyk").has("HMW_009"), "Kashyyyk recruits Chewbacca")
		var geonosis := campaign.eligible_commanders(faction, "Geonosis")
		check(not geonosis.has("KYB_005") and not geonosis.has("TWI_005") and not geonosis.has("HMW_008"),
			"Geonosis excludes the retired custom leader and dead Clone Wars leaders")
	check(not ConquestGalaxy.era_unit(lib.get_card("TWI_034")) and not ConquestGalaxy.era_unit(lib.get_card("LOF_130")),
		"dead Clone Wars characters and ancient characters are outside the recruitment roster")

func test_voluntary_withdrawal() -> void:
	var run := _fixed_run(0, 8, 81)
	for side in run.state["factions"]:
		side["next_order"] = 9999
	var worlds: Dictionary = run.state["worlds"]
	worlds["Corellia"]["owner"] = 0
	var task := run.fleet(0)
	task["world"] = "Corellia"
	run._begin_battle(0, "Naboo")
	var key := run.player_battle()
	check(run.withdrawal_plan(key) == ["Corellia"], "an invading commander can return to the departure planet")
	var cards: Array = task["cards"].duplicate()
	var loss: String = cards.pop_front()
	var m := Match.new()
	m.setup(lib, run.battle_config(key, true))
	_ready_to_act(m)
	m.roster_losses[0].append(loss)
	m.deal_damage(m.players[0].base, 16, null)
	var result := run.withdraw_player(key, m)
	check(result.get("destination") == "Corellia" and not result["leader_lost"] and result["losses"] == 1
		and task["cards"] == cards and task["command_damage"] == 16 and task["leader_alive"],
		"retreat keeps surviving cards and existing commander wounds")
	check(task["world"] == "Naboo" and task["route"] == ["Corellia"] and worlds["Naboo"]["owner"] == -1,
		"retreat travels through hyperspace without occupying the target")
	check(run.finish_battle(key, m, true).is_empty(), "settled retreat cannot be paid or processed twice")
	run.tick(60)
	check(run.idle(task) and task["world"] == "Corellia" and task["command_damage"] == 6,
		"returning fleet can rest, reinforce and move again")

	task["last_world"] = "Coruscant"
	run._begin_battle(1, "Corellia")
	key = run.player_battle()
	check(run.withdrawal_plan(key) == ["Coruscant"], "the defender retreats to its previous friendly planet")
	worlds["Coruscant"]["owner"] = 1
	check(run.withdrawal_plan(key).is_empty(), "a fleet cannot withdraw when every other friendly planet has fallen")
	worlds["Naboo"]["owner"] = 0
	m = Match.new()
	m.setup(lib, run.battle_config(key, true))
	_ready_to_act(m)
	result = run.withdraw_player(key, m)
	check(result.get("destination") == "Naboo" and worlds["Corellia"]["owner"] == 1
		and task["cards"] == cards and task["leader_alive"],
		"a withdrawing defender yields the planet and falls back to another friendly world when needed")


func _ready_to_act(m: Match) -> void:
	for i in 10:
		if m.can_act(0):
			return
		if m.pending.is_empty():
			AiBot.act(m)
		else:
			AiBot.choose(m)


func test_local_catalogs() -> void:
	var run := _fixed_run(0, 32, 94)
	var worlds: Dictionary = run.state["worlds"]
	for item in [
		[0, "Lothal", ["JTL_163", "SOR_180", "SEC_136", "IC27_024", "SEC_193", "ASH_033", "LAW_076"]],
		[1, "Lothal", ["SOR_151", "SOR_050", "SOR_188", "SEC_155", "LAW_256", "ASH_114"]],
		[0, "Endor", ["JTL_260", "SOR_128", "SOR_084", "ASH_143"]],
		[1, "Endor", ["ASH_166", "ASH_034", "HMW_045"]],
		[2, "Naboo", ["LOF_192", "SEC_120", "LOF_247"]],
		[2, "Dathomir", ["ASH_055", "LOF_059", "LOF_160", "ASH_050", "ASH_104"]],
		[2, "Bespin", ["SHD_229", "LAW_108", "SOR_063", "LAW_111", "LAW_169"]],
		[2, "Kashyyyk", ["HMW_127", "TWI_044", "SHD_205"]],
		[2, "Mandalore", ["SHD_258"]],
		[2, "Tatooine", ["HMW_240", "HMW_221", "HMW_224"]],
		[2, "Geonosis", ["TWI_081", "TWI_230"]],
		[2, "Kamino", ["TWI_129", "TWI_241", "TWI_111", "TWI_051", "TWI_169"]],
	]:
		var faction: int = item[0]
		var world: String = item[1]
		worlds[world]["owner"] = faction
		worlds[world]["cards"] = []
		run.state["factions"][faction]["credits"] = 500
		var catalog := run.factory_catalog(faction, world, true)
		check(not catalog.any(func(id): return lib.get_card(id).get("custom", false)), "Local catalog contains only official cards")
		var missing: Array = item[2].filter(func(id): return not id in catalog)
		check(missing.is_empty(), "%s offers the appropriate local printings (missing %s)" % [world, str(missing)])
		var id: String = item[2][0]
		check(run.manufacture(faction, world, id, true) and worlds[world]["cards"] == [id],
			"local purchase produces the selected card on " + world)
	check("LAW_003" in run.eligible_commanders(0, "Lothal")
		and not "LAW_003" in run.eligible_commanders(1, "Lothal")
		and "HMW_014" in run.eligible_commanders(1, "Endor"), "faction-specific commanders follow the roster")
	var lothal := run.eligible_commanders(0, "Lothal")
	check(["SOR_016", "JTL_002", "ASH_004", "SEC_011", "LAW_003"].all(func(id): return id in lothal)
		and "ASH_006" in run.eligible_commanders(1, "Lothal"), "Lothal unlocks every Thrawn leader and Spectre leader for the matching factions")
	check("SHD_002" in run.eligible_commanders(0, "Bespin") and "TWI_016" not in run.eligible_commanders(0, "Bespin"),
		"Bespin adds Underworld leaders while excluding earlier-era commanders")
	check("KYB_006" not in run.eligible_commanders(2, "Tatooine"), "Tatooine excludes the custom Jawa leader")
	for faction in 3:
		var kamino := run.eligible_commanders(faction, "Kamino")
		check(["SHD_009", "TS26_006", "HMW_006"].all(func(id): return (id in kamino) == (faction == 1))
			and ("HMW_003" in kamino) == (faction == 0) and not "TWI_007" in kamino,
			"Kamino offers the three exact Rebel prints and the Imperial Hemlock")
	var imperial_mandalore := run.eligible_commanders(0, "Mandalore")
	check(["SHD_001", "SHD_007", "ASH_008"].all(func(id): return id in imperial_mandalore)
		and not "SHD_018" in imperial_mandalore, "Imperial Mandalore offers Gar Saxon and Gideon")
	var rebel_mandalore := run.eligible_commanders(1, "Mandalore")
	check(["SHD_018", "ASH_014", "SOR_014", "ASH_006", "SHD_012", "ASH_010"].all(func(id): return id in rebel_mandalore)
		and not "SHD_001" in rebel_mandalore and not "SHD_007" in rebel_mandalore, "Rebel Mandalore offers Mando, Sabine, and Bo-Katan")
	var hutt_mandalore := run.eligible_commanders(2, "Mandalore")
	check(lib.cards.values().filter(func(card): return card["type"] == "leader" and "mandalorian" in card["traits"])
		.all(func(card): return card["id"] in hutt_mandalore), "The Hutts can commission every official Mandalorian leader on Mandalore")
	for faction in 3:
		var leaders := run.eligible_commanders(faction, "Dathomir")
		check(("LOF_005" in leaders) == (faction == 0) and ("HMW_001" in leaders) == (faction == 1)
			and "KYB_008" not in leaders, "Dathomir offers the requested official leader only to the matching faction")
	worlds["Lothal"]["owner"] = 1
	worlds["Endor"]["owner"] = 2
	check(not run.can_manufacture(1, "Lothal", "JTL_163", true)
		and run.factory_catalog(2, "Endor", true).is_empty()
		and not run.can_manufacture(0, "Lothal", "JTL_163", true), "local catalogs enforce faction and ownership")
	check(ConquestGalaxy.territory_icon("Endor", 0) == "endor-empire"
		and ConquestGalaxy.territory_icon("Lothal", 1) == "lothal-rebels", "planet insignia follow the occupier")


func test_dathomir_commanders() -> void:
	var m := _commander_match("HMW_001")
	var asajj: CardInst = m.players[0].leader
	var raider := m._new_inst("SOR_128", 0)
	m._put_in_play(raider, "ground", false)
	raider.mods.append({"kw": "raid", "v": 2, "dur": "phase"})
	var raid := raider.kw("raid")
	asajj.damage = 7
	var target: CardInst = m.players[1].base
	check(asajj.abilities_with("action").size() == 1
		and m.do_action({"a": "ability", "uid": asajj.uid, "idx": 0})
		and m.submit_choice([raider.uid]) and m.submit_choice([target.uid])
		and asajj.damage == 7 - raid and target.damage == raider.printed_power()
		and raider.kw("raid") == raid and not raider.has_kw("restore"), "Asajj converts Raid to healing for exactly one attack")

	m = _commander_match("HMW_001", true)
	asajj = m.players[0].leader
	target = m.players[1].base
	asajj.damage = 7
	check(m.do_action({"a": "ability", "uid": asajj.uid, "idx": 0})
		and m.submit_choice([asajj.uid]) and m.submit_choice([target.uid])
		and asajj.damage == 7 and target.damage == asajj.printed_power() + 2
		and asajj.kw("restore") == 2, "Asajj converts her Restore to Raid for the selected attack")

	m = _commander_match("LOF_005")
	var morgan: CardInst = m.players[0].leader
	raider = m._new_inst("SOR_128", 0)
	m._put_in_play(raider, "ground", false)
	raider.mods.append({"kw": "raid", "v": 2, "dur": "phase"})
	var recruit := m._new_inst("SOR_128", 0)
	recruit.zone = "hand"
	recruit.mods.append({"kw": "raid", "v": 1, "dur": "phase"})
	m.players[0].hand = [recruit]
	var action := {"a": "ability", "uid": morgan.uid, "idx": 0}
	check(action not in m.legal_actions(0), "Morgan needs a qualifying unit that has attacked")
	var payment: int = m.players[0].available()
	m.attacked_with[0].append(raider.uid)
	check(m.do_action(action) and m.pending.get("options") == [raider.uid] and m.submit_choice([raider.uid])
		and m.pending.get("options") == [recruit.uid] and m.submit_choice([recruit.uid])
		and recruit.in_play() and morgan.exhausted and m.players[0].available() == payment - maxi(0, recruit.cost() - 1),
		"Morgan plays a unit sharing an attacked ally's keyword at a discount")

	m = _commander_match("LOF_005", true)
	morgan = m.players[0].leader
	raider = m._new_inst("SOR_128", 0)
	m._put_in_play(raider, "ground", false)
	raider.mods.append({"kw": "raid", "v": 2, "dur": "phase"})
	recruit = m._new_inst("SOR_128", 0)
	recruit.mods.append({"kw": "raid", "v": 1, "dur": "phase"})
	recruit.zone = "hand"
	m.players[0].hand = [recruit]
	var cost := m.play_cost(0, recruit)
	check(m.do_action({"a": "attack", "uid": morgan.uid, "target": m.players[1].base.uid})
		and m.play_cost(0, recruit) == cost - 1, "Morgan's attack grants the matching-keyword discount")
	m._play_card(0, recruit, false)
	check(m.players[0].next_play_discounts.is_empty(), "Playing a unit consumes Morgan's discount")


func _commander_match(leader: String, deployed := false) -> Match:
	var run := _fixed_run(0, 8, 306)
	run.fleet(0)["leader"] = leader
	run._begin_battle(0, "Corellia")
	var m := Match.new()
	m.setup(lib, run.battle_config(run.player_battle(), true))
	_ready_to_act(m)
	if deployed:
		while m.players[0].resources.size() < m.command_boost_cost(m.players[0].leader):
			m.move_to_resources(0, m._new_inst("SOR_095", 0))
		m._deploy_leader(0)
		m.pump()
	return m


func test_kamino_commanders() -> void:
	var m := _commander_match("SHD_009")
	var hunter: CardInst = m.players[0].leader
	var scout := m._new_inst("SOR_205", 0)
	m._put_in_play(scout, "ground", false)
	var resource := m._new_inst("SOR_205", 0)
	m.move_to_resources(0, resource)
	var top: CardInst = m.players[0].deck[0]
	check(m.do_action({"a": "ability", "uid": hunter.uid, "idx": 0})
		and m.submit_choice([resource.uid]) and resource.zone == "hand"
		and top in m.players[0].resources and top.exhausted, "Hunter exchanges the resource that matches a friendly Cunning unit")
	m = _commander_match("HMW_003")
	var hemlock: CardInst = m.players[0].leader
	var enemy := m._new_inst("SOR_046", 1)
	m._put_in_play(enemy, "ground", false)
	var tagged := m._new_inst("SOR_128", 1)
	m._put_in_play(tagged, "ground", false)
	m.attach_token(tagged, "weakness")
	check(m.do_action({"a": "ability", "uid": hemlock.uid, "idx": 0})
		and not tagged.uid in m.pending.get("options", []) and m.submit_choice([enemy.uid])
		and enemy.upgrades.any(func(upgrade): return upgrade.name() == "Weakness"),
		"Hemlock gives Weakness to a unit that does not already have it")


func test_official_conquest_save() -> void:
	var run := _fixed_run(0, 16, 77)
	var world: Dictionary = run.state["worlds"]["Coruscant"]
	world["cards"] = ["KYB_007", "KYB_002", "SOR_128"]
	var task := run.fleet(0)
	task["cards"] = ["KYB_007", "SOR_128"]
	task["leader"] = "KYB_008"
	task["training"] = {"opening": "KYB_007", "units": {"KYB_007": {"experience": 1}}}
	var hutt := run.fleet(2)
	hutt["leader"] = "KYB_006"
	var survivors: Array = hutt["cards"].duplicate()
	run.state["shipments"].append({"faction": 2, "leader": "KYB_005", "fleet": 0, "world": "Nal Hutta"})
	run.state["shipments"].append({"faction": 0, "cards": ["KYB_007"], "fleet": 0, "world": "Coruscant"})
	var credits: int = run.state["factions"][2]["credits"]
	run = ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	task = run.fleet(0)
	hutt = run.fleet(2)
	var shipments: Array = run.state["shipments"]
	check(task["leader"] == "LOF_005" and task["cards"] == ["JTL_163", "SOR_128"]
		and run.state["worlds"]["Coruscant"]["cards"] == ["JTL_163", "SOR_128"]
		and task["training"]["opening"] == "JTL_163" and "JTL_163" in task["training"]["units"],
		"Loading replaces old Morgan and walkers with their official cards and preserves training")
	check(hutt["leader"].is_empty() and not hutt["leader_alive"] and hutt["cards"] == survivors
		and shipments.size() == 1 and shipments[0]["cards"] == ["JTL_163"]
		and run.state["factions"][2]["credits"] == credits + run.price("commission"),
		"Retiring old custom leaders preserves surviving fleet cards and refunds an unfinished commission")


func test_final_capture() -> void:
	var run := _fixed_run(0, 8, 67)
	for name in run.state["worlds"]:
		run.state["worlds"][name]["owner"] = 0 if name != "Corellia" else 1
	check(run.buy(1, "Corellia", "satellite"), "the defender starts construction on the last world")
	run._begin_battle(1, "Mandalore")
	run._begin_battle(0, "Corellia")
	var keys: Array = run.state["battles"].keys()
	var incoming := Match.new()
	incoming.setup(lib, run.battle_config(keys[0], true))
	incoming.set_winner(1, "Invading fleet won")
	var final_attack := Match.new()
	final_attack.setup(lib, run.battle_config(keys[1], true))
	final_attack.set_winner(0, "Last planet captured")
	run.finish_battle(keys[1], final_attack, true)
	check(run.state["status"] == "won" and run.player_battle().is_empty(), "final capture closes the battle queue")
	check(run.state["worlds"]["Corellia"]["construction"].is_empty()
		and "satellite" not in run.state["worlds"]["Corellia"]["facilities"], "capture clears the old owner's pending construction")
	check(run.finish_battle(keys[0], incoming, true).is_empty() and run.state["worlds"]["Mandalore"]["owner"] == 0,
		"a queued invasion cannot alter ownership after the final capture")

func test_themed_worlds() -> void:
	var run := _fixed_run(0, 32, 81)
	for entry in [
		[0, "Jedha", ["SOR_001", "LAW_008"], ["SOR_033", "LAW_178"], ["SOR_145"]],
		[1, "Jedha", ["SOR_018", "SOR_013", "SOR_004"], ["SOR_145", "LAW_119"], ["LAW_178"]],
		[0, "Tantiss", ["HMW_003"], ["HMW_064", "SHD_087"], ["SHD_198"]],
		[1, "Tantiss", ["SHD_009", "HMW_006"], ["SHD_198", "SHD_154", "SHD_102", "TWI_144"], ["HMW_064"]],
		[0, "Jakku", ["LOF_001", "SHD_011", "LOF_006"], ["JTL_134", "JTL_132"], ["SHD_153"]],
		[1, "Jakku", ["SHD_004", "SHD_003", "JTL_013"], ["SHD_153", "LAW_095"], ["JTL_134"]],
	]:
		var faction: int = entry[0]
		var world: String = entry[1]
		run.state["worlds"][world]["owner"] = faction
		run.state["worlds"][world]["facilities"] = ["troopers", "fighters"]
		var choices := run.eligible_commanders(faction, world)
		var local := run.factory_catalog(faction, world, true)
		var factory := run.factory_catalog(faction, world)
		check(entry[2].all(func(id): return id in choices) and choices.all(func(id):
			return ConquestGalaxy.fits_alignment(lib.get_card(id), faction)), world + " offers the right official commanders by occupier")
		check(entry[3].all(func(id): return id in local) and entry[4].all(func(id): return id not in local),
			world + " local production follows the occupier's media roster")
		check(not factory.is_empty() and factory.all(func(id):
			return ConquestGalaxy.themed_card(lib.get_card(id), world, faction)), world + " factories stay within the same roster")
		check(not run.can_manufacture(faction, world, entry[4][0], true), world + " enforcement blocks enemy production")
	for faction in [0, 1]:
		var alignment := "villainy" if faction == 0 else "heroism"
		var mandalorians := run.eligible_commanders(faction, "Mandalore")
		check(mandalorians.all(func(id): return alignment in lib.get_card(id)["aspects"])
			and "TWI_010" not in mandalorians and "SEC_005" not in mandalorians,
			"Mandalore commanders match the capturing faction and current era")
		run.state["worlds"]["Mandalore"]["owner"] = faction
		var local := run.factory_catalog(faction, "Mandalore", true)
		check(("ASH_097" in local) == (faction == 0) and ("ASH_062" in local) == (faction == 1),
			"Mandalore produces Gideon's and Din Djarin's units for the corresponding owners")


func test_raider_arrivals() -> void:
	var run := _fixed_run(0, 8, 381)
	var galaxy := ConquestGalaxy
	var old_state := run.state.duplicate(true)
	old_state["factions"].resize(galaxy.PLAYER_FACTIONS)
	old_state["intel"].resize(galaxy.PLAYER_FACTIONS)
	var old_run := ConquestRun.new(lib, old_state)
	check(old_run.state["factions"].size() == galaxy.FACTIONS.size() and old_run.state["intel"].size() == galaxy.FACTIONS.size(),
		"Loading a three-faction save schedules the new rivals")
	for faction in galaxy.PLAYER_FACTIONS:
		run.state["factions"][faction]["next_order"] = 9999
	for faction in [galaxy.SHADOW_COLLECTIVE, galaxy.ANCIENT_SITH]:
		check(run.fleet(faction)["world"].is_empty() and run.held_worlds(faction) == 0 and run.fleet(faction)["cards"].is_empty(),
			"The raider has no homeworld or standing fleet at launch")
		run.state["factions"][faction]["raid_at"] = 2.0
	run.tick(1.0)
	check(run.fleet(galaxy.SHADOW_COLLECTIVE)["route"].is_empty(), "No fleet launches ahead of its scheduled emergence")
	run.tick(1.0)
	var first := run.fleet(galaxy.SHADOW_COLLECTIVE)
	var second := run.fleet(galaxy.ANCIENT_SITH)
	check(first["leader"] == "TS26_003" and second["leader"] == "LOF_017" and first["world"].is_empty() and second["world"].is_empty()
		and first["route"].size() == 1 and second["route"].size() == 1 and first["route"] != second["route"],
		"Maul and Revan lead inbound fleets with separate targets and no origin planet")
	if first["route"].is_empty() or second["route"].is_empty():
		return
	for faction in [galaxy.SHADOW_COLLECTIVE, galaxy.ANCIENT_SITH]:
		var cards: Array = run.fleet(faction)["cards"]
		check(cards.size() >= ConquestRun.MIN_FLEET and run._fitted_cards([], cards) == cards
			and cards.all(func(id): return galaxy.raider_card(lib.get_card(id), faction)),
			"Raider deck is playable, aligned, official and within the copy limit")
	check(["LAW_249", "SHD_029", "SEC_088"].all(func(id): return id in first["cards"])
		and ["LOF_234", "LOF_131"].all(func(id): return id in second["cards"]),
		"Shadow Collective brings multiple syndicates and Ancient Sith includes both eras")
	var restored := ConquestRun.new(lib, JSON.parse_string(JSON.stringify(run.state)))
	restored.tick(ConquestRun.RAIDER_APPROACH_TIME)
	for faction in [galaxy.SHADOW_COLLECTIVE, galaxy.ANCIENT_SITH]:
		var task := restored.fleet(faction)
		var key: String = task["engagement"]
		check(restored.state["battles"].has(key) and restored.state["battles"][key]["origin"].is_empty(),
			"Saving and loading the approach leads to a normal battle with no source planet")
		if key.is_empty():
			continue
		var battle: Dictionary = restored.state["battles"][key]
		var target: String = battle["world"]
		check(int(battle["defender"]) == restored.state["player"] or battle.has("resolve_at"),
			"Raids use the normal player response or timed bot simulation")
		var m := Match.new()
		m.setup(lib, restored.battle_config(key, false))
		var victory: bool = faction == galaxy.SHADOW_COLLECTIVE
		m.set_winner(0 if victory else 1, "Raid regression")
		var result := restored.finish_battle(key, m, false)
		check(result["captured"] == victory and ((task["world"] == target and restored.held_worlds(faction) == 1) if victory
			else (task["world"].is_empty() and restored.held_worlds(faction) == 0)),
			"First raid can take a foothold or be repelled without an invalid retreat")
		if victory:
			var production := restored.factory_catalog(faction, target, true)
			restored._bot_order(faction, 0)
			check(not production.is_empty() and production.all(func(id): return galaxy.raider_card(lib.get_card(id), faction))
				and not task["route"].is_empty(), "A pirate foothold produces its own roster and expands through the lanes")

func test_fleet_aspects() -> void:
	var example := ConquestRun.start(lib, 1, 32, 22, "JTL_012", false, "command")
	var options := 0
	var minimum := 999
	for faction in ConquestGalaxy.PLAYER_FACTIONS:
		for leader in ConquestGalaxy.leader_variants(lib, faction, "", true):
			for aspect in ConquestRun.BASE_ASPECTS:
				var cards := example.starting_cards(faction, leader, aspect)
				options += 1
				minimum = mini(minimum, cards.size())
				check(cards.size() == 20 and example._fitted_cards([], cards) == cards and cards.all(func(id):
					return example.card_fits_aspects(lib.get_card(id), leader, aspect)),
					"%s with %s can build an eligible 20-card starter" % [leader, aspect])
	for faction in [ConquestGalaxy.SHADOW_COLLECTIVE, ConquestGalaxy.ANCIENT_SITH]:
		var commander: String = ConquestGalaxy.FACTIONS[faction]["leader"]
		var raider := example.starting_cards(faction, commander, "aggression")
		check(raider.size() == 20 and raider.all(func(id): return ConquestGalaxy.raider_card(lib.get_card(id), faction)),
			"Raiders can field a full 20-card fleet without leaving their faction roster")
	var rebels := []
	for id in lib.cards:
		var data := lib.get_card(id)
		if data["type"] in ["unit", "event", "upgrade"] and "rebel" in data["traits"] and example._production_card(data) \
				and example.card_fits_aspects(data, "JTL_012", "command"):
			rebels.append_array([id, id, id])
	var capacity := example._fitted_cards([], rebels, 1000).size()
	print("CONQUEST ASPECT AUDIT: %d starter choices, smallest %d cards; red/green/white Rebel capacity %d" % [options, minimum, capacity])
	check(capacity >= 30, "Red, green and white can support a 30-card Rebel roster")
	check(example.fleet(1)["base_aspect"] == "command" and example.fleet(1)["cards"].size() == 20,
		"The player's chosen opening aspect configures a 20-card fleet")
	check(example.card_fits_aspects(lib.get_card("SOR_151"), "SOR_008", "vigilance"), "Hera can still recruit an off-aspect Spectre")
	check(example.card_fits_aspects(lib.get_card("SOR_145"), "LAW_003", "aggression"), "Kallus can recruit cards for his printed action")
	var home := "Yavin"
	example.state["worlds"][home]["facilities"] = ["troopers", "armory"]
	var production := example.factory_catalog(1, home)
	check(not production.is_empty() and production.all(func(id):
		return example.card_fits_aspects(lib.get_card(id), "JTL_012", "command")),
		"Factory production honors the active fleet palette")
	example.state["worlds"]["Mandalore"]["owner"] = 1
	example.state["worlds"]["Corellia"]["owner"] = 1
	check(example.build_commander(1, "Mandalore", "SHD_018", "vigilance")
		and example.fleet(1, 1)["cards"].size() == 20 and example.fleet(1, 1)["base_aspect"] == "vigilance",
		"Commissioning applies its own selected color and starts a 20-card fleet")
	var copy := ConquestRun.new(lib, JSON.parse_string(JSON.stringify(example.state)))
	check(copy.production_aspects("Mandalore", 1) == ["cunning", "heroism", "vigilance"],
		"Save and production both use the visiting commander's palette")
	example._begin_battle(1, "Hoth")
	var key := example.player_battle()
	var m := Match.new()
	m.setup(lib, example.battle_config(key, true))
	check(m.rules.aspect_penalties and m.players[0].base.max_hp() == 20 and m.players[0].base.command_aspect == "command"
		and m.players[0].aspect_pool() == ["aggression", "heroism", "command"],
		"The commander carries the selected aspect into combat with 20 HP")
	var missing := m._new_inst("SOR_033", 0)
	check(m.play_cost(0, missing) > missing.cost(), "Missing aspects apply normal Premier surcharges in Conquest")

	var hera_config := example.battle_config(key, true)
	hera_config["players"][0]["leader"] = "SOR_008"
	hera_config["players"][0]["command_aspect"] = "vigilance"
	var hera := Match.new()
	hera.setup(lib, hera_config)
	var spectre := hera._new_inst("SOR_151", 0)
	check(hera.play_cost(0, spectre) == spectre.cost(), "Hera's printed waiver still works in the live match rules")
