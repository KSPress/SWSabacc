extends RefCounted

const CASES := {
	"LOF_060": [["force unit", "force upgrade"], {"power": 1, "hp": 1}, {}],
	"LOF_085": [["high power"], {"sentinel": 1}, {}],
	"SOR_065": [["initiative"], {"sentinel": 1}, {"grit": 1}],
	"TWI_058": [["force unit", "force upgrade"], {"power": 1, "hp": 1}, {}],
	"TWI_142": [["own base damage"], {"power": 2}, {}],
	"TWI_143": [["enemy defeat"], {"power": 1, "saboteur": 1}, {}],
	"SEC_079": [["more units"], {"sentinel": 1}, {}],
	"JTL_247": [["pilot"], {"power": 1, "hp": 1}, {}],
	"ASH_093": [["leader defeat"], {"raid": 3}, {}],
	"ASH_240": [["leader unit"], {"power": 2}, {}],
	"HMW_074": [["own base damage", "enemy base damage"], {"sentinel": 1}, {}],
	"HMW_090": [["naboo"], {"grit": 1}, {}],
	"HMW_129": [["three units"], {"power": 2}, {}],
	"HMW_142": [["kashyyyk", "wookiee ally"], {"sentinel": 1}, {}],
	"HMW_176": [["endor"], {"hidden": 1, "saboteur": 1}, {}],
	"SHD_052": [["opponent upgraded"], {"sentinel": 1}, {}],
	"SHD_086": [["initiative"], {"power": 2}, {}],
	"SHD_034": [["upgraded"], {"sentinel": 1}, {"shielded": 1}],
	"SHD_169": [["upgraded"], {"overwhelm": 1}, {"raid": 3}],
	"TWI_196": [["three units"], {"raid": 3}, {"ambush": 1}],
}
const LOCATION_BASE := {"naboo": "HMW_025", "endor": "HMW_022", "kashyyyk": "HMW_024"}


static func run(suite, verify_keywords: Callable, verify_smuggle: Callable) -> void:
	for id in CASES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			for fixture in CASES[id][0]:
				_verify(suite, id, fixture, true)
				_verify(suite, id, fixture, false)
			if not CASES[id][2].is_empty():
				verify_keywords.call(suite, id, CASES[id][2])
			if id == "SHD_052":
				verify_smuggle.call(suite, id, 6, PackedStringArray(["vigilance"]))
			if id == "SHD_086":
				verify_smuggle.call(suite, id, 4, PackedStringArray(["command", "villainy"])), ids)
	var threshold_ids: Array[String] = ["JTL_137"]
	suite.run_card_case(func(): _verify_power_thresholds(suite), threshold_ids)
	var ambush_ids: Array[String] = ["HMW_257"]
	suite.run_card_case(func(): _verify_ambush(suite), ambush_ids)
	for id in ["HMW_107", "HMW_131", "HMW_234", "HMW_251", "SEC_151", "SEC_201", "SOR_034", "SOR_082", "TWI_130"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_board_condition(suite, id, verify_keywords), ids)


static func _verify_board_condition(suite, id: String, verify_keywords: Callable) -> void:
	var m: Match = suite.funded_match()
	var unit: CardInst = suite.add_unit(m, 0, id)
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var foe: CardInst = suite.add_unit(m, 1, "SOR_095")
	var ship: CardInst = suite.add_unit(m, 1, "SOR_237")
	var base: CardInst = m.players[0].base
	match id:
		"HMW_107":
			for cost in [2, 3, 2]:
				ally.data = ally.data.merged({"cost": cost}, true)
				foe.data = foe.data.merged({"cost": 3}, true)
				suite.check(unit.power() == unit.printed_power() + 2 * int(cost >= 3),
					"Stormtrooper Patrol gets two power only with another friendly unit costing three or more")
			verify_keywords.call(suite, id, {"sentinel": 1})
		"HMW_131":
			for has_base in [false, true]:
				var match_game: Match = suite.funded_match()
				var defender: CardInst = suite.add_unit(match_game, 1, "SOR_095")
				var own: CardInst = match_game.players[0].base
				var opposing: CardInst = match_game.players[1].base
				var location := own if has_base else opposing
				location.data = location.data.merged({"traits": ["kashyyyk"]}, true)
				var creature: CardInst = suite.put_in_hand(match_game, id)
				suite.check(match_game.do_action({"a": "play", "uid": creature.uid}), "Soaring Can-Cell can play on either base")
				if has_base:
					suite.check(match_game.pending.get("min") == 0 and match_game.submit_choice([defender.uid])
						and match_game.attacked_with[0] == [creature.uid], "The friendly Kashyyyk base grants an Ambush attack")
				suite.check(match_game.pending.is_empty() and creature.has_kw("ambush") == has_base, "An enemy Kashyyyk base cannot grant Ambush")
			verify_keywords.call(suite, id, {"raid": 1})
		"HMW_234":
			for has_base in [false, true]:
				var match_game: Match = suite.funded_match()
				var owned: CardInst = match_game.players[0].base
				var opposing: CardInst = match_game.players[1].base
				owned.data = owned.data.merged({"traits": []}, true)
				opposing.data = opposing.data.merged({"traits": []}, true)
				var location := owned if has_base else opposing
				location.data = location.data.merged({"traits": ["tatooine"]}, true)
				var dragon: CardInst = suite.put_in_hand(match_game, id)
				var recruit: CardInst = suite.put_in_hand(match_game, "SOR_095")
				suite.check(match_game.do_action({"a": "play", "uid": dragon.uid}) and dragon.exhausted != has_base,
					"Ritual Dragon enters ready only with a friendly Tatooine base")
				match_game.active = 0
				suite.check(match_game.do_action({"a": "play", "uid": recruit.uid}) and recruit.exhausted != has_base,
					"With the same base, the Dragon readies other friendly units as they enter")
				suite.check(match_game.pending.is_empty(), "Neither play leaves a prompt")
			verify_keywords.call(suite, id, {"saboteur": 1})
		"HMW_251":
			var ground_attack := foe.power()
			var space_attack := ship.power()
			var ally_attack := ally.power()
			var enemy_base: CardInst = m.players[1].base
			m.active = 1
			suite.check(m.do_action({"a": "attack", "uid": foe.uid, "target": base.uid}) and base.damage == ground_attack - 1,
				"Blockade Ship reduces an opposing ground attack by one")
			m.active = 0
			suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": enemy_base.uid}) and enemy_base.damage == ally_attack,
				"Blockade Ship leaves friendly ground attacks alone")
			m.active = 1
			suite.check(m.do_action({"a": "attack", "uid": ship.uid, "target": unit.uid})
				and unit.damage == space_attack and foe.power() == ground_attack,
				"The enemy space attacker receives no penalty and the ground penalty has expired")
			verify_keywords.call(suite, id, {"sentinel": 1})
		"SEC_151":
			var ready: int = m.players[0].resources.size()
			while m.players[1].resources.size() < ready:
				m.move_to_resources(1, m._new_inst("SOR_095", 1))
			suite.check(unit.power() == unit.printed_power(), "Kazuda has no static bonus at equal resource counts")
			m.move_to_resources(1, m._new_inst("SOR_095", 1))
			suite.check(unit.power() == unit.printed_power() + 2, "Kazuda gains two power when the opponent has more resources")
			verify_keywords.call(suite, id, {"raid": 2})
		"SEC_201":
			suite.check(not unit.has_kw("raid"), "Anakin does not gain Raid without Padmé")
			ally.data = ally.data.merged({"name": "Padmé Amidala"}, true)
			suite.check(unit.kw("raid") == 2, "Anakin gains Raid 2 with Padmé as a friendly unit")
			m.defeat(ally)
			m.pump()
			var padme := m._new_inst("SEC_016", 0)
			padme.zone = "leader"
			m.players[0].leader = padme
			suite.check(unit.kw("raid") == 2, "Anakin also gains Raid 2 with Padmé as a friendly leader")
			verify_keywords.call(suite, id, {"hidden": 1})
		"SOR_034":
			var friendly: CardInst = suite.put_in_hand(m, "SOR_126")
			var opposing_event := m._new_inst("SOR_126", 1)
			var opposing_unit := m._new_inst("SOR_095", 1)
			suite.check(m.play_cost(1, opposing_event) == opposing_event.cost() + 1
				and m.play_cost(0, friendly) == friendly.cost() and m.play_cost(1, opposing_unit) == opposing_unit.cost(),
				"Del Meeko adds one to the opponent's events only")
			m.defeat(unit)
			m.pump()
			suite.check(m.play_cost(1, opposing_event) == opposing_event.cost(), "The event tax ends when Del Meeko leaves")
			verify_keywords.call(suite, id, {"restore": 1})
		"SOR_082":
			suite.check(not unit.has_kw("sentinel") and unit.max_hp() == unit.printed_hp(), "The Royal Guard starts without either condition")
			ally.data = ally.data.merged({"traits": ["official"]}, true)
			suite.check(unit.has_kw("sentinel") and unit.max_hp() == unit.printed_hp(), "The friendly Official grants Sentinel")
			var emperor := m._new_inst("SOR_006", 0)
			emperor.zone = "leader"
			m.players[0].leader = emperor
			suite.check(unit.max_hp() == unit.printed_hp() + 1 and unit.power() == unit.printed_power(),
				"Emperor Palpatine as a leader grants one HP")
			m.defeat(ally)
			m.pump()
			suite.check(not unit.has_kw("sentinel") and unit.max_hp() == unit.printed_hp() + 1,
				"The Official condition concerns units and the leader still grants HP")
		"TWI_130":
			for tags in [[], ["mandalorian"], ["trooper"], ["mandalorian", "trooper"]]:
				ally.data = ally.data.merged({"traits": tags}, true)
				foe.data = foe.data.merged({"traits": ["mandalorian", "trooper"]}, true)
				suite.check(unit.has_kw("overwhelm") == ("mandalorian" in tags)
					and unit.has_kw("saboteur") == ("mandalorian" in tags)
					and unit.power() == unit.printed_power() + int("trooper" in tags),
					"Bo-Katan checks the Mandalorian and Trooper bonuses separately on other friendly units")


static func _verify(suite, id: String, fixture: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var card: CardInst = suite.add_unit(m, 0, id)
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var opponent: CardInst = suite.add_unit(m, 1, "SOR_095")
	var upgrade_power := 0
	var upgrade_hp := 0
	match fixture:
		"force unit", "wookiee ally":
			var target := ally if enabled else opponent
			target.data = target.data.merged({"traits": ["force" if fixture == "force unit" else "wookiee"]}, true)
		"force upgrade":
			var target := ally if enabled else opponent
			var upgrade := m._new_inst("LOF_056", target.controller)
			m.attach_upgrade(upgrade, target)
		"high power":
			ally.data = ally.data.merged({"power": 4 if enabled else 3}, true)
			opponent.data = opponent.data.merged({"power": 4}, true)
		"initiative":
			m.initiative = 0 if enabled else 1
		"own base damage", "enemy base damage":
			var owner := int(fixture == "enemy base damage")
			m.players[owner].base.damage = 15 if enabled else 14
			if id == "TWI_142" and not enabled:
				m.players[1].base.damage = 15
		"enemy defeat":
			m.defeat(opponent if enabled else ally)
			m.pump()
		"more units":
			if not enabled:
				suite.add_unit(m, 1, "SOR_095")
		"pilot":
			var upgrade: CardInst = suite.put_in_hand(m, "JTL_245" if enabled else "SOR_069")
			var action := {"a": "pilot", "uid": upgrade.uid, "target": card.uid} if enabled else {"a": "play", "uid": upgrade.uid}
			suite.check(m.do_action(action) and (enabled or m.submit_choice([card.uid]))
				and upgrade.attached_to == card, "The Vehicle can receive an ordinary upgrade or a Pilot")
			upgrade_power = 1 if enabled else 0
			upgrade_hp = 1 if enabled else 3
		"leader defeat", "leader unit":
			var p := 0 if enabled else 1
			var leader: CardInst = m.players[p].leader
			if enabled:
				leader.deployed = true
				m._put_in_play(leader, "ground")
			if fixture == "leader defeat":
				m.defeat(leader if enabled else opponent)
				m.pump()
		"three units":
			suite.add_unit(m, 0 if enabled else 1, "SOR_095")
		"opponent upgraded":
			m.attach_token(opponent if enabled else ally, "shield")
		"upgraded":
			m.attach_token(card if enabled else ally, "shield")
		_:
			if fixture in LOCATION_BASE:
				var p := 0 if enabled else 1
				var location := m._new_inst(LOCATION_BASE[fixture], p)
				location.zone = "base"
				m.players[p].base = location
	var expected: Dictionary = CASES[id][1]
	for stat in expected:
		var amount: int = expected[stat] if enabled else 0
		match stat:
			"power":
				suite.check(card.power() == card.printed_power() + upgrade_power + amount,
					"%s grants the printed power with %s only when its condition is met" % [id, fixture])
			"hp":
				suite.check(card.max_hp() == card.printed_hp() + upgrade_hp + amount,
					"%s grants the printed HP with %s only when its condition is met" % [id, fixture])
			_:
				suite.check(card.kw(stat) == amount,
					"%s grants %s only when the %s condition is met" % [id, stat, fixture])


static func _verify_power_thresholds(suite) -> void:
	var m: Match = suite.funded_match()
	var card: CardInst = suite.add_unit(m, 0, "JTL_137")
	for threshold in [3, 4, 5, 6]:
		var modifier := {"p": threshold - card.printed_power(), "dur": "phase"}
		card.grant_modifier(modifier)
		suite.check(card.has_kw("overwhelm") == (threshold >= 4) and card.kw("raid") == int(threshold >= 6),
			"The Devestator of Worlds grants each keyword only at the printed power threshold")
		m._expire("phase")


static func _verify_ambush(suite) -> void:
	for enabled in [false, true]:
		var m: Match = suite.funded_match()
		var actor: CardInst = suite.put_in_hand(m, "HMW_257")
		var target: CardInst = suite.add_unit(m, 1, "SOR_095" if actor.arena() == "ground" else "SOR_237")
		var friend: CardInst = suite.add_unit(m, 0, "SOR_095")
		friend.data = friend.data.merged({"cost": 3 if enabled else 4}, true)
		target.data = target.data.merged({"hp": 14, "power": 0, "cost": 2}, true)
		suite.check(m.do_action({"a": "play", "uid": actor.uid}), "The unit can be played with or without an inexpensive ally")
		if enabled:
			suite.check(m.pending.get("options") == [target.uid] and m.submit_choice([target.uid])
				and target.damage == actor.printed_power(), "The inexpensive ally enables the printed Ambush")
		else:
			suite.check(m.pending.is_empty() and target.damage == 0 and actor.exhausted,
				"The opponent's inexpensive unit cannot enable Ambush")
