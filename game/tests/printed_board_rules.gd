extends RefCounted

const READY := ["LAW_210", "LAW_223", "HMW_203", "HMW_208"]
const COSTS := ["LAW_110", "TWI_197", "TWI_254", "JTL_163", "JTL_204", "HMW_260"]
const RESTRICTIONS := ["LOF_044", "SEC_135", "JTL_059", "ASH_034", "LAW_149"]
const HEAL_LOCKS := {
	"SOR_160": ["play", "attack"], "LAW_197": ["attack"], "TWI_132": ["constant"], "HMW_159": ["play"],
}


static func run(suite, verify_keywords: Callable) -> void:
	for id in READY:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_ready(suite, id, verify_keywords), ids)
	for id in COSTS:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_cost(suite, id, verify_keywords), ids)
	for id in RESTRICTIONS:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_restrictions(suite, id, verify_keywords), ids)
	for id in HEAL_LOCKS:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			for trigger in HEAL_LOCKS[id]:
				_verify_heal_lock(suite, id, trigger)
			if id == "SOR_160":
				verify_keywords.call(suite, id, {"saboteur": 1}), ids)


static func _fixture_unit(suite, m: Match, p: int, arena := "ground") -> CardInst:
	var actor: CardInst = suite.add_unit(m, p, "SOR_095" if arena == "ground" else "SOR_237")
	actor.data = actor.data.merged({"traits": [], "hp": 12, "power": 3, "unique": false}, true)
	return actor


static func _verify_ready(suite, id: String, verify_keywords: Callable) -> void:
	for expected_ready in ([true, false] if id != "HMW_203" else [true]):
		var m: Match = suite.funded_match()
		match id:
			"LAW_210":
				var owner := 0 if expected_ready else 1
				var jabba := m._new_inst("SHD_006", owner)
				jabba.zone = "leader"
				m.players[owner].leader = jabba
			"LAW_223":
				_fixture_unit(suite, m, 1)
				var ally := _fixture_unit(suite, m, 0)
				ally.data["unique"] = not expected_ready
			"HMW_208":
				m.round_num = 1 if expected_ready else 2
		var unit: CardInst = suite.put_in_hand(m, id)
		suite.check(m.do_action({"a": "play", "uid": unit.uid}) and unit.in_play()
			and unit.exhausted != expected_ready, "%s enters in the ready state specified by its card" % id)
	if id == "LAW_210":
		var m: Match = suite.funded_match()
		var jabba: CardInst = suite.add_unit(m, 0, "SOR_181")
		var crumb: CardInst = suite.put_in_hand(m, id)
		suite.check(jabba.name() == "Jabba the Hutt" and m.do_action({"a": "play", "uid": crumb.uid})
			and not crumb.exhausted, "Salacious Crumb also enters ready with Jabba as a unit")
		verify_keywords.call(suite, id, {"raid": 2})
	elif id == "HMW_208":
		verify_keywords.call(suite, id, {"raid": 1})


static func _verify_cost(suite, id: String, verify_keywords: Callable) -> void:
	var m: Match = suite.funded_match()
	var unit: CardInst = suite.put_in_hand(m, id)
	var base_cost := unit.cost()
	var discount := 1
	match id:
		"LAW_110", "JTL_163":
			var wrong := _fixture_unit(suite, m, 0 if id == "JTL_163" else 1, "space")
			wrong.damage = 1
			var ground := _fixture_unit(suite, m, 0)
			suite.check(m.play_cost(0, unit) == base_cost, "%s ignores the wrong side or arena and undamaged units" % id)
			ground.damage = 1
			suite.check(m.play_cost(0, unit) == base_cost - 1, "%s reduces its price for one eligible damaged unit" % id)
			var other := _fixture_unit(suite, m, 1 if id == "JTL_163" else 0)
			other.damage = 2
			discount = 2
		"TWI_197", "JTL_204":
			var enemy_spaces := id == "JTL_204"
			var side := int(enemy_spaces)
			var arena := "space" if enemy_spaces else "ground"
			_fixture_unit(suite, m, 1 - side, arena)
			_fixture_unit(suite, m, side, arena)
			_fixture_unit(suite, m, side, arena)
			suite.check(m.play_cost(0, unit) == base_cost, "%s requires exactly the printed side and unit threshold" % id)
			_fixture_unit(suite, m, side, arena)
			discount = 3 if enemy_spaces else 1
		"TWI_254":
			var opponent := _fixture_unit(suite, m, 1)
			opponent.data["traits"] = ["trooper"]
			var friendly := _fixture_unit(suite, m, 0)
			suite.check(m.play_cost(0, unit) == base_cost, "An opponent's Trooper gives Volunteer Soldier no discount")
			friendly.data["traits"] = ["trooper"]
		"HMW_260":
			m.attach_upgrade(m._new_inst("HMW_081", 1), m.players[1].base)
			suite.check(m.play_cost(0, unit) == base_cost, "An opponent's upgraded base gives Amidala no discount")
			m.attach_upgrade(m._new_inst("HMW_081", 0), m.players[0].base)
			discount = 2
	var ready: int = m.players[0].ready_resources()
	suite.check(m.play_cost(0, unit) == maxi(0, base_cost - discount) and m.do_action({"a": "play", "uid": unit.uid})
		and unit.in_play() and m.players[0].ready_resources() == ready - maxi(0, base_cost - discount),
		"%s pays the printed conditional cost when played" % id)
	match id:
		"TWI_254": verify_keywords.call(suite, id, {"raid": 1})
		"JTL_163": verify_keywords.call(suite, id, {"overwhelm": 1})
		"JTL_204": verify_keywords.call(suite, id, {"ambush": 1})
		"HMW_260": verify_keywords.call(suite, id, {"restore": 2})


static func _verify_restrictions(suite, id: String, verify_keywords: Callable) -> void:
	var m: Match = suite.funded_match()
	var unit: CardInst = suite.add_unit(m, 0, id)
	var enemy := _fixture_unit(suite, m, 1, unit.arena())
	var base: CardInst = m.players[1].base
	var attack_base := {"a": "attack", "uid": unit.uid, "target": base.uid}
	var attack_unit := {"a": "attack", "uid": unit.uid, "target": enemy.uid}
	match id:
		"LOF_044", "JTL_059":
			suite.check(not unit.exhausted and attack_base not in m.legal_actions(0) and attack_unit not in m.legal_actions(0),
				"%s cannot attack even while ready" % id)
			if id == "LOF_044":
				verify_keywords.call(suite, id, {"sentinel": 1})
		"ASH_034":
			var sentinel := _fixture_unit(suite, m, 1, unit.arena())
			sentinel.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
			m.attach_token(enemy, "shield")
			suite.check(attack_base not in m.legal_actions(0) and attack_unit in m.legal_actions(0),
				"Wicket bypasses Sentinel and can attack a unit, while base attacks are forbidden")
			suite.check(m.do_action(attack_unit) and enemy.shield_count() == 0 and enemy.damage == unit.printed_power(),
				"Wicket removes the defender's Shield before applying combat damage")
		"SEC_135":
			m.active = 1
			var target := {"a": "attack", "uid": enemy.uid, "target": unit.uid}
			suite.check(target not in m.legal_actions(1), "The ready unit cannot be attacked")
			m.exhaust(unit)
			suite.check(target in m.legal_actions(1), "An exhausted copy can be attacked")
			m.exhaust(unit, false)
			suite.check(target not in m.legal_actions(1), "Readying the unit restores its protection")
		"LAW_149":
			_verify_rey(suite, m, unit)


static func _verify_rey(suite, m: Match, rey: CardInst) -> void:
	for id in ["SOR_224", "SOR_078"]:
		var fallback := _fixture_unit(suite, m, 0)
		for resource in m.players[1].resources:
			resource.exhausted = false
		while m.players[1].ready_resources() < 8:
			var reserve := m._new_inst("SOR_095", 1)
			m.move_to_resources(1, reserve)
		var event := m._new_inst(id, 1)
		event.zone = "hand"
		m.players[1].hand.append(event)
		m.active = 1
		suite.check(m.do_action({"a": "play", "uid": event.uid}), "The opponent can play a control or defeat effect")
		var target := rey.uid if rey.uid in m.pending.get("options", []) else fallback.uid
		suite.check(m.submit_choice([target]) and rey.in_play() and rey.controller == 0
			and (target == rey.uid or fallback.controller == 1 or fallback.zone == "discard"),
			"Rey remains under her controller and in play after an opposing effect")
	var friendly_vanquish: CardInst = suite.put_in_hand(m, "SOR_078")
	m.active = 0
	suite.check(m.do_action({"a": "play", "uid": friendly_vanquish.uid}) and m.submit_choice([rey.uid])
		and rey.zone == "discard", "Rey's defeat protection applies only to enemy card abilities")


static func _verify_heal_lock(suite, id: String, trigger: String) -> void:
	var m: Match = suite.funded_match()
	var own: CardInst = m.players[0].base
	var enemy: CardInst = m.players[1].base
	own.damage = 6
	enemy.damage = 6
	var unit: CardInst = suite.put_in_hand(m, id) if trigger == "play" else suite.add_unit(m, 0, id)
	match trigger:
		"play":
			suite.check(m.do_action({"a": "play", "uid": unit.uid}) and unit.in_play(),
				"%s can start its restriction when played" % id)
			if id == "HMW_159":
				suite.check(m.pending.get("options", []).size() == 2 and m.submit_choice([enemy.uid])
					and enemy.damage == 10 and own.damage == 6, "Grievous also deals four damage to the chosen base")
		"attack":
			suite.check(m.do_action({"a": "attack", "uid": unit.uid, "target": enemy.uid}),
				"%s starts its restriction with an attack" % id)
	var own_damage := own.damage
	var enemy_damage := enemy.damage
	var temporary := id in ["SOR_160", "LAW_197"]
	if temporary:
		m.defeat(unit)
		m.pump()
	_play_base_heal(suite, m, 0)
	_play_base_heal(suite, m, 1)
	suite.check(own.damage == own_damage and enemy.damage == enemy_damage, "%s prevents healing at either base" % id)
	var ally := _fixture_unit(suite, m, 0)
	ally.damage = 4
	var heal_unit: CardInst = suite.put_in_hand(m, "TWI_073")
	m.active = 0
	suite.check(m.do_action({"a": "play", "uid": heal_unit.uid}) and m.submit_choice([ally.uid]) and ally.damage == 1,
		"%s still permits healing on units" % id)
	if temporary:
		m._expire("phase")
	else:
		m.defeat(unit)
		m.pump()
	_play_base_heal(suite, m, 0)
	suite.check(own.damage == own_damage - 3, "%s stops preventing base healing at the printed endpoint" % id)


static func _play_base_heal(suite, m: Match, player: int) -> void:
	var healing := m._new_inst("SHD_252", player)
	healing.zone = "hand"
	m.players[player].hand.append(healing)
	m.active = player
	suite.check(m.do_action({"a": "play", "uid": healing.uid}) and m.pending.is_empty(),
		"A player can resolve the base-healing event")
