extends RefCounted
## Exercise restricted upgrades with both valid and invalid hosts on the board.

const RESTRICTIONS := {
	"ASH_135": ["unique", "non-vehicle"],
	"ASH_181": ["damaged"],
	"JTL_227": ["capital ship"],
	"LOF_051": ["force"],
	"LOF_052": ["force"],
	"LOF_074": ["force"],
	"LOF_138": ["force"],
	"LOF_151": ["jedi", "non-vehicle"],
	"LOF_215": ["non-vehicle"],
	"LOF_261": ["force"],
	"SEC_104": ["unique"],
	"SEC_256": ["unique", "friendly"],
	"TWI_119": ["token"],
	"TS26_079": ["cost"],
	"HMW_235": ["non-vehicle", "power"],
}


static func run(suite) -> void:
	for id in RESTRICTIONS:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_upgrade(suite, id), ids)


static func _unit(m: Match, player: int, applied: Array, arena: String, missing := "") -> CardInst:
	var unit := m._new_inst("SOR_095", player)
	var traits := applied.filter(func(tag): return tag in ["force", "jedi", "capital ship", "transport"] and tag != missing)
	if missing == "non-vehicle" or arena == "space":
		traits.append("vehicle")
	var power := 4 if missing == "power" else 3
	var cost := 5 if missing == "cost" else 4
	unit.data = unit.data.merged({"traits": traits, "unique": "unique" in applied and missing != "unique",
		"hp": 10, "cost": cost, "power": power, "arena": arena, "aspects": []}, true)
	m._put_in_play(unit, arena, false)
	unit.damage = 2 if "damaged" in applied and missing != "damaged" else 0
	unit.is_token = "token" in applied and missing != "token"
	return unit


static func _verify_upgrade(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var requirements: Array = RESTRICTIONS[id]
	var arena := "space" if id == "JTL_227" else "ground"
	var host := _unit(m, 0, requirements, arena)
	var eligible: Array = [host.uid]
	if id == "ASH_135":
		host.data["aspects"] = ["vigilance"]
	if id == "JTL_227":
		eligible.append(_unit(m, 0, ["transport"], arena).uid)
	for tag in requirements:
		var owner := 1 if tag == "friendly" else 0
		_unit(m, owner, requirements, arena, tag)
	var capture_target: CardInst
	if id == "SEC_256":
		capture_target = _unit(m, 1, [], "ground")
		capture_target.damage = 2
	var resource_count: int = m.players[0].ready_resources()
	var upgrade: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": upgrade.uid}), "%s can be played with eligible hosts" % id)
	var options: Array = m.pending.get("options", []).duplicate()
	options.sort()
	eligible.sort()
	suite.check(options == eligible and m.submit_choice([host.uid]) and upgrade.attached_to == host,
		"%s offers only its printed hosts and attaches to the selected unit" % id)
	suite.check(m.players[0].ready_resources() == resource_count - upgrade.cost(),
		"%s pays its printed cost" % id)
	if capture_target:
		suite.check(m.pending.get("options") == [capture_target.uid] and m.submit_choice([capture_target.uid]),
			"Moral Authority targets only enemy non-leaders with less remaining HP")
	_verify_attachment_text(suite, m, upgrade, host)
	m.defeat(upgrade)
	m.pump()
	suite.check(upgrade.zone == "discard" and upgrade not in host.upgrades
		and host.power() == host.printed_power() + host.upgrades.size()
		and host.max_hp() == host.printed_hp() + host.upgrades.size(),
		"%s removes its printed bonuses when leaving play" % id)


static func _verify_attachment_text(suite, m: Match, upgrade: CardInst, host: CardInst) -> void:
	var id := upgrade.id
	var enemy_base: CardInst = m.players[1].base
	suite.check(host.power() == host.printed_power() + upgrade.printed_power()
		and host.max_hp() == host.printed_hp() + upgrade.printed_hp(), "%s adds its printed stats" % id)
	m.active = 0
	match id:
		"ASH_135":
			suite.check(host.is_leader_unit() and host.has_trait("mandalorian") and "vigilance" in m.players[0].aspect_pool(),
				"The Darksaber grants leader status, the Mandalorian trait and the host's aspect")
		"ASH_181", "TWI_119":
			suite.check(host.has_kw("overwhelm"), "%s grants Overwhelm to the host" % id)
		"LOF_215":
			suite.check(host.has_kw("saboteur"), "%s grants its host Saboteur" % upgrade.name())
		"LOF_051":
			var injured := _unit(m, 1, [], "ground")
			injured.damage = 4
			suite.check(m.do_action({"a": "attack", "uid": host.uid, "target": enemy_base.uid})
				and host.uid not in m.pending.get("options", []) and m.submit_choice([injured.uid])
				and injured.damage == 1, "Jedi Holocron heals three from another unit on attack")
		"LOF_052":
			for i in 2:
				m.attach_token(host, "experience")
			suite.check(not host.has_trait("jedi") and m.do_action({"a": "attack", "uid": host.uid, "target": enemy_base.uid})
				and host.upgrades.size() == 4 and host.has_trait("jedi"), "Jedi Trials grants Jedi at the fourth upgrade after attack")
		"LOF_138":
			var ally := _unit(m, 0, [], "ground")
			var power := host.power()
			suite.check(m.do_action({"a": "attack", "uid": host.uid, "target": enemy_base.uid}) and m.submit_choice([ally.uid])
				and ally.damage == 2 and enemy_base.damage == power + 2 and host.power() == power,
				"Sith Holocron increases combat power only for the attack after damaging a friendly unit")
		"LOF_261":
			for aspects in [["heroism"], ["villainy"], []]:
				host.data["aspects"] = aspects
				suite.check(host.kw("restore") == (2 if "heroism" in aspects else 0)
					and host.kw("raid") == (2 if "villainy" in aspects else 0)
					and host.has_kw("sentinel") == aspects.is_empty(), "Constructed Lightsaber changes its keyword with the host's alignment")
		"SEC_104":
			var ally := _unit(m, 0, [], "ground")
			var opposing := _unit(m, 1, [], "ground")
			suite.check(ally.has_kw("overwhelm") and ally.kw("raid") == 1 and ally.kw("restore") == 1
				and not host.has_kw("overwhelm") and not opposing.has_kw("overwhelm"), "Figure of Unity buffs other friendly units")
			m.exhaust(host)
			suite.check(not ally.has_kw("overwhelm") and not ally.has_kw("raid") and not ally.has_kw("restore"),
				"Figure of Unity stops granting keywords when its host exhausts")
		"SEC_256":
			var captives: Array = host.flags.get("captives", [])
			suite.check(captives.size() == 1 and m.card(captives[0]).controller == 1, "Moral Authority captures an eligible opposing unit")
		"JTL_227":
			var enemy := _unit(m, 1, [], "ground")
			var friend := _unit(m, 0, [], "ground")
			var power := host.power()
			suite.check(m.do_action({"a": "attack", "uid": host.uid, "target": enemy_base.uid})
				and m.pending.get("options") == [enemy.uid] and m.submit_choice([enemy.uid]),
				"Superheavy Ion Cannon exhausts a non-leader controlled by the defending player")
			for i in enemy.power():
				suite.check(m.pending.get("player") == 1 and friend.uid not in m.pending.get("options", [])
					and m.submit_choice([enemy_base.uid]), "The defender assigns each point of indirect damage")
			suite.check(enemy.exhausted and enemy_base.damage == power + enemy.power(), "Superheavy Ion Cannon deals indirect damage equal to the exhausted unit's power")
