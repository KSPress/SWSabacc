extends RefCounted

const Faces = preload("res://tests/printed_leader_faces.gd")
const RULES := ["JTL_001", "JTL_006", "JTL_008", "JTL_009", "JTL_011", "JTL_012", "JTL_013", "JTL_017", "JTL_018"]


static func run(suite) -> void:
	for id in RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_front(suite, id)
			_verify_pilot(suite, id)
			if id != "JTL_013":
				_verify_ground(suite, id), ids)


static func _actor(suite, m: Match, owner: int, space: bool, traits: Array = []) -> CardInst:
	var unit: CardInst = suite.add_unit(m, owner, "SOR_237" if space else "SOR_095")
	unit.data = unit.data.merged({"power": 3, "hp": 12, "traits": traits, "abilities": []}, true)
	return unit


static func _verify_front(suite, id: String) -> void:
	if id == "JTL_013":
		return
	var m: Match = suite.funded_match()
	var leader := Faces._leader(m, id)
	var ally := _actor(suite, m, 0, true, ["fighter", "vehicle"])
	var foe := _actor(suite, m, 1, true)
	var ground := _actor(suite, m, 1, false)
	var base: CardInst = m.players[1].base
	var top: CardInst = m.players[0].deck[0]
	var use := {"a": "ability", "uid": leader.uid, "idx": 0}
	match id:
		"JTL_001":
			suite.check(m.do_action(use) and leader.exhausted and m.pending.get("options") == [ally.uid]
				and m.submit_choice([ally.uid]) and ally.damage == 1 and m.pending.get("options") == [foe.uid]
				and m.submit_choice([foe.uid]) and foe.damage == 1 and ground.damage == 0,
				"Ventress exhausts to hit a friend and then an enemy in the same arena for one each")
		"JTL_006", "JTL_012":
			suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": base.uid}), "A friendly Vehicle Fighter attacks this phase")
			m.active = 0
			suite.check(m.do_action(use) and leader.exhausted, "%s uses the leader action after the qualifying attack" % id)
			if id == "JTL_006":
				_check_ties(suite, m, 1)
			else:
				suite.check(m.submit_choice([ground.uid]) and ground.damage == 1 and foe.damage == 0, "Luke deals one to the selected unit")
		"JTL_008":
			m.players[0].hand.clear()
			var pilot: CardInst = suite.put_in_hand(m, "JTL_246")
			suite.put_in_hand(m, "SOR_095")
			var ready: int = m.players[0].ready_resources()
			suite.check(m.do_action(use) and leader.exhausted and m.pending.get("options") == [pilot.uid]
				and m.submit_choice([pilot.uid]) and m.submit_choice([ally.uid]) and pilot.attached_to == ally
				and m.players[0].ready_resources() == ready - 1, "Wedge plays only a Pilot and reduces its two-resource Piloting cost by one")
		"JTL_009":
			suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": base.uid}) and m.pending.is_empty(),
				"Combat damage does not trigger leader Boba")
			m.active = 0
			var spell: CardInst = suite.put_in_hand(m, "LOF_041")
			suite.check(m.do_action({"a": "play", "uid": spell.uid}) and m.submit_choice([ground.uid])
				and m.pending.get("kind") == "yesno" and m.submit_choice([1]) and leader.exhausted, "Non-combat damage offers to exhaust Boba")
			suite.check(m.pending.get("kind") == "option" and m.pending.get("options") == [0, 1],
				"Boba can choose either player to receive the indirect damage")
			suite.check(m.submit_choice([0])
				and m.pending.get("player") == 1 and m.submit_choice([base.uid]) and base.damage == 4 and ground.damage == 2,
				"Boba grants exactly one indirect damage to the selected player, who assigns it")
		"JTL_011":
			m.players[0].hand.clear()
			var vehicle: CardInst = suite.put_in_hand(m, "SOR_237")
			suite.put_in_hand(m, "SOR_095")
			var ready: int = m.players[0].ready_resources()
			suite.check(m.do_action(use) and leader.exhausted and m.pending.get("options") == [vehicle.uid]
				and m.submit_choice([vehicle.uid]) and vehicle.in_play()
				and m.players[0].ready_resources() == ready - vehicle.cost(), "Vonreg plays a Vehicle for its normal cost")
			suite.check(vehicle.uid not in m.pending.get("options", []) and m.submit_choice([ground.uid])
				and ground.power() == 4 and ground.max_hp() == 12, "Vonreg gives another unit one power")
			m._expire("phase")
			suite.check(ground.power() == 3, "The granted power lasts the phase")
		"JTL_017":
			top.data = top.data.merged({"cost": 5}, true)
			ally.data["cost"] = 3
			suite.check(m.do_action(use) and leader.exhausted and top.zone == "deck"
				and m.events.any(func(event): return event.get("t") == "reveal_top" and event.get("uid") == top.uid),
				"Han reveals the top card without moving it")
			suite.check(m.submit_choice([ally.uid]) and m.submit_choice([base.uid]) and base.damage == 4
				and ally.power() == 3, "Different odd costs give exactly one power for the attack")
		"JTL_018":
			ally.data["keywords"] = [{"k": "sentinel"}]
			suite.check(m.do_action(use) and leader.exhausted and m.submit_choice([ally.uid])
				and not ally.has_kw("sentinel") and m.active == 0, "Kazuda blanks the chosen unit and keeps the next action")
			m._expire("round")
			suite.check(ally.has_kw("sentinel"), "The blank ends with the round")
	suite.check(m.pending.is_empty(), "%s completes every leader-side effect" % id)


static func _verify_pilot(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var leader := Faces._leader(m, id)
	var host := _actor(suite, m, 0, true, ["vehicle", "fighter"])
	var ally := _actor(suite, m, 0, true, ["vehicle"])
	var foe := _actor(suite, m, 1, true)
	var ground := _actor(suite, m, 1, false)
	var base: CardInst = m.players[1].base
	if id == "JTL_017":
		host.data["cost"] = 3
		ally.data["cost"] = 4
		var upgrade := m._new_inst("SOR_069", 0)
		upgrade.data = upgrade.data.merged({"cost": 3}, true)
		m.attach_upgrade(upgrade, ally)
		for resource in m.players[0].resources:
			resource.exhausted = true
	if id == "JTL_013":
		var ready: int = m.players[0].ready_resources()
		suite.check(m.do_action({"a": "deploy_pilot", "uid": leader.uid, "target": host.uid})
			and leader.attached_to == host and not host.is_leader_unit() and not leader.epic_used
			and m.players[0].ready_resources() == ready - 1, "Poe pays one to attach by flipping without deploying")
		m.active = 0
		var transfer := {"a": "ability", "uid": leader.uid, "idx": 0}
		suite.check(m.do_action(transfer) and m.pending.get("options") == [ally.uid] and m.submit_choice([ally.uid])
			and leader.attached_to == ally and host.upgrades.is_empty() and m.players[0].ready_resources() == ready - 2,
			"Poe can pay one to transfer to a friendly Vehicle without a Pilot")
		m.active = 0
		suite.check(transfer not in m.legal_actions(0), "The transfer is limited to one per round")
		return
	var power := host.power()
	var hp := host.max_hp()
	suite.check(m.do_action({"a": "deploy_pilot", "uid": leader.uid, "target": host.uid})
		and leader.attached_to == host and host.is_leader_unit() and leader.epic_used
		and host.power() == power + leader.printed_power() and host.max_hp() == hp + leader.printed_hp(),
		"%s deploys as an upgrade, adding the printed pilot stats and leader status" % id)
	m.active = 0
	var attack := {"a": "attack", "uid": host.uid, "target": base.uid}
	match id:
		"JTL_001":
			suite.check(host.has_kw("grit") and m.do_action(attack) and m.pending.get("min") == 0
				and m.submit_choice([host.uid]) and m.pending.get("options") == [foe.uid]
				and m.submit_choice([foe.uid]) and host.damage == 1 and foe.damage == 1 and ground.damage == 0
				and base.damage == power + leader.printed_power() + 1,
				"Pilot Ventress lends Grit and an optional same-arena exchange of one-point damage")
		"JTL_006":
			_check_ties(suite, m, 2)
		"JTL_008":
			var pilot: CardInst = suite.put_in_hand(m, "JTL_246")
			var later: CardInst = suite.put_in_hand(m, "JTL_246")
			var other := _actor(suite, m, 0, true, ["vehicle"])
			var ready: int = m.players[0].ready_resources()
			suite.check(m.do_action(attack), "Pilot Wedge's Vehicle can trigger the Piloting discount")
			m.active = 0
			suite.check(m.do_action({"a": "pilot", "uid": pilot.uid, "target": ally.uid}) and pilot.attached_to == ally
				and m.players[0].ready_resources() == ready - 1, "The next Piloting play costs one less")
			m.active = 0
			suite.check(m.do_action({"a": "pilot", "uid": later.uid, "target": other.uid}) and later.attached_to == other
				and m.players[0].ready_resources() == ready - 3, "The second Piloting play pays its full cost")
		"JTL_009":
			for pick in [ally.uid, foe.uid, foe.uid, ground.uid]:
				suite.check(m.pending.get("min") == 0 and base.uid not in m.pending.get("options", [])
					and m.submit_choice([pick]), "Pilot Boba distributes the points among units only")
			suite.check(ally.damage == 1 and foe.damage == 2 and ground.damage == 1 and base.damage == 0,
				"The four assigned points apply exactly as selected")
		"JTL_011":
			suite.check(m.do_action(attack) and m.pending.get("options") == [ally.uid, foe.uid]
				and m.pending.get("min") == 0 and m.submit_choice([foe.uid])
				and foe.power() == 4 and ground.power() == 3, "Pilot Vonreg grants +1 power only to another unit in the attacker's arena")
			m._expire("phase")
			suite.check(foe.power() == 3, "Pilot Vonreg's bonus expires")
		"JTL_012":
			suite.check(m.do_action(attack) and m.pending.get("min") == 0 and m.submit_choice([ground.uid]) and ground.damage == 3,
				"Pilot Luke lends three optional damage to his Fighter host")
			var unprotected := m._new_inst("SOR_069", 0)
			m.attach_upgrade(unprotected, host)
			var enemy_effect := m._new_inst("SOR_251", 1)
			enemy_effect.zone = "hand"
			m.players[1].hand.append(enemy_effect)
			m.move_to_resources(1, m._new_inst("SOR_095", 1))
			m.active = 1
			suite.check(m.do_action({"a": "play", "uid": enemy_effect.uid}) and m.pending.get("options") == [unprotected.uid]
				and m.submit_choice([unprotected.uid]) and unprotected.zone == "discard" and leader.attached_to == host,
				"An enemy upgrade-defeat effect can remove the unprotected attachment but cannot select Pilot Luke")
		"JTL_017":
			suite.check(m.players[0].ready_resources() == 2, "Pilot Han readies one for each odd-cost friendly unit and upgrade")
		"JTL_018":
			ally.data["keywords"] = [{"k": "sentinel"}]
			foe.data["keywords"] = [{"k": "raid", "v": 1}]
			suite.check(m.do_action(attack) and foe.uid not in m.pending.get("options", [])
				and m.submit_choice([ally.uid]) and not ally.has_kw("sentinel") and foe.has_kw("raid"),
				"Pilot Kazuda gives his host the action to blank selected friends on attack")
			m._expire("round")
			suite.check(ally.has_kw("sentinel"), "Pilot Kazuda's blank ends with the round")
	suite.check(m.pending.is_empty(), "%s completes its pilot effects" % id)


static func _verify_ground(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var leader := Faces._leader(m, id)
	Faces._deploy(suite, m, leader)
	if id == "JTL_001":
		leader.damage = 2
		suite.check(leader.has_kw("grit") and leader.power() == leader.printed_power() + 2, "Ground Ventress has Grit")
	elif id == "JTL_018":
		var ally := _actor(suite, m, 0, false)
		ally.data["keywords"] = [{"k": "sentinel"}]
		m.active = 0
		suite.check(m.do_action({"a": "attack", "uid": leader.uid, "target": m.players[1].base.uid})
			and m.submit_choice([ally.uid]) and not ally.has_kw("sentinel"), "Ground Kazuda can blank a friendly unit on attack")
	else:
		suite.check(leader.abilities().is_empty() and m.pending.is_empty(),
			"%s has no ability on the deployed ground face" % id)


static func _check_ties(suite, m: Match, count: int) -> void:
	var ships: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "TIE Fighter")
	suite.check(ships.size() == count and ships.all(func(unit): return unit.exhausted),
		"Vader creates exactly %d exhausted TIE Fighter token(s)" % count)
