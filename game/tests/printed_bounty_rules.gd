extends RefCounted

const RULES := {
	"SHD_027": ["unit", "draw", 1, {"grit": 1}],
	"SHD_068": ["upgrade", "shield", 1, {}],
	"SHD_095": ["unit", "draw", 1, {"restore": 1}],
	"SHD_116": ["unit", "resource", 1, {}],
	"SHD_125": ["upgrade", "resource", 1, {}],
	"SHD_134": ["unit", "draw", 1, {"saboteur": 1}],
	"SHD_167": ["unit", "damage", 2, {}],
	"SHD_176": ["upgrade", "draw", 2, {}],
	"SHD_185": ["unit", "ready", 12, {"shielded": 1}],
	"SHD_195": ["unit", "draw", 1, {}],
	"SHD_211": ["unit", "exhaust", 1, {}],
	"SHD_261": ["upgrade", "experience", 2, {}],
}


static func run(suite, verify_keywords: Callable) -> void:
	for id in RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id, false, true)
			_verify(suite, id, true, true)
			_verify(suite, id, false, false)
			if not RULES[id][3].is_empty():
				verify_keywords.call(suite, id, RULES[id][3]), ids)


static func _verify(suite, id: String, capture: bool, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var rule: Array = RULES[id]
	var bounty: String = rule[1]
	var quantity: int = rule[2]
	var is_upgrade: bool = rule[0] == "upgrade"
	var target: CardInst = suite.add_unit(m, 1, "SOR_095" if is_upgrade else id)
	var guard: CardInst = suite.add_unit(m, 0, "SOR_095" if target.arena() == "ground" else "SOR_237")
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var rival: CardInst = suite.add_unit(m, 1, "SOR_095")
	if is_upgrade:
		var upgrade := m._new_inst(id, 1)
		upgrade.zone = "hand"
		m.players[1].hand.append(upgrade)
		while m.players[1].resources.size() < upgrade.cost():
			var reserve := m._new_inst("SOR_095", 1)
			m.move_to_resources(1, reserve)
		m.active = 1
		suite.check(m.do_action({"a": "play", "uid": upgrade.uid}) and m.submit_choice([target.uid])
			and upgrade.attached_to == target, "%s adds the bounty through a paid attachment" % id)
	var ps: PlayerState = m.players[0]
	var initial_resources := ps.resources.size()
	var draw_candidates: Array = ps.deck.slice(0, 2)
	if bounty == "ready":
		for resource in ps.resources:
			resource.exhausted = true
	var initial_hand := ps.hand.size()
	var controller_hand: int = m.players[1].hand.size()
	if capture:
		suite.check(m.capture(guard, target), "%s can be captured in the fixture" % id)
	else:
		m.defeat(target)
	m.pump()
	suite.check(target.zone == ("captured" if capture else "discard") and m.pending.get("player") == 0
		and m.pending.get("kind") == "option", "%s offers collection to the other player after capture or defeat" % id)
	var offered: Array = m.pending.get("options", [])
	suite.check(offered == [0] and m.pending.get("min") == 0
		and m.submit_choice([0] if accept else []), "%s offers the choice to collect or decline" % id)
	if accept:
		match bounty:
			"ready":
				var options: Array = m.pending.get("options", [])
				suite.check(options.size() == initial_resources and m.pending.get("min") == 0
					and m.pending.get("max") == quantity and m.submit_choice(options.slice(0, quantity)),
					"%s can ready up to twelve exhausted resources" % id)
				suite.check(ps.ready_resources() == quantity, "%s only readies the chosen resources" % id)
			"shield", "damage", "exhaust", "experience":
				var options: Array = m.pending.get("options", [])
				var picked := [ally.uid, rival.uid] if bounty == "experience" else [ally.uid]
				suite.check(options.size() == 3 and ally.uid in options and guard.uid in options and rival.uid in options
					and m.pending.get("max") == (quantity if bounty == "experience" else 1)
					and m.submit_choice(picked), "%s uses the printed claim target and count" % id)
	suite.check(m.pending.is_empty() and m.frames.is_empty() and m.players[1].hand.size() == controller_hand,
		"%s completes the bounty without awarding it to its controller" % id)
	var expected_draw := quantity if accept and bounty == "draw" else 0
	suite.check(ps.hand.size() == initial_hand + expected_draw, "%s draws exactly the printed reward" % id)
	for i in draw_candidates.size():
		var expected := "hand" if i < expected_draw else ("resource" if i == 0 and accept and bounty == "resource" else "deck")
		suite.check(draw_candidates[i].zone == expected and (expected != "resource" or draw_candidates[i].exhausted),
			"%s moves only the correct cards to the correct zones" % id)
	suite.check(ps.resources.size() == initial_resources + int(accept and bounty == "resource"),
		"%s gains only the printed resource reward" % id)
	suite.check(ally.shield_count() == int(accept and bounty == "shield")
		and ally.damage == (quantity if accept and bounty == "damage" else 0)
		and ally.exhausted == (accept and bounty == "exhaust")
		and ally.power() == ally.printed_power() + int(accept and bounty == "experience")
		and rival.power() == rival.printed_power() + int(accept and bounty == "experience")
		and guard.upgrades.is_empty(), "%s applies only the chosen bounty reward" % id)
