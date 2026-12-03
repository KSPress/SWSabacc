extends RefCounted

const STAT_PATTERN := "^this unit gets ([+-]\\d+)/([+-]\\d+)$"
const KEYWORD_PATTERN := "^this unit gains (.+)$"
const ATTACHED_KEYWORD := "^attached unit gains (.+)$"
const KEYWORD := "^(ambush|grit|hidden|overwhelm|raid|restore|saboteur|sentinel|shielded)(?: (\\d+))?$"
const FORCE_ATTACK := "when a friendly force unit attacks: the force is with you"
const BASIC_ASPECT_EPIC := "epic action: play a card from your hand, ignoring 1 of its vigilance, command, aggression, or cunning aspect penalties"
const ASPECTS := ["vigilance", "command", "aggression", "cunning", "villainy", "heroism"]
const TRAITS := ["fighter", "force", "mandalorian", "official", "separatist", "trooper", "vehicle"]
const SPECIAL_BASES := [
	"LOF_019", "LOF_028", "SOR_022", "SOR_025", "SOR_028", "LAW_023",
	"TWI_019", "TWI_022", "TWI_028", "JTL_021", "TS26_009", "TS26_010", "TS26_011", "TS26_012",
]


static func run(suite) -> void:
	var reminders := RegEx.create_from_string("\\([^)]*\\)")
	var stats := RegEx.create_from_string(STAT_PATTERN)
	var keyword_clause := RegEx.create_from_string(KEYWORD_PATTERN)
	var attached := RegEx.create_from_string(ATTACHED_KEYWORD)
	var keyword := RegEx.create_from_string(KEYWORD)
	var while_pattern := RegEx.create_from_string("^while ([^.]+), ([^.]+)$")
	var coordinate := RegEx.create_from_string("^coordinate - (.+)$")
	for id in suite.lib.cards:
		var definition: Dictionary = suite.lib.cards[id]
		var kind: String = definition.get("type", "")
		var printed := reminders.sub(definition.get("text", "").to_lower(), "", true).strip_edges().trim_suffix(".").strip_edges()
		var ids: Array[String] = [String(id)]
		if kind == "base" and printed in [FORCE_ATTACK, BASIC_ASPECT_EPIC]:
			suite.run_card_case(func(): _verify_base(suite, id, printed), ids)
		if kind == "base" and id in SPECIAL_BASES:
			suite.run_card_case(func(): _verify_special_base(suite, id), ids)
		if kind == "upgrade" and definition.get("keywords", []).is_empty():
			var attached_rule := attached.search(printed)
			if attached_rule:
				var keywords := _parse_keywords(keyword, attached_rule.get_string(1))
				if not keywords.is_empty():
					suite.run_card_case(func(): _verify_upgrade(suite, id, keywords), ids)
		if kind == "unit" and not definition.has("pilot"):
			var coordinate_rule := coordinate.search(printed)
			if coordinate_rule:
				var printed_effect := coordinate_rule.get_string(1)
				var expected_keyword := _parse_keywords(keyword, printed_effect)
				var printed_stats := stats.search(printed_effect)
				if printed_stats:
					var expected_stats := {"power": int(printed_stats.get_string(1)), "hp": int(printed_stats.get_string(2))}
					suite.run_card_case(func(): _verify_passive(suite, id, {"kind": "unit_count", "owner": 0, "count": 3}, expected_stats), ids)
				elif not expected_keyword.is_empty():
					suite.run_card_case(func(): _verify_passive(suite, id, {"kind": "unit_count", "owner": 0, "count": 3}, expected_keyword), ids)
				elif id in ["TWI_147", "TWI_095", "TWI_192", "TWI_205"]:
					suite.run_card_case(func(): _verify_coordinate_trigger(suite, id), ids)
		if kind != "unit" or definition.has("pilot") or not definition.get("keywords", []).is_empty():
			continue
		var passive := while_pattern.search(printed)
		if not passive:
			continue
		var condition := _condition(passive.get_string(1))
		if condition.is_empty():
			continue
		var outcome := passive.get_string(2)
		for pronoun in ["it", "she", "he"]:
			if outcome.begins_with(pronoun + " "):
				outcome = "this unit" + outcome.trim_prefix(pronoun)
		var values := stats.search(outcome)
		var keyword_effect := keyword_clause.search(outcome)
		var expected := {}
		if values:
			expected = {"power": int(values.get_string(1)), "hp": int(values.get_string(2))}
		elif keyword_effect:
			expected = _parse_keywords(keyword, keyword_effect.get_string(1))
		elif outcome == "this unit costs 1 less to play":
			expected = {"cost": 1}
		if not expected.is_empty():
			suite.run_card_case(func(): _verify_passive(suite, id, condition, expected), ids)


static func _parse_keywords(pattern: RegEx, text: String) -> Dictionary:
	var result := {}
	for word in text.split(" and "):
		var match_result := pattern.search(word)
		if not match_result:
			return {}
		var value := match_result.get_string(2)
		result[match_result.get_string(1)] = 1 if value.is_empty() else int(value)
	return result


static func _condition(printed: String) -> Dictionary:
	if printed in ["the force is with you", "you have the initiative", "this unit is upgraded",
			"this unit is damaged", "this unit is undamaged", "this unit is ready",
			"an enemy unit is exhausted", "an enemy unit is damaged", "an enemy unit is upgraded"]:
		return {"kind": printed}
	var resources := RegEx.create_from_string("^you control (\\d+) or more resources$").search(printed)
	if resources:
		return {"kind": "resources", "count": int(resources.get_string(1))}
	var unit_count := RegEx.create_from_string("^(you control|an opponent controls) (\\d+) or more units$").search(printed)
	if unit_count:
		return {"kind": "unit_count", "count": int(unit_count.get_string(2)),
			"owner": 0 if unit_count.get_string(1) == "you control" else 1}
	var unit := RegEx.create_from_string("^(you control|an opponent controls) (another|a|an) ([a-z-]+) unit$").search(printed)
	if unit:
		var tag := unit.get_string(3)
		if tag in ASPECTS or tag in TRAITS or tag in ["token", "space", "ground", "exhausted", "non-unique"]:
			return {"kind": "unit", "owner": 0 if unit.get_string(1) == "you control" else 1, "tag": tag}
	return {}


static func _verify_passive(suite, id: String, condition: Dictionary, expected: Dictionary) -> void:
	for enabled in [false, true]:
		var m: Match = suite.funded_match()
		var card: CardInst = suite.put_in_hand(m, id) if expected.has("cost") else suite.add_unit(m, 0, id)
		_stage_condition(suite, m, card, condition, enabled)
		for stat in expected:
			var amount: int = expected[stat] if enabled else 0
			var actual: int
			var baseline := 0
			match stat:
				"power":
					actual = card.power()
					baseline = card.printed_power()
				"hp":
					actual = card.max_hp()
					baseline = card.printed_hp()
				"cost":
					actual = m.play_cost(0, card)
					baseline = card.cost()
					amount = -amount
				_:
					actual = card.kw(stat)
			suite.check(actual == baseline + amount, "%s applies its printed %s when its condition is %s" %
				[id, stat, "met" if enabled else "unmet"])


static func _stage_condition(suite, m: Match, card: CardInst, condition: Dictionary, enabled: bool) -> void:
	match condition["kind"]:
		"the force is with you":
			m.players[0].force_token = enabled
			m.players[1].force_token = not enabled
		"you have the initiative":
			m.initiative = 0 if enabled else 1
		"this unit is upgraded":
			if enabled:
				m.attach_token(card, "shield")
		"this unit is ready":
			card.exhausted = not enabled
		"this unit is damaged":
			card.damage = 1 if enabled else 0
		"this unit is undamaged":
			card.damage = 0 if enabled else 1
		"an enemy unit is exhausted", "an enemy unit is damaged", "an enemy unit is upgraded":
			var enemy: CardInst = suite.add_unit(m, 1, "SOR_095")
			var test_status: String = condition["kind"].get_slice(" is ", 1)
			var friendly: CardInst = suite.add_unit(m, 0, "SOR_095")
			_set_status(m, enemy, test_status, enabled)
			_set_status(m, friendly, test_status, true)
		"resources":
			var count: int = condition["count"]
			var ps: PlayerState = m.players[0]
			while ps.resources.size() > count - int(not enabled):
				var card_resource: CardInst = ps.resources.pop_back()
				card_resource.zone = "deck"
				ps.deck.push_back(card_resource)
			if enabled:
				ps.resources[-1].exhausted = true
		"unit_count":
			var owner: int = condition["owner"]
			var count: int = condition["count"] - int(not enabled) - int(owner == 0)
			for i in count:
				suite.add_unit(m, owner, "SOR_095")
		"unit":
			var tag: String = condition["tag"]
			var owner: int = condition["owner"]
			var qualifies: CardInst = suite.add_unit(m, owner if enabled else 1 - owner, "SOR_237" if tag == "space" else "SOR_095")
			if tag in ASPECTS:
				qualifies.data = qualifies.data.merged({"aspects": [tag]}, true)
			if tag in TRAITS:
				qualifies.data = qualifies.data.merged({"traits": [tag]}, true)
			qualifies.is_token = tag == "token"
			qualifies.exhausted = tag == "exhausted"


static func _set_status(m: Match, card: CardInst, status: String, enabled: bool) -> void:
	if status == "exhausted":
		card.exhausted = enabled
	elif status == "damaged":
		card.damage = 1 if enabled else 0
	elif enabled:
		m.attach_token(card, "shield")


static func _verify_coordinate_trigger(suite, id: String) -> void:
	for enabled in [false, true]:
		var m: Match = suite.funded_match()
		var sample: CardInst
		var enemy: CardInst = suite.add_unit(m, 1, "SOR_095")
		enemy.data = enemy.data.merged({"power": 4, "hp": 20}, true)
		suite.add_unit(m, 0, "SOR_095")
		if enabled:
			suite.add_unit(m, 0, "SOR_095")
		if id == "TWI_095":
			sample = suite.put_in_hand(m, id)
			suite.check(m.do_action({"a": "play", "uid": sample.uid}), "212th Attack Battalion enters play")
			var tokens: Array = m.players[0].units.filter(func(c): return c.is_token)
			suite.check(tokens.size() == int(enabled) and tokens.all(func(c): return c.name() == "Clone Trooper" and c.exhausted),
				"212th Attack Battalion creates its Clone Trooper only with Coordinate")
			continue
		sample = suite.add_unit(m, 0, id)
		var deck_card: CardInst = m.players[0].deck[0]
		var target: CardInst = enemy if id == "TWI_205" else m.players[1].base
		suite.check(m.do_action({"a": "attack", "uid": sample.uid, "target": target.uid}), "%s attacks with its Coordinate rule" % id)
		match id:
			"TWI_147":
				suite.check(deck_card.zone == ("hand" if enabled else "deck"), "%s draws a card only with Coordinate" % id)
			"TWI_192":
				if enabled:
					suite.check(m.pending.get("options") == [enemy.uid] and m.submit_choice([enemy.uid]), "%s can target the enemy with Coordinate" % id)
				suite.check(enemy.power() == (1 if enabled else 4), "%s applies its three-power reduction only with Coordinate" % id)
			"TWI_205":
				var combat_hits: Array = m.take_events().filter(func(event):
					return event["t"] == "damage" and event["uid"] == sample.uid and event["src"] == enemy.uid)
				suite.check(combat_hits.size() == 1 and combat_hits[0]["n"] == (2 if enabled else 4) and enemy.power() == 4,
					"%s reduces the defender's combat power only with Coordinate" % id)


static func _verify_upgrade(suite, id: String, keywords: Dictionary) -> void:
	var m: Match = suite.funded_match()
	var card: CardInst = suite.put_in_hand(m, id)
	var carrier: CardInst = suite.add_unit(m, 0, "SOR_095")
	suite.check(m.do_action({"a": "play", "uid": card.uid}) and m.submit_choice([carrier.uid]) and card.attached_to == carrier,
		"%s attaches to a unit from hand" % id)
	for keyword in keywords:
		suite.check(carrier.kw(keyword) == keywords[keyword], "%s grants its printed %s to its host" % [id, keyword])
	m.defeat(card)
	m.pump()
	for keyword in keywords:
		suite.check(not carrier.has_kw(keyword), "%s removes %s when it leaves play" % [id, keyword])


static func _verify_base(suite, id: String, rule: String) -> void:
	var m: Match = suite.funded_match()
	var base := m._new_inst(id, 0)
	base.zone = "base"
	m.players[0].base = base
	if rule == FORCE_ATTACK:
		for owner in [1, 0]:
			for has_force in [false, true]:
				var marine: CardInst = suite.add_unit(m, owner, "SOR_095")
				marine.data = marine.data.merged({"traits": ["force"] if has_force else ["trooper"]}, true)
				m.active = owner
				var opponent_base: CardInst = m.players[1 - owner].base
				suite.check(m.do_action({"a": "attack", "uid": marine.uid, "target": opponent_base.uid}), "%s begins the sample attack" % id)
				suite.check(m.players[0].force_token == (owner == 0 and has_force) and not m.players[1].force_token,
					"%s creates Force only for a friendly Force attack" % id)
		return
	m.rules.aspect_penalties = true
	var card: CardInst = suite.put_in_hand(m, "SOR_095")
	var available: Array = m.players[0].aspect_pool()
	var missing: Array = ASPECTS.slice(0, 4).filter(func(aspect): return aspect not in available)
	card.data = card.data.merged({"aspects": missing.slice(0, 2)}, true)
	var standard_cost := m.play_cost(0, card)
	var ready: int = m.players[0].ready_resources()
	var action := {"a": "ability", "uid": base.uid, "idx": 0}
	suite.check(standard_cost == card.cost() + 4 and m.do_action(action), "%s can use its Epic Action with two missing basic aspects" % id)
	suite.check(m.submit_choice([card.uid]) and card.in_play() and m.players[0].ready_resources() == ready - standard_cost + 2,
		"%s waives one basic aspect penalty" % id)
	m.active = 0
	suite.check(action not in m.legal_actions(0), "%s cannot use its Epic Action again" % id)


static func _verify_special_base(suite, id: String) -> void:
	if id == "JTL_021":
		var game := Match.new()
		var deck: Array = []
		deck.resize(20)
		deck.fill("SOR_095")
		game.setup(suite.lib, {"seed": 1, "rules": RuleSet.premier(), "players": [
			{"leader": "SEC_015", "base": id, "deck": deck},
			{"leader": "SOR_017", "base": "HMW_028", "deck": deck.duplicate()}]})
		suite.check(game.players[0].hand.size() == 5 and game.players[1].hand.size() == 6,
			"Colossus starts its controller with one fewer card")
		return
	var m: Match = suite.funded_match()
	var base := m._new_inst(id, 0)
	base.zone = "base"
	m.players[0].base = base
	var action := {"a": "ability", "uid": base.uid, "idx": 0}
	match id:
		"LOF_019":
			var unit: CardInst = suite.add_unit(m, 0, "SOR_095")
			unit.data = unit.data.merged({"hp": 4}, true)
			unit.damage = 1
			m._enter_regroup()
			m.pump()
			suite.check(not m.players[0].force_token, "Vergence Temple requires four remaining HP")
			_finish_regroup(suite, m)
			unit.damage = 0
			m._enter_regroup()
			m.pump()
			suite.check(m.players[0].force_token and not m.players[1].force_token,
				"Vergence Temple grants its controller the Force at regroup")
		"LOF_028":
			var payer: CardInst = suite.add_unit(m, 0, "SOR_095")
			suite.add_unit(m, 1, "SOR_095")
			suite.check(m.do_action(action) and m.pending.get("options") == [payer.uid], "Tomb of Eilram requires a friendly unit")
			suite.check(m.submit_choice([payer.uid]) and payer.exhausted and m.players[0].force_token,
				"Tomb of Eilram exhausts that unit to create its Force token")
		"SOR_022":
			var unit: CardInst = suite.put_in_hand(m, "SOR_095")
			unit.data = unit.data.merged({"cost": 6}, true)
			var too_costly: CardInst = suite.put_in_hand(m, "SOR_095")
			too_costly.data = too_costly.data.merged({"cost": 7}, true)
			var opponent: CardInst = suite.add_unit(m, 1, "SOR_095")
			suite.check(m.do_action(action) and unit.uid in m.pending.get("options", []) and too_costly.uid not in m.pending.get("options", []),
				"Energy Conversion Lab enforces the printed cost cap")
			suite.check(m.submit_choice([unit.uid]) and unit.in_play() and unit.has_kw("ambush")
				and m.pending.get("kind") == "target" and m.pending.get("min") == 0,
				"Energy Conversion Lab plays the chosen unit with Ambush")
			suite.check(m.submit_choice([opponent.uid]) and opponent.zone == "discard",
				"Energy Conversion Lab's recruited unit can resolve Ambush")
			m._expire("phase")
			suite.check(not unit.has_kw("ambush"), "Energy Conversion Lab grants Ambush for the phase")
		"SOR_025", "SOR_028":
			var target: CardInst = suite.add_unit(m, 1, "SOR_095")
			target.data = target.data.merged({"hp": 10, "power": 6}, true)
			target.damage = 1
			var undamaged: CardInst = suite.add_unit(m, 1, "SOR_095")
			var deployed := _sample_leader(m, 1)
			deployed.damage = 1
			suite.check(m.do_action(action) and target.uid in m.pending.get("options", []) and deployed.uid not in m.pending.get("options", [])
				and (undamaged.uid in m.pending.get("options", [])) == (id == "SOR_028"), "%s applies its printed target limits" % id)
			suite.check(m.submit_choice([target.uid]), "%s resolves on its chosen target" % id)
			if id == "SOR_025":
				suite.check(target.damage == 4, "Tarkintown deals three additional damage")
			else:
				suite.check(target.power() == 2 and target.max_hp() == 10, "Jedha City removes four power for the phase")
				m._expire("phase")
				suite.check(target.power() == 6, "Jedha City's effect expires")
		"LAW_023":
			var sacrifice: CardInst = suite.put_in_hand(m, "SOR_095")
			suite.put_in_hand(m, "SOR_172")
			var sarlacc := m._new_inst("LAW_163", 0)
			sarlacc.zone = "deck"
			m.players[0].deck.push_back(sarlacc)
			suite.check(m.do_action(action) and sacrifice.uid in m.pending.get("options", [])
				and m.pending["options"].all(func(uid): return m.card(uid).card_type() == "unit"), "Great Pit of Carkoon requires discarding a unit")
			suite.check(m.submit_choice([sacrifice.uid]) and sacrifice.zone == "discard" and m.pending.get("options") == [sarlacc.uid],
				"Great Pit of Carkoon finds the named Sarlacc")
			suite.check(m.submit_choice([sarlacc.uid]) and sarlacc.zone == "hand", "Great Pit of Carkoon draws the revealed card")
		"TWI_019", "TWI_028":
			var leader := _sample_leader(m, 0)
			var opposing_leader := _sample_leader(m, 1)
			var ordinary: CardInst = suite.add_unit(m, 0, "SOR_095")
			suite.check(leader.power() == leader.printed_power() + int(id == "TWI_028")
				and leader.max_hp() == leader.printed_hp() + int(id == "TWI_019"), "%s gives friendly leader units their printed bonus" % id)
			for unaffected in [opposing_leader, ordinary]:
				suite.check(unaffected.power() == unaffected.printed_power() and unaffected.max_hp() == unaffected.printed_hp(),
					"%s excludes opponents and ordinary units" % id)
		"TWI_022":
			suite.check(m.do_action({"a": "deploy"}), "Droid Manufactory can trigger from a friendly leader deployment")
			var droids: Array = m.players[0].units.filter(func(unit): return unit.is_token)
			suite.check(droids.size() == 2 and droids.all(func(unit): return unit.name() == "Battle Droid" and unit.exhausted)
				and m.players[1].units.is_empty(), "Droid Manufactory creates two exhausted Battle Droids for its controller")
		"TS26_009", "TS26_010", "TS26_011", "TS26_012":
			_verify_leader_count_base(suite, m, id, action)
	if id in ["SOR_022", "SOR_025", "SOR_028", "LAW_023", "TS26_009", "TS26_010", "TS26_011", "TS26_012"]:
		m.active = 0
		suite.check(m.pending.is_empty() and action not in m.legal_actions(0), "%s spends its Epic Action exactly once" % id)


static func _sample_leader(m: Match, owner: int) -> CardInst:
	var unit := m._new_inst("SOR_095", owner)
	unit.data = unit.data.merged({"type": "leader", "leader_unit": {"power": 4, "hp": 7, "abilities": [], "keywords": []}}, true)
	unit.deployed = true
	m._put_in_play(unit, "ground", false)
	return unit


static func _verify_leader_count_base(suite, m: Match, id: String, action: Dictionary) -> void:
	_sample_leader(m, 0)
	_sample_leader(m, 0)
	_sample_leader(m, 1)
	var target: CardInst = suite.add_unit(m, 1, "SOR_095")
	target.data = target.data.merged({"hp": 8}, true)
	var first: CardInst = suite.put_in_hand(m, "SOR_118")
	var second: CardInst = suite.put_in_hand(m, "SOR_095")
	var ready: int = m.players[0].ready_resources()
	var resources: int = m.players[0].resources.size()
	suite.check(m.do_action(action), "%s can use its leader-based Epic Action" % id)
	match id:
		"TS26_009":
			suite.check(m.submit_choice([target.uid]) and m.submit_choice([target.uid]) and target.upgrades.size() == 2
				and target.upgrades.all(func(upgrade): return upgrade.name() == "Experience"), "First Battle Memorial grants one Experience per friendly leader")
		"TS26_010":
			suite.check(m.submit_choice([first.uid]) and first.in_play() and m.players[0].ready_resources() == ready - first.cost() + 2,
				"Dooku's Palace discounts the chosen unit by one per friendly leader")
		"TS26_011":
			suite.check(m.submit_choice([target.uid]) and m.submit_choice([target.uid]) and target.damage == 4,
				"Executioner's Arena targets once per friendly leader and may hit the same unit twice")
		"TS26_012":
			suite.check(m.submit_choice([first.uid]) and m.submit_choice([second.uid]) and first.zone == "resource" and second.zone == "resource"
				and not first.exhausted and not second.exhausted, "Sundari Palace resources and readies one card per friendly leader")
			m._enter_regroup()
			m.pump()
			for i in 2:
				suite.check(m.submit_choice([m.players[0].resources[0].uid]), "Sundari Palace defeats each required resource at regroup")
			suite.check(m.players[0].resources.size() == resources, "Sundari Palace removes as many resources as it added")
			_finish_regroup(suite, m)


static func _finish_regroup(suite, m: Match) -> void:
	for i in 8:
		if m.pending.is_empty():
			break
		AiBot.choose(m)
	suite.check(m.pending.is_empty(), "Regroup finishes after its choices")
