extends RefCounted

const TARGETED := ["ASH_089", "HMW_207", "JTL_144", "JTL_230", "LAW_043", "LAW_165", "LOF_041", "LOF_239"]
const FOLLOW_UP := ["ASH_103", "ASH_236", "ASH_246", "ASH_247", "HMW_267", "IBH_095", "JTL_091",
	"LAW_133", "LOF_223", "SHD_108", "SOR_041", "TWI_140", "TWI_221"]
const TOKENS := ["ASH_091", "HMW_241", "JTL_076", "JTL_122", "SEC_177"]
const BOARD := ["ASH_151", "ASH_185", "HMW_217", "JTL_209", "LOF_127", "LOF_141", "LOF_216", "SEC_091", "SEC_125"]
const CAPTURE := ["SHD_120", "SHD_131", "TWI_128", "TS26_061"]
const SEQUENCES := ["ASH_232", "HMW_194", "IBH_052", "JTL_253", "LAW_208", "SEC_074", "SEC_129", "SEC_234", "TWI_171"]
const LEADER_DISCOUNTS := ["TS26_047", "TS26_060", "TS26_071", "TS26_083"]
const UNIT_DAMAGE := ["HMW_114", "HMW_151", "HMW_192", "LAW_168", "SOR_151"]
const TACTICS := ["ASH_257", "HMW_193", "HMW_240", "SHD_229", "SOR_106", "TWI_072"]


static func run(suite, _verify_keywords: Callable) -> void:
	for id in TARGETED + FOLLOW_UP + TOKENS + BOARD:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			if id in TARGETED:
				_verify_targeted(suite, id)
			elif id in FOLLOW_UP:
				_verify_follow_up(suite, id, true)
				if id in ["ASH_247", "HMW_267", "JTL_091", "TWI_221"]:
					_verify_follow_up(suite, id, false)
			elif id in TOKENS:
				_verify_token(suite, id, true)
				if id != "ASH_091":
					_verify_token(suite, id, false)
			else:
				_verify_board(suite, id, true)
				if id in ["ASH_185", "JTL_209", "LOF_141", "LOF_216", "SEC_125"]:
					_verify_board(suite, id, false), ids)
	for id in CAPTURE:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_capture(suite, id), ids)
	var lando_ids: Array[String] = ["SEC_068"]
	suite.run_card_case(func():
		_verify_lando_capture(suite, true)
		_verify_lando_capture(suite, false), lando_ids)
	for id in SEQUENCES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_sequence(suite, id, true)
			if id in ["JTL_253", "LAW_208", "SEC_074", "SEC_129", "SEC_234", "TWI_171"]:
				_verify_sequence(suite, id, false), ids)
	for id in LEADER_DISCOUNTS:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_leader_discount(suite, id, false)
			_verify_leader_discount(suite, id, true), ids)
	var ready_ids: Array[String] = ["SEC_236"]
	suite.run_card_case(func():
		_verify_fresh_unit(suite, 3)
		_verify_fresh_unit(suite, 4), ready_ids)
	for id in UNIT_DAMAGE + TACTICS:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			for enabled in [false, true]:
				if id in UNIT_DAMAGE:
					_verify_unit_damage(suite, id, enabled)
				else:
					_verify_tactics(suite, id, enabled), ids)


static func _actor(suite, m: Match, owner: int, arena := "ground") -> CardInst:
	var unit: CardInst = suite.add_unit(m, owner, "SOR_237" if arena == "space" else "SOR_095")
	unit.data = unit.data.merged({"power": 3, "hp": 10, "traits": [], "abilities": []}, true)
	return unit


static func _play(suite, m: Match, id: String) -> int:
	var event: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": event.uid}), "%s plays through its normal action" % id)
	return event.cost()


static func _choose(suite, m: Match, expected: Array, selected: Array, label: String) -> void:
	var eligible: Array = m.pending.get("options", []).duplicate()
	eligible.sort()
	expected.sort()
	suite.check(eligible == expected and m.submit_choice(selected), label)


static func _verify_targeted(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var ally := _actor(suite, m, 0)
	var foe := _actor(suite, m, 1)
	var decoy := _actor(suite, m, 1, "space")
	match id:
		"ASH_089", "JTL_144":
			foe.damage = 5
		"JTL_230":
			foe.data["traits"] = ["droid"]
			decoy.data["traits"] = ["vehicle"]
		"LAW_043":
			foe.exhausted = true
		"LAW_165":
			decoy = _actor(suite, m, 0, "space")
	var leader: CardInst
	if id == "JTL_144":
		leader = m.players[1].leader
		leader.deployed = true
		m._put_in_play(leader, "ground", false)
	_play(suite, m, id)
	var picked := foe
	var options := [ally.uid, foe.uid, decoy.uid]
	if id == "JTL_230":
		options = [foe.uid, decoy.uid]
	elif id == "LAW_165":
		options = [ally.uid, decoy.uid]
		picked = ally
	_choose(suite, m, options, [picked.uid], "%s offers only legal units for its first effect" % id)
	match id:
		"ASH_089":
			suite.check(foe.damage == 2 and foe.shield_count() == 1 and ally.upgrades.is_empty(),
				"Perseverance heals three and gives a Shield to the same selected unit")
		"HMW_207", "JTL_230":
			suite.check(foe.damage == (1 if id == "HMW_207" else 2) and foe.exhausted and not decoy.exhausted,
				"%s deals the printed damage and exhausts the same unit" % id)
		"JTL_144":
			suite.check(foe.remaining_hp() == 1 and foe.in_play() and leader.damage == 0,
				"No Disintegrations leaves the selected non-leader unit with one HP")
		"LAW_043":
			suite.check(not foe.exhausted and foe.shield_count() == 1, "Shadow Cloaking readies and shields the same unit")
		"LAW_165":
			suite.check(ally.exhausted and ally.upgrades.size() == 2 and not foe.exhausted
				and ally.upgrades.all(func(token): return token.name() == "Experience"), "Combat Exercise pays the exhaust for exactly two Experience")
		"LOF_041":
			suite.check(foe.damage == 2 and m.players[0].force_token and not m.players[1].force_token,
				"Drain Essence deals two and gives the active player the Force")
		"LOF_239":
			suite.check(foe.upgrades.size() == 2 and foe.damage == 2 and foe.max_hp() == 12
				and foe.upgrades.all(func(token): return token.name() == "Experience"), "Consumed by the Dark Side gives two Experience before two damage")
	suite.check(m.pending.is_empty(), "%s resolves both printed effects" % id)


static func _verify_follow_up(suite, id: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _actor(suite, m, 0)
	var reserve := _actor(suite, m, 0, "space")
	var foe := _actor(suite, m, 1)
	var base: CardInst = m.players[0].base
	base.damage = 6
	var top: Array = m.players[0].deck.slice(0, 2)
	var condition: CardInst
	var decoy_upgrade: CardInst
	var excluded: CardInst
	var departed := false
	match id:
		"ASH_103":
			ally.data["traits"] = ["imperial"]
			foe.data["traits"] = ["imperial"]
		"ASH_246", "HMW_267":
			condition = m._new_inst("SOR_069", 0)
			condition.data = condition.data.merged({"traits": ["condition"]}, true)
			m.attach_upgrade(condition, ally)
			decoy_upgrade = m._new_inst("SOR_069", 1)
			m.attach_upgrade(decoy_upgrade, foe)
		"ASH_236", "ASH_247", "LAW_133":
			excluded = m.players[0].leader
			excluded.deployed = true
			m._put_in_play(excluded, "ground", false)
			if id == "ASH_247":
				var unrelated := m._new_inst("SOR_095", 0)
				unrelated.zone = "discard"
				m.players[0].discard.append(unrelated)
		"IBH_095":
			reserve.data["power"] = 5
			reserve.exhausted = true
			excluded = _actor(suite, m, 0)
			excluded.exhausted = true
			excluded.data["power"] = 6
		"TWI_221":
			ally.exhausted = not accept
	var ready: int = m.players[0].ready_resources()
	var paid := _play(suite, m, id)
	match id:
		"ASH_103":
			_choose(suite, m, [ally.uid], [ally.uid], "Only the friendly Imperial can pay the sacrifice")
			suite.check(ally.zone == "discard" and top[0].zone == "resource" and top[0].exhausted, "Sacrificing the Imperial resources the top card exhausted")
		"ASH_236":
			_choose(suite, m, [ally.uid, reserve.uid], [ally.uid], "Far Far Away first chooses a friendly non-leader")
			_choose(suite, m, [foe.uid], [foe.uid], "Far Far Away then chooses an enemy non-leader")
			suite.check(ally.zone == "hand" and foe.zone == "hand" and reserve.in_play(), "Both selected units return to their owners' hands")
		"ASH_246", "SHD_108":
			var sacrifices := [condition.uid] if id == "ASH_246" else [ally.uid, reserve.uid]
			_choose(suite, m, sacrifices, [sacrifices[0]], "%s needs the printed friendly sacrifice" % id)
			departed = condition.zone == "discard" and ally.in_play() and decoy_upgrade.zone == "upgrade" if id == "ASH_246" else ally.zone == "discard"
			suite.check(departed and top.all(func(card): return card.zone == "hand"), "%s grants exactly two drawn cards after payment" % id)
		"ASH_247":
			var entry := ally.entry_serial
			_choose(suite, m, [ally.uid, reserve.uid], [ally.uid], "Only friendly non-leaders can be defeated")
			suite.check(ally.zone == "discard" and m.pending.get("min") == 0, "The replay is optional and starts in the discard pile")
			_choose(suite, m, [ally.uid], [ally.uid] if accept else [], "Only the unit just defeated is offered for free play")
			suite.check(m.players[0].ready_resources() == ready - paid
				and (ally.in_play() and ally.exhausted and ally.entry_serial > entry if accept else ally.zone == "discard"),
				"The unit may reenter exhausted without any payment beyond the event")
		"HMW_267":
			suite.check(m.pending.get("min") == 0, "Defeating a Condition is optional")
			_choose(suite, m, [condition.uid], [condition.uid] if accept else [], "Only the Condition can be defeated")
			suite.check(condition.zone == ("discard" if accept else "upgrade") and base.damage == 3 and decoy_upgrade.zone == "upgrade",
				"Renew heals the base for three whether the optional Condition is defeated")
		"IBH_095":
			_choose(suite, m, [ally.uid, reserve.uid, excluded.uid], [ally.uid], "The cost defeats a friendly unit")
			_choose(suite, m, [reserve.uid], [reserve.uid], "Only a surviving friendly unit of power five or less can ready")
			suite.check(ally.zone == "discard" and not reserve.exhausted and excluded.exhausted, "The event readies only the selected eligible unit")
		"JTL_091":
			_choose(suite, m, [ally.uid, reserve.uid], [reserve.uid], "Apology Accepted sacrifices a friendly unit")
			suite.check(m.pending.get("min") == 0, "Granting Experience is optional after the sacrifice")
			_choose(suite, m, [ally.uid, foe.uid], [foe.uid] if accept else [], "Experience may be granted to either side's chosen unit")
			suite.check(reserve.zone == "discard" and foe.upgrades.size() == 2 * int(accept)
				and foe.upgrades.all(func(token): return token.name() == "Experience"), "The chosen unit gains the printed two Experience")
		"LAW_133":
			_choose(suite, m, [ally.uid, reserve.uid, foe.uid], [foe.uid], "Lost and Forgotten can defeat either side's non-leader")
			suite.check(foe.zone == "discard" and base.damage == 3 and excluded.in_play(), "The defeat heals exactly three from the friendly base")
		"LOF_223":
			_choose(suite, m, [foe.uid], [foe.uid], "Force Illusion first exhausts an enemy")
			_choose(suite, m, [ally.uid, reserve.uid], [ally.uid], "Force Illusion then gives a friendly unit Sentinel")
			suite.check(foe.exhausted and ally.has_kw("sentinel") and not reserve.has_kw("sentinel"), "The selected friendly unit alone gains Sentinel")
			m._expire("phase")
			suite.check(not ally.has_kw("sentinel"), "The granted Sentinel expires at the end of the phase")
		"SOR_041":
			suite.check(m.pending.get("player") == 1, "The opponent chooses its own unit")
			_choose(suite, m, [foe.uid], [foe.uid], "The opponent cannot choose a unit on the other side")
			suite.check(foe.zone == "discard" and ally.in_play(), "Power of the Dark Side defeats the opponent's selection")
		"TWI_140":
			_choose(suite, m, [ally.uid, reserve.uid], [ally.uid], "Self-Destruct first sacrifices a friendly unit")
			_choose(suite, m, [reserve.uid, foe.uid], [foe.uid], "Self-Destruct then allows either side's remaining units")
			suite.check(ally.zone == "discard" and foe.damage == 4, "The sacrifice deals exactly four damage")
		"TWI_221":
			_choose(suite, m, [ally.uid, reserve.uid], [ally.uid], "In Pursuit starts with the selected friendly unit")
			if accept:
				_choose(suite, m, [foe.uid], [foe.uid], "A successful exhaust allows one enemy to be exhausted")
			suite.check(ally.exhausted and foe.exhausted == accept, "The enemy is exhausted only if the friendly unit was ready")
	suite.check(m.pending.is_empty(), "%s completes its printed follow-up" % id)


static func _verify_token(suite, id: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _actor(suite, m, 0, "space")
	var ground := _actor(suite, m, 0)
	var foe := _actor(suite, m, 1, "space")
	var eligible := [ally.uid, ground.uid, foe.uid]
	var token_name := "X-Wing"
	var count := 1
	match id:
		"ASH_091":
			token_name = "Mandalorian"
		"HMW_241":
			token_name = "Beast"
		"JTL_122":
			var another := _actor(suite, m, 0, "space")
			var exhausted := _actor(suite, m, 0, "space")
			exhausted.exhausted = true
			eligible = [ally.uid, another.uid]
			count = 2 if accept else 0
		"SEC_177":
			token_name = "Spy"
			ally.exhausted = true
			ally.entered_phase = m.phase_serial - 1
			foe.exhausted = true
			foe.entered_phase = m.phase_serial - 1
			m.attacked_with[1].append(foe.uid)
			eligible = [ally.uid]
	_play(suite, m, id)
	if id in ["JTL_122", "SEC_177"]:
		suite.check(m.pending.get("min") == 0, "%s allows the player to decline the target(s)" % id)
		_choose(suite, m, eligible, eligible if accept else [], "%s applies the printed arena or activity restrictions" % id)
		suite.check(ally.exhausted == (accept if id == "JTL_122" else not accept), "%s changes ready state only on acceptance" % id)
	var tokens: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == token_name)
	suite.check(tokens.size() == count and tokens.all(func(token): return token.exhausted),
		"%s creates exactly the printed count of exhausted %s tokens" % [id, token_name])
	match id:
		"ASH_091":
			suite.check(tokens.size() == 1 and tokens[0].has_kw("sentinel"), "Buy Time grants its Mandalorian Sentinel")
			m._expire("phase")
			suite.check(tokens.size() == 1 and not tokens[0].has_kw("sentinel"), "The granted Sentinel expires at phase end")
		"HMW_241":
			suite.check(m.pending.get("min") == 0 and m.submit_choice([foe.uid] if accept else [])
				and foe.zone == ("hand" if accept else "space"), "Howl offers an optional bounce after creating the Beast")
		"JTL_076":
			suite.check(m.pending.get("min") == 0, "Shielding another unit is optional")
			_choose(suite, m, eligible, [foe.uid] if accept else [], "The created X-Wing is excluded from the Shield options")
			suite.check(foe.shield_count() == int(accept), "The chosen unit receives one Shield only on acceptance")
	suite.check(m.pending.is_empty(), "%s resolves its token and follow-up choice" % id)


static func _verify_board(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _actor(suite, m, 0)
	var other := _actor(suite, m, 0, "space")
	var foe := _actor(suite, m, 1)
	var ship := _actor(suite, m, 1, "space")
	var top: Array = m.players[0].deck.slice(0, 2)
	var base: CardInst = m.players[0].base
	base.damage = 2
	match id:
		"ASH_185":
			ally.data["power"] = 4 if enabled else 3
			foe.data["power"] = 4
		"JTL_209":
			ally.exhausted = true
			other.exhausted = true
			ship.exhausted = true
			if enabled:
				_actor(suite, m, 1, "space")
		"LOF_127":
			ally.data["traits"] = ["creature"]
			foe.data["traits"] = ["creature"]
		"LOF_141":
			if enabled:
				ally.data["traits"] = ["force"]
			ship.data["traits"] = ["vehicle"]
		"LOF_216":
			m.defeat(_actor(suite, m, 0 if enabled else 1))
			m.pump()
		"SEC_125":
			if not enabled:
				m.defeat(other)
				m.pump()
	_play(suite, m, id)
	match id:
		"ASH_151":
			suite.check(base.damage == 7 and m.players[1].base.damage == 0
				and [ally, other, foe, ship].all(func(unit): return unit.damage == 5),
				"Operation Cinder deals five to the friendly base and each unit on both sides")
		"ASH_185", "SEC_125":
			suite.check(top.size() == 2 and top.all(func(card): return card.zone == ("hand" if enabled else "deck")),
				"%s draws exactly two only with the printed board condition" % id)
		"HMW_217":
			suite.check(foe.damage + ship.damage == 3 and (foe.damage == 0 or ship.damage == 0)
				and ally.damage == 0 and other.damage == 0 and m.pending.is_empty(),
				"The random effect deals three to one enemy automatically and excludes friendly units")
		"JTL_209":
			suite.check(other.exhausted != enabled and ally.exhausted and ship.exhausted,
				"It's a Trap readies only friendly space units when the enemy controls more in space")
		"LOF_127":
			suite.check(ally.power() == 5 and ally.max_hp() == 12 and foe.power() == 3 and other.max_hp() == 10,
				"Rampage gives the +2/+2 only to friendly Creatures")
			m._expire("phase")
			suite.check(ally.power() == 3 and ally.max_hp() == 10, "The Rampage buff expires at phase end")
		"LOF_141":
			suite.check(foe.damage == 2 and ship.damage == 0 and ally.damage == 0 and other.damage == 0
				and top[0].zone == ("hand" if enabled else "deck") and top[1].zone == "deck",
				"Death Field hurts only enemy non-Vehicles and draws one with a friendly Force unit")
		"LOF_216":
			if enabled:
				suite.check(m.pending.get("min") == 0 and m.submit_choice([foe.uid]), "The Shield can be given to a unit on either side")
			suite.check(m.players[0].force_token == enabled and foe.shield_count() == int(enabled),
				"The Force and optional Shield require a friendly unit to have left play")
		"SEC_091":
			_choose(suite, m, [ally.uid, other.uid], [ally.uid], "Corporate Warmongering selects a friendly unit")
			suite.check(ally.power() == 6 and ally.max_hp() == 13 and other.power() == 4 and other.max_hp() == 11
				and foe.power() == 3 and foe.max_hp() == 10, "Corporate Warmongering gives +3/+3 to the target and +1/+1 to each other friendly unit")
			m._expire("phase")
			suite.check(ally.power() == 3 and other.max_hp() == 10, "Both Warmongering buffs expire at phase end")
	suite.check(m.pending.is_empty(), "%s finishes its effect on the board" % id)


static func _verify_capture(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var hand: CardInst = suite.put_in_hand(m, id)
	var guard := _actor(suite, m, 0)
	var ship := _actor(suite, m, 0, "space")
	var captive := _actor(suite, m, 1)
	var decoy := _actor(suite, m, 1, "space")
	var commander: CardInst = m.players[1].leader
	commander.deployed = true
	m._put_in_play(commander, "ground", false)
	var ready: int = m.players[0].ready_resources()
	var units_before: int = m.players[0].units.size()
	suite.check(m.do_action({"a": "play", "uid": hand.uid}), "%s plays through its normal action" % id)
	if id == "SHD_120":
		guard = hand
	else:
		_choose(suite, m, [guard.uid, ship.uid], [guard.uid], "A friendly unit in either arena can serve as the captor")
	var discount := units_before if id == "TS26_061" else 0
	suite.check(m.players[0].ready_resources() == ready - maxi(0, hand.cost() - discount),
		"%s pays the printed cost, with Encircle counting only friendly units" % id)
	_choose(suite, m, [captive.uid], [captive.uid], "%s excludes opposing leaders and space units from a ground capture" % id)
	suite.check(captive.zone == "captured" and captive.flags.get("guard") == guard.uid
		and decoy.in_play() and commander.in_play(), "Only the chosen captive is held by the selected unit")
	m.defeat(guard)
	m.pump()
	suite.check(captive.in_play() and captive.exhausted and captive.controller == 1 and m.pending.is_empty(),
		"The captive returns exhausted to its owner after the guard is defeated")


static func _verify_lando_capture(suite, accepted: bool) -> void:
	var m: Match = suite.funded_match()
	var lando: CardInst = suite.put_in_hand(m, "SEC_068")
	var hostage := _actor(suite, m, 0)
	var captor := _actor(suite, m, 1, "space")
	var leader: CardInst = m.players[0].leader
	leader.deployed = true
	m._put_in_play(leader, "ground", false)
	var base: CardInst = m.players[0].base
	base.damage = 8
	suite.check(m.do_action({"a": "play", "uid": lando.uid}) and m.pending.get("min") == 0,
		"Lando offers an optional choice immediately after being played")
	_choose(suite, m, [captor.uid], [captor.uid] if accepted else [], "The first selection is an enemy unit")
	if accepted:
		_choose(suite, m, [hostage.uid], [hostage.uid], "The second choice excludes Lando and friendly leaders")
	suite.check(base.damage == (2 if accepted else 8) and hostage.zone == ("captured" if accepted else "ground")
		and (not accepted or hostage.flags.get("guard") == captor.uid) and m.pending.is_empty(),
		"Lando heals the friendly base by six and the enemy holds the selected unit only if accepted")
	var power := lando.printed_power()
	m.deal_damage(lando, 1, captor)
	m.pump()
	suite.check(lando.has_kw("grit") and lando.power() == power + 1, "Lando gains power from damage through printed Grit")


static func _verify_sequence(suite, id: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _actor(suite, m, 0)
	var ship := _actor(suite, m, 0, "space")
	var foe := _actor(suite, m, 1)
	var rival := _actor(suite, m, 1)
	var distant := _actor(suite, m, 1, "space")
	var own_base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	var units := [ally.uid, ship.uid, foe.uid, rival.uid, distant.uid]
	var cheap: CardInst
	var expensive: CardInst
	var proof: CardInst
	if id == "ASH_232":
		cheap = m._new_inst("SOR_069", 1)
		expensive = m._new_inst("SOR_069", 1)
		cheap.data = cheap.data.merged({"cost": 2}, true)
		expensive.data = expensive.data.merged({"cost": 3}, true)
		m.attach_upgrade(cheap, foe)
		m.attach_upgrade(expensive, foe)
	if id == "IBH_052":
		foe.data["cost"] = 6
		distant.data["cost"] = 7
	if id in ["SEC_074", "SEC_129", "SEC_234"]:
		m.players[0].hand.clear()
		proof = suite.put_in_hand(m, "SOR_095")
		proof.data = proof.data.merged({"aspects": [{"SEC_074": "vigilance", "SEC_129": "command", "SEC_234": "cunning"}[id]]}, true)
		ally.damage = 5
		foe.damage = 5
	_play(suite, m, id)
	match id:
		"ASH_232":
			_choose(suite, m, [cheap.uid], [cheap.uid], "The event can return an upgrade costing up to two")
			_choose(suite, m, units, [ally.uid], "After returning the upgrade, the event can Shield any unit")
			suite.check(cheap.zone == "hand" and expensive.attached_to == foe and ally.shield_count() == 1,
				"Full of Surprises returns only the cheaper upgrade and gives exactly one Shield")
		"HMW_194":
			var beasts: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "Beast")
			suite.check(beasts.size() == 1 and beasts[0].exhausted, "Run Amok first creates an exhausted Beast")
			_choose(suite, m, [ally.uid, beasts[0].uid], [ally.uid], "First damage goes to a friendly ground unit")
			_choose(suite, m, [foe.uid, rival.uid], [foe.uid], "Second damage goes to an enemy ground unit")
			suite.check(ally.damage == 1 and foe.damage == 1 and rival.damage == 0 and ship.damage == 0 and distant.damage == 0,
				"Run Amok deals exactly one to each selection")
		"IBH_052":
			_choose(suite, m, [ally.uid, ship.uid, foe.uid, rival.uid], [foe.uid], "Watch This allows a non-leader with cost six or less")
			suite.check(foe.zone == "hand" and rival.exhausted and not ally.exhausted and not distant.exhausted,
				"Watch This returns the selected unit and exhausts only enemies in its original arena")
		"JTL_253":
			suite.check(m.pending.get("min") == 0, "The ground bonus is optional")
			_choose(suite, m, [ally.uid, foe.uid, rival.uid], [ally.uid] if accept else [], "The first bonus is for a ground target")
			suite.check(m.pending.get("min") == 0, "The space bonus is independently optional")
			_choose(suite, m, [ship.uid, distant.uid], [] if accept else [distant.uid], "The second bonus is for a space target")
			suite.check(ally.power() == (5 if accept else 3) and ally.max_hp() == (12 if accept else 10)
				and distant.power() == (3 if accept else 5) and distant.max_hp() == (10 if accept else 12),
				"Coordinated Front gives exactly the accepted +2/+2 bonus")
			m._expire("phase")
			suite.check(ally.power() == 3 and distant.power() == 3, "Coordinated Front's bonuses expire at phase end")
		"SEC_074", "SEC_129", "SEC_234":
			_choose(suite, m, units.duplicate(), [ally.uid], "The first target can be any unit")
			suite.check(m.pending.get("kind") == "disclose" and m.pending.get("min") == 0
				and m.pending.get("options") == [proof.uid] and m.submit_choice([proof.uid] if accept else []),
				"The second effect requires optional disclosure of the printed aspect")
			if accept:
				suite.check(m.pending.get("player") == 1 and m.submit_choice([]), "The opponent can inspect the revealed card")
				units.erase(ally.uid)
				_choose(suite, m, units, [foe.uid], "The second application must target a different unit")
			if id == "SEC_074":
				suite.check(ally.damage == 2 and foe.damage == (2 if accept else 5) and ship.damage == 0,
					"Relief Request heals three from each selected unit")
			elif id == "SEC_129":
				suite.check(ally.power() == 5 and ally.max_hp() == 12 and foe.power() == (5 if accept else 3)
					and foe.max_hp() == (12 if accept else 10), "Thunderous Applause gives each selected unit exactly +2/+2")
				m._expire("phase")
				suite.check(ally.power() == 3 and foe.max_hp() == 10, "Both bonuses expire at phase end")
			else:
				suite.check(ally.exhausted and foe.exhausted == accept and not ship.exhausted,
					"Bog Down in Procedure exhausts only the first target and the second target after disclosing")
		"LAW_208", "TWI_171":
			_choose(suite, m, units, [foe.uid], "%s deals its first two damage to any unit" % id)
			var allowed := [ally.uid, rival.uid]
			if id == "LAW_208":
				allowed.append_array([own_base.uid, enemy_base.uid])
				_choose(suite, m, allowed, [rival.uid] if accept else [enemy_base.uid], "Collateral Damage may then hit a same-arena unit or either base")
				suite.check(rival.damage == 2 * int(accept) and enemy_base.damage == 2 * int(not accept),
					"Collateral Damage deals exactly two to the second selection")
			else:
				suite.check(m.pending.get("min") == 0, "Grenade Strike's second target is optional")
				_choose(suite, m, allowed, [rival.uid] if accept else [], "Grenade Strike only offers a different unit in the same arena")
				suite.check(rival.damage == int(accept) and enemy_base.damage == 0, "Grenade Strike deals one to the optional second unit")
			suite.check(foe.damage == 2 and ship.damage == 0 and distant.damage == 0, "The first damage and arena restrictions are preserved")
	suite.check(m.pending.is_empty(), "%s completes its printed sequence" % id)


static func _verify_leader_discount(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _actor(suite, m, 0)
	var ship := _actor(suite, m, 0, "space")
	var foe := _actor(suite, m, 1)
	var sentry := _actor(suite, m, 1)
	var leader: CardInst = m.players[0 if enabled else 1].leader
	leader.deployed = true
	m._put_in_play(leader, "ground", false)
	if id == "TS26_047":
		ally.damage = 5
	if id == "TS26_083":
		sentry.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
		m.attach_token(foe, "shield")
	var ready: int = m.players[0].ready_resources()
	var cost := _play(suite, m, id)
	suite.check(m.players[0].ready_resources() == ready - maxi(0, cost - int(enabled)),
		"%s costs one less per friendly deployed leader" % id)
	match id:
		"TS26_047":
			suite.check(m.submit_choice([ally.uid]) and m.pending.get("options") == [3, 2, 1, 0]
				and m.submit_choice([2]) and ally.damage == 3 and ally.shield_count() == 1,
				"Take Cover allows up to three healing and then shields the same unit")
		"TS26_060":
			suite.check(m.pending.get("max") == 3 and m.pending.get("min") == 0
				and m.submit_choice([ally.uid, ship.uid, foe.uid]) and sentry.upgrades.is_empty()
				and [ally, ship, foe].all(func(unit): return unit.upgrades.size() == 1 and unit.upgrades[0].name() == "Experience"),
				"Take Charge gives one Experience apiece to up to three distinct units")
		"TS26_071":
			suite.check(m.submit_choice([foe.uid]) and foe.damage == 3 and sentry.damage == 0,
				"Take Action deals exactly three to the selected unit")
		"TS26_083":
			suite.check(m.submit_choice([ally.uid]) and m.submit_choice([foe.uid]) and foe.shield_count() == 0
				and foe.damage == 5 and ally.power() == 3 and not ally.has_kw("saboteur"),
				"Take Aim gives +2 power and Saboteur before defenders are chosen and only for that attack")
	suite.check(m.pending.is_empty(), "%s resolves its discounted event" % id)


static func _verify_fresh_unit(suite, cost: int) -> void:
	var m: Match = suite.funded_match()
	var old := _actor(suite, m, 0)
	old.exhausted = true
	var unit: CardInst = suite.put_in_hand(m, "SOR_095")
	unit.data = unit.data.merged({"cost": cost}, true)
	suite.check(m.do_action({"a": "play", "uid": unit.uid}) and unit.exhausted,
		"Undercover Operation starts with a freshly played exhausted unit")
	m.active = 0
	_play(suite, m, "SEC_236")
	_choose(suite, m, [unit.uid], [unit.uid], "Undercover Operation targets only a unit played this phase")
	var spies: Array = m.players[0].units.filter(func(card): return card.is_token and card.name() == "Spy")
	suite.check(not unit.exhausted and old.exhausted and spies.size() == int(cost == 3)
		and spies.all(func(card): return card.exhausted) and m.pending.is_empty(),
		"Undercover Operation readies the fresh unit and creates a Spy only at cost three or less")


static func _verify_unit_damage(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _actor(suite, m, 0)
	var friendly_ship := _actor(suite, m, 0, "space")
	var foe := _actor(suite, m, 1)
	var hostile_ship := _actor(suite, m, 1, "space")
	var enemy_base: CardInst = m.players[1].base
	var event: CardInst = suite.put_in_hand(m, id)
	var amount := 3
	var targets := [foe.uid, hostile_ship.uid]
	match id:
		"HMW_114":
			foe.data["hp"] = 2
			if enabled:
				ally.grant_modifier({"kw": "overwhelm", "v": 1, "dur": "phase"})
			targets = [foe.uid]
		"HMW_151":
			var planet: CardInst = m.players[0].base if enabled else m.players[1].base
			planet.data = planet.data.merged({"traits": ["kashyyyk"]}, true)
		"HMW_192":
			amount = 2 if enabled else 0
			if enabled:
				ally.grant_modifier({"kw": "raid", "v": 2, "dur": "phase"})
		"LAW_168":
			targets = [foe.uid]
			amount = 4
		"SOR_151":
			ally.damage = 3 if enabled else 0
			amount = ally.damage + 1
	suite.check(m.do_action({"a": "play", "uid": event.uid}), "%s plays normally" % id)
	var uses_unit := id != "HMW_151" or enabled
	if uses_unit:
		_choose(suite, m, [ally.uid, friendly_ship.uid], [ally.uid], "%s lets either friendly unit supply the damage" % id)
		_choose(suite, m, targets, [foe.uid], "%s accurately limits the damaged target's side and arena" % id)
		if id == "HMW_114":
			suite.check(foe.zone == "discard" and enemy_base.damage == int(enabled), "Breach sends excess damage to the enemy base only with Overwhelm")
		else:
			suite.check(foe.damage == amount and enemy_base.damage == 0, "%s uses the exact printed damage amount" % id)
		if amount > 0:
			var recorded := m.events.any(func(entry):
				return entry.get("t") == "damage" and entry.get("uid") == foe.uid and entry.get("src") == ally.uid)
			suite.check(recorded, "The friendly unit is the source of the non-combat damage")
	if id == "LAW_168":
		suite.check(ally.upgrades.size() == 1 and ally.upgrades[0].name() == "Experience" and ally.power() == 4,
			"Haymaker counts the Experience in the source's new power")
	if id == "HMW_151":
		suite.check(event.zone == "resource" and event.exhausted and foe.damage == 3 * int(enabled),
			"Overgrowth resources itself regardless of the location condition for damage")
	suite.check(m.pending.is_empty() and not ally.exhausted and hostile_ship.damage == 0,
		"%s resolves fully without initiating an attack" % id)


static func _verify_tactics(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _actor(suite, m, 0)
	var reserve := _actor(suite, m, 0)
	var ship := _actor(suite, m, 0, "space")
	var foe := _actor(suite, m, 1)
	var second := _actor(suite, m, 1)
	var hostile_ship := _actor(suite, m, 1, "space")
	var readiness: int = m.players[0].ready_resources()
	var base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	base.damage = 7
	match id:
		"ASH_257":
			ally.data["traits"] = ["force", "mandalorian"]
		"HMW_193":
			if enabled:
				base.data = base.data.merged({"traits": ["endor"]}, true)
		"HMW_240":
			base.data = base.data.merged({"traits": ["tatooine"] if enabled else []}, true)
			foe.exhausted = true
			hostile_ship.exhausted = true
			ally.exhausted = true
		"SHD_229":
			ally.data["traits"] = ["underworld"] if enabled else []
			foe.data["traits"] = ["underworld"]
		"TWI_072":
			foe.data["power"] = 7
			second.data["power"] = 7
	var cost := _play(suite, m, id)
	match id:
		"ASH_257":
			suite.check(m.pending.get("options") == [0, 1] and m.submit_choice([int(enabled)]), "Choose Your Path offers both printed modes")
			var tokens: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "Mandalorian")
			var equipped := tokens.all(func(token):
				return token.exhausted and token.shield_count() == 1 and token.upgrades.size() == 2 and token.upgrades[-1].name() == "Advantage")
			suite.check(base.damage == (7 if enabled else 2) and tokens.size() == int(enabled) and equipped,
				"The selected eligible path heals five or creates one Mandalorian with Advantage in addition to its printed Shield")
		"HMW_193":
			_choose(suite, m, [foe.uid, second.uid, hostile_ship.uid], [foe.uid], "Nightfall first deals one to an enemy unit")
			if enabled:
				suite.check(m.pending.get("min") == 0 and m.submit_choice([ally.uid])
					and m.submit_choice([enemy_base.uid]), "Nightfall optionally grants an attack with an Endor base")
			suite.check(foe.damage == 1 and enemy_base.damage == 5 * int(enabled) and ally.power() == 3,
				"The Endor attack adds two power for that attack only")
		"HMW_240":
			var option := int(enabled)
			suite.check(m.players[0].ready_resources() == readiness - cost + int(enabled)
				and m.pending.get("labels") == ["Ground", "Space"] and m.submit_choice([option]),
				"Sandstorm can affect either arena and costs one less with a Tatooine base")
			var selected := hostile_ship if enabled else foe
			var excluded := foe if enabled else hostile_ship
			suite.check(selected.upgrades.size() == 1 and selected.upgrades[0].name() == "Weakness"
				and excluded.upgrades.is_empty() and second.upgrades.is_empty() and ally.upgrades.is_empty(),
				"Only exhausted enemy units in the selected arena gain Weakness")
		"SHD_229":
			if enabled:
				_choose(suite, m, [ally.uid], [ally.uid], "Ma Klounkee can return only a friendly non-leader Underworld unit")
				suite.check(m.submit_choice([foe.uid]), "The successful return enables a new damage target")
			suite.check(foe.damage == 3 * int(enabled) and ally.zone == ("hand" if enabled else "ground"),
				"Ma Klounkee deals three only after the eligible unit returns")
		"SOR_106":
			_choose(suite, m, [ally.uid, reserve.uid, ship.uid], [ally.uid], "The first pattern bonus selects any friendly unit")
			_choose(suite, m, [reserve.uid, ship.uid], [reserve.uid], "The second banner cannot repeat the first target")
			_choose(suite, m, [ship.uid], [ship.uid], "The third banner excludes both previous targets")
			suite.check(ally.power() == 6 and ally.max_hp() == 13 and reserve.power() == 5 and reserve.max_hp() == 12
				and ship.power() == 4 and ship.max_hp() == 11 and foe.power() == 3,
				"Attack Pattern Delta applies +3/+3, +2/+2, and +1/+1 to three different friendlies")
			m._expire("phase")
			suite.check([ally, reserve, ship].all(func(unit): return unit.power() == 3 and unit.max_hp() == 10),
				"Attack Pattern Delta expires with the phase")
		"TWI_072":
			_choose(suite, m, [ally.uid, reserve.uid, ship.uid], [ally.uid], "High Ground selects one friendly unit")
			m.active = 1
			var victim := ally if enabled else reserve
			suite.check(m.do_action({"a": "attack", "uid": foe.uid, "target": victim.uid})
				and victim.damage == (3 if enabled else 7) and foe.power() == 7,
				"High Ground deducts four power only from attackers of the selected target")
			m._expire("phase")
			m.active = 1
			suite.check(m.do_action({"a": "attack", "uid": second.uid, "target": ally.uid})
				and (ally.zone == "discard" if enabled else ally.damage == 7), "The protection expires at phase end")
	suite.check(m.pending.is_empty(), "%s completes its full printed sequence" % id)
