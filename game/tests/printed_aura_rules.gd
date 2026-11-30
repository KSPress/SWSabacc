extends RefCounted

const AURAS := {
	"LOF_169": ["droid", false, 0, 0, {"raid": 2}],
	"SOR_079": ["non-leader six", false, 0, 0, {"ambush": 1}],
	"SOR_100": ["vehicle", false, 1, 1, {"ambush": 1}],
	"SOR_230": ["imperial", true, 1, 1, {}],
	"SOR_242": ["rebel", true, 1, 1, {}],
	"LAW_139": ["leader", false, 2, 2, {}],
	"TWI_042": ["healed", false, 1, 0, {}],
	"TWI_092": ["heroism", true, 0, 1, {}],
	"SEC_032": ["ground sentinel", false, 0, 2, {}],
	"TS26_040": ["republic", true, 0, 0, {"restore": 1}],
	"JTL_161": ["vehicle", false, 1, 0, {"overwhelm": 1}],
}
const SCALING := {
	"LOF_062": ["upgrades", 1, 1, 0],
	"LOF_083": ["discard trooper", 1, 0, 0],
	"LOF_153": ["damage", 2, 0, 0],
	"IC27_071": ["ally", 0, 0, 1],
	"SEC_114": ["exhausted ally", 1, 0, 0],
	"JTL_052": ["damage", -1, 0, 0],
	"JTL_115": ["space ally", 1, 1, 0],
	"HMW_133": ["two resources", 1, 0, 0],
	"HMW_164": ["ewok ally", 1, 0, 0],
}
const COMPOUND_AURAS := {
	"ASH_177": ["", 0, 0, {"hidden": 1}, {"hidden": 1}],
	"HMW_039": ["", 0, 0, {"restore": 1}, {"raid": 1}],
	"HMW_162": ["ewok", 0, 0, {"hidden": 1}, {"hidden": 1}],
	"JTL_085": ["space", 1, 1, {}, {}],
	"LOF_089": ["vehicle", 6, 6, {}, {"ambush": 1}],
	"LOF_132": ["inquisitor", 0, 0, {"hidden": 1}, {"hidden": 1, "raid": 1}],
	"LOF_237": ["force active", 2, 0, {}, {}],
	"SEC_047": ["", 0, 0, {"restore": 1}, {"restore": 1}],
	"SHD_037": ["enemy non-leader", -2, -2, {}, {}],
	"SHD_188": ["Zuckuss", 1, 1, {"ambush": 1}, {"ambush": 1}],
	"SHD_190": ["4-LOM", 1, 1, {"saboteur": 1}, {"saboteur": 1}],
	"SOR_144": ["heroism", 0, 0, {"raid": 1}, {"raid": 1}],
}


static func run(suite, verify_keywords: Callable) -> void:
	for id in AURAS:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_aura(suite, id), ids)
	for id in SCALING:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_scaling(suite, id), ids)
	for id in COMPOUND_AURAS:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_compound_aura(suite, id)
			if not COMPOUND_AURAS[id][4].is_empty():
				verify_keywords.call(suite, id, COMPOUND_AURAS[id][4]), ids)


static func _qualifying_unit(suite, m: Match, recipient: int, tag: String, qualified: bool) -> CardInst:
	var arena := "space" if tag == "ground sentinel" and not qualified else "ground"
	var actor: CardInst = suite.add_unit(m, recipient, "SOR_237" if arena == "space" else "SOR_095")
	actor.data = actor.data.merged({"traits": [tag] if qualified else [], "arena": arena, "aspects": [],
		"cost": 6 if qualified else 5, "power": 3, "hp": 10}, true)
	if tag == "heroism" and qualified:
		actor.data["aspects"] = ["heroism"]
	if tag == "leader" and qualified:
		actor.data["type"] = "leader"
		actor.data["leader_unit"] = {"hp": 10, "power": 3, "abilities": [], "keywords": []}
		actor.deployed = true
	if tag == "ground sentinel":
		actor.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
	if tag == "healed" and qualified:
		actor.damage = 1
		m.heal(actor, 1)
	return actor


static func _verify_aura(suite, id: String) -> void:
	var rule: Array = AURAS[id]
	var tag: String = rule[0]
	var m: Match = suite.funded_match()
	var ally := _qualifying_unit(suite, m, 0, tag, true)
	var excluded := _qualifying_unit(suite, m, 0, tag, false)
	var enemy := _qualifying_unit(suite, m, 1, tag, true)
	var stats := [ally.power(), ally.max_hp()]
	var source: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": source.uid}) and source.in_play(), "%s begins its aura when played" % id)
	for actor in [ally, excluded, enemy, source]:
		var self_applies: bool = actor == source and not rule[1] and source.has_trait(tag)
		var buffed: bool = actor == ally or self_applies
		var expected_power := source.printed_power() if actor == source else int(stats[0])
		var expected_hp := source.printed_hp() if actor == source else int(stats[1])
		suite.check(actor.power() == expected_power + (rule[2] if buffed else 0)
			and actor.max_hp() == expected_hp + (rule[3] if buffed else 0), "%s applies printed stats to the correct side and traits" % id)
		for kw in rule[4]:
			suite.check(actor.kw(kw) == (rule[4][kw] if buffed else 0), "%s grants the printed keyword only to eligible units" % id)
	if tag == "healed":
		m.phase_serial += 1
		suite.check(ally.power() == stats[0], "%s stops counting healing from the previous phase" % id)
	if id == "TWI_092":
		var base: CardInst = m.players[0].base
		base.damage = 4
		source.exhausted = false
		m.active = 0
		suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": m.players[1].base.uid}) and base.damage == 3,
			"Admiral Yularen heals one damage from his base when attacking")
	m.defeat(source)
	m.pump()
	suite.check(ally.power() == stats[0] and ally.max_hp() == stats[1]
		and rule[4].keys().all(func(kw): return not ally.has_kw(kw)), "%s removes its aura when defeated" % id)


static func _verify_scaling(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var config: Array = SCALING[id]
	var basis: String = config[0]
	var card: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": card.uid}) and card.in_play()
		and m.pending.is_empty(), "%s plays from hand before tracking its printed scaling" % id)
	var initial := 0
	if id == "LOF_062":
		suite.check(card.shield_count() == 1, "Chirrut starts with one Shield and counts it as an upgrade")
		initial = 1
	elif basis == "two resources":
		initial = m.players[0].resources.size() / 2
	var base_raid := int(id == "IC27_071")
	_assert_scaling(suite, card, config, initial, base_raid)
	var opponent: CardInst = suite.add_unit(m, 1, "SOR_095")
	opponent.damage = 1
	opponent.exhausted = true
	opponent.data = opponent.data.merged({"traits": ["ewok", "trooper"]}, true)
	_assert_scaling(suite, card, config, initial, base_raid)
	for step in [1, 2]:
		match basis:
			"damage":
				m.deal_damage(card, 1, null)
			"upgrades":
				m.attach_token(card, "shield")
			"two resources":
				for i in 2:
					var reserve := m._new_inst("SOR_095", 0)
					reserve.zone = "deck"
					m.players[0].deck.append(reserve)
					m.move_to_resources(0, reserve, true)
			"discard trooper":
				var fallen := m._new_inst("SOR_095", 0)
				fallen.data = fallen.data.merged({"traits": ["trooper"]}, true)
				fallen.zone = "discard"
				m.players[0].discard.append(fallen)
			_:
				var ally: CardInst = suite.add_unit(m, 0, "SOR_237" if basis == "space ally" else "SOR_095")
				ally.exhausted = basis == "exhausted ally"
				if basis == "ewok ally":
					ally.data = ally.data.merged({"traits": ["ewok"]}, true)
		_assert_scaling(suite, card, config, initial + step, base_raid)


static func _assert_scaling(suite, card: CardInst, config: Array, count: int, base_raid: int) -> void:
	suite.check(card.power() == maxi(0, card.printed_power() + config[1] * count)
		and card.max_hp() == card.printed_hp() + config[2] * count
		and card.kw("raid") == base_raid + config[3] * count,
		"%s applies its printed scaling at a qualifying count of %d" % [card.id, count])


static func _verify_compound_aura(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var config: Array = COMPOUND_AURAS[id]
	var match_rule: String = config[0]
	var recipient := int(match_rule == "enemy non-leader")
	var ally: CardInst = suite.add_unit(m, recipient, "SOR_237" if match_rule == "space" else "SOR_095")
	var opposite: CardInst = suite.add_unit(m, 1 - recipient, ally.id)
	var decoy: CardInst = suite.add_unit(m, recipient, "SOR_095")
	for unit in [ally, opposite, decoy]:
		unit.data = unit.data.merged({"traits": [], "aspects": [], "power": 4, "hp": 10}, true)
	for unit in [ally, opposite]:
		if match_rule in ["vehicle", "ewok", "inquisitor"]:
			unit.data["traits"] = [match_rule]
		if match_rule == "heroism":
			unit.data["aspects"] = ["heroism"]
		if match_rule in ["Zuckuss", "4-LOM"]:
			unit.data["name"] = match_rule
	if match_rule == "enemy non-leader":
		decoy = _qualifying_unit(suite, m, 1, "leader", true)
	var starting := [decoy.power(), decoy.max_hp()]
	var source: CardInst = suite.add_unit(m, 0, id)
	if match_rule == "force active":
		suite.check(ally.power() == 4 and source.power() == source.printed_power(), "The Son's bonus needs the Force token")
		m.players[0].force_token = true
	suite.check(ally.power() == 4 + config[1] and ally.max_hp() == 10 + config[2]
		and opposite.power() == 4 and opposite.max_hp() == 10, "%s changes stats only for the printed team and recipient" % id)
	var decoy_applies := match_rule in ["", "force active"]
	suite.check(decoy.power() == starting[0] + (config[1] if decoy_applies else 0)
		and decoy.max_hp() == starting[1] + (config[2] if decoy_applies else 0),
		"%s excludes recipients that do not meet the printed condition" % id)
	var self_bonus: int = config[1] if match_rule == "force active" else 0
	suite.check(source.power() == source.printed_power() + self_bonus and source.max_hp() == source.printed_hp(),
		"%s applies the printed self or other-unit condition" % id)
	for keyword in config[3]:
		suite.check(ally.kw(keyword) == config[3][keyword] and not opposite.has_kw(keyword)
			and decoy.kw(keyword) == (config[3][keyword] if decoy_applies else 0)
			and source.kw(keyword) == int(config[4].get(keyword, 0)),
			"%s gives the printed keyword only to qualifying units" % id)
	if match_rule == "force active":
		m.players[0].force_token = false
		suite.check(ally.power() == 4 and source.power() == source.printed_power(), "Spending the Force ends the Son's aura")
	m.defeat(source)
	m.pump()
	suite.check(ally.power() == 4 and ally.max_hp() == 10 and config[3].keys().all(func(keyword): return not ally.has_kw(keyword)),
		"%s ends the bonus when its source leaves play" % id)
