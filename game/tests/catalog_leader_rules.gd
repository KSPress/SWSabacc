extends RefCounted

const LEADERS := ["SOR_005", "SOR_010", "SOR_014", "IBH_053", "LOF_002", "LOF_003", "LOF_005", "LOF_007", "TS26_006", "SHD_009"]


static func run(suite) -> void:
	for id in LEADERS:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify(suite, id), ids)


static func _verify(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var leader := m._new_inst(id, 0)
	leader.zone = "leader"
	m.players[0].leader = leader
	var action := {"a": "ability", "uid": leader.uid, "idx": 0}
	_verify_leader_side(suite, m, leader, action)
	var deploy := {"a": "deploy"}
	m.active = 0
	var exhausted := leader.exhausted
	suite.check(m.do_action(deploy) and leader.deployed and leader.in_play() and leader.exhausted == exhausted,
		"%s deploys without changing its ready state" % id)
	suite.check(leader.power() >= leader.printed_power() and leader.max_hp() == leader.printed_hp(),
		"%s uses its deployed statistics" % id)
	m.exhaust(leader, false)
	_verify_unit_side(suite, m, leader)
	m.defeat(leader)
	m.pump()
	m.active = 0
	suite.check(leader.zone == "leader" and not leader.deployed and leader.exhausted and deploy not in m.legal_actions(0),
		"%s returns exhausted to the leader zone after defeat and cannot redeploy" % id)


static func _verify_leader_side(suite, m: Match, leader: CardInst, action: Dictionary) -> void:
	var id := leader.id
	var enemy_base: CardInst = m.players[1].base
	var own_base: CardInst = m.players[0].base
	var target: CardInst = suite.add_unit(m, 1, "SOR_095")
	var ready: int = m.players[0].ready_resources()
	match id:
		"SOR_014":
			suite.check(m.do_action(action) and own_base.damage == 1 and enemy_base.damage == 1 and leader.exhausted,
				"Sabine's leader action damages each base by one")
		"IBH_053":
			suite.check(m.do_action(action) and m.submit_choice([enemy_base.uid]) and enemy_base.damage == 1
				and m.players[0].ready_resources() == ready - 1 and leader.exhausted,
				"Intro Battle Darth Vader pays one and exhausts to deal one damage to a base")
		"SOR_005", "SOR_010":
			var needed_aspect := "heroism" if id == "SOR_005" else "villainy"
			var candidate: CardInst = suite.put_in_hand(m, "SOR_095")
			candidate.data = candidate.data.merged({"aspects": [needed_aspect]}, true)
			var earlier: CardInst = suite.add_unit(m, 0, "SOR_095")
			earlier.data = earlier.data.merged({"aspects": [needed_aspect]}, true)
			suite.check(m.do_action({"a": "play", "uid": candidate.uid}), "The sample unit is played this phase")
			m.active = 0
			ready = m.players[0].ready_resources()
			suite.check(m.do_action(action) and leader.exhausted and m.players[0].ready_resources() == ready - 1,
				"%s pays one resource and exhausts for its leader action" % id)
			if id == "SOR_005":
				suite.check(m.pending.get("options") == [candidate.uid] and m.submit_choice([candidate.uid])
					and candidate.shield_count() == 1 and earlier.shield_count() == 0,
					"Luke shields a Heroism unit played this phase")
			else:
				suite.check(m.submit_choice([target.uid]) and m.submit_choice([enemy_base.uid])
					and target.damage == 1 and enemy_base.damage == 1,
					"Darth Vader deals one damage to a unit and a base after playing Villainy")
		"LOF_002", "LOF_003":
			var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
			m.players[0].force_token = true
			suite.check(m.do_action(action) and not m.players[0].force_token and leader.exhausted,
				"%s uses the Force and exhausts to resolve the leader action" % id)
			if id == "LOF_002":
				suite.check(m.submit_choice([target.uid]) and target.power() == 2 and target.max_hp() == 2,
					"Mother Talzin gives a unit -1/-1")
			else:
				suite.check(target.uid not in m.pending.get("options", []) and m.submit_choice([ally.uid])
					and ally.has_kw("sentinel"), "Ahsoka grants Sentinel to a friendly unit")
		"LOF_007":
			suite.check(m.do_action(action) and leader.exhausted and m.players[0].force_token,
				"Avar creates a Force token when she exhausts")
		"LOF_005":
			var attacker: CardInst = suite.add_unit(m, 0, "SOR_095")
			var other: CardInst = suite.add_unit(m, 0, "SOR_095")
			attacker.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
			suite.check(m.do_action({"a": "attack", "uid": attacker.uid, "target": enemy_base.uid}), "Morgan's unit attacks this phase")
			var recruit: CardInst = suite.put_in_hand(m, "SOR_095")
			recruit.data = recruit.data.merged({"keywords": [{"k": "sentinel"}]}, true)
			var wrong: CardInst = suite.put_in_hand(m, "SOR_095")
			m.active = 0
			suite.check(m.do_action(action) and m.pending.get("options") == [attacker.uid]
				and other.uid not in m.pending.get("options", []) and m.submit_choice([attacker.uid]),
				"Morgan targets a friendly unit that attacked this phase")
			suite.check(recruit.uid in m.pending.get("options", []) and wrong.uid not in m.pending.get("options", [])
				and m.submit_choice([recruit.uid]) and recruit.in_play() and m.players[0].ready_resources() == ready - recruit.cost() + 1,
				"Morgan plays a unit that shares the attacker's keyword at a one-resource discount")
		"TS26_006":
			var event: CardInst = suite.put_in_hand(m, "SOR_172")
			target.exhausted = true
			suite.check(m.do_action(action) and m.pending.get("options") == [target.uid] and m.submit_choice([target.uid])
				and leader.exhausted and not target.exhausted, "Rex exhausts and readies an exhausted enemy unit")
			suite.check(m.play_cost(0, event) == event.cost() - 1, "Rex discounts the next event by one")
			m.players[0].next_play_discounts.clear()
		"SHD_009":
			var found := _set_hunter_resource(suite, m)
			var resource: CardInst = found[0]
			var replacement: CardInst = found[1]
			suite.check(m.do_action(action) and m.submit_choice([resource.uid]) and resource.zone == "hand"
				and replacement.zone == "resource" and replacement.exhausted and m.players[0].ready_resources() == ready - 1,
				"Hunter pays one, reveals and retrieves the matching resource and replaces it")


static func _verify_unit_side(suite, m: Match, leader: CardInst) -> void:
	var id := leader.id
	var enemy_base: CardInst = m.players[1].base
	var own_base: CardInst = m.players[0].base
	var defender: CardInst = suite.add_unit(m, 1, "SOR_095")
	defender.data = defender.data.merged({"hp": 10}, true)
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var event: CardInst
	var hunter: Array = []
	if id == "TS26_006":
		defender.exhausted = true
		event = suite.put_in_hand(m, "SOR_172")
	if id == "SHD_009":
		hunter = _set_hunter_resource(suite, m)
		suite.check(leader.has_kw("overwhelm"), "Hunter has Overwhelm while deployed")
	if id == "LOF_007":
		suite.check(leader.has_kw("overwhelm") and leader.power() == leader.printed_power() + 4,
			"Avar gains four power and Overwhelm while the Force is with her")
		m.players[0].force_token = false
		suite.check(not leader.has_kw("overwhelm") and leader.power() == leader.printed_power(), "Avar loses her bonuses without the Force")
		return
	if id == "LOF_005":
		ally.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
		# Use a fresh keyword and a fresh card for the deployed attack.
		event = suite.put_in_hand(m, "SOR_095")
		event.data = event.data.merged({"keywords": [{"k": "sentinel"}]}, true)
	var old_base_damage := enemy_base.damage
	var old_own_damage := own_base.damage
	var attack_power := leader.power(true)
	m.active = 0
	suite.check(m.do_action({"a": "attack", "uid": leader.uid, "target": enemy_base.uid}), "%s can attack as a leader unit" % id)
	match id:
		"SOR_014":
			suite.check(enemy_base.damage == old_base_damage + attack_power + 1 and own_base.damage == old_own_damage,
				"Deployed Sabine's attack damages only the enemy base by one beyond combat")
		"IBH_053":
			suite.check(m.submit_choice([enemy_base.uid]) and enemy_base.damage == old_base_damage + attack_power + 2,
				"Intro Battle Darth Vader deals two extra damage to a chosen base on attack")
		"SOR_005":
			suite.check(leader.uid not in m.pending.get("options", []) and m.submit_choice([ally.uid]) and ally.shield_count() == 1,
				"Deployed Luke can shield another unit when attacking")
		"SOR_010":
			suite.check(m.submit_choice([defender.uid]) and defender.damage == 2, "Deployed Darth Vader can deal two damage to a unit on attack")
		"LOF_002":
			suite.check(m.submit_choice([defender.uid]) and defender.power() == 2 and defender.max_hp() == 9,
				"Deployed Mother Talzin can give a unit -1/-1 on attack")
		"LOF_003":
			suite.check(defender.uid not in m.pending.get("options", []) and m.submit_choice([ally.uid]) and ally.has_kw("sentinel"),
				"Deployed Ahsoka can give Sentinel to a friendly unit on attack")
		"LOF_005":
			var unmatched: CardInst = suite.put_in_hand(m, "SOR_095")
			suite.check(m.play_cost(0, event) == event.cost() - 1 and m.play_cost(0, unmatched) == unmatched.cost(),
				"Deployed Morgan discounts only a unit that shares a keyword with a friendly unit")
		"TS26_006":
			suite.check(m.submit_choice([defender.uid]) and not defender.exhausted and m.play_cost(0, event) == event.cost() - 2,
				"Deployed Rex can ready an enemy unit to discount the next event by two")
		"SHD_009":
			suite.check(m.submit_choice([hunter[0].uid]) and hunter[0].zone == "hand" and hunter[1].zone == "resource",
				"Deployed Hunter can retrieve and replace a matching resource on attack")


static func _set_hunter_resource(suite, m: Match) -> Array:
	var unit: CardInst = suite.add_unit(m, 0, "SOR_095")
	unit.data = unit.data.merged({"name": "Hunter Test Unit", "aspects": ["cunning"], "unique": false}, true)
	var resource := m._new_inst("SOR_095", 0)
	resource.data = resource.data.merged({"name": unit.name()}, true)
	m.move_to_resources(0, resource)
	var top := m._new_inst("SOR_095", 0)
	top.zone = "deck"
	m.players[0].deck.push_front(top)
	return [resource, top]
