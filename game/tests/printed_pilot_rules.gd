extends RefCounted

# Pilot costs and modifiers are taken from the printed upgrade faces.
const FACES := {
	"JTL_034": [3, 2, 3], "JTL_036": [3, 3, 3], "JTL_045": [2, 2, 3],
	"JTL_046": [2, 2, 2], "JTL_048": [2, 1, 3], "JTL_057": [2, 1, 3],
	"JTL_058": [2, 1, 2], "JTL_066": [1, 1, 2], "JTL_084": [1, 1, 1],
	"JTL_086": [1, 1, 1], "JTL_108": [2, 2, 2], "JTL_109": [2, 2, 2],
	"JTL_141": [2, 0, 3], "JTL_145": [1, 1, 2], "JTL_150": [1, 2, 1],
	"JTL_159": [2, 3, 1], "JTL_196": [1, 2, 1], "JTL_197": [2, 2, 2],
	"JTL_211": [1, 1, 1], "JTL_215": [2, 1, 2], "JTL_236": [1, 1, 2],
	"JTL_246": [2, 1, 3], "JTL_255": [1, 1, 1],
	"JTL_035": [2, 2, 2], "JTL_093": [1, 1, 2], "JTL_103": [3, 3, 3],
	"JTL_142": [3, 3, 3], "JTL_148": [2, 2, 2], "JTL_187": [2, 2, 2],
	"JTL_189": [2, 2, 2], "JTL_203": [2, 2, 3], "JTL_210": [2, 3, 1],
}


static func run(suite, verify_keywords: Callable) -> void:
	for id in FACES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id)
			if id == "JTL_203":
				verify_keywords.call(suite, id, {"ambush": 1}), ids)


static func _verify(suite, id: String) -> void:
	var normal: Match = suite.funded_match()
	var unit: CardInst = suite.put_in_hand(normal, id)
	var ground: CardInst
	var enemy_ground: CardInst
	var space: CardInst
	if id == "JTL_210":
		ground = suite.add_unit(normal, 0, "SOR_095")
		enemy_ground = suite.add_unit(normal, 1, "SOR_095")
		space = suite.add_unit(normal, 1, "SOR_237")
	var ready: int = normal.players[0].ready_resources()
	suite.check(normal.do_action({"a": "play", "uid": unit.uid}) and unit.in_play()
		and unit.card_type() == "unit" and unit.exhausted
		and normal.players[0].ready_resources() == ready - unit.cost(),
		"%s plays normally as a unit and pays its normal cost" % id)
	if id == "JTL_210":
		suite.check(normal.pending.get("min") == 0 and normal.pending.get("max") == 2
			and space.uid not in normal.pending.get("options", [])
			and normal.submit_choice([ground.uid, enemy_ground.uid]) and ground.exhausted and enemy_ground.exhausted and not space.exhausted,
			"The Mandalorian exhausts up to two ground units when played as a unit")
	suite.check(normal.pending.is_empty(), "%s finishes entering play as a unit" % id)
	_verify_unit_face(suite, normal, unit, id)

	var traits := ["fighter", "transport", "speeder", "vehicle"] if id == "JTL_150" else ["fighter"]
	if id in ["JTL_189", "JTL_203"]:
		traits.append("transport")
	for host_trait in traits:
		for accept in ([true, false] if id in ["JTL_057", "JTL_086", "JTL_145", "JTL_197", "JTL_142", "JTL_148", "JTL_189", "JTL_203"] else [true]):
			_verify_pilot_face(suite, id, host_trait, accept)


static func _verify_unit_face(suite, m: Match, unit: CardInst, id: String) -> void:
	match id:
		"JTL_036", "JTL_189":
			suite.check(unit.shield_count() == 1, "%s enters with one Shield when played as a unit" % id)
		"JTL_141":
			_verify_damaged_enemy(suite, m, unit, unit.printed_power())
		"JTL_034", "JTL_045", "JTL_058", "JTL_211":
			_verify_keyword(suite, m, unit, id)
		"JTL_093":
			_verify_pilot_scaling(suite, m, unit)
		"JTL_103":
			_verify_protection(suite, m, unit)
		"JTL_187":
			_verify_bossk_attack(suite, m, unit)


static func _verify_pilot_face(suite, id: String, host_trait: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var host: CardInst = suite.add_unit(m, 0, "SOR_237")
	host.data = host.data.merged({"traits": ["vehicle", host_trait]}, true)
	if id == "JTL_203" and host_trait == "transport":
		host.data["name"] = "Millennium Falcon"
	var opposing_vehicle: CardInst = suite.add_unit(m, 1, "SOR_237")
	var fellow: CardInst = suite.add_unit(m, 0, "SOR_095")
	fellow.damage = 2
	fellow.data = fellow.data.merged({"hp": 8}, true)
	if id == "JTL_109":
		m.defeat(fellow)
		m.pump()
	if id == "JTL_145":
		fellow.data = fellow.data.merged({"traits": ["resistance"]}, true)
		fellow.exhausted = true
	if id == "JTL_057":
		host.damage = 3
	var cheap_upgrade: CardInst
	var expensive_upgrade: CardInst
	if id == "JTL_148":
		cheap_upgrade = m._new_inst("SOR_069", 0)
		cheap_upgrade.data = cheap_upgrade.data.merged({"cost": 2}, true)
		m.attach_upgrade(cheap_upgrade, fellow)
		expensive_upgrade = m._new_inst("SOR_069", 1)
		expensive_upgrade.data = expensive_upgrade.data.merged({"cost": 3}, true)
		m.attach_upgrade(expensive_upgrade, opposing_vehicle)
	var first: CardInst = m.players[0].deck[0]
	var second: CardInst = m.players[0].deck[1]
	if id == "JTL_215":
		first.data = first.data.merged({"cost": 3}, true)
		second.data = second.data.merged({"cost": 2}, true)
	var top_opposing: CardInst = m.players[1].deck[0]
	var power := host.power()
	var hp := host.max_hp()
	var ready: int = m.players[0].ready_resources()
	var face: Array = FACES[id]
	var pilot: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "pilot", "uid": pilot.uid})
		and m.pending.get("options", []) == [host.uid]
		and not m.submit_choice([opposing_vehicle.uid])
		and m.submit_choice([host.uid]), "%s only attaches to an eligible friendly Vehicle" % id)
	suite.check(pilot.is_pilot_upgrade() and pilot.attached_to == host
		and host.power() == power + face[1]
		and host.max_hp() == hp + face[2] + int(id == "JTL_150" and host_trait == "transport")
		and m.players[0].ready_resources() == ready - face[0], "%s applies printed Piloting cost and modifiers" % id)
	var deployed_power := host.power()
	var opposing_base: CardInst = m.players[1].base
	var own_base: CardInst = m.players[0].base
	var attack_base := {"a": "attack", "uid": host.uid, "target": opposing_base.uid}
	match id:
		"JTL_034", "JTL_045", "JTL_058", "JTL_211":
			_verify_keyword(suite, m, host, id)
		"JTL_035":
			m.active = 0
			var ground_enemy: CardInst = suite.add_unit(m, 1, "SOR_095")
			var before := [opposing_vehicle.power(), opposing_vehicle.max_hp()]
			suite.check(m.do_action(attack_base) and m.pending.get("options") == [opposing_vehicle.uid]
				and m.submit_choice([opposing_vehicle.uid]) and opposing_vehicle.power() == before[0] - 1
				and opposing_vehicle.max_hp() == before[1] - 1 and ground_enemy.damage == 0,
				"Tam weakens an enemy in her host's arena")
			m._expire("phase")
			suite.check(opposing_vehicle.power() == before[0] and opposing_vehicle.max_hp() == before[1],
				"Tam's modifier lasts only through this phase")
		"JTL_036":
			suite.check(host.shield_count() == 1, "Iden grants a Shield when attached")
		"JTL_046":
			m.active = 0
			suite.check(m.do_action(attack_base) and host.upgrades.size() == 2
				and host.upgrades[1].name() == "Experience" and host.damage == 1
				and opposing_base.damage == deployed_power + 1, "Paige grants Experience and damages her host before combat")
		"JTL_048":
			m.active = 0
			suite.check(m.do_action(attack_base) and top_opposing.zone == "discard" and first.zone == "hand",
				"Cassian mills the defender's deck and draws for a card costing at most three")
			var expensive: CardInst = m.players[1].deck[0]
			expensive.data = expensive.data.merged({"cost": 4}, true)
			second = m.players[0].deck[0]
			host.exhausted = false
			m.active = 0
			suite.check(m.do_action(attack_base) and expensive.zone == "discard" and second.zone == "deck",
				"Cassian mills without drawing for a card costing four")
		"JTL_057":
			suite.check(m.pending.get("kind") == "target"
				and m.submit_choice([host.uid] if accept else [])
				and host.damage == (1 if accept else 3) and fellow.damage == 2,
				"Astromech Pilot offers to heal exactly two from the selected unit")
		"JTL_066":
			m.active = 0
			host.damage = 2
			own_base.damage = 2
			suite.check(m.do_action(attack_base) and m.pending.get("options", []).size() == 2
				and own_base.uid not in m.pending.get("options", []) and m.submit_choice([host.uid])
				and m.submit_choice([fellow.uid]) and host.damage == 1 and fellow.damage == 1 and own_base.damage == 2,
				"Trace splits two points of healing between eligible units")
		"JTL_084":
			var tokens: Array = m.players[0].units.filter(func(c): return c.is_token)
			suite.check(tokens.size() == 1 and tokens[0].name() == "TIE Fighter" and tokens[0].exhausted,
				"Wingman Victor Two creates one exhausted TIE Fighter")
		"JTL_086":
			var options: Array = m.pending.get("options", [])
			suite.check(m.pending.get("min") == 0 and options.size() == 2 and host.uid not in options
				and fellow.uid in options and opposing_vehicle.uid in options
				and m.submit_choice([fellow.uid] if accept else [])
				and fellow.upgrades.size() == int(accept) and host.upgrades == [pilot]
				and (not accept or fellow.upgrades[0].name() == "Experience"),
				"Wingman Victor Three offers one Experience to the chosen unit")
		"JTL_093":
			_verify_pilot_scaling(suite, m, host)
		"JTL_103":
			_verify_protection(suite, m, host)
		"JTL_109":
			suite.check(not host.has_kw("sentinel"), "Jarek requires a ground unit as well as a space unit")
			var ground: CardInst = suite.add_unit(m, 0, "SOR_095")
			suite.check(host.has_kw("sentinel"), "Jarek grants Sentinel when both arenas have a friendly unit")
			m.defeat(ground)
			m.pump()
			suite.check(not host.has_kw("sentinel"), "Jarek stops granting Sentinel when the ground arena empties")
		"JTL_141":
			_verify_damaged_enemy(suite, m, host, deployed_power)
		"JTL_142":
			m.active = 0
			var victim: CardInst = suite.add_unit(m, 1, "SOR_095")
			victim.damage = victim.max_hp() - (1 if accept else 2)
			suite.check(m.do_action(attack_base) and m.pending.get("min") == 0 and m.submit_choice([victim.uid]),
				"Vader offers one damage to a selected unit on attack")
			if accept:
				suite.check(victim.zone == "discard" and opposing_base.uid in m.pending.get("options", [])
					and m.pending.get("min") == 0 and m.submit_choice([opposing_base.uid]),
					"Vader offers the second damage to a unit or base only after defeating the first target")
			suite.check(opposing_base.damage == deployed_power + int(accept)
				and (accept or victim.in_play() and victim.remaining_hp() == 1), "Vader's damage matches the chosen first target's survival")
		"JTL_145":
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(accept)]), "BB-8 offers its two-resource payment")
			if accept:
				suite.check(m.pending.get("options") == [fellow.uid] and m.submit_choice([fellow.uid]),
					"BB-8 lets its controller choose a Resistance unit")
			suite.check(fellow.exhausted != accept and m.players[0].ready_resources() == ready - face[0] - 2 * int(accept),
				"BB-8 readies the selected Resistance unit only after the additional payment")
		"JTL_150":
			suite.check(host.has_kw("overwhelm") == (host_trait == "fighter") and host.has_kw("grit") == (host_trait == "speeder"),
				"Biggs grants each keyword only to the printed Vehicle trait")
		"JTL_148":
			var options: Array = m.pending.get("options", [])
			suite.check(options.size() == 2 and cheap_upgrade.uid in options and pilot.uid in options
				and expensive_upgrade.uid not in options and m.pending.get("min") == 0
				and m.submit_choice([cheap_upgrade.uid] if accept else []) and expensive_upgrade.zone == "upgrade"
				and cheap_upgrade.zone == ("discard" if accept else "upgrade"),
				"Frisk may destroy only an upgrade costing two or less")
		"JTL_187":
			_verify_bossk_attack(suite, m, host)
		"JTL_189":
			if host_trait == "transport":
				suite.check(m.pending.get("options") == [1, 2] and m.submit_choice([2] if accept else []),
					"Boba can opt for two damage aboard a Transport")
			if host_trait != "transport" or accept:
				suite.check(m.pending.get("min") == 0 and m.submit_choice([opposing_vehicle.uid] if accept else []),
					"Boba's Piloting damage is optional")
			suite.check(opposing_vehicle.damage == (2 if accept and host_trait == "transport" else int(accept))
				and host.shield_count() == 0, "Boba's Pilot face damages the target and does not grant a Shield")
		"JTL_197":
			m.active = 0
			suite.check(m.do_action(attack_base) and pilot.zone == "upgrade" and opposing_base.damage == deployed_power
				and m.pending.get("kind") == "yesno" and m.submit_choice([int(accept)])
				and pilot.zone == ("hand" if accept else "upgrade"),
				"Anakin offers to return to hand after his host survives its attack")
		"JTL_203":
			if accept:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]),
					"Han offers an immediate attack as a Pilot")
				opposing_vehicle.data = opposing_vehicle.data.merged({"power": host.max_hp(), "hp": 1}, true)
				suite.check(m.pending.get("options", []).has(opposing_vehicle.uid) and m.submit_choice([opposing_vehicle.uid])
					and opposing_vehicle.zone == "discard" and host.in_play() == (host_trait == "transport"),
					"Han strikes before retaliation only when piloting the Millennium Falcon")
			else:
				suite.check(m.submit_choice([0]) and host.in_play() and not host.exhausted and opposing_vehicle.damage == 0,
					"Han can decline to attack")
		"JTL_210":
			suite.check(m.pending.get("options") == [opposing_vehicle.uid] and m.submit_choice([opposing_vehicle.uid])
				and opposing_vehicle.exhausted and not fellow.exhausted,
				"The Mandalorian exhausts an enemy in the piloted unit's arena")
		"JTL_215":
			suite.check(first.zone == "hand" and second.zone == "discard"
				and first not in m.players[0].deck and second not in m.players[0].deck,
				"BoShek mills two and returns only cards with odd costs")
	suite.check(m.pending.is_empty() and m.frames.is_empty(), "%s resolves completely" % id)
	if pilot.is_pilot_upgrade():
		m.active = 0
		var second_pilot: CardInst = suite.put_in_hand(m, "JTL_108")
		suite.check(not m.do_action({"a": "pilot", "uid": second_pilot.uid, "target": host.uid}),
			"%s fills the host's ordinary Piloting slot" % id)
		m.defeat(pilot)
		m.pump()
		suite.check(pilot.card_type() == "unit" and pilot.zone == "discard" and pilot not in host.upgrades,
			"%s returns to unit form in discard and detaches from its host" % id)


static func _verify_damaged_enemy(suite, m: Match, recipient: CardInst, power: int) -> void:
	var enemy: CardInst = suite.add_unit(m, 1, "SOR_095")
	var friendly: CardInst = suite.add_unit(m, 0, "SOR_095")
	friendly.damage = 1
	suite.check(recipient.power() == power, "IG-88 gains no power from a damaged friendly unit")
	enemy.damage = 1
	suite.check(recipient.power() == power + 3, "IG-88 grants exactly three power with a damaged enemy unit")
	m.heal(enemy, 1)
	suite.check(recipient.power() == power, "IG-88 loses the power bonus when the enemy unit heals")


static func _verify_pilot_scaling(suite, m: Match, recipient: CardInst) -> void:
	var before := recipient.power()
	suite.add_unit(m, 1, "JTL_108")
	suite.check(recipient.power() == before, "Nien does not count an enemy Pilot")
	var ally: CardInst = suite.add_unit(m, 0, "JTL_108")
	var other_vehicle: CardInst = suite.add_unit(m, 0, "SOR_237")
	var pilot := m._new_inst("JTL_196", 0)
	m.attach_upgrade(pilot, other_vehicle)
	suite.check(recipient.power() == before + 2, "Nien counts each other friendly Pilot unit and upgrade")
	m.defeat(ally)
	m.pump()
	suite.check(recipient.power() == before + 1, "Nien loses one power as a qualifying Pilot leaves play")


static func _verify_bossk_attack(suite, m: Match, attacker: CardInst) -> void:
	var enemy: CardInst = suite.add_unit(m, 1, "SOR_095" if attacker.arena() == "ground" else "SOR_237")
	enemy.data = enemy.data.merged({"hp": 18, "power": 0}, true)
	m.active = 0
	attacker.exhausted = false
	var power := attacker.power()
	suite.check(m.do_action({"a": "attack", "uid": attacker.uid, "target": enemy.uid})
		and enemy.damage == power + 1 and enemy.exhausted,
		"Bossk exhausts the defending unit and deals one additional damage before combat")


static func _verify_protection(suite, m: Match, protected: CardInst) -> void:
	for id in ["SOR_078", "SOR_222"]:
		var fallback: CardInst = suite.add_unit(m, 0, "SOR_095")
		for resource in m.players[1].resources:
			resource.exhausted = false
		var effect := m._new_inst(id, 1)
		effect.zone = "hand"
		m.players[1].hand.append(effect)
		while m.players[1].ready_resources() < effect.cost():
			m.move_to_resources(1, m._new_inst("SOR_095", 1))
		m.active = 1
		suite.check(m.do_action({"a": "play", "uid": effect.uid}), "The opponent can play its removal effect")
		var target := protected.uid if protected.uid in m.pending.get("options", []) else fallback.uid
		suite.check(m.submit_choice([target]) and protected.in_play()
			and (target == protected.uid or fallback.zone in ["discard", "hand"]),
			"Chewbacca prevents enemy defeats and returns while his card is active")


static func _verify_keyword(suite, m: Match, actor: CardInst, id: String) -> void:
	var base: CardInst = m.players[1].base
	m.active = 0
	actor.exhausted = false
	match id:
		"JTL_034":
			var power := actor.power()
			actor.damage = 1
			suite.check(actor.power() == power + 1 and m.do_action({"a": "attack", "uid": actor.uid, "target": base.uid})
				and base.damage == power + 1, "Interceptor Ace grants one power per damage")
		"JTL_045":
			m.players[0].base.damage = 3
			suite.check(m.do_action({"a": "attack", "uid": actor.uid, "target": base.uid}) and m.players[0].base.damage == 2,
				"Hera heals one damage from her controller's base on attack")
		"JTL_058":
			var attacker: CardInst = suite.add_unit(m, 1, "SOR_095" if actor.arena() == "ground" else "SOR_237")
			m.active = 1
			var actions := m.legal_actions(1)
			suite.check({"a": "attack", "uid": attacker.uid, "target": actor.uid} in actions
				and {"a": "attack", "uid": attacker.uid, "target": m.players[0].base.uid} not in actions,
				"Academy Graduate protects the base with Sentinel")
		"JTL_211":
			var power := actor.power()
			suite.check(m.do_action({"a": "attack", "uid": actor.uid, "target": base.uid}) and base.damage == power + 1
				and actor.power() == power, "Independent Smuggler grants one power only during the attack")
