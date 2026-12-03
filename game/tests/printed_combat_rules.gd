extends RefCounted

const FIRST_STRIKE := ["SOR_198", "SHD_234", "JTL_185", "ASH_202"]
const SUPPORT := ["ASH_202", "ASH_241", "ASH_046", "ASH_033", "ASH_223", "ASH_036"]
const OTHER := ["LOF_049", "SOR_130", "JTL_238", "SOR_217"]
const SUPPORT_RULES := ["ASH_121", "ASH_050", "ASH_074", "ASH_095", "ASH_099", "ASH_154", "ASH_156", "ASH_189"]
const COMBAT_MODIFIERS := {
	"ASH_073": ["defence", 2, {"sentinel": 1}],
	"HMW_083": ["defence", 1, {"restore": 1}],
	"HMW_233": ["attack penalty", 3, {"hidden": 1}],
	"IBH_010": ["attack penalty", 2, {"raid": 2}],
	"IBH_042": ["attack penalty", 2, {"raid": 2}],
	"LAW_108": ["defender penalty", 1, {"sentinel": 1}],
	"SHD_042": ["defence", 2, {"sentinel": 1}],
}


static func run(suite, verify_keywords: Callable) -> void:
	for id in FIRST_STRIKE:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_first_strike(suite, id)
			if id == "SOR_198":
				verify_keywords.call(suite, id, {"ambush": 1}), ids)
	for id in SUPPORT:
		if id == "ASH_202":
			continue
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			for support in [false, true]:
				for favourable in [false, true]:
					_verify_support(suite, id, support, favourable), ids)
	for id in OTHER:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_combat(suite, id), ids)
	for id in SUPPORT_RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_support_rule(suite, id, false)
			_verify_support_rule(suite, id, true), ids)
	var suppress_ids: Array[String] = ["ASH_068"]
	suite.run_card_case(func(): _verify_suppression(suite), suppress_ids)
	for id in COMBAT_MODIFIERS:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_modifier(suite, id, false)
			_verify_modifier(suite, id, true)
			verify_keywords.call(suite, id, COMBAT_MODIFIERS[id][2]), ids)
	for id in ["ASH_059", "ASH_209", "ASH_222", "ASH_253"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			for borrowed in [false, true]:
				_verify_borrowed_choices(suite, id, borrowed, true)
				if id != "ASH_222":
					_verify_borrowed_choices(suite, id, borrowed, false), ids)


static func _fixture(suite, m: Match, owner: int, arena: String, power: int, hp: int) -> CardInst:
	var unit: CardInst = suite.add_unit(m, owner, "SOR_237" if arena == "space" else "SOR_095")
	unit.data = unit.data.merged({"power": power, "hp": hp, "keywords": [], "abilities": []}, true)
	return unit


static func _verify_modifier(suite, id: String, defending: bool) -> void:
	var m: Match = suite.funded_match()
	var card: CardInst = suite.add_unit(m, 0, id)
	var foe := _fixture(suite, m, 1, card.arena(), 4, 30)
	var rule: Array = COMBAT_MODIFIERS[id]
	m.phase_serial += 1
	m.active = int(defending)
	var attacker := foe if defending else card
	var target := card if defending else foe
	var retaliation: int = 4 - (rule[1] if (defending and rule[0] == "defender penalty")
		or (not defending and rule[0] == "attack penalty") else 0)
	var output: int = card.printed_power() + (rule[1] if defending and rule[0] == "defence" else 0)
	if not defending:
		output += int(rule[2].get("raid", 0))
	suite.check(m.do_action({"a": "attack", "uid": attacker.uid, "target": target.uid})
		and foe.damage == output and (card.damage == retaliation or (retaliation >= card.printed_hp() and card.zone == "discard"))
		and m.pending.is_empty(), "%s applies the printed combat modifier only in the appropriate role" % id)
	suite.check(foe.power() == 4 and card.power() == card.printed_power(), "The combat stat modifier does not carry beyond the attack")


static func _verify_borrowed_choices(suite, id: String, borrowed: bool, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, id) if borrowed else suite.add_unit(m, 0, id)
	var actor := _fixture(suite, m, 0, source.arena(), 3, 10) if borrowed else source
	var defender := _fixture(suite, m, 1, source.arena(), 0, 12)
	var enemy_base: CardInst = m.players[1].base
	var base: CardInst = m.players[0].base
	base.damage = 4
	var target := defender if id == "ASH_222" else enemy_base
	if id == "ASH_222":
		var guard := _fixture(suite, m, 1, source.arena(), 2, 12)
		guard.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
		m.attach_token(defender, "shield")
	if id in ["ASH_209", "ASH_253"] and enabled:
		m.attach_token(actor, "shield")
	if id == "ASH_209":
		defender.data = defender.data.merged({"power": 4}, true)
	var power := actor.power()
	if borrowed:
		suite.check(m.do_action({"a": "play", "uid": source.uid}) and m.pending.get("options") == [actor.uid]
			and m.pending.get("min") == 0 and m.submit_choice([actor.uid]) and m.submit_choice([target.uid]),
			"%s lends its printed effect to the chosen ally for its Support attack" % id)
	else:
		suite.check(m.do_action({"a": "attack", "uid": actor.uid, "target": target.uid}),
			"%s uses its printed effect as the attacker" % id)
	match id:
		"ASH_059":
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(enabled)])
				and actor.damage == int(enabled) and base.damage == (2 if enabled else 4),
				"Leia optionally deals one to the attacking unit to heal two from its base")
		"ASH_209":
			if enabled:
				suite.check(m.pending.get("min") == 0 and m.submit_choice([defender.uid]), "Upgraded Ezra offers the target for his power reduction")
			suite.check(defender.power() == (1 if enabled else 4) and defender.max_hp() == 12,
				"Ezra lowers the target by three power only if the attacking unit is upgraded")
			m._expire("phase")
			suite.check(defender.power() == 4, "Ezra's power penalty ends with the phase")
		"ASH_222":
			suite.check(defender.shield_count() == 0 and defender.damage == power and actor.has_kw("saboteur") == not borrowed,
				"Saboteur bypasses Sentinel and removes the targeted unit's Shield, then expires if borrowed")
		"ASH_253":
			if enabled:
				suite.check(m.pending.get("options") == [base.uid, enemy_base.uid] and m.submit_choice([base.uid]),
					"The upgraded Bomber can target either base with its bonus damage")
			suite.check(base.damage == 4 + 2 * int(enabled) and enemy_base.damage == power,
				"Yellow Aces Bomber adds two damage only if the attacking unit is upgraded")
	suite.check(m.pending.is_empty() and actor.exhausted and (not borrowed or source.exhausted),
		"%s resolves its printed attack and leaves the attacker exhausted" % id)


static func _verify_first_strike(suite, id: String) -> void:
	for defence in [false, true]:
		var m: Match = suite.funded_match()
		var card: CardInst = suite.add_unit(m, 0, id)
		var enemy := _fixture(suite, m, 1, card.arena(), card.max_hp(), 1)
		enemy.exhausted = not defence
		m.phase_serial += 1
		m.active = int(defence)
		var attacker := enemy if defence else card
		var defender := card if defence else enemy
		suite.check(m.do_action({"a": "attack", "uid": attacker.uid, "target": defender.uid})
			and enemy.zone == "discard" and card.in_play() == not defence and (defence or card.damage == 0),
			"%s applies first strike only when attacking" % id)
	if id == "JTL_185":
		for exhausted in [false, true]:
			var m: Match = suite.funded_match()
			var ship: CardInst = suite.add_unit(m, 0, id)
			var enemy := _fixture(suite, m, 1, ship.arena(), ship.max_hp(), 1)
			enemy.exhausted = exhausted
			if not exhausted:
				m.phase_serial += 1
			suite.check(m.do_action({"a": "attack", "uid": ship.uid, "target": enemy.uid})
				and ship.zone == "discard" and enemy.zone == "discard",
				"Hound's Tooth does not strike first against a ready or newly played defender")
	if id == "ASH_202":
		_verify_support(suite, id, true, true)


static func _verify_support(suite, id: String, with_support: bool, favourable: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, id) if with_support else suite.add_unit(m, 0, id)
	var arena := source.arena()
	var actor := _fixture(suite, m, 0, arena, 3, 6) if with_support else source
	var reserve := _fixture(suite, m, 0, arena, 2, 6)
	reserve.exhausted = true
	var enemy: CardInst
	var enemy_hp := actor.power() + 1
	var enemy_power := 0
	match id:
		"ASH_202":
			enemy_hp = 1
			enemy_power = actor.max_hp()
		"ASH_241":
			enemy_hp = actor.power() + 2
		"ASH_046":
			enemy_power = 2
			enemy_hp = actor.power() + (1 if favourable else 2)
		_:
			enemy_hp = actor.power() + 1 - int(favourable)
	enemy = _fixture(suite, m, 1, arena, enemy_power, enemy_hp)
	if id == "ASH_241" and favourable:
		enemy.damage = 2
	var power := actor.power()
	var open_damage := enemy.damage
	var base: CardInst = m.players[1].base
	if with_support:
		suite.check(m.do_action({"a": "play", "uid": source.uid}) and m.pending.get("options") == [actor.uid]
			and m.pending.get("min") == 0 and m.submit_choice([actor.uid]) and m.submit_choice([enemy.uid]),
			"%s passes its printed combat behavior to the chosen ready ally through Support" % id)
	else:
		suite.check(m.do_action({"a": "attack", "uid": actor.uid, "target": enemy.uid}),
			"%s uses its printed behavior during its own attack" % id)
	match id:
		"ASH_202":
			suite.check(enemy.zone == "discard" and actor.in_play() and actor.damage == 0,
				"Carson's supported attacker strikes first and avoids lethal retaliation")
		"ASH_241":
			suite.check(enemy.in_play() == not favourable and base.damage == (2 if favourable else 0)
				and (favourable or enemy.damage == open_damage + power) and actor.power() == power
				and actor.has_kw("overwhelm") == not with_support, "Marrok's Fiend Fighter grants damage-based power and Overwhelm for combat")
		"ASH_046":
			suite.check(enemy.in_play() == not favourable and actor.damage == 1 and enemy.max_hp() == enemy_hp,
				"Scion Shuttle reduces the defender's power and HP by one during the attack")
		"ASH_033":
			suite.check(actor.exhausted == not favourable, "Thrawn readies the attacker only after it defeats its defender")
		"ASH_223":
			suite.check(actor.shield_count() == int(favourable), "Halo shields the attacker only after it defeats its defender")
		"ASH_036":
			if favourable:
				suite.check(m.pending.get("min") == 0 and m.submit_choice([reserve.uid]),
					"Rukh offers the three tokens after the defender is defeated")
			suite.check(reserve.upgrades.size() == (3 if favourable else 0)
				and reserve.upgrades.all(func(c): return c.name() == "Advantage"), "Rukh grants the printed Advantage reward only after a kill")
	suite.check(m.pending.is_empty() and (not with_support or source.exhausted), "%s completes the attack and leaves the Support source exhausted" % id)


static func _verify_combat(suite, id: String) -> void:
	if id == "SOR_217":
		var m: Match = suite.funded_match()
		var ally := _fixture(suite, m, 0, "ground", 3, 3)
		var enemy := _fixture(suite, m, 1, "ground", 3, 4)
		var event: CardInst = suite.put_in_hand(m, id)
		suite.check(m.do_action({"a": "play", "uid": event.uid}) and m.submit_choice([ally.uid])
			and m.submit_choice([enemy.uid]) and ally.in_play() and enemy.zone == "discard"
			and ally.damage == 0 and ally.power() == 3, "Shoot First adds exactly one power and strikes before retaliation")
		return
	for enabled in [false, true]:
		var m: Match = suite.funded_match()
		var source: CardInst = suite.add_unit(m, 0, id)
		var base: CardInst = m.players[1].base
		var opponent := _fixture(suite, m, 1, source.arena(), 0, 12 if id != "SOR_130" else 4)
		var power := source.printed_power()
		match id:
			"LOF_049":
				m.active = int(enabled)
				var attacker := opponent if enabled else source
				var defender := source if enabled else opponent
				suite.check(m.do_action({"a": "attack", "uid": attacker.uid, "target": defender.uid})
					and opponent.damage == power + 2 * int(enabled) and source.power() == power,
					"Jedi Guardian gains two power only when defending")
			"SOR_130":
				opponent.damage = int(enabled)
				suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": opponent.uid})
					and opponent.in_play() == not enabled and base.damage == int(enabled)
					and source.power() == power and not source.has_kw("overwhelm"),
					"First Legion Snowtrooper gains two power and Overwhelm only against a damaged defender")
			"JTL_238":
				if enabled:
					opponent.damage = 1
					_fixture(suite, m, 1, "space", 0, 10).damage = 1
				_fixture(suite, m, 0, "ground", 0, 10).damage = 1
				suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": base.uid})
					and base.damage == power + 2 * int(enabled) and source.power() == power,
					"Sith Trooper counts damaged units controlled by the defender for this attack only")


static func _verify_support_rule(suite, id: String, support: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, id) if support else suite.add_unit(m, 0, id)
	var actor := _fixture(suite, m, 0, source.arena(), 3, 6) if support else source
	var power := actor.printed_power()
	var receiver := _fixture(suite, m, 0, source.arena(), 4, 8)
	receiver.exhausted = true
	var defence := _fixture(suite, m, 1, source.arena(), 0, 12)
	var enemy_base: CardInst = m.players[1].base
	var player_base: CardInst = m.players[0].base
	player_base.damage = 4
	var target := enemy_base
	var removed: Array[CardInst] = []
	match id:
		"ASH_121":
			target = defence
			defence.damage = defence.max_hp() - 1
		"ASH_050":
			target = defence
			defence.data = defence.data.merged({"power": actor.max_hp()}, true)
		"ASH_074":
			actor.damage = 1
		"ASH_156":
			target = defence
			for i in 2:
				removed.append(m._new_inst("SOR_069", 1))
				m.attach_upgrade(removed[-1], defence)
			m.attach_token(receiver, "shield")
		"ASH_189":
			m.players[0].resources[0].exhausted = true
	var ready: int = m.players[0].ready_resources()
	if support:
		suite.check(m.do_action({"a": "play", "uid": source.uid}) and m.pending.get("options") == [actor.uid]
			and m.submit_choice([actor.uid]) and m.submit_choice([target.uid]),
			"%s makes its attack rule available through Support" % id)
	else:
		suite.check(m.do_action({"a": "attack", "uid": actor.uid, "target": target.uid}),
			"%s uses its attack rule directly" % id)
	match id:
		"ASH_121":
			suite.check(defence.zone == "discard" and enemy_base.damage == power - 1,
				"Blurrg gives Overwhelm and only the excess goes to the base")
		"ASH_050":
			suite.check(actor.zone == "discard" and m.pending.get("min") == 0 and m.submit_choice([receiver.uid])
				and receiver.power() == 2 and receiver.max_hp() == 6, "The borrowed defeat trigger gives -2/-2 when the attacker dies")
		"ASH_074":
			suite.check(enemy_base.damage == power + 1 and actor.power() == power + int(not support),
				"Grit counts the attacker's damage and the borrowed keyword expires after combat")
		"ASH_095":
			suite.check(player_base.damage == 3 and enemy_base.damage == power and actor.kw("restore") == int(not support),
				"Restore heals one damage from the attacker's base and expires if borrowed")
		"ASH_099":
			suite.check(actor.kw("sentinel") == 1 and not receiver.has_kw("sentinel"),
				"The Gozanti grants Sentinel only to the acting unit")
			m._expire("phase")
			suite.check(not actor.has_kw("sentinel"), "The Gozanti grants Sentinel for this phase")
		"ASH_154":
			suite.check(enemy_base.damage == power + 1 and actor.power() == power and actor.kw("raid") == int(not support),
				"Raid adds one combat power and the borrowed keyword expires")
		"ASH_156":
			suite.check(removed.all(func(c): return c.zone == "discard") and defence.upgrades.is_empty()
				and receiver.shield_count() == 1 and defence.damage == power,
				"The attack defeats only the defending unit's upgrades")
		"ASH_189":
			suite.check(m.players[0].ready_resources() == ready - (source.cost() if support else 0) + 1,
				"The attack readies exactly one resource")
	suite.check(m.pending.is_empty() and (not support or source.exhausted), "%s resolves and leaves the Support card exhausted" % id)


static func _verify_suppression(suite) -> void:
	for id in ["ASH_121", "JTL_203"]:
		for hostile in [false, true]:
			var m: Match = suite.funded_match()
			var card: CardInst = suite.put_in_hand(m, id)
			var cat: CardInst = suite.add_unit(m, int(hostile), "ASH_068")
			var arena := card.arena()
			_fixture(suite, m, 0, arena, 3, 12)
			_fixture(suite, m, 1, arena, 0, 12)
			var keyword := "support" if id == "ASH_121" else "ambush"
			suite.check(m.do_action({"a": "play", "uid": card.uid})
				and card.has_kw(keyword) == not hostile and m.pending.is_empty() == hostile,
				"The Loth-Cat suppresses the mechanic only for enemy cards")
			if not hostile:
				suite.check(m.submit_choice([]), "The unaffected player may decline the mechanic")
			m.defeat(cat)
			m.pump()
			suite.check(card.has_kw(keyword), "The Loth-Cat's keyword suppression ends when it leaves play")
