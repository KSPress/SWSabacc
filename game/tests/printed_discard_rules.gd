extends RefCounted

const HAND := ["JTL_207", "LOF_226", "SEC_230", "SEC_178", "SHD_181", "SHD_244", "TWI_223", "SOR_175", "SOR_167"]
const DECK := ["SOR_204", "LAW_173", "SOR_042"]


static func run(suite) -> void:
	for id in HAND + DECK:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			if id in HAND:
				_verify_hand(suite, id, true)
				if id in ["SEC_230", "SEC_178", "SOR_175", "SOR_167"]:
					_verify_hand(suite, id, false)
			else:
				_verify_deck(suite, id, true)
				if id != "SOR_042":
					_verify_deck(suite, id, false), ids)


static func _card(m: Match, id: String, player: int, zone: String) -> CardInst:
	var card := m._new_inst(id, player)
	card.zone = zone
	if zone == "hand":
		m.players[player].hand.append(card)
	else:
		m.players[player].deck.push_front(card)
	return card


static func _spy_count(m: Match) -> int:
	return m.players[0].units.filter(func(card): return card.is_token and card.name() == "Spy").size()


static func _verify_hand(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var base: CardInst = m.players[1].base
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var foe: CardInst = suite.add_unit(m, 1, "SOR_095")
	foe.data = foe.data.merged({"hp": 10}, true)
	m.players[1].hand.clear()
	var unit := _card(m, "SOR_095", 1, "hand")
	var event := _card(m, "SOR_126", 1, "hand")
	var upgrade := _card(m, "SOR_069", 1, "hand")
	var costly := _card(m, "JTL_069", 1, "hand")
	var visible := [unit.uid, event.uid, upgrade.uid, costly.uid]
	var own_top: Array = m.players[0].deck.slice(0, 2)
	if id == "SOR_175" and enabled:
		m.deal_damage(base, 1, ally)
		m.pump()
	if id == "SOR_167" and enabled:
		ally.data = ally.data.merged({"traits": ["force"]}, true)
	var proof: Array = []
	if id == "SEC_230":
		m.players[0].hand.clear()
		for i in 2:
			var shown := _card(m, "SOR_095", 0, "hand")
			shown.data = shown.data.merged({"aspects": ["cunning"]}, true)
			proof.append(shown.uid)
	var own_card: CardInst = m.players[0].hand[0]
	var played: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": played.uid}), "%s plays through its normal action" % id)
	if id == "SEC_230":
		suite.check(m.pending.get("kind") == "disclose" and m.pending.get("options") == proof
			and not m.submit_choice([proof[0]]) and m.submit_choice(proof if enabled else []),
			"Espionage requires two Cunning icons and permits declining")
		if enabled:
			suite.check(m.pending.get("player") == 1 and m.submit_choice([]), "The opposing player can inspect the disclosed proof")
		else:
			suite.check(m.pending.is_empty() and m.players[1].hand.size() == 4, "Declining leaves the opponent's hand untouched")
			return
	if id == "TWI_223":
		suite.check(m.pending.get("player") == 0 and m.submit_choice([own_card.uid]) and own_card.zone == "discard",
			"Unmasking first requires a discard from the player's own hand")
	if id in ["JTL_207", "LOF_226", "SEC_230", "TWI_223"]:
		var options := visible
		var picked := costly
		match id:
			"JTL_207":
				options = [event.uid]
				picked = event
			"LOF_226":
				options = [event.uid, upgrade.uid]
				picked = upgrade
			"SEC_230":
				options = [unit.uid, costly.uid]
				picked = unit
		suite.check(m.pending.get("player") == 0 and m.pending.get("reveal") == visible
			and m.pending.get("options") == options and m.submit_choice([picked.uid]),
			"%s reveals the entire hand and offers only printed eligible discards" % id)
		suite.check(picked.zone == "discard" and m.players[1].hand.size() == 3 and m.pending.is_empty(),
			"%s discards exactly the chosen card" % id)
		return
	if id in ["SEC_178", "SOR_167", "SHD_181"]:
		suite.check(m.pending.get("options") == [0, 1] and m.submit_choice([1]), "The event allows either player to discard")
	if id == "SOR_175":
		suite.check(own_top.size() == 2 and own_top.all(func(card): return card.zone == "hand"),
			"Forced Surrender draws the first two cards before the possible discard")
		if not enabled:
			suite.check(m.pending.is_empty() and m.players[1].hand.size() == 4, "Forced Surrender requires friendly damage to the opposing base this phase")
			return
	var both := id in ["SOR_175", "SHD_181"]
	var picked := unit if id == "SEC_178" and enabled else costly
	var discards := [picked.uid, event.uid] if both else [picked.uid]
	suite.check(m.pending.get("player") == 1 and m.pending.get("options") == visible
		and m.pending.get("min") == discards.size() and m.submit_choice(discards)
		and picked.zone == "discard" and m.players[1].hand.size() == 4 - discards.size(),
		"%s lets the chosen opponent make the printed number of discards from their hand" % id)
	match id:
		"SEC_178":
			suite.check(_spy_count(m) == int(enabled), "Pursue the Lead produces a Spy only when the discarded card costs at most three")
		"SOR_167":
			if enabled:
				suite.check(m.pending.get("min") == 0 and m.submit_choice([foe.uid]), "The Force unit enables optional damage to a selected unit")
			suite.check(foe.damage == (picked.cost() if enabled else 0), "Force Throw damage equals the discarded cost only with a friendly Force unit")
		"SHD_244":
			suite.check(own_top[0].zone == "hand" and own_top[1].zone == "deck", "No Bargain draws one after the opponent discards")
	suite.check(m.pending.is_empty(), "%s finishes the hand sequence" % id)


static func _verify_deck(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var first := _card(m, "SOR_126" if enabled else "SOR_095", 0, "deck")
	first.data = first.data.merged({"aspects": ["aggression"] if enabled else []}, true)
	var foe: CardInst = suite.add_unit(m, 1, "SOR_095")
	var ship: CardInst = suite.add_unit(m, 1, "SOR_237")
	var base: CardInst = m.players[1].base
	if id == "SOR_042":
		for i in 10:
			_card(m, "SOR_095", 0, "deck")
		var original: Array = m.players[0].deck.duplicate()
		var desired: CardInst = original[-1]
		var spell: CardInst = suite.put_in_hand(m, id)
		suite.check(m.do_action({"a": "play", "uid": spell.uid}) and m.pending.get("options").size() == original.size()
			and desired.uid in m.pending.get("options", []) and m.submit_choice([desired.uid]),
			"Search Your Feelings can find any card, including the last card in the deck")
		original.erase(desired)
		suite.check(desired.zone == "hand" and m.players[0].deck.size() == original.size()
			and m.players[0].deck != original and original.all(func(card): return card in m.players[0].deck)
			and m.pending.is_empty(), "The selected card is drawn and the remaining deck is shuffled")
		return
	var source: CardInst = suite.add_unit(m, 0, id)
	if id == "SOR_204":
		m.defeat(source)
		m.pump()
		suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]), "Greedo offers to discard the top card on defeat")
	else:
		suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": base.uid}), "BT-1 starts an ordinary attack")
	if enabled:
		suite.check(foe.uid in m.pending.get("options", []) and ship.uid not in m.pending.get("options", [])
			and m.pending.get("min") == int(id == "SOR_204") and m.submit_choice([foe.uid]),
			"%s only offers the printed ground damage with the matching discard" % id)
	suite.check(first.zone == "discard" and foe.damage == ((2 if id == "SOR_204" else 1) if enabled else 0)
		and ship.damage == 0 and m.pending.is_empty(),
		"%s discards the top card and deals the printed damage only when it qualifies" % id)
