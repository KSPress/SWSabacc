extends RefCounted

const TWO_MODES := ["SOR_107", "SOR_155", "SOR_203"]
const ONE_MODE := ["LOF_079", "SOR_189", "LAW_067", "TWI_102", "HMW_221", "HMW_232"]


static func run(suite) -> void:
	for id in TWO_MODES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			for first in 4:
				for second in 4:
					if first != second:
						_verify_two_modes(suite, id, first, second), ids)
	for id in ONE_MODE:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			for selected in [0, 1]:
				_verify_one_mode(suite, id, selected), ids)


static func _stage(suite, m: Match, owner: int, power: int, as_leader := false, unique := false) -> CardInst:
	var unit: CardInst = suite.add_unit(m, owner, "SOR_095")
	unit.data = unit.data.merged({"power": power, "hp": 15, "unique": unique}, true)
	if as_leader:
		unit.data["type"] = "leader"
		unit.data["leader_unit"] = {"power": power, "hp": 15, "abilities": [], "keywords": []}
		unit.deployed = true
	return unit


static func _verify_two_modes(suite, id: String, first: int, second: int) -> void:
	var m: Match = suite.funded_match()
	var ally := _stage(suite, m, 0, 2)
	var reserve := _stage(suite, m, 0, 5)
	var enemy := _stage(suite, m, 1, 3)
	var unique_enemy := _stage(suite, m, 1, 7, false, true)
	var leader := _stage(suite, m, 1, 4, true, true)
	ally.exhausted = id == "SOR_155"
	var upgrade_a := m._new_inst("SOR_069", 0)
	var upgrade_b := m._new_inst("SOR_069", 1)
	if id == "SOR_155":
		m.attach_upgrade(upgrade_a, reserve)
		m.attach_upgrade(upgrade_b, unique_enemy)
	var discard := m._new_inst("SOR_095", 0)
	discard.zone = "discard"
	m.players[0].discard.append(discard)
	var enemy_hand: Array = m.players[1].hand.duplicate()
	var deck_top: CardInst = m.players[0].deck[0]
	var resources: int = m.players[0].resources.size()
	var event: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": event.uid}) and m.pending.get("kind") == "option"
		and m.pending.get("min") == 1 and m.pending.get("options") == [0, 1, 2, 3],
		"%s offers all four printed modes" % id)
	suite.check(m.submit_choice([first]) and first not in m.pending.get("options", [])
		and m.pending.get("options", []).size() == 3 and not m.submit_choice([first])
		and m.submit_choice([second]), "%s accepts two distinct modes in the selected order" % id)
	var selected := [first, second]
	for option in selected:
		match id:
			"SOR_107":
				match option:
					0: suite.check(m.submit_choice([ally.uid]), "Command's Experience mode targets the chosen unit")
					1:
						suite.check(m.pending.get("options") == [ally.uid, reserve.uid] and m.submit_choice([ally.uid]),
							"Command selects the friendly unit that deals damage")
						suite.check(m.pending.get("options") == [enemy.uid] and m.submit_choice([enemy.uid]),
							"Command deals that power only to a non-unique enemy unit")
					3: suite.check(m.pending.get("options") == [discard.uid] and m.submit_choice([discard.uid]),
						"Command returns the chosen unit from its controller's discard pile")
			"SOR_155":
				match option:
					1:
						suite.check(m.pending.get("min") == 0 and m.pending.get("max") == 2
							and m.submit_choice([upgrade_a.uid, upgrade_b.uid]),
							"Aggression can defeat up to two upgrades on either side")
					2:
						suite.check(m.pending.get("options", []).size() == 2 and reserve.uid not in m.pending.get("options", [])
							and m.submit_choice([ally.uid]), "Aggression selects a unit with no more than three power")
					3: suite.check(m.submit_choice([enemy.uid]), "Aggression can choose the damaged unit")
			"SOR_203":
				match option:
					0:
						var targets: Array = m.pending.get("options", [])
						suite.check(enemy.uid in targets and leader.uid not in targets and unique_enemy.uid not in targets
							and m.submit_choice([enemy.uid]), "Cunning returns a non-leader whose power is four or less")
					1: suite.check(m.submit_choice([ally.uid]), "Cunning selects a unit for its attack bonus")
					2:
						suite.check(m.pending.get("min") == 0 and m.pending.get("max") == 2
							and m.submit_choice([ally.uid, reserve.uid]), "Cunning exhausts up to two chosen units")
	suite.check(m.pending.is_empty() and m.frames.is_empty(), "%s resolves both selected modes without leaving a prompt" % id)
	match id:
		"SOR_107":
			suite.check(ally.upgrades.size() == 2 * int(0 in selected) and ally.power() == 2 + 2 * int(0 in selected)
				and enemy.damage == (4 if first == 0 else 2 if 1 in selected else 0) * int(1 in selected)
				and unique_enemy.damage == 0, "Command stacks its modes in order and uses the acting unit's current power")
			suite.check(event.zone == ("resource" if 2 in selected else "discard") and (2 not in selected or event.exhausted)
				and m.players[0].resources.size() == resources + int(2 in selected)
				and discard.zone == ("hand" if 3 in selected else "discard"), "Command performs only the chosen zone changes")
		"SOR_155":
			suite.check(deck_top.zone == ("hand" if 0 in selected else "deck") and ally.exhausted == (2 not in selected)
				and enemy.damage == 4 * int(3 in selected) and upgrade_a.zone == ("discard" if 1 in selected else "upgrade")
				and upgrade_b.zone == upgrade_a.zone, "Aggression applies only the selected rewards")
		"SOR_203":
			suite.check(enemy.zone == ("hand" if 0 in selected else "ground") and ally.power() == 2 + 4 * int(1 in selected)
				and ally.exhausted == (2 in selected) and reserve.exhausted == (2 in selected)
				and enemy_hand.filter(func(c): return c.zone == "discard").size() == int(3 in selected),
				"Cunning applies only the selected bounce, buff, exhaustion and random discard modes")
			m._expire("phase")
			suite.check(ally.power() == 2, "Cunning's power bonus expires at phase end")


static func _verify_one_mode(suite, id: String, option: int) -> void:
	var m: Match = suite.funded_match()
	var ally := _stage(suite, m, 0, 2)
	var enemy := _stage(suite, m, 1, 3)
	var target: CardInst = enemy
	var source: CardInst = suite.put_in_hand(m, id)
	var base: CardInst = m.players[1].base
	var held: CardInst = m.players[1].hand[0]
	var enemy_top: CardInst = m.players[1].deck[0]
	var ready: int = m.players[0].ready_resources()
	if id == "LOF_079":
		ally.damage = 12
		target = ally if option == 0 else enemy
		m.players[0].force_token = true
	if id == "HMW_221":
		enemy.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
	suite.check(m.do_action({"a": "play", "uid": source.uid}) and m.pending.get("kind") == "option"
		and m.pending.get("options") == [0, 1] and m.submit_choice([option]), "%s offers its printed choices" % id)
	match id:
		"LOF_079":
			suite.check(m.players[0].force_token == (option == 0) and target.uid in m.pending.get("options", [])
				and (option == 1 or enemy.uid not in m.pending.get("options", [])) and m.submit_choice([target.uid])
				and target.zone == "discard" and (enemy if option == 0 else ally).in_play(),
				"Shatterpoint only waives its HP restriction when the Force is used")
		"SOR_189":
			if option == 0:
				suite.check(m.players[0].ready_resources() == ready - source.cost() + 1 and not enemy.exhausted,
					"Leia readies one resource when that mode is selected")
			else:
				suite.check(m.submit_choice([enemy.uid]) and enemy.exhausted
					and m.players[0].ready_resources() == ready - source.cost(), "Leia exhausts a unit without readying a resource")
		"LAW_067":
			suite.check(m.submit_choice([enemy.uid]) and enemy.power() == 3 + int(option == 0)
				and enemy.max_hp() == 15 + int(option == 0) and enemy.exhausted == (option == 1),
				"Jyn applies either Experience or exhaustion to the selected unit")
		"TWI_102":
			var tokens: Array = m.players[0].units.filter(func(c): return c.is_token)
			var expected_name := "Clone Trooper" if option == 0 else "Battle Droid"
			suite.check(tokens.size() == 2 + option and tokens.all(func(c): return c.exhausted and c.name() == expected_name),
				"Manufactured Soldiers makes exactly one selected squad")
		"HMW_221":
			target = ally if option == 0 else enemy
			suite.check(m.submit_choice([target.uid]) and ally.has_kw("sentinel") == (option == 0)
				and enemy.has_kw("sentinel") == (option == 0), "Teeka grants or removes Sentinel as chosen")
			m._expire("phase")
			suite.check(not ally.has_kw("sentinel"), "Teeka's Sentinel grant expires after the phase")
		"HMW_232":
			if option == 0:
				suite.check(m.submit_choice([ally.uid]) and m.submit_choice([base.uid]) and base.damage == 4 and ally.exhausted
					and ally.power() == 2 and held.zone == "hand", "Mon Cal Cruiser boosts the selected attack by two")
			else:
				suite.check(held.uid in m.pending.get("options", []) and m.pending.get("min") == 0
					and m.submit_choice([held.uid]) and held.zone == "discard" and enemy_top.zone == "hand"
					and not ally.exhausted and base.damage == 0, "Mon Cal Cruiser lets you discard a card and then replaces it")
	suite.check(m.pending.is_empty() and m.frames.is_empty(), "%s resolves the selection completely" % id)
