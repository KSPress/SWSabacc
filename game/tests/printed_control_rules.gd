extends RefCounted


static func run(suite, verify_keywords: Callable) -> void:
	for id in ["LAW_092", "LAW_233", "TWI_211", "HMW_200", "JTL_043", "LOF_189"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_rule(suite, id, verify_keywords), ids)


static func _verify_rule(suite, id: String, verify_keywords: Callable) -> void:
	match id:
		"LAW_092", "LAW_233":
			for accept in [false, true]:
				_verify_transfer(suite, id, accept)
			if id == "LAW_092":
				verify_keywords.call(suite, id, {"sentinel": 1})
		"JTL_043":
			for owner in [0, 1]:
				_verify_after_defeat(suite, owner)
		"TWI_211", "HMW_200", "LOF_189":
			_verify_regroup(suite, id, true)
			if id == "LOF_189":
				_verify_regroup(suite, id, false)
			if id == "HMW_200":
				verify_keywords.call(suite, id, {"hidden": 1})


static func _verify_transfer(suite, id: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var rival: CardInst = suite.add_unit(m, 1, "SOR_095")
	var actor: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": actor.uid}) and m.pending.get("kind") == "yesno"
		and m.submit_choice([int(accept)]), "%s offers to move control to the opponent" % id)
	suite.check(actor.controller == int(accept) and actor.owner == 0 and actor in m.players[int(accept)].units
		and actor not in m.players[int(not accept)].units and actor.exhausted,
		"%s changes control only when accepted and remains exhausted under the new controller" % id)
	if id == "LAW_092":
		suite.check(m.players[0].credits == 2 * int(accept) and m.players[1].credits == 0,
			"Two-Faced Troig creates two Credits for its player only if control changed")
	else:
		var recipient := ally if accept else rival
		var other := rival if accept else ally
		suite.check(recipient.kw("raid") == 1 and recipient.has_kw("saboteur")
			and not other.has_kw("raid") and not other.has_kw("saboteur") and not actor.has_kw("raid"),
			"Galen's Raid and Saboteur follow the enemy of his current controller")
		m.defeat(actor)
		m.pump()
		suite.check(not recipient.has_kw("raid") and not recipient.has_kw("saboteur"),
			"Galen stops granting both keywords when he leaves play")


static func _verify_regroup(suite, id: String, supplied := true) -> void:
	var m: Match = suite.funded_match()
	var friendly: CardInst = suite.add_unit(m, 0, "SOR_095")
	var hostile: CardInst = suite.add_unit(m, 1, "SOR_095", false)
	hostile.damage = 1
	var unqualified: CardInst = suite.add_unit(m, 1, "SOR_095")
	var rival_leader: CardInst = m.players[1].leader
	rival_leader.deployed = true
	m._put_in_play(rival_leader, "ground", false)
	if id == "TWI_211":
		hostile.is_token = true
		friendly.is_token = true
	elif id == "HMW_200":
		m.attach_token(hostile, "weakness")
		m.attach_token(friendly, "weakness")
		m.attach_token(rival_leader, "weakness")
	else:
		m.players[0].force_token = supplied
		m.players[1].force_token = true
	var actor: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": actor.uid}), "%s starts its change of control through the normal play action" % id)
	if not supplied:
		suite.check(m.pending.is_empty() and m.players[1].force_token and hostile.controller == 1,
			"Liberated by Darkness needs the caster's Force token")
		return
	var options: Array = m.pending.get("options", [])
	var expected := [hostile.uid]
	if id == "LOF_189":
		expected = [friendly.uid, hostile.uid, unqualified.uid]
	options.sort()
	expected.sort()
	suite.check(options == expected and m.submit_choice([hostile.uid]), "%s offers only its printed eligible units" % id)
	suite.check(hostile.controller == 0 and hostile.owner == 1 and hostile.exhausted == (id != "TWI_211")
		and hostile.damage == 1 and hostile in m.players[0].units and hostile not in m.players[1].units,
		"%s takes control without losing existing damage and readies only if printed" % id)
	if id == "LOF_189":
		suite.check(not m.players[0].force_token and m.players[1].force_token, "Liberated by Darkness consumes only the caster's Force")
	suite.check(m.do_action({"a": "pass"}) and m.do_action({"a": "pass"}) and m.phase == "regroup"
		and hostile.controller == 1 and hostile in m.players[1].units,
		"%s restores the original controller at the start of regroup" % id)


static func _verify_after_defeat(suite, owner: int) -> void:
	var m: Match = suite.funded_match()
	var droid: CardInst = suite.add_unit(m, owner, "TWI_229")
	var event: CardInst = suite.put_in_hand(m, "JTL_043")
	var leader: CardInst = m.players[1].leader
	leader.deployed = true
	m._put_in_play(leader, "ground", false)
	suite.check(m.do_action({"a": "play", "uid": event.uid}) and m.pending.get("options") == [droid.uid]
		and m.submit_choice([droid.uid]), "No Glory, Only Results offers a friendly or enemy non-leader")
	var token: Array = m.players[0].units.filter(func(c): return c.is_token)
	suite.check(droid.zone == "discard" and droid in m.players[owner].discard
		and token.size() == 1 and token[0].name() == "Battle Droid" and m.players[1].units == [leader],
		"Taking control before defeat gives the triggered token to the temporary controller")
