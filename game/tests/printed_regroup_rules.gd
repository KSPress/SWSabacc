extends RefCounted

const RULES := {
	"LOF_055": {}, "LAW_073": {}, "LAW_071": {}, "TWI_067": {}, "TS26_023": {},
	"JTL_216": {"ambush": 1}, "JTL_198": {"ambush": 1}, "ASH_159": {"overwhelm": 1},
	"ASH_227": {}, "HMW_121": {"overwhelm": 1}, "SOR_193": {},
}


static func run(suite, verify_keywords: Callable) -> void:
	for id in RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id, true)
			if id in ["LAW_073", "SOR_193"]:
				_verify(suite, id, false)
			if not RULES[id].is_empty():
				verify_keywords.call(suite, id, RULES[id]), ids)


static func _verify(suite, id: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	m.rules.regroup_draw = 0
	m.rules.regroup_resource = 0
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095", false)
	var foe: CardInst = suite.add_unit(m, 1, "SOR_095")
	var ship: CardInst = suite.add_unit(m, 0, "SOR_237")
	var rival_ship: CardInst = suite.add_unit(m, 1, "SOR_237")
	var source: CardInst
	if id in ["TS26_023", "TWI_067", "ASH_227", "HMW_121", "SOR_193"]:
		source = suite.put_in_hand(m, id)
		suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s can enter play through its normal action" % id)
	else:
		source = suite.add_unit(m, 0, id)
	match id:
		"TS26_023":
			var troops: Array = m.players[0].units.filter(func(c): return c.is_token and c.name() == "Clone Trooper")
			suite.check(troops.size() == 2 and troops.all(func(c): return c.exhausted),
				"The batch of soldiers creates exactly two exhausted Clone Troopers")
		"TWI_067":
			suite.check(foe.power() == 0 and rival_ship.power() == rival_ship.printed_power()
				and ally.power() == ally.printed_power(), "Zillo Beast reduces only opposing ground power")
			source.damage = 7
		"SOR_193":
			suite.check(source.in_play() and not source.exhausted, "The Falcon enters ready")
			for resource in m.players[0].resources:
				resource.exhausted = true
		"ASH_227":
			suite.check(m.submit_choice([ally.uid]) and source.attached_to == ally,
				"Heightened Awareness is played as an upgrade on a unit")
	var before_round := m.round_num
	var source_damage := source.damage
	var resources: int = m.players[0].resources.size()
	suite.check(m.do_action({"a": "pass"}) and m.do_action({"a": "pass"}), "%s reaches regroup through ordinary passes" % id)
	match id:
		"LOF_055":
			suite.check(ally.upgrades.size() == 1 and ally.upgrades[0].name() == "Experience"
				and ship.upgrades.is_empty() and foe.upgrades.is_empty() and source.upgrades.is_empty(),
				"Regroup gives Experience only to other friendly non-Vehicles")
		"LAW_073":
			suite.check(m.pending.get("min") == 0 and m.submit_choice([ally.uid] if accept else []),
				"The optional regroup ability offers Experience to a non-leader unit")
			suite.check(ally.upgrades.size() == int(accept) and ally.exhausted == accept,
				"The receiving unit skips readying only if it receives Experience")
		"LAW_071":
			suite.check(m.players[0].credits == 1 and m.players[1].credits == 0, "The start of regroup creates exactly one Credit")
		"TWI_067":
			suite.check(source.damage == 2 and foe.power() == foe.printed_power(), "Regroup heals five from the Zillo Beast and removes the temporary stat penalty")
		"TS26_023":
			suite.check(source.damage == source_damage + 4 or (source.zone == "discard" and source.max_hp() <= 4),
				"The regroup penalty applies four damage to the source")
		"JTL_216":
			suite.check(source.zone == "discard", "This Ambush unit defeats itself at the start of regroup")
		"JTL_198":
			suite.check(source.damage == source_damage + 1, "This Ambush unit takes one damage at the start of regroup")
		"ASH_159":
			suite.check(m.submit_choice([foe.uid]) and foe.upgrades.size() == 1 and foe.upgrades[0].name() == "Advantage",
				"The transport gives one Advantage to the chosen unit at regroup")
		"ASH_227":
			suite.check(ally.upgrades.size() == 2 and ally.upgrades[1].name() == "Advantage"
				and source.attached_to == ally and ship.upgrades.is_empty(),
				"Heightened Awareness grants its host one Advantage when regroup starts")
		"HMW_121":
			suite.check(source.exhausted and m.pending.is_empty(), "The unit skips its next regroup ready step")
			suite.check(m.do_action({"a": "pass"}) and m.do_action({"a": "pass"}) and not source.exhausted,
				"The ready restriction expires before the following regroup")
		"SOR_193":
			suite.check(m.pending.get("kind") == "option" and m.pending.get("options") == [0, 1]
				and m.players[0].ready_resources() == resources and m.submit_choice([0 if accept else 1]),
				"The Falcon offers to pay one or return to hand during readying")
			suite.check(source.zone == (source.arena() if accept else "hand")
				and m.players[0].ready_resources() == resources - int(accept),
				"The Falcon stays only when the player pays the printed resource")
	suite.check(m.pending.is_empty() and m.round_num > before_round, "%s completes the regroup without leaving a prompt" % id)
