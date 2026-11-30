extends RefCounted

const SEARCH := ["HMW_101", "SEC_211", "SOR_223", "TWI_257"]
const DISCARD := ["ASH_104", "JTL_121", "JTL_205", "LOF_125", "LOF_240", "TWI_040"]
const RESOURCE := ["SEC_183", "SEC_245", "SHD_075", "SHD_129"]


static func run(suite) -> void:
	for id in SEARCH + DISCARD + RESOURCE + ["SHD_205"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			var branches := [true] if id in ["JTL_121", "LOF_125", "SEC_245"] else [false, true]
			for enabled in branches:
				if id in SEARCH:
					_verify_search(suite, id, enabled)
				elif id in DISCARD:
					_verify_discard(suite, id, enabled)
				elif id in RESOURCE:
					_verify_resource(suite, id, enabled)
				else:
					_verify_wookiee(suite, enabled), ids)


static func _card(m: Match, id: String, owner: int, zone: String) -> CardInst:
	var card := m._new_inst(id, owner)
	card.zone = zone
	var ps: PlayerState = m.players[owner]
	match zone:
		"hand": ps.hand.append(card)
		"deck": ps.deck.push_front(card)
		"discard": ps.discard.append(card)
		"resource": ps.resources.append(card)
	return card


static func _unit(suite, m: Match, owner: int, arena := "ground") -> CardInst:
	var card: CardInst = suite.add_unit(m, owner, "SOR_237" if arena == "space" else "SOR_095")
	card.data = card.data.merged({"power": 3, "hp": 12, "traits": [], "abilities": []}, true)
	return card


static func _require_choices(suite, m: Match, offered: Array, picked: Array, note: String) -> void:
	var actual: Array = m.pending.get("options", []).duplicate()
	actual.sort()
	offered.sort()
	suite.check(actual == offered and m.submit_choice(picked), note)


static func _verify_search(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var event := _card(m, id, 0, "hand")
	var ally := _unit(suite, m, 0)
	var foe := _unit(suite, m, 1)
	for i in 4:
		_card(m, "SOR_095", 0, "deck")
	var ps: PlayerState = m.players[0]
	var original := ps.deck.duplicate()
	var first: CardInst = original[0]
	var second: CardInst = original[1]
	var third: CardInst = original[2]
	var proof: Array = []
	if id == "SEC_211":
		ps.hand.clear()
		ps.hand.append(event)
		second.data = second.data.merged({"aspects": []}, true)
		for aspects in [["cunning", "heroism"], ["cunning", "heroism"], ["cunning"]]:
			var document := _card(m, "SOR_095", 0, "hand")
			document.data = document.data.merged({"aspects": aspects}, true)
			proof.append(document.uid)
	if id == "SOR_223":
		first.data = first.data.merged({"cost": 3 if enabled else 4}, true)
		second.data = second.data.merged({"cost": 4}, true)
	if id == "TWI_257" and enabled:
		m.create_unit_token(0, "battle_droid")
		m.pump()
	suite.check(m.do_action({"a": "play", "uid": event.uid}), "%s plays normally" % id)
	match id:
		"HMW_101", "SEC_211":
			if id == "HMW_101":
				suite.check(m.submit_choice([ally.uid if enabled else foe.uid]), "Trust Yourself shields a chosen unit on either side")
				suite.check(ally.shield_count() == int(enabled) and foe.shield_count() == int(not enabled),
					"Only the chosen unit gains one Shield")
			_require_choices(suite, m, [first.uid, second.uid, third.uid], [second.uid], "The search reveals exactly the top three options to the effect's controller")
			suite.check(second.zone == "hand" and ps.deck[0] == original[3]
				and first in ps.deck.slice(-2) and third in ps.deck.slice(-2), "The selected card is drawn and the other two go to the bottom")
			if id == "SEC_211":
				suite.check(m.pending.get("min") == 0 and m.pending.get("options") == proof
					and not m.submit_choice(proof.slice(0, 2)) and m.submit_choice(proof if enabled else []),
					"Faith in Your Friends needs three Cunning and two Heroism icons for the optional disclosure")
				if enabled:
					suite.check(m.pending.get("player") == 1 and m.submit_choice([]), "The other player can inspect the disclosure")
				var tokens := ps.units.filter(func(unit): return unit.is_token and unit.name() == "Spy")
				suite.check(tokens.size() == 2 * int(enabled) and tokens.all(func(card): return card.exhausted),
					"The disclosure creates exactly two exhausted Spies")
		"SOR_223":
			suite.check(m.submit_choice([foe.uid]) and m.pending.get("options") == [0, 1]
				and m.submit_choice([1]) and m.submit_choice([0]), "The player selects a unit and stops after the second card")
			suite.check(foe.damage == 7 * int(enabled) and ps.deck[0] == third
				and first in ps.deck.slice(-2) and second in ps.deck.slice(-2) and ps.deck.size() == original.size(),
				"Don't Get Cocky uses the full revealed cost up to seven and bottoms all revealed cards")
		"TWI_257":
			suite.check(first.zone == "hand" and second.zone == "hand", "Private Manufacturing always draws two")
			if not enabled:
				suite.check(m.pending.get("min") == 2 and m.pending.get("max") == 2
					and m.submit_choice([second.uid, first.uid]) and ps.deck.slice(-2) == [second, first],
					"Without a token, two selected hand cards go to the bottom in chosen order")
			else:
				suite.check(first.zone == "hand" and second.zone == "hand", "A friendly token removes the hand penalty")
	suite.check(m.pending.is_empty(), "%s resolves its search and follow-up" % id)


static func _verify_discard(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var event := _card(m, id, 0, "hand")
	var host := _unit(suite, m, 0)
	var foe := _unit(suite, m, 1)
	var ready: int = m.players[0].ready_resources()
	var options: Array = []
	var desired: CardInst
	var other: CardInst
	match id:
		"ASH_104":
			if enabled:
				host.data["traits"] = ["force"]
			for i in 4:
				options.append(_card(m, "SOR_095", 0, "discard").uid)
			_card(m, "SOR_237", 0, "discard")
			_card(m, "JTL_069", 0, "discard")
		"JTL_121":
			desired = _card(m, "SOR_237", 0, "discard")
			_card(m, "SOR_095", 0, "discard")
			_card(m, "SOR_237", 1, "discard")
		"JTL_205":
			desired = _card(m, "SOR_095", 1 if enabled else 0, "discard")
			other = _card(m, "SOR_126", 0 if enabled else 1, "discard")
		"LOF_125", "LOF_240":
			desired = _card(m, "SOR_095", 0, "discard")
			desired.data = desired.data.merged({"traits": ["force"]}, true)
			_card(m, "SOR_095", 0, "discard")
			other = _card(m, "SOR_095" if id == "LOF_125" else "LOF_053", 0,
				"hand" if id == "LOF_125" else "discard")
			if id == "LOF_125":
				m.players[0].hand.assign([event, other])
		"TWI_040":
			m.rules.aspect_penalties = true
			desired = _card(m, "SOR_069", 1, "discard")
			desired.data = desired.data.merged({"aspects": ["vigilance", "villainy", "aggression"]}, true)
			m.players[0].hand.assign([event])
			if enabled:
				m.defeat(foe)
				m.pump()
			else:
				m.defeat(_unit(suite, m, 0))
				m.pump()
	var cost := m.play_cost(0, event)
	suite.check(m.do_action({"a": "play", "uid": event.uid}), "%s begins with ordinary event play" % id)
	match id:
		"ASH_104":
			var chosen := options.slice(0, 3) if enabled else []
			if enabled:
				for uid in chosen:
					suite.check(m.pending.get("min") == 0 and m.pending.get("max") == 1, "Dathomiri Magicks offers one optional unit at a time")
					_require_choices(suite, m, options.duplicate(), [uid], "Only the remaining discarded non-Vehicles costing two or less are eligible")
					options.erase(uid)
			else:
				_require_choices(suite, m, options, [], "The player may decline to play any eligible unit")
			suite.check(m.players[0].ready_resources() == ready - event.cost() + int(enabled)
				and m.players[0].units.size() == 1 + chosen.size()
				and chosen.all(func(uid): return m.card(uid).in_play() and m.card(uid).exhausted),
				"The Force gives the event discount and the selected units enter exhausted for free")
		"JTL_121":
			_require_choices(suite, m, [desired.uid], [desired.uid], "Salvage offers only an owned Vehicle in discard")
			suite.check(desired.in_play() and desired.damage == 1 and m.players[0].ready_resources() == ready - cost - desired.cost(),
				"Salvage pays the Vehicle's normal cost and deals one damage to it")
		"JTL_205":
			_require_choices(suite, m, [desired.uid, other.uid], [desired.uid], "Commence Patrol can select either discard pile and excludes itself")
			var tokens: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "X-Wing")
			suite.check(desired.zone == "deck" and m.players[desired.owner].deck[-1] == desired and other.zone == "discard"
				and tokens.size() == 1 and tokens[0].exhausted, "Bottoming the card creates exactly one exhausted X-Wing")
		"LOF_125":
			_require_choices(suite, m, [desired.uid], [desired.uid], "The Burden of Masters requires a Force unit in discard")
			_require_choices(suite, m, [other.uid], [other.uid], "After bottoming the Force unit, play a unit from hand")
			suite.check(m.players[0].deck[-1] == desired and other.in_play() and other.upgrades.size() == 2
				and other.upgrades.all(func(upgrade): return upgrade.name() == "Experience")
				and m.players[0].ready_resources() == ready - cost - other.cost(), "The recruit pays its cost and receives precisely two Experience")
		"LOF_240":
			suite.check(m.pending.get("min") == 0 and m.submit_choice([0] if enabled else []), "The Inquisitor's discard recovery is optional")
			if enabled:
				_require_choices(suite, m, [desired.uid], [desired.uid], "The first recovery requires a Force unit")
				_require_choices(suite, m, [other.uid], [other.uid], "The second recovery requires a Lightsaber upgrade")
			suite.check(desired.zone == ("hand" if enabled else "discard") and other.zone == desired.zone,
				"The selected unit and upgrade both return to hand")
		"TWI_040":
			if enabled:
				_require_choices(suite, m, [desired.uid], [desired.uid], "A Fine Addition can play an upgrade from the opposing discard pile")
				suite.check(m.submit_choice([host.uid]) and desired.attached_to == host and desired.controller == 0
					and m.players[0].ready_resources() == ready - cost - desired.cost(),
					"A Fine Addition pays only printed cost and ignores the opposing upgrade's aspects")
			else:
				suite.check(desired.zone == "discard" and host.upgrades.is_empty(), "A friendly defeat alone does not enable the upgrade")
	suite.check(m.pending.is_empty(), "%s resolves its full discard sequence" % id)


static func _verify_resource(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _unit(suite, m, 0)
	var foe := _unit(suite, m, 1)
	var other := _unit(suite, m, 1, "space")
	var reserve: CardInst = m.players[0].deck[0]
	var event := _card(m, id, 0, "hand")
	var using_resources := enabled and id != "SEC_245"
	if using_resources:
		m.move_to_resources(0, event)
	var ready: int = m.players[0].ready_resources()
	match id:
		"SEC_183":
			ally.damage = 1
			foe.damage = 2
			if enabled:
				suite.check(m.do_action({"a": "deploy"}) and m.pending.get("options") == [event.uid] and m.submit_choice([event.uid])
					and reserve.zone == "resource" and reserve.exhausted, "Plot plays the event at deployment and replaces it with the top card")
			else:
				suite.check(m.do_action({"a": "play", "uid": event.uid}), "Topple the Summit can be played from hand")
			suite.check(ally.damage == 4 and foe.damage == 5 and other.damage == 0
				and m.players[0].ready_resources() == ready - event.cost(), "Topple the Summit deals three to every already damaged unit")
		"SEC_245":
			var plot := _card(m, "SEC_053", 0, "resource")
			plot.data = plot.data.merged({"cost": 2}, true)
			var unqualified := _card(m, "SOR_126", 0, "resource")
			var resources: int = m.players[0].resources.size()
			ready = m.players[0].ready_resources()
			suite.check(m.do_action({"a": "play", "uid": event.uid}), "When Has Become Now plays its event")
			_require_choices(suite, m, [plot.uid], [plot.uid], "Only a resource with Plot may be played")
			suite.check(plot.zone == "discard" and reserve.zone == "resource" and reserve.exhausted
				and m.players[0].resources.size() == resources and unqualified.zone == "resource"
				and m.players[0].ready_resources() == ready - event.cost() - plot.cost(),
				"The event pays the Plot card's cost and replaces it with the top card")
		"SHD_075", "SHD_129":
			var recruit := _card(m, "SOR_095", 0, "hand")
			ally.damage = 4
			foe.data["power"] = 0
			suite.check(m.do_action({"a": "smuggle" if enabled else "play", "uid": event.uid}), "%s plays through the selected route" % id)
			var price := (3 if id == "SHD_075" else 2) if enabled else event.cost()
			if id == "SHD_075":
				suite.check(m.submit_choice([ally.uid]) and ally.damage == 2 and ally.upgrades.size() == 1
					and ally.upgrades[0].name() == "Experience", "Covert Strength heals two and gives an Experience to the same unit")
			else:
				suite.check(m.submit_choice([recruit.uid]) and recruit.in_play() and recruit.has_kw("ambush")
					and m.submit_choice([foe.uid]) and foe.damage == recruit.power() and recruit.exhausted,
					"Timely Intervention plays a unit normally and Ambush lets it attack")
				price += recruit.cost()
				m._expire("phase")
				suite.check(not recruit.has_kw("ambush"), "The Ambush grant expires at phase end")
			suite.check(event.zone == "discard" and m.players[0].ready_resources() == ready - price
				and reserve.zone == ("resource" if enabled else "deck") and (not enabled or reserve.exhausted),
				"Smuggle pays its printed price and replaces the event resource only when used")
	suite.check(m.pending.is_empty(), "%s resolves its full resource sequence" % id)


static func _verify_wookiee(suite, choose_attack: bool) -> void:
	var m: Match = suite.funded_match()
	var event := _card(m, "SHD_205", 0, "hand")
	var ally := _unit(suite, m, 0)
	var foe := _unit(suite, m, 1)
	ally.data["traits"] = ["wookiee"]
	ally.exhausted = true
	for i in 7:
		m.players[0].resources[i].exhausted = true
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "play", "uid": event.uid}) and m.pending.get("player") == 1
		and m.pending.get("options") == [0, 1] and m.submit_choice([int(choose_attack)]),
		"The opponent chooses which reward the player may use")
	if choose_attack:
		suite.check(m.pending.get("player") == 0 and m.submit_choice([ally.uid]) and m.submit_choice([foe.uid])
			and foe.damage == 5 and ally.power() == 3 and ally.exhausted, "The chosen Wookiee readies and attacks with two additional power")
	else:
		var resources: Array = m.pending.get("options", [])
		suite.check(m.pending.get("player") == 0 and m.pending.get("min") == 0 and m.pending.get("max") == 6
			and m.submit_choice(resources.slice(0, 6)) and m.players[0].ready_resources() == ready - event.cost() + 6
			and foe.damage == 0 and ally.exhausted, "The player may ready exactly the selected six resources without an attack")
	suite.check(m.pending.is_empty(), "The selected Wookiee outcome resolves fully")
