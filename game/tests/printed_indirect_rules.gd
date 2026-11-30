extends RefCounted

const CASES := {
	"JTL_116": [["played"], 3, true],
	"JTL_132": [["attack", "defeated"], 1, true],
	"JTL_143": [["played"], 4, false],
	"JTL_149": [["attack"], 3, false],
	"JTL_152": [["attack"], -1, false],
	"JTL_162": [["defeated"], 3, true],
	"JTL_183": [["defeated"], 2, true],
	"JTL_218": [["played"], 3, true],
	"JTL_222": [["played"], 3, true],
	"JTL_226": [["played"], 5, true],
	"JTL_234": [["event"], 5, true],
	"JTL_237": [["attack"], 3, false],
	"JTL_240": [["played", "attack"], 1, true],
	"JTL_139": [["pilot"], 2, true],
}


static func run(suite) -> void:
	for id in CASES:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_triggers(suite, id), ids)
	var modifier_ids: Array[String] = ["JTL_165", "JTL_171"]
	suite.run_card_case(func(): _verify_assignment_modifiers(suite), modifier_ids)


static func _verify_triggers(suite, id: String) -> void:
	var rule: Array = CASES[id]
	for timing in rule[0]:
		_verify(suite, id, timing, rule[1], rule[2], 1)
		if rule[2]:
			_verify(suite, id, timing, rule[1], true, 0)
		if id in ["JTL_152", "JTL_218"]:
			_verify(suite, id, timing, rule[1], rule[2], 1, false)
		if id == "JTL_139":
			_verify(suite, id, timing, 3, rule[2], 1)
		if id == "JTL_240":
			for form in ["unit", "leader", "upgrade", "opposing"]:
				_verify(suite, id, timing, 1 if form == "opposing" else 2, true, 1, true, form)


static func _verify(suite, id: String, timing: String, count: int, choose_recipient: bool,
		recipient: int, hit_base := true, boba_form := "") -> void:
	var m: Match = suite.funded_match()
	var friendly: CardInst = suite.add_unit(m, 0, "SOR_095")
	var enemy: CardInst = suite.add_unit(m, 1, "SOR_095")
	var unaffected: CardInst = suite.add_unit(m, 1, "SOR_095")
	for unit in [friendly, enemy, unaffected]:
		unit.data = unit.data.merged({"hp": 15, "power": 10}, true)
		m.attach_token(unit, "shield")
	if id == "JTL_116":
		suite.add_unit(m, 0, "SOR_237")
		suite.add_unit(m, 0, "SOR_237")
		suite.add_unit(m, 1, "SOR_237")
	if id == "JTL_240":
		_place_boba(suite, m, boba_form)
	var source: CardInst
	var pilot: CardInst
	if timing == "pilot":
		source = suite.add_unit(m, 0, "SOR_237")
		if count == 3:
			source.data = source.data.merged({"traits": ["vehicle", "underworld"]}, true)
		pilot = suite.put_in_hand(m, id)
		suite.check(m.do_action({"a": "pilot", "uid": pilot.uid, "target": source.uid})
			and pilot.is_pilot_upgrade() and pilot.attached_to == source,
			"Dengar attaches as a Pilot")
		m.active = 0
	else:
		source = suite.add_unit(m, 0, id) if timing in ["attack", "defeated"] else suite.put_in_hand(m, id)
	var victim := enemy if recipient == 1 else friendly
	var attack := timing in ["attack", "pilot"]
	var attacked_base: CardInst = m.players[1].base
	var recipient_base: CardInst = m.players[recipient].base
	var top_card: CardInst = m.players[0].deck[0]
	var combat := source.power(true) if attack else 0
	if count < 0:
		count = source.printed_power()
	if attack:
		suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": attacked_base.uid}), "%s triggers during its attack" % id)
	elif timing == "defeated":
		m.defeat(source)
		m.pump()
	else:
		suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s triggers when played" % id)
	if choose_recipient:
		suite.check(m.pending.get("kind") == "option" and m.pending.get("player") == 0
			and m.submit_choice([1 - recipient]), "%s chooses who receives the damage" % id)
	var unit_hits := 1 if hit_base and count > 1 else (0 if hit_base else count)
	var chooser := 0 if id == "JTL_143" else recipient
	_assign(suite, m, victim, recipient_base, count, unit_hits, chooser, id)
	suite.check(victim.damage == unit_hits and victim.shield_count() == 1 and unaffected.damage == 0
		and recipient_base.damage == count - unit_hits + (combat if recipient == 1 else 0)
		and (recipient == 1 or attacked_base.damage == combat)
		and m.pending.is_empty(), "%s deals exactly its printed indirect damage without spending Shields" % id)
	match id:
		"JTL_152":
			suite.check(top_card.zone == ("hand" if hit_base else "deck"), "Tactical Heavy Bomber draws only when indirect damage hits a base")
		"JTL_218":
			suite.check(source.exhausted != hit_base, "Guerilla Soldier readies only when indirect damage hits a base")
		"JTL_222":
			suite.check(victim.exhausted and not unaffected.exhausted, "Kimoglia Heavy Fighter exhausts only units damaged this way")
		"JTL_226":
			var opposing_leader: CardInst = m.players[1].leader
			m._put_in_play(opposing_leader, "ground", false)
			opposing_leader.deployed = true
			opposing_leader.damage = 1
			enemy.damage = 2
			unaffected.damage = 3
			friendly.damage = 2
			suite.check(enemy.power() == 8 and unaffected.power() == 7 and friendly.power() == 10
				and opposing_leader.power() == opposing_leader.printed_power(), "Radiant VII reduces enemy non-leader power per damage")
			m.defeat(source)
			m.pump()
			suite.check(enemy.power() == 10 and unaffected.power() == 10, "Radiant VII's power penalty ends when it leaves")


static func _place_boba(suite, m: Match, form: String) -> void:
	match form:
		"unit", "opposing":
			suite.add_unit(m, int(form == "opposing"), "JTL_189")
		"leader":
			var leader := m._new_inst("SOR_015", 0)
			leader.zone = "leader"
			m.players[0].leader = leader
		"upgrade":
			var vehicle: CardInst = suite.add_unit(m, 0, "SOR_237")
			var boba: CardInst = suite.put_in_hand(m, "JTL_189")
			suite.check(m.do_action({"a": "pilot", "uid": boba.uid, "target": vehicle.uid})
				and m.submit_choice([]) and boba.is_pilot_upgrade(), "Fett's Firespray fixture puts Boba in play as a Pilot")
			m.active = 0


static func _assign(suite, m: Match, unit: CardInst, base: CardInst, count: int,
		unit_hits: int, chooser: int, id: String) -> void:
	for i in count:
		var choice := unit if i < unit_hits else base
		var options: Array = m.pending.get("options", [])
		suite.check(m.pending.get("kind") == "damage_assignment" and m.pending.get("player") == chooser
			and choice.uid in options and m.players[1 - base.controller].base.uid not in options
			and m.submit_choice([choice.uid]), "%s lets the correct player allocate indirect damage within the recipient's board" % id)


static func _verify_assignment_modifiers(suite) -> void:
	var m: Match = suite.funded_match()
	var friendly: CardInst = suite.add_unit(m, 0, "JTL_165")
	var bomber: CardInst = suite.add_unit(m, 0, "JTL_149")
	var other: CardInst = suite.add_unit(m, 0, "JTL_237")
	var victim: CardInst = suite.add_unit(m, 1, "SOR_095")
	var upgrade: CardInst = suite.put_in_hand(m, "JTL_171")
	var enemy_base: CardInst = m.players[1].base
	suite.check(m.do_action({"a": "play", "uid": upgrade.uid})
		and m.submit_choice([bomber.uid]) and upgrade.attached_to == bomber,
		"Targeting Computer attaches to its selected unit")
	m.active = 0
	suite.check(m.do_action({"a": "attack", "uid": bomber.uid, "target": enemy_base.uid}), "Upgraded bomber can attack")
	_assign(suite, m, victim, enemy_base, 4, 0, 0, "JTL_165/JTL_171")
	var after_first := 4 + bomber.power()
	suite.check(enemy_base.damage == after_first, "Hunting Aggressor adds one indirect damage")
	m.defeat(friendly)
	m.pump()
	m.active = 0
	suite.check(m.do_action({"a": "attack", "uid": other.uid, "target": enemy_base.uid}), "Second bomber can attack")
	_assign(suite, m, victim, enemy_base, 3, 0, 1, "JTL_165/JTL_171")
	suite.check(enemy_base.damage == after_first + other.power() + 3,
		"Targeting Computer changes assignment only for its host, and Hunting Aggressor's bonus ends when defeated")
