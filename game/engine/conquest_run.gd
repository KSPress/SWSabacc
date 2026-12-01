class_name ConquestRun
extends RefCounted

const GALAXY := preload("res://engine/conquest_galaxy.gd")
const SIZES := [8, 16, 32]
const FLEET_LIMIT := 30
const FLEET_COPY_LIMIT := 3
const ORBITAL_LIMIT := 10
const RESERVE_LIMIT := 24
const MIN_FLEET := 8
const INCOME_PERIOD := 12.0
const INCOME_PER_WORLD := 8
const WIN_REWARD := 35
const MIN_TRAVEL := 3.0
const SPEED := 25.0
const BOT_ORDER_PERIOD := 16.0
const BOT_SPEED := 0.75
const BOT_BATTLE_TIME := 150.0
const HOLDOUT_PERIOD := 10.0
const BOT_REBUILD_TIME := 28.0
const RAIDER_FIRST_ARRIVAL := 150.0
const RAIDER_LAST_ARRIVAL := 420.0
const RAIDER_APPROACH_TIME := 12.0
const RAIDER_CORE_PRINTS := {
	GALAXY.SHADOW_COLLECTIVE: ["LAW_249", "SHD_029", "SEC_088", "HMW_204"],
	GALAXY.ANCIENT_SITH: ["LOF_234", "SEC_028", "LOF_131", "LAW_209"],
}
const COMMAND_HP := 20
const STARTING_FLEET_SIZE := 20
const BASE_ASPECTS := ["vigilance", "command", "aggression", "cunning", "heroism", "villainy"]
const RECOVERY_PERIOD := 60.0
const RECOVERY_HP := 10
const TRAINING := {
	"health": ["Command endurance (+5 maximum HP)", 55, 2],
	"command_power": ["Command training (+1 power)", 55, 1],
	"resources": ["Logistics (+1 starting resource)", 60, 2],
	"command_shield": ["Command shield (blocks one hit)", 45, 1],
	"experience": ["Experience token on each copy", 30, 1],
	"shield": ["Shield token on each copy", 30, 1],
	"equipment": ["Fit permanent equipment to each copy", 45, 1],
	"opening": ["Start with this unit in play", 55, 1],
}
const TRAINING_EQUIPMENT := ["SOR_069", "SEC_070", "SHD_174", "SOR_121"]
const PRICES := {"garrison": 65, "dockyard": 55, "troops": 25, "ships": 35, "commission": 40}
const MILESTONES := [3, 5, 7, 9]
const CONSTRUCTION_TIME := 60.0
const FACILITIES := {
	"vehicles": ["Vehicle Depot", 55], "fighters": ["Hangar Bay", 55], "troopers": ["Barracks", 50],
	"droids": ["Droid Depot", 50], "frigates": ["Dockyard", 65], "capital": ["Space Station", 80],
	"officers": ["Officers' Quarters", 55], "government": ["Government HQ", 55], "armory": ["Armory", 50],
	"fortification": ["Base Fortification", 65], "garrison": ["Garrison", 65],
	"orbital": ["Defense Fleet", 80], "satellite": ["Satellite Network", 45], "training": ["Training Center", 65],
}
const FACTORIES := ["vehicles", "fighters", "troopers", "droids", "frigates", "capital", "officers", "government", "armory"]
const FACTORY_TRAITS := {
	"vehicles": "vehicle", "fighters": "fighter", "troopers": "trooper", "droids": "droid",
	"capital": "capital ship", "government": "official",
}
const OFFICER_RANKS := [
	"admiral ", "captain ", "colonel ", "commander ", "general ", "lieutenant ", "major ", "moff ",
]
const ARMORY_EXCLUDED := [
	"Darth Revan's Lightsabers", "Darth Maul's Lightsaber", "Qui-Gon Jinn's Lightsaber",
	"Ahsoka's Padawan Lightsaber", "Master's Lightsaber", "Mace Windu's Lightsaber",
]
const PROBE_PRICE := 20
const OFFICIAL_REPLACEMENTS := {"KYB_007": "JTL_163", "KYB_008": "LOF_005"}

var state: Dictionary
var lib: CardLibrary
var _pools := {}
var _map_lanes: Array = []


func _init(library: CardLibrary, data: Dictionary) -> void:
	lib = library
	state = data
	if not state.is_empty():
		_upgrade_save()


static func start(library: CardLibrary, player: int, size: int, seed_value: int, leader := "", randomize_map := true, base_aspect := "", aspect_rules := true) -> ConquestRun:
	var data := {"player": player, "size": size, "seed": seed_value, "time": 0.0, "next_income": INCOME_PERIOD,
		"serial": 0, "worlds": {}, "factions": [], "battles": {}, "shipments": [], "probes": [], "intel": [{}, {}, {}], "status": "active",
		"announced_milestones": [], "report": "Drag a commander to a planet to send its fleet.",
		"randomized_map": randomize_map and size < GALAXY.FULL_SIZE, "aspect_rules": aspect_rules}
	var run := ConquestRun.new(library, data)
	var worlds := GALAXY.roll_worlds(size, seed_value) if data["randomized_map"] else GALAXY.worlds_for_size(size)
	for name in worlds:
		var home := GALAXY.FACTIONS.find_custom(func(faction): return faction["home"] == name)
		data["worlds"][name] = {"owner": home, "facilities": ["garrison"] if home >= 0 else [], "construction": {},
			"orbital_cards": [], "probes": 0,
			"cards": run._recruit(name, home, false, 7 if home >= 0 else 6) + run._recruit(name, home, true, 2)}
	for faction in GALAXY.PLAYER_FACTIONS:
		var home: String = GALAXY.FACTIONS[faction]["home"]
		var cards := run._recruit(home, faction, false, 13, true)
		cards.append_array(run._recruit(home, faction, true, 8, true, cards))
		var weapon: String = ["SOR_136", "SOR_053", "TWI_256"][faction]
		if library.has(weapon):
			cards.append(weapon)
		var commander: String = GALAXY.FACTIONS[faction]["leader"]
		if faction == player and leader in GALAXY.leader_variants(library, faction, "", true):
			commander = leader
		var aspect := run.resolve_base_aspect(commander, base_aspect if faction == player else "")
		if aspect_rules:
			cards = run.starting_cards(faction, commander, aspect, cards)
		data["factions"].append({"credits": 120, "next_order": (12.0 + faction * 2.0) / BOT_SPEED, "milestones": [], "peak_worlds": 1,
			"fleet": run._new_fleet(home, cards, commander, aspect), "extra_fleets": []})
	run._ensure_raiders()
	return run


func uses_aspects() -> bool:
	return state.get("aspect_rules", false)


func resolve_base_aspect(leader: String, selected := "") -> String:
	return default_base_aspect(lib.get_card(leader).get("aspects", []), selected)


static func default_base_aspect(printed: Array, selected := "") -> String:
	if selected in BASE_ASPECTS:
		return selected
	for aspect in ["command", "aggression", "vigilance", "cunning"]:
		if aspect not in printed:
			return aspect
	return "command"


func fleet_aspects(leader: String, base_aspect: String) -> Array:
	return lib.get_card(leader).get("aspects", []) + ([base_aspect] if base_aspect in BASE_ASPECTS else [])


func card_fits_aspects(card: Dictionary, leader: String, base_aspect: String) -> bool:
	var pool := fleet_aspects(leader, base_aspect)
	var aspects: Array = card.get("aspects", [])
	var missing := []
	for aspect in aspects:
		if aspect in pool:
			pool.erase(aspect)
		else:
			missing.append(aspect)
	if missing.is_empty():
		return true
	# Allow cards that the printed leader can waive, including once-per-round and deployed abilities.
	# The match engine still enforces the exact timing, condition and payment for each play.
	var data := lib.get_card(leader)
	var record := {"kind": card.get("type", ""), "traits": card.get("traits", []), "aspects": aspects,
		"when_defeated": card.get("abilities", []).any(func(rule): return rule.get("trigger") == "when_defeated")}
	var rules: Array = data.get("abilities", []) + data.get("leader_unit", {}).get("abilities", [])
	for rule in rules:
		var trigger: String = rule.get("trigger", "")
		if trigger == "ignore_play_aspects" and Match._matches_play(record, rule["filter"]):
			return true
		if trigger == "constant" and rule.get("flag") == "ignore_fortify_aspects" \
				and card.get("keywords", []).any(func(keyword): return keyword.get("k") == "fortify"):
			return true
		for effect in rule.get("effects", []):
			if effect.get("op") != "play_from_hand" or not Match._matches_play(record, effect.merged({"kind": "card"})):
				continue
			if effect.get("ignore_aspects", false) or (missing.size() == 1 and effect.get("ignore_aspect") == missing[0]):
				return true
	for rule in card.get("abilities", []):
		if rule.get("trigger") == "ignore_own_aspect":
			missing.erase(rule["aspect"])
	return missing.is_empty()


func _production_fleet(world: String, faction: int) -> Dictionary:
	if not uses_aspects() or faction < 0 or faction >= state["factions"].size():
		return {}
	var stationed: Dictionary = {}
	for task in fleets(faction):
		if task["world"] == world and task["leader_alive"] and task["route"].is_empty() \
				and float(task.get("docked_at", 0.0)) >= float(stationed.get("docked_at", -1.0)):
			stationed = task
	return fleet(faction) if stationed.is_empty() else stationed


func _palette_cards(cards: Array, task: Dictionary) -> Array:
	if not uses_aspects() or task.get("leader", "").is_empty():
		return cards
	return cards.filter(func(id): return card_fits_aspects(lib.get_card(id), task["leader"], task["base_aspect"]))


func production_aspects(world: String, faction: int) -> Array:
	var task := _production_fleet(world, faction)
	return [] if task.is_empty() else fleet_aspects(task["leader"], task["base_aspect"])


func starting_cards(faction: int, leader: String, aspect: String, preferred := []) -> Array:
	var task := {"leader": leader, "base_aspect": aspect}
	var aligned := _palette_cards(preferred, task)
	var deck := _fitted_cards([], aligned, STARTING_FLEET_SIZE)
	if deck.size() == STARTING_FLEET_SIZE:
		return deck
	var primary: Array = []
	var support: Array = []
	for id in lib.cards:
		var card: Dictionary = lib.cards[id]
		if card.get("type") not in ["unit", "event", "upgrade"] or not _production_card(card) or int(card["cost"]) > 7:
			continue
		var aligned_card := card_fits_aspects(card, leader, aspect)
		if faction >= GALAXY.PLAYER_FACTIONS:
			if GALAXY.raider_card(card, faction):
				# The Ancient Sith catalog is too narrow for 20 fully on-aspect cards.
				# Their initial fleet keeps its era cards and pays the printed cost penalties.
				if aligned_card:
					primary.append(id)
				else:
					support.append(id)
		elif aligned_card and (card["type"] != "unit" or GALAXY.era_unit(card)):
			if GALAXY.FACTIONS[faction]["trait"] in card["traits"]:
				primary.append(id)
			else:
				support.append(id)
	# A thematic pool can be sparse for unusual aspect choices. Fill the remaining slots with compatible support.
	deck.append_array(_draw_fleet_cards(primary, STARTING_FLEET_SIZE - deck.size(), deck))
	deck.append_array(_draw_fleet_cards(support, STARTING_FLEET_SIZE - deck.size(), deck))
	return deck


func _new_fleet(world: String, cards: Array, leader := "", base_aspect := "") -> Dictionary:
	return {"world": world, "cards": cards, "leader": leader, "leader_alive": not leader.is_empty(),
		"route": [], "arrival": 0.0, "departed": 0.0, "engagement": "", "retreating": false,
		"command_damage": 0, "recovery": 0.0, "training": {}, "base_aspect": resolve_base_aspect(leader, base_aspect), "docked_at": float(state["time"])}


func _upgrade_save() -> void:
	if not state.has("probes"):
		state["probes"] = []
		state["intel"] = [{}, {}, {}]
	for planet in state["worlds"].values():
		if not planet.has("facilities"):
			planet["facilities"] = []
			if planet.get("garrison", false):
				planet["facilities"].append("garrison")
			if planet.get("dockyard", false):
				planet["facilities"].append("frigates")
			planet["orbital_cards"] = []
			planet["probes"] = 0
		planet["cards"] = _official_saved_cards(planet["cards"])
		planet["construction"] = planet.get("construction", {})
	for i in state["factions"].size():
		var side: Dictionary = state["factions"][i]
		if not side.has("extra_fleets"):
			side["extra_fleets"] = []
			side["milestones"] = []
			side["fleet"]["leader"] = GALAXY.FACTIONS[i]["leader"]
			side["fleet"]["leader_alive"] = side.get("leader_alive", true)
		# JSON loads numbers as floats and Array membership is type-sensitive.
		side["milestones"] = side["milestones"].map(func(value): return int(value))
		if not side.has("peak_worlds"):
			var legacy := {4: 3, 8: 5, 12: 7}
			side["milestones"] = side["milestones"].map(func(value): return legacy.get(value, value))
			side["peak_worlds"] = maxi(held_worlds(i), int(side["milestones"].max()) if not side["milestones"].is_empty() else 0)
		side["retired_leaders"] = side.get("retired_leaders", [])
		if side.has("unassigned_reserves"):
			side["unassigned_reserves"] = _official_saved_cards(side["unassigned_reserves"])
		for task in fleets(i):
			task.merge({"retreating": false, "command_damage": 0, "recovery": 0.0, "training": {}})
			var leader := _official_saved_leader(i, task["leader"])
			if leader != task["leader"]:
				task["leader"] = leader
				if leader.is_empty():
					task["leader_alive"] = false
					task["command_damage"] = 0
					if not task["retreating"]:
						task["route"] = []
			if not task["leader_alive"]:
				_retire_leader(i, task["leader"])
			task["base_aspect"] = resolve_base_aspect(task["leader"], task.get("base_aspect", ""))
			var old_deck := _official_saved_cards(task["cards"])
			task["cards"] = _fitted_cards([], old_deck)
			var training: Dictionary = task["training"]
			if training.has("opening"):
				var opening := _official_saved_card(training["opening"])
				if opening in task["cards"]:
					training["opening"] = opening
				else:
					training.erase("opening")
			for field in ["units", "equipment"]:
				var trained: Dictionary = training.get(field, {})
				for id in trained.keys():
					var replacement := _official_saved_card(id)
					if replacement != id:
						if not replacement.is_empty() and not trained.has(replacement):
							trained[replacement] = trained[id]
						trained.erase(id)
			var overflow := _without_cards(old_deck, task["cards"])
			if not overflow.is_empty():
				var home: String = task["world"]
				if not state["worlds"].has(home) or int(state["worlds"][home]["owner"]) != i:
					home = _owned_world(i)
				if home.is_empty():
					if not side.has("unassigned_reserves"):
						side["unassigned_reserves"] = []
					side["unassigned_reserves"].append_array(overflow)
				else:
					state["worlds"][home]["cards"].append_array(overflow)
	var claimed: Array = [] if state["factions"].is_empty() else state["factions"][int(state["player"])]["milestones"]
	state["announced_milestones"] = state.get("announced_milestones", claimed.duplicate()).map(func(value): return int(value))
	# Earlier battle reports included a written currency suffix.
	if str(state["report"]).ends_with(" credits") or " credits · " in str(state["report"]):
		state["report"] = str(state["report"]).split(" · +")[0]
	for planet in state["worlds"].values():
		var old_deck := _official_saved_cards(planet["orbital_cards"])
		planet["orbital_cards"] = _fitted_cards([], old_deck, ORBITAL_LIMIT)
		planet["cards"].append_array(_without_cards(old_deck, planet["orbital_cards"]))
	for shipment in state["shipments"].duplicate():
		if shipment.has("leader"):
			var faction := int(shipment["faction"])
			shipment["leader"] = _official_saved_leader(faction, shipment["leader"])
			if shipment["leader"].is_empty():
				state["factions"][faction]["credits"] += price("commission")
				state["shipments"].erase(shipment)
		else:
			shipment["cards"] = _official_saved_cards(shipment["cards"])
			if shipment["cards"].is_empty():
				state["shipments"].erase(shipment)
	for battle in state["battles"].values():
		_set_battle_timing(battle)
	if not state["worlds"].is_empty():
		_ensure_raiders()


func _ensure_raiders() -> void:
	while state["factions"].size() < GALAXY.FACTIONS.size():
		var index: int = state["factions"].size()
		var rng := RandomNumberGenerator.new()
		rng.seed = int(state["seed"]) + index * 17497
		var arrival := float(state["time"]) + rng.randf_range(RAIDER_FIRST_ARRIVAL, RAIDER_LAST_ARRIVAL)
		state["factions"].append({"credits": 0, "next_order": arrival, "raid_at": arrival,
			"peak_worlds": 0, "milestones": [], "fleet": _new_fleet("", []), "extra_fleets": []})
	while state["intel"].size() < GALAXY.FACTIONS.size():
		state["intel"].append({})


func _launch_raid(faction: int) -> bool:
	var side: Dictionary = state["factions"][faction]
	if not side.has("raid_at") or float(side["raid_at"]) > float(state["time"]):
		return false
	var open: Array = state["worlds"].keys().filter(func(world): return not _attack_reserved(world))
	if open.is_empty():
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = _next_seed()
	var target: String = open[rng.randi_range(0, open.size() - 1)]
	var cards: Array = RAIDER_CORE_PRINTS[faction].filter(func(id): return lib.has(id))
	cards.append_array(_recruit("", faction, false, 10, true, cards))
	cards.append_array(_recruit("", faction, true, 6, true, cards))
	var pool := lib.cards.keys().filter(func(id):
		var card: Dictionary = lib.cards[id]
		return card["type"] in ["unit", "event", "upgrade"] and _production_card(card) and GALAXY.raider_card(card, faction))
	cards.append_array(_draw_fleet_cards(pool, maxi(0, 22 - cards.size()), cards))
	var commander: String = GALAXY.FACTIONS[faction]["leader"]
	side.erase("raid_at")
	if not lib.has(commander) or cards.size() < MIN_FLEET:
		return false
	var aspect := resolve_base_aspect(commander, "cunning" if faction == GALAXY.SHADOW_COLLECTIVE else "aggression")
	if uses_aspects():
		cards = starting_cards(faction, commander, aspect, cards)
	var task := _new_fleet("", cards, commander, aspect)
	task["route"] = [target]
	task["departed"] = state["time"]
	task["arrival"] = float(state["time"]) + RAIDER_APPROACH_TIME
	side["fleet"] = task
	side["credits"] = 120
	side["next_order"] = task["arrival"]
	state["report"] = "%s emerged from hyperspace near %s." % [GALAXY.FACTIONS[faction]["name"], GALAXY.display_name(target)]
	return true


func _official_saved_card(id: String) -> String:
	if OFFICIAL_REPLACEMENTS.has(id):
		return OFFICIAL_REPLACEMENTS[id]
	return "" if lib.get_card(id).get("custom", false) or id.begins_with("KYB_") else id


func _official_saved_cards(cards: Array) -> Array:
	return cards.map(_official_saved_card).filter(func(id): return not id.is_empty())


func _official_saved_leader(faction: int, id: String) -> String:
	return "" if id == "KYB_008" and faction != 0 else _official_saved_card(id)


func _next_seed() -> int:
	state["serial"] = int(state["serial"]) + 1
	return int(state["seed"]) + int(state["serial"]) * 7919


func _recruit(world: String, faction: int, ships: bool, amount: int, fit_deck := false, existing := []) -> Array:
	var specialty: String = GALAXY.SPECIALTIES.get(world, GALAXY.FACTIONS[faction]["trait"] if faction >= 0 else "")
	var key := "militia/%s/%s/%s" % [world, faction, ships]
	if not _pools.has(key):
		var pool: Array = []
		var fallback: Array = []
		for id in lib.cards:
			var card: Dictionary = lib.cards[id]
			var matching := _local_match(card, world, faction, specialty)
			if not _production_card(card, matching) or card["type"] != "unit" \
				or (not _curated_pool(world, faction) and not GALAXY.era_unit(card)):
				continue
			if (card.get("arena") == "space") != ships or int(card.get("cost", 0)) > (6 if ships else 4):
				continue
			if matching:
				pool.append(id)
			if not ("heroism" in card.get("aspects", []) or "villainy" in card.get("aspects", [])):
				fallback.append(id)
		_pools[key] = pool if not pool.is_empty() or _curated_pool(world, faction) else fallback
	var pool := _palette_cards(_pools[key], _production_fleet(world, faction))
	return _draw_fleet_cards(pool, amount, existing) if fit_deck else _draw_production(pool, amount)


func _curated_pool(world: String, faction: int) -> bool:
	return faction >= GALAXY.PLAYER_FACTIONS or world in GALAXY.THEMED_WORLDS


func _local_match(card: Dictionary, world: String, faction: int, specialty: String) -> bool:
	if faction >= GALAXY.PLAYER_FACTIONS:
		return GALAXY.raider_card(card, faction)
	if world in GALAXY.THEMED_WORLDS:
		return GALAXY.themed_card(card, world, faction)
	if world == "Mandalore" and not GALAXY.fits_alignment(card, faction):
		return false
	var native := GALAXY.native_recruits(world, faction)
	if not native.is_empty():
		return native.keys().any(func(roster): return GALAXY.native_match(card, roster))
	return specialty in card["traits"]


func _production_card(card: Dictionary, local := false) -> bool:
	if local and card["id"] == "IC27_024":
		return true
	return (not card.get("custom", false) and card.get("set") in CardLibrary.BOOSTER_SETS
		and card.get("implemented") in ["full", "vanilla"])


func _draw_production(pool: Array, amount: int) -> Array:
	if pool.is_empty() or amount <= 0:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = _next_seed()
	var result := []
	for i in amount:
		result.append(pool[rng.randi_range(0, pool.size() - 1)])
	return result


func _fleet_card_key(id: String) -> String:
	var data := lib.get_card(id)
	return "%s\n%s" % [str(data.get("name", id)).to_lower(), str(data.get("subtitle", "")).to_lower()]


func _fitted_cards(existing: Array, candidates: Array, limit := FLEET_LIMIT) -> Array:
	var counts := {}
	for id in existing:
		var key := _fleet_card_key(id)
		counts[key] = int(counts.get(key, 0)) + 1
	var accepted := []
	for id in candidates:
		if existing.size() + accepted.size() >= limit:
			break
		var key := _fleet_card_key(id)
		var copies: int = counts.get(key, 0)
		if copies < (1 if lib.get_card(id).get("unique", false) else FLEET_COPY_LIMIT):
			counts[key] = copies + 1
			accepted.append(id)
	return accepted


func _draw_fleet_cards(pool: Array, amount: int, existing: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = _next_seed()
	var candidates := pool.duplicate()
	var deck := existing.duplicate()
	var drawn := []
	while drawn.size() < amount and not candidates.is_empty():
		var id: String = candidates[rng.randi_range(0, candidates.size() - 1)]
		if _fitted_cards(deck, [id]).is_empty():
			var key := _fleet_card_key(id)
			candidates = candidates.filter(func(candidate): return _fleet_card_key(candidate) != key)
			continue
		deck.append(id)
		drawn.append(id)
	return drawn


func _without_cards(cards: Array, removed: Array) -> Array:
	var remaining := cards.duplicate()
	for id in removed:
		remaining.erase(id)
	return remaining


func _native_pool(world: String, faction: int, roster: String) -> Array:
	var key := "native/%s/%d/%s" % [world, faction, roster]
	var curated := _curated_pool(world, faction)
	if not _pools.has(key):
		var candidates := []
		for id in lib.cards:
			var card := lib.get_card(id)
			if card["type"] == "unit" and _production_card(card, true) and (
				_local_match(card, world, faction, "") if curated else (
					GALAXY.era_unit(card) and GALAXY.native_match(card, roster)
					and (world != "Mandalore" or GALAXY.fits_alignment(card, faction)))):
				candidates.append(id)
		_pools[key] = candidates
	return _pools[key]


func fleet(faction: int, index := 0) -> Dictionary:
	return fleets(faction)[index]


func fleets(faction: int) -> Array:
	var side: Dictionary = state["factions"][faction]
	return [side["fleet"]] + side["extra_fleets"]


func lanes() -> Array:
	if _map_lanes.is_empty():
		var worlds: Dictionary = state["worlds"]
		_map_lanes = GALAXY.playable_lanes(worlds.keys()) if state.get("randomized_map", false) else \
			GALAXY.LANES.filter(func(lane): return worlds.has(lane[0]) and worlds.has(lane[1]))
	return _map_lanes


func neighbors(world: String) -> Array:
	var found := []
	for lane in lanes():
		if lane[0] == world:
			found.append(lane[1])
		elif lane[1] == world:
			found.append(lane[0])
	return found


func path(faction: int, origin: String, destination: String, friendly_only := false) -> Array:
	if origin == destination or not state["worlds"].has(destination) or not state["worlds"].has(origin):
		return []
	if friendly_only and int(state["worlds"][destination]["owner"]) != faction:
		return []
	var frontier := [origin]
	var previous := {origin: ""}
	while not frontier.is_empty():
		var from: String = frontier.pop_front()
		for to in neighbors(from):
			if previous.has(to) or (to != destination and int(state["worlds"][to]["owner"]) != faction):
				continue
			previous[to] = from
			if to == destination:
				var route := [destination]
				while previous[route[0]] != origin:
					route.push_front(previous[route[0]])
				return route
			frontier.append(to)
	return []


func travel_duration(from: String, to: String) -> float:
	return maxf(MIN_TRAVEL, GALAXY.lane_distance(from, to, lanes()) / SPEED)


func _depart(traveler: Dictionary, faction := -1) -> void:
	traveler["departed"] = state["time"]
	var side := int(traveler.get("faction", faction))
	var speed := BOT_SPEED if side >= 0 and side != int(state["player"]) else 1.0
	traveler["arrival"] = float(state["time"]) + travel_duration(traveler["world"], traveler["route"][0]) / speed


func travel_progress(traveler: Dictionary) -> float:
	var time := float(state["time"]) - float(traveler["departed"])
	return clampf(time / maxf(0.01, float(traveler["arrival"]) - float(traveler["departed"])), 0.0, 1.0)


func can_order(faction: int, to: String, index := 0) -> bool:
	var task := fleet(faction, index)
	if state["status"] != "active" or not idle(task) or not task["leader_alive"] or task["cards"].is_empty():
		return false
	var route := path(faction, task["world"], to)
	return not route.is_empty() and (int(state["worlds"][to]["owner"]) == faction or not _attack_reserved(to))


func order(faction: int, to: String, index := 0) -> bool:
	if not can_order(faction, to, index):
		return false
	var task := fleet(faction, index)
	task["route"] = path(faction, task["world"], to)
	_depart(task, faction)
	return true


func idle(task: Dictionary) -> bool:
	return not task["world"].is_empty() and task["route"].is_empty() and task["engagement"].is_empty()


func concede() -> bool:
	if state["status"] != "active":
		return false
	state["status"] = "conceded"
	state["report"] = "You conceded this conquest."
	return true


func sale_price(id: String) -> int:
	return maxi(1, manufacture_price(id) / 2)


func sell_fleet_card(index: int, id: String) -> bool:
	var faction := int(state["player"])
	var task := fleet(faction, index)
	if state["status"] != "active" or task.is_empty() or not task["engagement"].is_empty() or not id in task["cards"]:
		return false
	_remove_fleet_card(task, id)
	state["factions"][faction]["credits"] += sale_price(id)
	return true


func _remove_fleet_card(task: Dictionary, id: String) -> void:
	task["cards"].erase(id)
	if not id in task["cards"]:
		var training: Dictionary = task["training"]
		if training.get("opening", "") == id:
			training.erase("opening")
		for field in ["units", "equipment"]:
			training.get(field, {}).erase(id)


func can_trade(faction: int, first: int, second: int) -> bool:
	var tasks := fleets(faction)
	if first == second or first < 0 or second < 0 or first >= tasks.size() or second >= tasks.size():
		return false
	var source: Dictionary = tasks[first]
	var target: Dictionary = tasks[second]
	return source["leader_alive"] and target["leader_alive"] and idle(source) and idle(target) \
		and source["world"] == target["world"] and _can_manage(faction, source["world"])


func trade_card(faction: int, first: int, second: int, id: String) -> bool:
	if not can_trade(faction, first, second):
		return false
	var source := fleet(faction, first)
	if id not in source["cards"] or transfer_candidates(faction, second, [id]).is_empty():
		return false
	_remove_fleet_card(source, id)
	fleet(faction, second)["cards"].append(id)
	return true


func _factories(world: String) -> Array:
	return state["worlds"][world]["facilities"].filter(func(item): return item in FACTORIES)


func _factory(world: String) -> String:
	var factories := _factories(world)
	return "" if factories.is_empty() else factories[0]


func _can_manage(faction: int, world: String) -> bool:
	return state["status"] == "active" and int(state["worlds"][world]["owner"]) == faction and not _contested(world)


func price(item: String) -> int:
	if item in FACILITIES:
		return FACILITIES[item][1]
	if item in TRAINING:
		return TRAINING[item][1]
	if item == "probe":
		return PROBE_PRICE
	return PRICES.get(item, 25)


func can_buy(faction: int, world: String, item: String) -> bool:
	var site: Dictionary = state["worlds"][world]
	if not _can_manage(faction, world) or int(state["factions"][faction]["credits"]) < price(item):
		return false
	if item in FACILITIES:
		var occupied: Array = site["facilities"] + site["construction"].keys()
		return occupied.size() < 2 and not item in occupied
	if item in GALAXY.native_recruits(world, faction):
		return site["cards"].size() < RESERVE_LIMIT and not _palette_cards(_native_pool(world, faction, item), _production_fleet(world, faction)).is_empty()
	match item:
		"produce": return not _factory(world).is_empty() and site["cards"].size() < RESERVE_LIMIT
		"troops": return "garrison" in site["facilities"] and site["cards"].size() < 12
		"repair_orbit": return "orbital" in site["facilities"] and site["orbital_cards"].size() < ORBITAL_LIMIT
		"probe": return int(site["probes"]) < 3
		"commission": return fleet(faction)["world"].is_empty() and can_send_replacement(faction, world, 0)
	return false


func buy(faction: int, world: String, item: String) -> bool:
	if not can_buy(faction, world, item):
		return false
	if item == "commission":
		return send_replacement(faction, world, 0, replacement_commanders(faction, world)[0])
	var site: Dictionary = state["worlds"][world]
	var funds: Dictionary = state["factions"][faction]
	if item in ["troops", "repair_orbit"]:
		var ships := item == "repair_orbit"
		var key := "orbital_cards" if ships else "cards"
		var roster: Array = site[key]
		var amount := mini(8 if ships else 4, (ORBITAL_LIMIT if ships else RESERVE_LIMIT) - roster.size())
		var recruits := _recruit(world, faction, ships, amount, ships, roster)
		if recruits.is_empty():
			return false
		roster.append_array(recruits)
	if item == "produce":
		var cards := _draw_production(_production_choices(faction, world, false), mini(4, RESERVE_LIMIT - site["cards"].size()))
		if cards.is_empty():
			return false
		site["cards"].append_array(cards)
	if item in GALAXY.native_recruits(world, faction):
		site["cards"].append_array(_draw_production(_palette_cards(_native_pool(world, faction, item), _production_fleet(world, faction)), mini(4, RESERVE_LIMIT - site["cards"].size())))
	funds["credits"] = int(funds["credits"]) - price(item)
	if item in FACILITIES:
		site["construction"][item] = float(state["time"]) + CONSTRUCTION_TIME
		return true
	match item:
		"probe":
			site["probes"] = int(site["probes"]) + 1
	return true


func construction_seconds(world: String, item: String) -> int:
	var pending: Dictionary = state["worlds"][world]["construction"]
	return maxi(0, ceili(float(pending.get(item, 0.0)) - float(state["time"])))


func _finish_construction() -> bool:
	var changed := false
	for world in state["worlds"]:
		var site: Dictionary = state["worlds"][world]
		for item in site["construction"].keys():
			if construction_seconds(world, item) > 0:
				continue
			site["construction"].erase(item)
			site["facilities"].append(item)
			if item == "garrison":
				site["cards"].append_array(_recruit(world, int(site["owner"]), false, clampi(RESERVE_LIMIT - site["cards"].size(), 0, 6)))
			elif item == "orbital":
				site["orbital_cards"].append_array(_recruit(world, int(site["owner"]), true,
					clampi(ORBITAL_LIMIT - site["orbital_cards"].size(), 0, 8), true, site["orbital_cards"]))
			changed = true
	return changed


func training_rank(task: Dictionary, perk: String, card_id := "") -> int:
	var training: Dictionary = task["training"]
	match perk:
		"opening": return int(not training.get("opening", "").is_empty())
		"experience", "shield": return int(perk in training.get("units", {}).get(card_id, []))
		"equipment": return int(training.get("equipment", {}).has(card_id))
	return int(training.get(perk, 0))


func can_train(faction: int, world: String, index: int, perk: String, card_id := "") -> bool:
	var task := fleet(faction, index)
	if not perk in TRAINING or not _can_manage(faction, world) or task["world"] != world or not idle(task):
		return false
	if not "training" in state["worlds"][world]["facilities"] or int(state["factions"][faction]["credits"]) < price(perk):
		return false
	if perk in ["opening", "experience", "shield", "equipment"]:
		if not card_id in task["cards"] or lib.get_card(card_id).get("type") != "unit":
			return false
	else:
		if perk in ["health", "command_shield", "command_power"] and not task["leader_alive"]:
			return false
	return training_rank(task, perk, card_id) < TRAINING[perk][2]


func equipment_for(card_id: String) -> Array:
	var vehicle: bool = "vehicle" in lib.get_card(card_id).get("traits", [])
	return TRAINING_EQUIPMENT.filter(func(id): return id != "SHD_174" if vehicle else id != "SOR_121")


func train(faction: int, world: String, index: int, perk: String, card_id := "", equipment := "") -> bool:
	if not can_train(faction, world, index, perk, card_id):
		return false
	if perk == "equipment" and not equipment in equipment_for(card_id):
		return false
	var task := fleet(faction, index)
	var training: Dictionary = task["training"]
	match perk:
		"opening":
			training["opening"] = card_id
		"equipment":
			if not training.has("equipment"):
				training["equipment"] = {}
			training["equipment"][card_id] = equipment
		"experience", "shield":
			if not training.has("units"):
				training["units"] = {}
			if not training["units"].has(card_id):
				training["units"][card_id] = []
			training["units"][card_id].append(perk)
		_:
			training[perk] = training_rank(task, perk) + 1
	state["factions"][faction]["credits"] = int(state["factions"][faction]["credits"]) - price(perk)
	return true


func command_max_hp(task: Dictionary) -> int:
	return (COMMAND_HP if uses_aspects() else 30) + 5 * training_rank(task, "health")


func _factory_cards(world: String, faction: int, factory: String) -> Array:
	var key := "factory/%s/%d/%s" % [world, faction, factory]
	if not _pools.has(key):
		_pools[key] = _factory_pool(world, faction, factory)
	return _pools[key]


func _production_choices(faction: int, world: String, local: bool) -> Array:
	if int(state["worlds"][world]["owner"]) != faction:
		return []
	if local:
		var key := "catalog/%d/%s" % [faction, world]
		if not _pools.has(key):
			var rosters := GALAXY.native_recruits(world, faction).keys()
			var cards := []
			for roster in rosters:
				cards.append_array(_native_pool(world, faction, roster))
			if not rosters.is_empty():
				for id in lib.cards:
					var card := lib.get_card(id)
					if _curated_pool(world, faction):
						if _production_card(card, true) and card["type"] in ["unit", "event", "upgrade"] \
								and _local_match(card, world, faction, ""):
							cards.append(id)
					elif not card.get("custom", false) and card.get("type") in ["unit", "event", "upgrade"] \
							and (world != "Mandalore" or GALAXY.fits_alignment(card, faction)) \
							and rosters.any(func(roster): return GALAXY.local_catalog_match(card, roster)):
						cards.append(id)
			_pools[key] = cards
		return _palette_cards(_pools[key], _production_fleet(world, faction))
	var cards := []
	for factory in _factories(world):
		cards.append_array(_factory_cards(world, faction, factory))
	return _palette_cards(cards, _production_fleet(world, faction))


func factory_catalog(faction: int, world: String, local := false, preview := "") -> Array:
	if not preview.is_empty() and (preview not in FACTORIES or not visible_to(faction, world)):
		return []
	var owner := int(state["worlds"][world]["owner"])
	if owner < 0:
		return []
	var candidates := _production_choices(faction, world, local) if preview.is_empty() else _palette_cards(_factory_cards(world, owner, preview), _production_fleet(world, owner))
	var seen := {}
	var cards := []
	for id in candidates:
		var key := _fleet_card_key(id)
		if not seen.has(key):
			seen[key] = true
			cards.append(id)
	cards.sort_custom(func(a, b):
		var first := lib.get_card(a)
		var second := lib.get_card(b)
		return int(first["cost"]) < int(second["cost"]) if first["cost"] != second["cost"] else str(first["name"]) < str(second["name"]))
	return cards


func manufacture_price(id: String) -> int:
	return 6 + 2 * int(lib.get_card(id).get("cost", 0))


func can_manufacture(faction: int, world: String, id: String, local := false) -> bool:
	return _can_manage(faction, world) \
		and state["worlds"][world]["cards"].size() < RESERVE_LIMIT \
		and int(state["factions"][faction]["credits"]) >= manufacture_price(id) \
		and id in _production_choices(faction, world, local)


func manufacture(faction: int, world: String, id: String, local := false) -> bool:
	if not can_manufacture(faction, world, id, local):
		return false
	state["worlds"][world]["cards"].append(id)
	var side: Dictionary = state["factions"][faction]
	side["credits"] = int(side["credits"]) - manufacture_price(id)
	return true


func _factory_pool(world: String, faction: int, factory: String) -> Array:
	var specialty: String = GALAXY.SPECIALTIES.get(world, GALAXY.FACTIONS[faction]["trait"])
	var pool := []
	var local := []
	var thematic := []
	var curated := _curated_pool(world, faction)
	for id in lib.cards:
		var data := lib.get_card(id)
		var matching := _local_match(data, world, faction, specialty)
		if (curated and not matching) or (world == "Mandalore" and not GALAXY.fits_alignment(data, faction)) \
				or not _production_card(data, matching) or not _fits_factory(data, factory, curated, world):
			continue
		pool.append(id)
		if factory == "armory":
			continue
		if matching:
			local.append(id)
		elif GALAXY.FACTIONS[faction]["trait"] in data["traits"]:
			thematic.append(id)
	return local if not local.is_empty() else (thematic if not thematic.is_empty() else pool)


func _fits_factory(card: Dictionary, factory: String, curated := false, world := "") -> bool:
	var traits: Array = card["traits"]
	if factory == "armory":
		return (card.get("type") == "upgrade" and (curated or not card["name"] in ARMORY_EXCLUDED)
			and traits.any(func(tag): return tag in ["item", "armor", "weapon", "modification"])
			and (curated or not traits.any(func(tag): return tag in GALAXY.LATER_OR_EARLIER_TRAITS)))
	if card["type"] != "unit" or (not curated and not GALAXY.era_unit(card)):
		return false
	if factory == "officers":
		var full_name: String = card["name"].to_lower()
		return "officer" in traits or OFFICER_RANKS.any(func(rank): return full_name.begins_with(rank))
	if factory == "government":
		return "official" in traits
	if world == "Tantiss" and factory == "troopers" and "clone" in traits:
		return card["arena"] == "ground"
	var ships := factory in ["fighters", "frigates", "capital"]
	if (card.get("arena") == "space") != ships:
		return false
	if factory == "frigates":
		return "frigate" in traits or "frigate" in card["name"].to_lower()
	return FACTORY_TRAITS.get(factory, "") in traits


func held_worlds(faction: int) -> int:
	var held := 0
	for planet in state["worlds"].values():
		if int(planet["owner"]) == faction:
			held += 1
	return held


func unlocked_milestones(faction: int) -> Array:
	var side: Dictionary = state["factions"][faction]
	var peak := maxi(int(side["peak_worlds"]), held_worlds(faction))
	return MILESTONES.filter(func(milestone): return peak >= milestone)


func available_milestone(faction: int) -> int:
	var claimed: Array = state["factions"][faction]["milestones"]
	for milestone in unlocked_milestones(faction):
		if not milestone in claimed:
			return milestone
	return 0


func eligible_commanders(faction: int, world: String) -> Array:
	var existing := _unavailable_commander_names(faction)
	var key := "commanders/%d/%s" % [faction, world]
	if not _pools.has(key):
		_pools[key] = GALAXY.leader_variants(lib, faction, world)
	return _pools[key].filter(func(id): return not lib.get_card(id)["name"] in existing)


func _unavailable_commander_names(faction: int) -> Array:
	var existing := fleets(faction).map(func(task): return lib.get_card(task["leader"]).get("name", ""))
	existing.append_array(state["factions"][faction].get("retired_leaders", []))
	for delivery in state["shipments"]:
		if int(delivery["faction"]) == faction and delivery.has("leader"):
			existing.append(lib.get_card(delivery["leader"]).get("name", ""))
	return existing


func replacement_commanders(faction: int, world: String) -> Array:
	var local := eligible_commanders(faction, world)
	if not local.is_empty() or world in GALAXY.THEMED_LEADERS or faction >= GALAXY.PLAYER_FACTIONS:
		return local
	# A fleet stranded far from its homeworld can still hire from the faction's regional roster.
	var existing := _unavailable_commander_names(faction)
	var candidates := []
	for region in GALAXY.REGIONAL_COMMANDERS.values():
		for id in region.get(faction, []):
			if lib.has(id) and not id in candidates and not lib.get_card(id)["name"] in existing:
				candidates.append(id)
	return candidates


func _retire_leader(faction: int, leader: String) -> void:
	var side: Dictionary = state["factions"][faction]
	var retired: Array = side.get("retired_leaders", [])
	var name: String = lib.get_card(leader).get("name", "")
	if not name.is_empty() and not name in retired:
		retired.append(name)
	side["retired_leaders"] = retired


func replacement_blocker(faction: int, origin: String, index: int) -> String:
	var task := fleet(faction, index)
	if task["leader_alive"]:
		return "This fleet already has a commander."
	if not _can_manage(faction, origin):
		return "Recruit at an uncontested planet you control."
	if not task["route"].is_empty() or not task["engagement"].is_empty():
		return "Wait for this fleet to reach a safe orbit."
	if state["shipments"].any(func(delivery): return delivery.has("leader") and int(delivery["faction"]) == faction and int(delivery["fleet"]) == index):
		return "A replacement is already on the way."
	if int(state["factions"][faction]["credits"]) < price("commission"):
		return "Insufficient funds to recruit."
	if not task["world"].is_empty() and origin != task["world"] and path(faction, origin, task["world"], true).is_empty():
		return "Choose a planet connected to the fleet through friendly territory."
	if replacement_commanders(faction, origin).is_empty():
		return "No replacement commanders are available."
	return ""


func can_send_replacement(faction: int, origin: String, index: int) -> bool:
	return replacement_blocker(faction, origin, index).is_empty()


func send_replacement(faction: int, origin: String, index: int, leader: String, base_aspect := "") -> bool:
	if not can_send_replacement(faction, origin, index) or not leader in replacement_commanders(faction, origin):
		return false
	var task := fleet(faction, index)
	var side: Dictionary = state["factions"][faction]
	side["credits"] = int(side["credits"]) - price("commission")
	if task["world"].is_empty():
		task["world"] = origin
		if task["cards"].is_empty():
			var site: Dictionary = state["worlds"][origin]
			var aspect := resolve_base_aspect(leader, base_aspect)
			var reserves := commissioning_cards(origin, leader, aspect)
			task["cards"] = starting_cards(faction, leader, aspect, reserves) if uses_aspects() else reserves
			site["cards"] = _without_cards(site["cards"], reserves)
	var delivery := {"faction": faction, "fleet": index, "world": origin, "leader": leader,
		"base_aspect": resolve_base_aspect(leader, base_aspect),
		"route": path(faction, origin, task["world"], true)}
	if delivery["route"].is_empty():
		_assign_commander(task, leader, delivery["base_aspect"])
	else:
		_depart(delivery)
		state["shipments"].append(delivery)
	return true


func _assign_commander(task: Dictionary, leader: String, aspect := "") -> void:
	task["leader"] = leader
	task["base_aspect"] = resolve_base_aspect(leader, aspect)
	task["docked_at"] = state["time"]
	task["leader_alive"] = true
	task["command_damage"] = 0
	task["recovery"] = 0.0


func can_build_commander(faction: int, world: String) -> bool:
	return (available_milestone(faction) > 0 and _can_manage(faction, world)
		and int(state["factions"][faction]["credits"]) >= price("commission")
		and (uses_aspects() or commissioning_cards(world).size() >= MIN_FLEET))


func build_commander(faction: int, world: String, leader: String, base_aspect := "") -> bool:
	if not can_build_commander(faction, world) or not leader in eligible_commanders(faction, world):
		return false
	var funds: Dictionary = state["factions"][faction]
	var site: Dictionary = state["worlds"][world]
	var aspect := resolve_base_aspect(leader, base_aspect)
	var reserves := commissioning_cards(world, leader, aspect)
	var cards := starting_cards(faction, leader, aspect, reserves) if uses_aspects() else reserves
	if uses_aspects() and cards.size() < STARTING_FLEET_SIZE:
		return false
	funds["credits"] = int(funds["credits"]) - price("commission")
	funds["milestones"].append(available_milestone(faction))
	funds["extra_fleets"].append(_new_fleet(world, cards, leader, aspect))
	site["cards"] = _without_cards(site["cards"], reserves)
	return true


func commissioning_cards(world: String, leader := "", aspect := "") -> Array:
	var cards: Array = state["worlds"][world]["cards"]
	if uses_aspects() and not leader.is_empty():
		cards = _palette_cards(cards, {"leader": leader, "base_aspect": aspect})
	return _fitted_cards([], cards, STARTING_FLEET_SIZE if uses_aspects() else MIN_FLEET)


func visible_to(faction: int, world: String) -> bool:
	if not state["worlds"].has(world):
		return false
	var site: Dictionary = state["worlds"][world]
	if int(site["owner"]) == faction or float(state["intel"][faction].get(world, 0.0)) > float(state["time"]):
		return true
	for neighbor in neighbors(world):
		var nearby: Dictionary = state["worlds"][neighbor]
		if int(nearby["owner"]) == faction and "satellite" in nearby["facilities"]:
			return true
	return false


func launch_probe(faction: int, origin: String, target: String) -> bool:
	if not _can_manage(faction, origin) or int(state["worlds"][origin]["probes"]) <= 0:
		return false
	var route := path(faction, origin, target)
	if route.is_empty() or int(state["worlds"][target]["owner"]) == faction:
		return false
	state["worlds"][origin]["probes"] = int(state["worlds"][origin]["probes"]) - 1
	var probe := {"faction": faction, "world": origin, "route": route}
	_depart(probe)
	state["probes"].append(probe)
	return true


func _move_probes() -> bool:
	var changed := false
	for probe in state["probes"].duplicate():
		if float(probe["arrival"]) > float(state["time"]):
			continue
		probe["world"] = probe["route"].pop_front()
		var world: String = probe["world"]
		var planet: Dictionary = state["worlds"][world]
		var faction := int(probe["faction"])
		var owner := int(planet["owner"])
		if probe["route"].is_empty() or owner != faction:
			var intercepted: bool = not planet["orbital_cards"].is_empty() or (owner >= 0 and _defender_index(owner, world) >= 0)
			state["intel"][faction][world] = float(state["time"]) + (15.0 if intercepted else 60.0)
			if faction == int(state["player"]):
				state["report"] = "%s · %s" % [world, "Probe intercepted · 15s of intel" if intercepted else "Probe active · 60s of intel"]
			state["probes"].erase(probe)
		else:
			_depart(probe)
		changed = true
	return changed


func transfer_candidates(faction: int, index: int, candidates: Array) -> Array:
	var assigned: Array = fleet(faction, index)["cards"].duplicate()
	for shipment in state["shipments"]:
		if int(shipment["faction"]) == faction and int(shipment["fleet"]) == index:
			assigned.append_array(shipment.get("cards", []))
	return _fitted_cards(assigned, _palette_cards(candidates, fleet(faction, index)))


func transfer(faction: int, origin: String, ids: Array, index := 0) -> bool:
	var task := fleet(faction, index)
	var defense: Dictionary = state["worlds"][origin]
	if not idle(task) or task["world"] != origin or not _can_manage(faction, origin):
		return false
	if ids.is_empty() or transfer_candidates(faction, index, ids).size() != ids.size():
		return false
	var remaining: Array = defense["cards"].duplicate()
	for id in ids:
		if not id in remaining:
			return false
		remaining.erase(id)
	defense["cards"] = remaining
	task["cards"].append_array(ids)
	return true


func _deliver(shipment: Dictionary) -> void:
	var faction := int(shipment["faction"])
	var task := fleet(faction, int(shipment.get("fleet", 0)))
	var world: String = shipment["world"]
	var cards: Array = shipment["cards"]
	if idle(task) and task["world"] == world:
		var accepted := _fitted_cards(task["cards"], _palette_cards(cards, task))
		task["cards"].append_array(accepted)
		cards = _without_cards(cards, accepted)
	state["worlds"][world]["cards"].append_array(cards)
	state["shipments"].erase(shipment)


func _move_replacement(delivery: Dictionary) -> bool:
	var faction := int(delivery["faction"])
	var task := fleet(faction, int(delivery["fleet"]))
	var origin: String = delivery["world"]
	if int(state["worlds"][origin]["owner"]) != faction:
		var refuge := _retreat_route(faction, origin)
		if refuge.is_empty():
			state["shipments"].erase(delivery)
			return true
		origin = refuge.back()
		delivery["world"] = origin
		delivery["route"] = []
	if not delivery["route"].is_empty():
		var next: String = delivery["route"][0]
		if _contested(next):
			return false
		delivery["route"].clear()
		if int(state["worlds"][next]["owner"]) == faction:
			origin = next
			delivery["world"] = origin
	if task["leader_alive"] or task["world"].is_empty():
		state["factions"][faction]["credits"] = int(state["factions"][faction]["credits"]) + price("commission")
		state["shipments"].erase(delivery)
		return true
	if not idle(task):
		return false
	if origin == task["world"] and not _contested(origin):
		_assign_commander(task, delivery["leader"], delivery.get("base_aspect", ""))
		state["shipments"].erase(delivery)
		return true
	delivery["route"] = path(faction, origin, task["world"], true)
	if delivery["route"].is_empty():
		state["factions"][faction]["credits"] = int(state["factions"][faction]["credits"]) + price("commission")
		state["shipments"].erase(delivery)
		return true
	_depart(delivery)
	return true


func _contested(world: String) -> bool:
	return state["battles"].values().any(func(battle): return battle["world"] == world)


func _attack_reserved(world: String) -> bool:
	if _contested(world):
		return true
	var owner := int(state["worlds"][world]["owner"])
	for faction in GALAXY.FACTIONS.size():
		if faction == owner:
			continue
		for task in fleets(faction):
			var route: Array = task["route"]
			if not route.is_empty() and route.back() == world and not task["retreating"]:
				return true
	return false


func tick(delta: float) -> bool:
	if state["status"] != "active":
		return false
	state["time"] = float(state["time"]) + delta
	var changed := _finish_construction()
	while float(state["time"]) >= float(state["next_income"]):
		state["next_income"] = float(state["next_income"]) + INCOME_PERIOD
		for world in state["worlds"].values():
			var owner := int(world["owner"])
			if owner >= 0:
				var side: Dictionary = state["factions"][owner]
				side["credits"] = int(side["credits"]) + INCOME_PER_WORLD
		changed = true
	for faction in GALAXY.FACTIONS.size():
		for index in fleets(faction).size():
			var task := fleet(faction, index)
			if task["leader_alive"] and task["engagement"].is_empty() and int(task["command_damage"]) > 0:
				task["recovery"] = float(task["recovery"]) + delta
				var intervals := floori(float(task["recovery"]) / RECOVERY_PERIOD)
				if intervals > 0:
					task["command_damage"] = maxi(0, int(task["command_damage"]) - intervals * RECOVERY_HP)
					task["recovery"] = fmod(float(task["recovery"]), RECOVERY_PERIOD)
					changed = true
			if task["route"].is_empty() or float(task["arrival"]) > float(state["time"]):
				continue
			var next: String = task["route"][0]
			var relief := _relief_battle(faction, next) if task["leader_alive"] and not task["cards"].is_empty() and not task["retreating"] else ""
			if _contested(next) and relief.is_empty():
				continue
			task["route"].pop_front()
			if task["retreating"]:
				task["world"] = next
				task["docked_at"] = state["time"]
				if task["route"].is_empty():
					_retreat(faction, task, next)
				else:
					_depart(task, faction)
			elif int(state["worlds"][next]["owner"]) != faction:
				task["route"].clear()
				_begin_battle(faction, next, index)
			else:
				task["last_world"] = task["world"]
				task["world"] = next
				task["docked_at"] = state["time"]
				if not relief.is_empty():
					var siege: Dictionary = state["battles"][relief]
					siege.merge({"fleet_defense": true, "orbital": false, "defense_index": index, "response": "pending"}, true)
					task["route"].clear()
					task["engagement"] = relief
				elif not task["route"].is_empty():
					_depart(task, faction)
			changed = true
	changed = _tick_holdouts() or changed
	for shipment in state["shipments"].duplicate():
		if float(shipment["arrival"]) > float(state["time"]):
			continue
		if shipment.has("leader"):
			changed = _move_replacement(shipment) or changed
			continue
		if _contested(shipment["route"][0]):
			continue
		var next: String = shipment["route"].pop_front()
		var faction := int(shipment["faction"])
		if int(state["worlds"][next]["owner"]) != faction:
			if int(state["worlds"][shipment["world"]]["owner"]) != faction:
				shipment["world"] = _owned_world(faction)
			if not shipment["world"].is_empty():
				_deliver(shipment)
			else:
				state["shipments"].erase(shipment)
		else:
			shipment["world"] = next
			if shipment["route"].is_empty():
				_deliver(shipment)
			else:
				_depart(shipment)
		changed = true
	for faction in GALAXY.FACTIONS.size():
		if faction == int(state["player"]):
			continue
		var side: Dictionary = state["factions"][faction]
		if side.has("raid_at"):
			changed = _launch_raid(faction) or changed
			continue
		if float(side["next_order"]) <= float(state["time"]):
			side["next_order"] = float(state["time"]) + (BOT_ORDER_PERIOD + faction * 0.75) / BOT_SPEED
			if available_milestone(faction):
				for world in state["worlds"]:
					if int(state["worlds"][world]["owner"]) != faction:
						continue
					var options := eligible_commanders(faction, world)
					if not options.is_empty() and build_commander(faction, world, options[0]):
						break
			for index in fleets(faction).size():
				_bot_order(faction, index)
			changed = true
	return _move_probes() or changed


func _owned_world(faction: int) -> String:
	for world in state["worlds"]:
		if int(state["worlds"][world]["owner"]) == faction:
			return world
	return ""


func _retreat_route(faction: int, origin: String, preferred := "", leave_origin := false) -> Array:
	var pending := [origin]
	var costs := {origin: 0.0}
	var previous := {}
	var fallback := []
	while not pending.is_empty():
		pending.sort_custom(func(a, b): return costs[a] < costs[b])
		var from: String = pending.pop_front()
		if int(state["worlds"][from]["owner"]) == faction and (from != origin or not leave_origin):
			var route := []
			var step := from
			while step != origin:
				route.push_front(step)
				step = previous[step]
			if preferred.is_empty() or from == preferred:
				return route
			if fallback.is_empty():
				fallback = route
		for next in neighbors(from):
			var cost := float(costs[from]) + travel_duration(from, next)
			if cost < float(costs.get(next, INF)):
				costs[next] = cost
				previous[next] = from
				if not next in pending:
					pending.append(next)
	return fallback


func _retreat(faction: int, task: Dictionary, from: String, route := []) -> void:
	task["route"] = _retreat_route(faction, from) if route.is_empty() else route
	task["retreating"] = not task["route"].is_empty()
	if task["retreating"]:
		task["world"] = from
		_depart(task, faction)
	else:
		task["world"] = from if int(state["worlds"][from]["owner"]) == faction else ""


func _bot_order(faction: int, index: int) -> void:
	var task := fleet(faction, index)
	if not task["leader_alive"]:
		for world in state["worlds"]:
			if can_send_replacement(faction, world, index):
				send_replacement(faction, world, index, replacement_commanders(faction, world)[0])
				break
		return
	if not idle(task):
		return
	var origin: String = task["world"]
	if int(state["worlds"][origin]["owner"]) == faction and task["cards"].size() < 18:
		var reserve: Array = state["worlds"][origin]["cards"]
		if reserve.size() < 8:
			buy(faction, origin, "garrison")
			buy(faction, origin, "troops")
			buy(faction, origin, "produce")
		var cards := transfer_candidates(faction, index, reserve)
		transfer(faction, origin, cards.slice(0, mini(18 - task["cards"].size(), maxi(0, reserve.size() - 3))), index)
	if int(task["command_damage"]) >= RECOVERY_HP:
		return
	var goal := ""
	var best := INF
	for world in state["worlds"]:
		var owner := int(state["worlds"][world]["owner"])
		if owner == faction or _attack_reserved(world):
			continue
		var route := path(faction, origin, world)
		if route.is_empty():
			continue
		var score := route.size() * 4.0 + travel_duration(origin, route[0]) * 0.2 + (1.8 if owner >= 0 else 0.0)
		if score < best:
			best = score
			goal = world
	if not goal.is_empty() and task["cards"].size() >= 5:
		order(faction, goal, index)


func _defender_index(faction: int, world: String) -> int:
	return fleets(faction).find_custom(func(task): return idle(task) and task["world"] == world)


func _begin_battle(attacker: int, world: String, index := 0) -> void:
	if _contested(world) or not fleet(attacker, index)["engagement"].is_empty():
		return
	var defense: Dictionary = state["worlds"][world]
	var defender := int(defense["owner"])
	var defense_index := _defender_index(defender, world) if defender >= 0 else -1
	var field_fleet := defense_index >= 0
	var seed_value := _next_seed()
	var key := str(int(state["serial"]))
	state["battles"][key] = {"attacker": attacker, "defender": defender, "world": world,
		"origin": fleet(attacker, index)["world"],
		"fleet_defense": field_fleet, "defense_index": defense_index, "attack_index": index,
		"orbital": not field_fleet and not defense["orbital_cards"].is_empty(), "seed": seed_value}
	_set_battle_timing(state["battles"][key])
	fleet(attacker, index)["engagement"] = key
	if field_fleet:
		fleet(defender, defense_index)["engagement"] = key
	if int(state["player"]) in [attacker, defender]:
		state["report"] = "Battle for %s ready." % world


func _set_battle_timing(battle: Dictionary) -> void:
	var player := int(state["player"])
	if player == int(battle["defender"]):
		battle.merge({"response": "pending"})
	elif player != int(battle["attacker"]):
		battle.merge({"resolve_at": float(state["time"]) + BOT_BATTLE_TIME})


func incoming_attack(response := "pending") -> String:
	if state["status"] != "active":
		return ""
	for key in state["battles"]:
		var battle: Dictionary = state["battles"][key]
		if int(battle["defender"]) == int(state["player"]) and battle.get("response", "") == response:
			return key
	return ""


func holdout_reserves(key: String) -> Array:
	var battle: Dictionary = state["battles"][key]
	var site: Dictionary = state["worlds"][battle["world"]]
	return site["orbital_cards"] + site["cards"] if battle.get("orbital", false) else site["cards"]


func hold_out(key: String) -> bool:
	var battle: Dictionary = state["battles"].get(key, {})
	if battle.get("response") != "pending" or holdout_reserves(key).is_empty():
		return false
	battle["response"] = "holding"
	battle["next_loss"] = float(state["time"]) + HOLDOUT_PERIOD
	return true


func concede_attack(key: String) -> bool:
	var battle: Dictionary = state["battles"].get(key, {})
	if battle.get("response") not in ["pending", "holding"]:
		return false
	var world: String = battle["world"]
	var surrender := Match.new()
	surrender.setup(lib, battle_config(key, false))
	surrender.set_winner(0, "Planet conceded")
	if finish_battle(key, surrender, false).is_empty():
		return false
	state["report"] = "%s conceded." % GALAXY.display_name(world)
	return true


func _relief_battle(faction: int, world: String) -> String:
	for key in state["battles"]:
		var battle: Dictionary = state["battles"][key]
		if battle["world"] == world and int(battle["defender"]) == faction and battle.get("response") == "holding" and not battle["fleet_defense"]:
			return key
	return ""


func _tick_holdouts() -> bool:
	var changed := false
	for key in state["battles"].keys():
		var battle: Dictionary = state["battles"][key]
		if battle.get("response") != "holding":
			continue
		var site: Dictionary = state["worlds"][battle["world"]]
		while float(state["time"]) >= float(battle["next_loss"]):
			var defending: Array = site["orbital_cards"] if battle.get("orbital", false) and not site["orbital_cards"].is_empty() else site["cards"]
			if not defending.is_empty():
				defending.pop_back()
				battle["next_loss"] = float(battle["next_loss"]) + HOLDOUT_PERIOD
				changed = true
			if holdout_reserves(key).is_empty():
				if battle["fleet_defense"]:
					battle["response"] = "pending"
				else:
					concede_attack(key)
				changed = true
				break
	return changed


func player_battle(ready_only := false) -> String:
	if state["status"] != "active":
		return ""
	for key in state["battles"]:
		var battle: Dictionary = state["battles"][key]
		if int(state["player"]) in [int(battle["attacker"]), int(battle["defender"])] \
				and (not ready_only or battle.get("response", "") not in ["pending", "holding"]):
			return key
	return ""


func battle_config(key: String, human: bool) -> Dictionary:
	var battle: Dictionary = state["battles"][key]
	var attacker := int(battle["attacker"])
	var defender := int(battle["defender"])
	var planet: Dictionary = state["worlds"][battle["world"]]
	var assault := fleet(attacker, int(battle.get("attack_index", 0)))
	var defending := fleet(defender, int(battle.get("defense_index", 0))) if battle["fleet_defense"] else {}
	var defense_fleet: bool = battle.get("orbital", false)
	var defense_cards: Array = defending["cards"] if battle["fleet_defense"] else planet["orbital_cards" if defense_fleet else "cards"]
	# Preserve the origin of each copy when reserve and fleet rosters overlap.
	var reserve := _fitted_cards(_fitted_cards([], defense_cards), planet["cards"]) if battle["fleet_defense"] or defense_fleet else []
	var orbit := defense_fleet and not reserve.any(func(id): return lib.get_card(id).get("arena") == "ground")
	var attack_cards: Array = assault["cards"]
	if orbit:
		attack_cards = attack_cards.filter(func(id):
			var card := lib.get_card(id)
			return card.get("arena") == "space" or card.has("pilot") or card.get("type") != "unit")
	var attacker_spec := _battle_side(attacker, attack_cards, assault, 20, orbit)
	var defender_hp := 20 if battle["fleet_defense"] or defense_fleet else (18 if "garrison" in planet["facilities"] else 12)
	var defender_spec := _battle_side(defender, defense_cards, defending, defender_hp, orbit)
	defender_spec["reserve_cards"] = reserve
	if not defender_spec["leader"]:
		defender_spec["command_world"] = battle["world"]
		defender_spec["command_art"] = _local_command_art(battle["world"], defender, defense_cards + planet["cards"])
		defender_spec["command_name"] = GALAXY.display_name(battle["world"])
		if uses_aspects() and defender_spec["command_aspect"].is_empty():
			defender_spec["command_aspect"] = _militia_base_aspect(defense_cards)
	defender_spec["command_shields"] += int("fortification" in planet["facilities"])
	var human_is_defender := human and defender == int(state["player"])
	var players := [defender_spec, attacker_spec] if human_is_defender else [attacker_spec, defender_spec]
	players[0]["ai"] = not human
	return {"rules": battle_rules(orbit, uses_aspects()), "players": players, "seed": int(battle["seed"]),
		"first": 1 if human_is_defender else 0, "track_roster_losses": true, "objective": {"type": "conquest"}}


func _militia_base_aspect(cards: Array) -> String:
	var counts := {}
	var best := ""
	for id in cards:
		for aspect in lib.get_card(id).get("aspects", []):
			counts[aspect] = int(counts.get(aspect, 0)) + 1
			if int(counts[aspect]) > int(counts.get(best, 0)):
				best = aspect
	return best


func _local_command_art(world: String, faction: int, cards: Array) -> String:
	var key := "base/%s" % world
	if not _pools.has(key):
		var location: String = {"Yavin": "Yavin 4", "Bespin": "Cloud City", "Tantiss": "Wayland"}.get(world, world)
		_pools[key] = ""
		for id in lib.cards:
			var card := lib.get_card(id)
			if card.get("type") == "base" and not card.get("custom", false) and card.get("subtitle") == location:
				_pools[key] = card.get("art", id)
				break
	if not _pools[key].is_empty():
		return _pools[key]
	var strongest := _strongest_ground_card(cards)
	if strongest.is_empty():
		strongest = _strongest_ground_card(_factory_cards(world, maxi(0, faction), "troopers"))
	return "" if strongest.is_empty() else lib.get_card(strongest).get("art", strongest)


func _strongest_ground_card(cards: Array) -> String:
	var biggest := -1
	var strongest := ""
	for id in cards:
		var card := lib.get_card(id)
		var cost := int(card.get("cost", 0))
		if card.get("type") == "unit" and card.get("arena") == "ground" and cost > biggest:
			biggest = cost
			strongest = id
	return strongest


static func battle_rules(orbit: bool, aspect_rules := true) -> RuleSet:
	var rules := RuleSet.new()
	rules.name = "conquest"
	rules.aspect_penalties = aspect_rules
	rules.hero_villain_gate = false
	rules.starting_hand = 4
	rules.allow_mulligan = false
	rules.deck_out_damage = 2
	if orbit:
		rules.arenas = ["space"]
	return rules


func _battle_side(faction: int, cards: Array, task: Dictionary, local_hp: int, orbit: bool) -> Dictionary:
	var side: Dictionary = GALAXY.FACTIONS[faction] if faction >= 0 else {}
	var leader: String = task["leader"] if task.get("leader_alive", false) else ""
	var training: Dictionary = task.get("training", {})
	var queue := _fitted_cards([], cards)
	var preplaced := []
	var opening: String = training.get("opening", "")
	if opening in queue and (not orbit or lib.get_card(opening).get("arena") == "space"):
		queue.erase(opening)
		preplaced.append({"id": opening, "roster": true, "ready": true})
	return {"name": side.get("name", "Local militia"), "leader": leader, "deck": queue, "ai": true,
		"command_aspect": task.get("base_aspect", "") if uses_aspects() else "",
		"command_name": lib.get_card(leader).get("name", "Local command" if task.is_empty() else "Acting command"),
		"command_hp": local_hp if leader.is_empty() else command_max_hp(task),
		"base_damage": 0 if leader.is_empty() else int(task["command_damage"]),
		"command_shields": 0 if leader.is_empty() else int(training.get("command_shield", 0)),
		"command_power_bonus": 0 if leader.is_empty() else int(training.get("command_power", 0)),
		"extra_resources": int(training.get("resources", 0)), "card_upgrades": training.get("units", {}),
		"training_equipment": training.get("equipment", {}),
		"preplaced": preplaced, "profile": "defensive" if task.is_empty() else "tempo"}


func withdrawal_plan(key: String) -> Array:
	if state["status"] != "active" or not state["battles"].has(key):
		return []
	var battle: Dictionary = state["battles"][key]
	var player := int(state["player"])
	var attacking: bool = battle["attacker"] == player
	if not attacking and (battle["defender"] != player or not battle["fleet_defense"]):
		return []
	var task := fleet(player, int(battle.get("attack_index" if attacking else "defense_index", 0)))
	if not task["leader_alive"]:
		return []
	var departure: String = battle.get("origin", task["world"]) if attacking else task.get("last_world", "")
	return _retreat_route(player, battle["world"], departure, true)


func withdraw_player(key: String, match_game: Match) -> Dictionary:
	if not match_game.can_act(0):
		return {}
	var route := withdrawal_plan(key)
	if route.is_empty():
		return {}
	match_game.set_winner(1, "Fleet withdrew")
	return finish_battle(key, match_game, true, route)


func finish_battle(key: String, match_game: Match, human: bool, withdrawal := []) -> Dictionary:
	if state["status"] != "active" or not state["battles"].has(key) or match_game.winner < 0:
		return {}
	var battle: Dictionary = state["battles"][key]
	var attacker := int(battle["attacker"])
	var defender := int(battle["defender"])
	var world: String = battle["world"]
	var attacker_side := 1 if human and defender == int(state["player"]) else 0
	var attacker_fleet := fleet(attacker, int(battle.get("attack_index", 0)))
	var planet: Dictionary = state["worlds"][world]
	var defense := fleet(defender, int(battle.get("defense_index", 0))) if battle["fleet_defense"] else planet
	_apply_losses(attacker_fleet, match_game, attacker_side)
	var defender_side := 1 - attacker_side
	var reserves: Array = match_game.roster_reserve_losses[defender_side]
	var main_losses := _without_cards(match_game.roster_losses[defender_side], reserves)
	var roster := "orbital_cards" if battle.get("orbital", false) else "cards"
	for id in main_losses:
		defense[roster].erase(id)
	for id in reserves:
		planet["cards"].erase(id)
	_update_command(attacker, attacker_fleet, match_game, attacker_side)
	if battle["fleet_defense"]:
		_update_command(defender, defense, match_game, 1 - attacker_side)
	var captured := match_game.winner == attacker_side
	var victor := attacker if captured else (defender if match_game.winner == 1 - attacker_side else -1)
	if captured:
		planet["owner"] = attacker
		var retreat := _retreat_route(defender, world) if defender >= 0 else []
		var refuge: String = retreat.back() if not retreat.is_empty() else ""
		if battle["fleet_defense"]:
			_retreat(defender, defense, world, withdrawal)
		if defender >= 0:
			for task in fleets(defender):
				if idle(task) and task["world"] == world:
					_retreat(defender, task, world)
		if not refuge.is_empty():
			state["worlds"][refuge]["cards"].append_array(planet["cards"] + planet["orbital_cards"])
		planet["cards"] = []
		planet["cards"].append_array(state["factions"][attacker].get("unassigned_reserves", []))
		state["factions"][attacker].erase("unassigned_reserves")
		planet["orbital_cards"] = []
		planet["facilities"] = []
		planet["construction"].clear()
		var faction: Dictionary = state["factions"][attacker]
		faction["peak_worlds"] = maxi(int(faction["peak_worlds"]), held_worlds(attacker))
		planet["probes"] = 0
		attacker_fleet["last_world"] = attacker_fleet["world"]
		attacker_fleet["world"] = world
		attacker_fleet["docked_at"] = state["time"]
	elif not withdrawal.is_empty():
		_retreat(attacker, attacker_fleet, world, withdrawal)
	elif not attacker_fleet["leader_alive"] or int(state["worlds"].get(attacker_fleet["world"], {}).get("owner", -1)) != attacker:
		_retreat(attacker, attacker_fleet, world)
	if victor >= 0:
		var side: Dictionary = state["factions"][victor]
		side["credits"] = int(side["credits"]) + WIN_REWARD
	if not captured and attacker != int(state["player"]):
		var rival: Dictionary = state["factions"][attacker]
		rival["next_order"] = maxf(float(rival["next_order"]), float(state["time"]) + BOT_REBUILD_TIME / BOT_SPEED)
	for task in [attacker_fleet, defense] if battle["fleet_defense"] else [attacker_fleet]:
		task["engagement"] = ""
		if task["cards"].is_empty() and not task["leader_alive"]:
			task["world"] = ""
			task["route"].clear()
			task["retreating"] = false
	state["battles"].erase(key)
	var player := int(state["player"])
	var losses: int = match_game.roster_losses[0].size() if human else 0
	var leader_lost: bool = human and match_game.roster_leader_lost[0]
	var reply := {"world": world, "captured": captured, "losses": losses, "leader_lost": leader_lost,
		"credits": WIN_REWARD if victor == player else 0}
	if human:
		state["report"] = "%s · %d cards lost" % [world, losses]
		if leader_lost:
			state["report"] += " · Commander lost"
		if not withdrawal.is_empty():
			reply["destination"] = withdrawal.back()
			state["report"] += " · Withdrawing to %s" % GALAXY.display_name(reply["destination"])
	var held: int = state["worlds"].values().filter(func(site): return int(site["owner"]) == player).size()
	if held == state["worlds"].size():
		state["status"] = "won"
	elif held == 0 and fleets(player).all(func(task): return task["world"].is_empty()):
		state["status"] = "lost"
	return reply


func _apply_losses(force: Dictionary, match_game: Match, side: int, roster := "cards") -> void:
	for id in match_game.roster_losses[side]:
		force[roster].erase(id)


func _update_command(faction: int, task: Dictionary, match_game: Match, side: int) -> void:
	if match_game.roster_leader_lost[side]:
		_retire_leader(faction, task["leader"])
		task["leader_alive"] = false
	var base: CardInst = match_game.players[side].base
	task["command_damage"] = base.carryover_damage(command_max_hp(task), int(task["command_damage"])) if task["leader_alive"] else 0
	task["recovery"] = 0.0
	var opening: String = task["training"].get("opening", "")
	if not opening in task["cards"]:
		task["training"].erase("opening")
