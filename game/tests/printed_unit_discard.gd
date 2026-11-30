extends RefCounted

const Zones = preload("res://tests/printed_unit_zones.gd")
const Attacks = preload("res://tests/printed_attack_choices.gd")
const RECOVERY := ["LAW_163", "LAW_174", "LAW_238", "TWI_216"]
const PLAYED := ["HMW_230", "HMW_222", "HMW_177", "HMW_255"]
const KEYWORDS := {"TWI_216": {"saboteur": 1}, "HMW_230": {"raid": 6}, "HMW_222": {"saboteur": 1}}


static func run(suite, verify_keywords: Callable) -> void:
	for id in RECOVERY + PLAYED + ["SOR_188", "HMW_108"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			if id in RECOVERY:
				_recovery(suite, id, true)
				_recovery(suite, id, false)
			elif id in PLAYED:
				_when_played(suite, id, 0)
				_when_played(suite, id, 1)
				if id in ["HMW_230", "HMW_177", "HMW_255"]:
					_when_played(suite, id, 2)
			elif id == "SOR_188":
				_chopper(suite, true)
				_chopper(suite, false)
			else:
				_first_legion(suite)
			if KEYWORDS.has(id):
				verify_keywords.call(suite, id, KEYWORDS[id]), ids)


static func _recovery(suite, id: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.add_unit(m, 0, id)
	var foe := Attacks._actor(suite, m, 1, "ground")
	var ship := Attacks._actor(suite, m, 1, "space")
	var base: CardInst = m.players[1].base
	var draw: CardInst = m.players[0].deck[0]
	var chosen := Zones._discard(m, "SOR_095" if id in ["LAW_163", "TWI_216"] else "SOR_126")
	chosen.data = chosen.data.merged({"power": 7, "traits": ["clone"], "aspects": ["aggression"]}, true)
	var decoy := Zones._discard(m, "SOR_126" if id == "LAW_163" else "SOR_095")
	decoy.data = decoy.data.merged({"traits": [], "aspects": []}, true)
	var foreign := Zones._discard(m, "SOR_095", 1)
	foreign.data = foreign.data.merged({"traits": ["clone"], "aspects": ["aggression"]}, true)
	var attack_power := source.power(true)
	if id == "TWI_216":
		var event: CardInst = suite.put_in_hand(m, "SOR_126")
		suite.check(m.do_action({"a": "play", "uid": event.uid}), "Playing an event triggers Fives")
	elif id == "LAW_163" and not accept:
		m.players[0].discard.erase(chosen)
		suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": base.uid})
			and m.pending.is_empty() and foe.damage == 0 and ship.damage == 0, "Sarlacc needs a unit in its own discard pile")
		return
	else:
		suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": base.uid}), "%s resolves its attack trigger" % id)
	var options: Array = m.pending.get("options", [])
	suite.check(chosen.uid in options and foreign.uid not in options
		and (decoy.uid in options) == (id == "LAW_238"), "%s only offers eligible cards from its discard pile" % id)
	if not accept:
		suite.check(m.submit_choice([]) and chosen.zone == "discard" and draw not in m.players[0].hand
			and m.players[0].credits == 0 and base.damage == (0 if id == "TWI_216" else attack_power),
			"%s may decline and receives no follow-up" % id)
		return
	suite.check(m.submit_choice([chosen.uid]) and chosen.zone == "deck" and m.players[0].deck[-1] == chosen,
		"%s puts the exact chosen card on the bottom" % id)
	match id:
		"LAW_163":
			suite.check(m.pending.get("options") == [foe.uid] and m.submit_choice([foe.uid])
				and foe.damage == 7 and ship.damage == 0 and base.damage == attack_power,
				"Sarlacc hits an enemy ground unit for the chosen unit's power")
		"LAW_174":
			suite.check(base.damage == attack_power + 1 and m.players[0].base.damage == 0,
				"0-0-0 adds exactly one damage to the enemy base")
		"LAW_238":
			suite.check(m.players[0].credits == 1 and base.damage == attack_power, "Sandcrawler creates exactly one Credit")
		"TWI_216":
			suite.check(draw in m.players[0].hand, "Fives draws the original top card")


static func _when_played(suite, id: String, scenario: int) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, id)
	var friend := Attacks._actor(suite, m, 0, "ground")
	var foe := Attacks._actor(suite, m, 1, "ground")
	var ship := Attacks._actor(suite, m, 1, "space")
	var home: CardInst = m.players[0].base
	var enemy: CardInst = m.players[1].base
	home.data = home.data.merged({"traits": []}, true)
	enemy.data = enemy.data.merged({"traits": ["tatooine", "endor"]}, true)
	var cheap: CardInst
	var expensive: CardInst
	match id:
		"HMW_230", "HMW_177":
			var trait_name := "tusken" if id == "HMW_230" else "ewok"
			foe.data["traits"] = [trait_name]
			if scenario == 1:
				friend.data["traits"] = [trait_name]
			elif scenario == 2:
				home.data["traits"] = ["tatooine" if id == "HMW_230" else "endor"]
		"HMW_222":
			if scenario == 1:
				home.data["traits"] = ["tatooine"]
			cheap = m._new_inst("HMW_081", 1)
			expensive = m._new_inst("HMW_081", 1)
			cheap.data = cheap.data.merged({"cost": 3, "abilities": []}, true)
			expensive.data = expensive.data.merged({"cost": 4, "abilities": []}, true)
			m.attach_upgrade(cheap, foe)
			m.attach_upgrade(expensive, ship)
		"HMW_255":
			friend.data["traits"] = ["ewok", "rebel"]
			foe.data["traits"] = ["rebel"]
	suite.check(m.do_action({"a": "play", "uid": source.uid}) and source.in_play(), "%s enters play normally" % id)
	if scenario == 0 and id != "HMW_255":
		suite.check(m.pending.is_empty() and not foe.exhausted and foe.damage == 0 and (cheap == null or cheap.attached_to == foe),
			"%s does not qualify from enemy traits or its own printed trait" % id)
		return
	var options: Array = m.pending.get("options", [])
	match id:
		"HMW_230":
			suite.check(foe.uid in options and friend.uid in options and ship.uid not in options
				and m.submit_choice([foe.uid]) and foe.exhausted and not friend.exhausted, "Raiding Party can exhaust a ground unit")
		"HMW_222":
			suite.check(options == [cheap.uid] and m.submit_choice([cheap.uid]) and cheap in m.players[1].hand
				and expensive.attached_to == ship, "Sandcrawler Sales Team returns only an upgrade costing three or less")
		"HMW_177":
			suite.check(home.uid in options and enemy.uid in options and m.submit_choice([home.uid])
				and m.pending.get("options", []).has(ship.uid) and friend.uid not in m.pending.get("options", [])
				and m.submit_choice([ship.uid]) and home.damage == 1 and enemy.damage == 0 and ship.damage == 1,
				"Adamant Ewoks may hit either base and an enemy unit in either arena")
		"HMW_255":
			suite.check(options == [friend.uid], "C-3PO first offers only Ewoks")
			suite.check(m.submit_choice([] if scenario == 0 else [friend.uid])
				and friend.uid in m.pending.get("options", []) and foe.uid in m.pending.get("options", []),
				"C-3PO independently offers both friendly and enemy Rebels")
			suite.check(m.submit_choice([] if scenario == 1 else [friend.uid])
				and friend.power() == (8 if scenario == 2 else 6) and friend.max_hp() == (24 if scenario == 2 else 22),
				"C-3PO can apply both bonuses to one dual-trait unit or decline either")
			m._expire("phase")
			suite.check(friend.power() == 4 and friend.max_hp() == 20, "Both C-3PO buffs expire after this phase")


static func _chopper(suite, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.add_unit(m, 0, "SOR_188")
	var spectre := Attacks._actor(suite, m, 0 if enabled else 1, "ground")
	spectre.data["traits"] = ["spectre"]
	var defender: PlayerState = m.players[1]
	m.move_to_resources(1, defender.deck[0])
	var reserve: CardInst = defender.resources[0]
	reserve.exhausted = false
	var top := m._new_inst("SOR_126" if enabled else "SOR_095", 1)
	top.zone = "deck"
	defender.deck.push_front(top)
	var own: CardInst = m.players[0].deck[0]
	var regular := source.power()
	suite.check(source.power(true) == regular + (1 if enabled else 0), "Chopper has Raid 1 only with another friendly Spectre")
	suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": defender.base.uid})
		and top == defender.discard[-1] and own == m.players[0].deck[0]
		and reserve.exhausted == enabled and defender.base.damage == regular + (1 if enabled else 0),
		"Chopper mills the defender and only an Event costs the defender a ready resource")


static func _first_legion(suite) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.add_unit(m, 0, "HMW_108")
	var friend := Attacks._actor(suite, m, 0, "ground")
	var foe := Attacks._actor(suite, m, 1, "ground")
	var opponent: PlayerState = m.players[1]
	var hand := m._new_inst("SOR_095", 1)
	hand.zone = "hand"
	opponent.hand.append(hand)
	var discarded := Zones._discard(m, "SOR_095", 1)
	m.move_to_resources(1, opponent.deck[0])
	var enemy_cards := [foe, hand, discarded, opponent.deck[0], opponent.resources[0]]
	for card in enemy_cards + [friend]:
		card.data = card.data.merged({"traits": ["trooper", "rebel"]}, true)
	suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": opponent.base.uid}), "The First Legion starts its attack")
	var trooper: int = m.pending.get("labels", []).find("Trooper")
	suite.check(trooper >= 0 and m.submit_choice([trooper]) and friend.has_trait("trooper"),
		"The First Legion names Trooper while friendly cards keep it")
	suite.check(enemy_cards.all(func(card): return not card.has_trait("trooper") and card.has_trait("rebel")),
		"The chosen trait is suppressed on enemy units and across hand, discard, deck, and resources")
	m.phase_serial += 1
	suite.check(enemy_cards.all(func(card): return card.has_trait("trooper")), "The named trait returns the following phase")
