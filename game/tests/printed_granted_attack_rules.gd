extends RefCounted

const EVENTS := ["LOF_221", "SOR_168", "LAW_202", "TWI_139", "TWI_172", "SEC_229", "SEC_157", "SEC_228",
	"TWI_123", "SHD_128", "JTL_124"]


static func run(suite, verify_keywords: Callable) -> void:
	for id in EVENTS:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_event(suite, id, true)
			if id in ["LOF_221", "SOR_168", "LAW_202", "TWI_139"]:
				_verify_event(suite, id, false), ids)
	for id in ["TS26_030", "SOR_110", "LOF_206"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_unit(suite, id)
			if id == "TS26_030":
				verify_keywords.call(suite, id, {"sentinel": 1}), ids)


static func _unit(suite, m: Match, owner: int, arena: String, power: int, hp: int) -> CardInst:
	var actor: CardInst = suite.add_unit(m, owner, "SOR_237" if arena == "space" else "SOR_095")
	actor.data = actor.data.merged({"power": power, "hp": hp, "traits": [], "abilities": [], "keywords": []}, true)
	return actor


static func _verify_event(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var event: CardInst = suite.put_in_hand(m, id)
	var ally := _unit(suite, m, 0, "ground", 3, 10)
	var ship := _unit(suite, m, 0, "space", 4, 10)
	var foe := _unit(suite, m, 1, "ground", 0, 15)
	var enemy_base: CardInst = m.players[1].base
	var expected := 3
	var retaliation := 0
	if id == "LOF_221":
		m.players[0].force_token = enabled
		foe.data = foe.data.merged({"power": 10, "hp": 5}, true)
		expected = 5
	if id in ["SOR_168", "LAW_202"]:
		var guard := _unit(suite, m, 1, "ground", 1, 15)
		guard.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
		m.attach_token(foe, "shield")
		if id == "SOR_168" and enabled:
			ally.data["traits"] = ["trooper"]
		if id == "LAW_202" and enabled:
			for i in m.players[0].resources.size():
				m.move_to_resources(1, m._new_inst("SOR_095", 1), true)
		expected += 2 * int(enabled)
	if id == "TWI_139":
		foe.damage = 2 if enabled else 0
		expected += 2 * int(enabled)
	if id == "TWI_172":
		ally.damage = 2
		expected += 2
		var leader: CardInst = m.players[0].leader
		leader.deployed = true
		m._put_in_play(leader, "ground")
	if id == "SEC_229":
		foe.data["power"] = 5
		retaliation = 1
	if id == "SEC_157":
		foe.data = foe.data.merged({"hp": 2, "abilities": [{"trigger": "when_attacked",
			"effects": [{"op": "damage", "n": 4, "t": {"s": "it"}}]}]}, true)
		expected += 1
	var initial_damage := foe.damage
	var initial_ally_damage := ally.damage
	suite.check(m.do_action({"a": "play", "uid": event.uid}), "%s commands an attack via its printed event" % id)
	if id == "LOF_221" and not enabled:
		suite.check(m.pending.is_empty() and not ally.exhausted and foe.damage == initial_damage,
			"The Force attack cannot proceed without a Force token")
		return
	if id in ["TWI_123", "SHD_128", "JTL_124"]:
		_verify_two_attacks(suite, m, id, ally, ship)
		return
	if id == "SEC_228":
		suite.check(m.submit_choice([ship.uid]) and ship.exhausted and ship.uid not in m.pending.get("options", []),
			"The event exhausts one friendly unit before asking a different unit to attack")
		expected += 3
	if id == "TWI_172":
		suite.check(not m.players[0].leader.uid in m.pending.get("options", []),
			"The Grit attack cannot use a leader")
	suite.check(m.submit_choice([ally.uid]) and foe.uid in m.pending.get("options", [])
		and m.submit_choice([foe.uid]), "%s lets the chosen unit attack the selected defender" % id)
	if id in ["LOF_221", "SEC_157"]:
		suite.check(foe.zone == "discard" and ally.in_play(), "%s defeats the defender before it can harm the attacker" % id)
	else:
		suite.check(foe.damage == initial_damage + expected, "%s uses the printed attack's exact power" % id)
	if id == "LOF_221":
		suite.check(not m.players[0].force_token, "The printed attack spends the Force")
	if id in ["SOR_168", "LAW_202"]:
		suite.check(foe.shield_count() == 0 and not ally.has_kw("saboteur"),
			"The granted Saboteur bypasses Sentinel, destroys Shields and expires")
	if id == "SEC_157":
		suite.check(enemy_base.damage == 2, "The printed Overwhelm applies two excess damage")
	suite.check(ally.damage == initial_ally_damage + retaliation and ally.power() == 3
		and ally.exhausted and m.pending.is_empty(),
		"%s applies printed retaliation modifiers and leaves no attack-only bonuses" % id)


static func _verify_two_attacks(suite, m: Match, id: String, ally: CardInst, ship: CardInst) -> void:
	var base: CardInst = m.players[1].base
	var first := ship if id == "JTL_124" else ally
	var second := ally if id == "JTL_124" else ship
	if id == "JTL_124":
		suite.check(m.pending.get("options") == [ship.uid], "The two-arena event starts with the space unit")
	suite.check(m.submit_choice([first.uid]) and m.submit_choice([base.uid]) and base.damage == first.printed_power(),
		"%s resolves the first attack before picking the next unit" % id)
	suite.check(m.pending.get("options") == [second.uid] and m.submit_choice([second.uid])
		and m.submit_choice([base.uid]) and first.exhausted and second.exhausted
		and base.damage == 7 + (2 if id == "JTL_124" else 0) and second.power() == second.printed_power()
		and m.pending.is_empty(), "%s attacks with the second eligible unit and uses the second attack's printed power" % id)


static func _verify_unit(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, id) if id == "TS26_030" else suite.add_unit(m, 0, id)
	var ally := _unit(suite, m, 0, "ground", 2, 10)
	var foe := _unit(suite, m, 1, "ground", 0, 15)
	var reserve := _unit(suite, m, 0, "ground", 3, 10)
	reserve.exhausted = true
	if id == "SOR_110":
		ally.exhausted = true
	if id == "LOF_206":
		ally.data["traits"] = ["droid"]
		ally.damage = 3
	if id == "TS26_030":
		suite.check(m.do_action({"a": "play", "uid": source.uid}) and m.pending.get("min") == 0,
			"The unit offers an optional attack when played")
	else:
		suite.check(m.do_action({"a": "ability", "uid": source.uid, "idx": 0}),
			"%s uses its printed attack action" % id)
	var allowed: Array = m.pending.get("options", [])
	suite.check(ally.uid in allowed and source.uid not in allowed and (reserve.uid in allowed) == (id == "SOR_110")
		and m.submit_choice([ally.uid]), "%s offers precisely the printed attacker type" % id)
	var hostile_base: CardInst = m.players[1].base
	suite.check((hostile_base.uid in m.pending.get("options", [])) == (id != "SOR_110")
		and m.submit_choice([foe.uid]) and foe.damage == (7 if id == "LOF_206" else 2) and ally.exhausted,
		"%s restricts targeting and uses the printed attack damage" % id)
	suite.check(source.zone == ("discard" if id == "SOR_110" else "ground") and m.pending.is_empty(),
		"%s resolves its action and pays any printed sacrifice" % id)
