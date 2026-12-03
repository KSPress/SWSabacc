extends RefCounted

const CASES := {
	"LOF_238": ["non-vehicle", "sith"],
	"LOF_053": ["non-vehicle", "force"],
	"LOF_040": ["non-vehicle", "force"],
	"LOF_187": ["non-vehicle", "force"],
	"SOR_054": ["non-vehicle", "force"],
	"LOF_090": ["non-vehicle", ""],
	"SOR_071": ["non-vehicle", ""],
	"SOR_072": ["", ""],
	"SOR_137": ["non-vehicle", "force"],
	"SOR_214": ["vehicle", ""],
	"LAW_128": ["non-leader", ""],
	"LAW_186": ["non-vehicle", ""],
	"TWI_218": ["", ""],
	"LOF_091": ["friendly", ""],
	"SOR_053": ["non-vehicle", "Luke Skywalker"],
	"SOR_136": ["non-vehicle", "Darth Vader"],
	"SEC_071": ["", ""],
	"SHD_193": ["non-leader", ""],
	"TWI_219": ["", ""],
	"LAW_150": ["non-vehicle", ""],
	"LAW_111": ["non-vehicle", "Leia Organa"],
	"LAW_201": ["non-vehicle", "ready"],
	"LAW_187": ["non-vehicle", ""],
	"LOF_171": ["non-vehicle", "accept"],
	"LOF_139": ["", ""],
	"SEC_264": ["", "accept"],
	"LAW_225": ["", "odd"],
	"SOR_121": ["vehicle", "unit target"],
	"TWI_121": ["non-vehicle", "jedi"],
	"SHD_223": ["", "accept"],
}


static func run(suite) -> void:
	for id in CASES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id, true)
			if not CASES[id][1].is_empty():
				_verify(suite, id, false), ids)
	var size_ids: Array[String] = ["LOF_056"]
	suite.run_card_case(func(): _verify_printed_override(suite), size_ids)


static func _unit(m: Match, player: int, arena: String, traits := [], title := "Fixture unit",
		as_leader := false) -> CardInst:
	var actor := m._new_inst("SOR_095", player)
	actor.data = actor.data.merged({"arena": arena, "traits": traits, "name": title, "power": 4, "hp": 16,
		"unique": false, "abilities": [], "keywords": []}, true)
	if as_leader:
		actor.data["type"] = "leader"
		actor.data["leader_unit"] = {"power": 4, "hp": 16, "abilities": [], "keywords": []}
		actor.deployed = true
	m._put_in_play(actor, arena, false)
	return actor


static func _verify(suite, id: String, qualified: bool) -> void:
	var m: Match = suite.funded_match()
	var rule: Array = CASES[id]
	var required_trait: String = rule[1]
	var arena := "space" if rule[0] == "vehicle" else "ground"
	var host_traits := ["vehicle"] if arena == "space" else []
	if qualified and required_trait in ["sith", "force", "jedi"]:
		host_traits.append(required_trait)
	var host_name := required_trait if qualified and required_trait in ["Luke Skywalker", "Darth Vader", "Leia Organa"] else "Test ally"
	var host := _unit(m, 0, arena, host_traits, host_name)
	var same := _unit(m, 1, arena, ["vehicle"] if arena == "space" else ["force"])
	var enemy_ground := _unit(m, 1, "ground")
	var other_arena := "ground" if arena == "space" else "space"
	var enemy_other := _unit(m, 1, other_arena, ["vehicle"] if other_arena == "space" else [])
	var ally := _unit(m, 0, "ground")
	var ally_vehicle := _unit(m, 0, "space", ["vehicle"])
	var leader := _unit(m, 0, "ground", [], "Deployed test leader", true)
	host.damage = 3
	if id == "LAW_150":
		ally.data["traits"] = ["rebel"]
		same.data["traits"] = ["rebel"]
	var upgrade: CardInst = suite.put_in_hand(m, id)
	var power := host.power()
	var hp := host.max_hp()
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "play", "uid": upgrade.uid}), "%s can be played on an eligible host" % id)
	var expected := [host, same, enemy_ground, enemy_other, ally, ally_vehicle, leader].filter(func(actor):
		match rule[0]:
			"non-vehicle": return not actor.has_trait("vehicle")
			"vehicle": return actor.has_trait("vehicle")
			"friendly": return actor.controller == 0
			"non-leader": return not actor.is_leader_unit()
		return true).map(func(actor): return actor.uid)
	var offered: Array = m.pending.get("options", []).duplicate()
	expected.sort()
	offered.sort()
	suite.check(offered == expected and m.submit_choice([host.uid]) and upgrade.attached_to == host,
		"%s only offers the hosts described by its printed rules" % id)
	var grit := id == "LAW_128" or id == "LOF_238" and qualified
	suite.check(host.power() == power + upgrade.printed_power() + (3 if grit else 0)
		and host.max_hp() == hp + upgrade.printed_hp()
		and m.players[0].ready_resources() == ready - upgrade.cost(), "%s pays its cost and applies the printed upgrade stats" % id)
	m.active = 0
	var opposing_base: CardInst = m.players[1].base
	var hp_before := host.damage
	var boosted := host.power()
	var attack := {"a": "attack", "uid": host.uid, "target": opposing_base.uid}
	match id:
		"LOF_238":
			suite.check(host.has_kw("grit") == qualified, "The Sith lightsaber grants Grit only to a Sith")
		"LOF_053":
			m.players[0].base.damage = 4
			suite.check(m.do_action(attack) and m.players[0].base.damage == 4 - int(qualified),
				"The lightsaber heals one damage on the attack only when its host is Force")
		"LOF_040":
			m.active = 1
			var exhaust := m._new_inst("JTL_262", 1)
			exhaust.zone = "hand"
			m.players[1].hand.append(exhaust)
			suite.check(m.do_action({"a": "play", "uid": exhaust.uid}), "The opponent plays an exhaust effect")
			if host.uid in m.pending.get("options", []):
				suite.check(m.submit_choice([host.uid]), "The opponent submits its exhaust choice")
			else:
				suite.check(qualified and m.submit_choice([ally.uid]) and ally.exhausted, "A non-protected ally can be exhausted")
			suite.check(host.exhausted != qualified, "Only a Force host is immune to enemy exhaust effects")
		"LOF_187", "SOR_054":
			attack["target"] = same.uid
			var minus := 2 * int(qualified)
			suite.check(m.do_action(attack) and same.damage == boosted and host.damage == hp_before + 4 - minus,
				"%s weakens the defender during combat only for a Force host" % id)
			var lasting := minus if id == "SOR_054" else 0
			suite.check(same.power() == 4 - lasting and same.max_hp() == 16 - lasting,
				"%s uses its printed duration and HP modifier" % id)
			m._expire("phase")
			suite.check(same.power() == 4 and same.max_hp() == 16, "%s no longer modifies the defender after the phase" % id)
		"LOF_090":
			attack["target"] = same.uid
			suite.check(m.do_action(attack) and same.damage == boosted + 2 and host.power() == boosted,
				"The upgrade grants two power while attacking a Force defender")
			host.exhausted = false
			m.active = 0
			attack["target"] = enemy_ground.uid
			suite.check(m.do_action(attack) and enemy_ground.damage == boosted,
				"The upgrade grants no extra power against a non-Force defender")
		"SOR_071":
			m.active = 1
			suite.check(m.do_action({"a": "attack", "uid": same.uid, "target": host.uid})
				and host.damage == hp_before + 3 and same.power() == 4,
				"The upgrade reduces the attacker's power by one only during combat against its host")
		"SOR_072":
			suite.check(opposing_base.uid not in m.attack_targets(host) and same.uid in m.attack_targets(host),
				"The upgrade prevents its host from attacking bases while leaving unit attacks legal")
		"SOR_137":
			suite.check(m.do_action(attack) and same.damage == int(qualified) and enemy_ground.damage == int(qualified)
				and enemy_other.damage == 0 and ally.damage == 0 and opposing_base.damage == boosted,
				"The lightsaber deals one to each opposing ground unit only with a Force host")
		"SOR_214":
			var resource: CardInst = m.players[0].resources[0]
			resource.exhausted = true
			var before: int = m.players[0].ready_resources()
			suite.check(m.do_action(attack) and m.players[0].ready_resources() == before + 1,
				"The upgrade readies exactly one resource when its Vehicle attacks")
		"LAW_128":
			suite.check(host.power() == power + host.damage and host.has_kw("grit"),
				"The upgrade gives Grit to the chosen non-leader")
		"LAW_186":
			suite.check(m.do_action(attack) and host.uid not in m.pending.get("options", [])
				and m.submit_choice([same.uid]) and same.power() == 7 and same.max_hp() == 16,
				"The upgrade offers a three-power phase bonus to another unit")
			m._expire("phase")
			suite.check(same.power() == 4, "The three-power bonus expires with the phase")
		"TWI_218":
			m.defeat(host)
			m.pump()
			var tokens: Array = m.players[0].units.filter(func(actor): return actor.is_token)
			suite.check(tokens.size() == 1 and tokens[0].name() == "Battle Droid" and tokens[0].exhausted,
				"The upgrade grants its defeated host a Battle Droid token")
		"LOF_091":
			suite.check(same.uid in m.pending.get("options", []) and ally.uid not in m.pending.get("options", [])
				and m.submit_choice([same.uid]) and same.damage == boosted and enemy_ground.damage == 0,
				"The upgrade deals its friendly host's current power to a selected enemy unit")
		"SOR_053":
			suite.check(host.damage == (0 if qualified else 3) and host.shield_count() == int(qualified),
				"Luke's lightsaber fully heals and shields Luke, and leaves another host unchanged")
		"SOR_136":
			if qualified:
				suite.check(m.pending.get("min") == 0 and enemy_other.uid not in m.pending.get("options", [])
					and m.submit_choice([same.uid]) and same.damage == 4, "Vader's lightsaber offers four damage to a ground unit")
			else:
				suite.check(m.pending.is_empty() and same.damage == 0, "Vader's lightsaber deals no damage from another host")
		"SEC_071":
			suite.check(not host.has_kw("sentinel"), "Disciples' Devotion does not grant Sentinel to a ready unit")
			m.exhaust(host)
			suite.check(host.has_kw("sentinel") and m.attack_targets(same) == [host.uid],
				"Disciples' Devotion protects the base through its exhausted host")
			m.exhaust(host, false)
			suite.check(not host.has_kw("sentinel"), "Readying the host removes Sentinel")
		"SHD_193":
			suite.check(host.exhausted and not host.can_ready(), "Frozen in Carbonite exhausts and prevents readying")
			m.exhaust(host, false)
			suite.check(host.exhausted, "Frozen in Carbonite keeps its host exhausted")
		"TWI_219":
			suite.check(host.uid not in m.attack_targets(same), "On Top of Things protects its host from attacks")
			host.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
			suite.check(host.uid in m.attack_targets(same), "Sentinel overrides the temporary protection")
			m._expire("phase")
			suite.check(host.uid in m.attack_targets(same), "The protection ends after the phase")
		"LAW_150":
			suite.check(host.has_trait("rebel") and ally.power() == 6 and ally.max_hp() == 18
				and same.power() == 4 and same.max_hp() == 16 and host.power() == 6,
				"Fulcrum grants the trait to its host and buffs only other friendly Rebels")
		"LAW_111":
			suite.check(host.has_trait("underworld"), "Leia's Disguise grants Underworld to the attached unit")
			if qualified:
				var options: Array = m.pending.get("options", [])
				suite.check(ally.uid in options and same.uid not in options and m.submit_choice([ally.uid])
					and ally.shield_count() == 1, "Leia's Disguise gives a Shield to a friendly unit with Leia as the host")
			else:
				suite.check(m.pending.is_empty() and ally.shield_count() == 0, "A different host cannot grant the Shield")
		"LAW_201":
			host.exhausted = not qualified
			m.defeat(host)
			m.pump()
			suite.check(same.damage == 2 * int(qualified) and enemy_ground.damage == 2 * int(qualified)
				and enemy_other.damage == 0 and ally.damage == 0,
				"Thermal Detonator damages enemy ground units only if the defeated host was ready")
		"LAW_187":
			suite.check(m.pending.get("min") == 0 and m.pending.get("max") == 3
				and enemy_other.uid not in m.pending.get("options", [])
				and not m.submit_choice([same.uid, same.uid]) and m.submit_choice([ally.uid, same.uid, enemy_ground.uid])
				and ally.damage == 1 and same.damage == 1 and enemy_ground.damage == 1 and enemy_other.damage == 0,
				"Staccato Lightning deals one to each of up to three distinct ground units")
		"LOF_171":
			m.attach_token(same, "shield")
			suite.check(m.pending.get("min") == 0 and enemy_other.uid not in m.pending.get("options", [])
				and m.submit_choice([same.uid] if qualified else []), "Heavy Blaster Cannon targets one ground unit optionally")
			suite.check(same.damage == 2 * int(qualified) and same.shield_count() == int(not qualified),
				"Heavy Blaster Cannon deals three separate packets to the same unit")
		"LOF_139":
			var hand: Array = m.players[0].hand.duplicate()
			var added: CardInst = suite.put_in_hand(m, "SOR_095")
			hand.append(added)
			suite.check(m.do_action(attack) and m.pending.get("player") == 0
				and m.pending.get("options") == hand.map(func(c): return c.uid)
				and m.submit_choice([added.uid]) and added.zone == "discard"
				and hand.slice(0, hand.size() - 1).all(func(c): return c.zone == "hand"),
				"The upgrade makes the attacker discard exactly one chosen card from its hand")
		"SEC_264":
			var resources: int = m.players[0].ready_resources()
			var base: CardInst = m.players[0].base
			suite.check(m.do_action(attack) and m.pending.get("kind") == "yesno"
				and m.submit_choice([int(qualified)]), "The upgrade offers an optional two-resource payment")
			if qualified:
				suite.check(m.pending.get("options", []).size() == 2 and m.submit_choice([base.uid]),
					"The upgrade can deal its damage to either base")
			suite.check(base.damage == 2 * int(qualified) and opposing_base.damage == boosted
				and m.players[0].ready_resources() == resources - 2 * int(qualified), "The attack spends two only if it deals the additional damage")
		"LAW_225":
			var top: CardInst = m.players[0].deck[0]
			var second: CardInst = m.players[0].deck[1]
			top.data = top.data.merged({"cost": 3 if qualified else 2}, true)
			suite.check(m.do_action(attack) and top.zone == "discard" and second.zone == "deck"
				and m.players[0].credits == int(qualified), "The upgrade discards only the top card and creates a Credit for an odd cost")
		"SOR_121":
			if qualified:
				attack["target"] = same.uid
			suite.check(m.do_action(attack), "The armed Vehicle can attack a unit or a base")
			if qualified:
				var options: Array = m.pending.get("options", [])
				suite.check(ally_vehicle.uid in options and enemy_other.uid not in options and m.pending.get("min") == 0
					and m.submit_choice([ally_vehicle.uid]), "The Hardpoint Heavy Blaster can target a unit in the defender's arena")
			suite.check(ally_vehicle.damage == 2 * int(qualified) and enemy_other.damage == 0
				and opposing_base.damage == (0 if qualified else boosted), "A base attack does not trigger the blaster's extra damage")
		"TWI_121":
			var recruit: CardInst = suite.put_in_hand(m, "SOR_095")
			recruit.data = recruit.data.merged({"cost": 4}, true)
			var other_recruit: CardInst = suite.put_in_hand(m, "SOR_095")
			other_recruit.data = other_recruit.data.merged({"cost": 4}, true)
			suite.check(m.do_action(attack) and m.play_cost(0, recruit) == 4 - 2 * int(qualified),
				"The Jedi's lightsaber discounts the next unit only when the host is a Jedi")
			m.active = 0
			var available: int = m.players[0].ready_resources()
			suite.check(m.do_action({"a": "play", "uid": recruit.uid}) and m.play_cost(0, other_recruit) == 4
				and m.players[0].ready_resources() == available - 4 + 2 * int(qualified),
				"The lightsaber discounts exactly one legal play")
		"SHD_223":
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(qualified)]),
				"Snapshot Reflexes lets its controller choose whether to attack")
			if qualified:
				suite.check(m.pending.get("kind") == "attack_target" and m.submit_choice([opposing_base.uid]),
					"Snapshot Reflexes attacks with the attached unit")
			suite.check(opposing_base.damage == boosted * int(qualified) and host.exhausted == qualified,
				"Only accepting Snapshot Reflexes attacks and exhausts the host")
	suite.check(m.pending.is_empty() and m.frames.is_empty(), "%s resolves all of its printed effects" % id)
	if upgrade.attached_to:
		m.defeat(upgrade)
		m.pump()
		suite.check(upgrade.zone == "discard" and host.max_hp() == hp and not host.has_kw("grit"),
			"%s removes attached abilities and stats when defeated" % id)
		match id:
			"LAW_150":
				suite.check(not host.has_trait("rebel") and ally.power() == 4 and ally.max_hp() == 16,
					"Defeating Fulcrum removes its trait and bonus")
			"LAW_111":
				suite.check(not host.has_trait("underworld"), "Defeating Leia's Disguise removes the granted trait")
			"SHD_193":
				m.exhaust(host, false)
				suite.check(not host.exhausted and host.can_ready(), "A host can ready after Frozen in Carbonite leaves")


static func _verify_printed_override(suite) -> void:
	var m: Match = suite.funded_match()
	var upgrade: CardInst = suite.put_in_hand(m, "LOF_056")
	var host := _unit(m, 0, "ground")
	_unit(m, 1, "ground", ["force"])
	m.attach_token(host, "experience")
	suite.check(m.play_cost(0, upgrade) == upgrade.cost(), "Only a friendly Force unit discounts Size Matters Not")
	_unit(m, 0, "ground", ["force"])
	var before: int = m.players[0].ready_resources()
	suite.check(m.play_cost(0, upgrade) == upgrade.cost() - 1 and m.do_action({"a": "play", "uid": upgrade.uid})
		and m.submit_choice([host.uid]) and m.players[0].ready_resources() == before - upgrade.cost() + 1,
		"Size Matters Not applies its printed discount on a real play")
	suite.check(host.printed_power() == 5 and host.printed_hp() == 5 and host.power() == 6 and host.max_hp() == 6,
		"Size Matters Not sets the printed stats to five without replacing an Experience modifier")
	m.defeat(upgrade)
	m.pump()
	suite.check(host.printed_power() == 4 and host.printed_hp() == 16 and host.power() == 5 and host.max_hp() == 17,
		"Removing Size Matters Not restores the original printed stats")
