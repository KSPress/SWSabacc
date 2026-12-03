extends RefCounted

const FORCE := ["LOF_101", "LOF_156", "LOF_249", "LOF_260"]
const DISCLOSURE := ["SEC_037", "SEC_109", "SEC_159"]


static func run(suite, verify_keywords: Callable) -> void:
	for id in FORCE + DISCLOSURE + ["HMW_166"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			for accept in [false, true]:
				if id in FORCE:
					_verify_force(suite, id, accept)
				elif id == "HMW_166":
					_verify_gungi(suite, accept)
				else:
					_verify_disclosure(suite, id, accept)
			if id == "HMW_166":
				verify_keywords.call(suite, id, {"grit": 1}), ids)


static func _verify_force(suite, id: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, id) if id in ["LOF_101", "LOF_156"] else suite.add_unit(m, 0, id)
	var enemy: CardInst = suite.add_unit(m, 1, "SOR_095")
	enemy.data = enemy.data.merged({"hp": 12}, true)
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var base: CardInst = m.players[1].base
	base.damage = 7
	m.players[0].force_token = true
	match id:
		"LOF_101", "LOF_156":
			suite.check(m.do_action({"a": "play", "uid": source.uid}) and m.pending.get("kind") == "yesno"
				and m.submit_choice([int(accept)]), "%s may use the Force as it enters play" % id)
			suite.check(m.players[0].force_token != accept, "Only the accepted ability spends the Force")
			if id == "LOF_101":
				if accept:
					suite.check(m.pending.get("min") == 0 and m.submit_choice([enemy.uid]) and m.submit_choice([base.uid]),
						"Yoda may deal Force damage and then choose a base to heal")
				suite.check(base.damage == (2 if accept else 7) and enemy.damage == 4 * int(accept),
					"Yoda heals five and deals damage equal to double his friendly unit count")
			else:
				suite.check(source.upgrades.size() == 2 * int(accept) and source.upgrades.all(func(token): return token.name() == "Experience"),
					"The Brawler gains two Experience when it uses the Force")
				m.active = 0
				m.exhaust(source, false)
				var attack_power := source.power()
				suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": base.uid}) and base.damage == 7 + attack_power,
					"The Brawler attacks with its current Experience bonuses")
				if accept:
					var experience: CardInst = source.upgrades[0]
					suite.check(m.pending.get("options").size() == 2 and m.submit_choice([experience.uid])
						and experience not in source.upgrades and source.upgrades.size() == 1,
						"Completing the attack defeats one Experience on the Brawler")
		"LOF_249":
			var recruit: CardInst = suite.put_in_hand(m, "SOR_095")
			suite.check(m.do_action({"a": "play", "uid": recruit.uid}) and m.pending.is_empty(), "A non-unique unit does not trigger Luke")
			m.active = 0
			var unique_unit: CardInst = suite.put_in_hand(m, "SOR_095")
			unique_unit.data = unique_unit.data.merged({"name": "Unique ally", "unique": true}, true)
			suite.check(m.do_action({"a": "play", "uid": unique_unit.uid}) and m.pending.get("kind") == "yesno"
				and m.submit_choice([int(accept)]), "Another unique unit lets Luke spend the Force")
			suite.check(m.players[0].force_token != accept and source.upgrades.size() == 2 * int(accept)
				and source.shield_count() == int(accept) and source.power() == source.printed_power() + int(accept),
				"Luke gains one Shield and one Experience only after using the Force")
		"LOF_260":
			var lightsaber: CardInst = suite.put_in_hand(m, "LOF_102")
			suite.check(m.do_action({"a": "play", "uid": lightsaber.uid}) and m.submit_choice([ally.uid])
				and m.pending.get("kind") == "yesno" and m.submit_choice([1]), "Using the Lightsaber spends the Force")
			suite.check(not m.players[0].force_token and m.pending.get("kind") == "yesno" and m.submit_choice([int(accept)]),
				"The Father offers to take one in response before the remaining Lightsaber effect")
			suite.check(m.submit_choice([base.uid]) and source.damage == int(accept) and m.players[0].force_token == accept,
				"The Father restores the Force only when it takes the printed damage")
	suite.check(m.pending.is_empty(), "%s resolves its full Force reaction" % id)


static func _verify_disclosure(suite, id: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.add_unit(m, 0, id) if id == "SEC_159" else suite.put_in_hand(m, id)
	var foe: CardInst = suite.add_unit(m, 1, "SOR_095")
	foe.data = foe.data.merged({"hp": 10, "power": 0}, true)
	var reserve: CardInst = suite.add_unit(m, 0, "SOR_095")
	m.players[0].hand.clear()
	if id != "SEC_159":
		m.players[0].hand.append(source)
	var proof: Array = []
	var documents: Dictionary = {"SEC_037": [["vigilance", "villainy"], ["vigilance"]],
		"SEC_109": [["command"]], "SEC_159": [["aggression"], ["aggression"]]}
	for aspects in documents[id]:
		var card: CardInst = suite.put_in_hand(m, "SOR_095")
		card.data = card.data.merged({"aspects": aspects}, true)
		proof.append(card.uid)
	if id == "SEC_159":
		m.draw(1, 2)
		m.pump()
	else:
		suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s starts its optional on-play disclosure" % id)
	suite.check(m.pending.get("kind") == "disclose" and m.pending.get("min") == 0 and m.pending.get("options") == proof,
		"%s offers the cards with printed disclosure icons" % id)
	if proof.size() > 1:
		suite.check(not m.submit_choice([proof[0]]), "The full printed combination is required")
	suite.check(m.submit_choice(proof if accept else []), "Disclosure can be accepted or declined")
	if accept:
		suite.check(m.pending.get("player") == 1 and m.submit_choice([]), "The opponent can review the selected cards")
	match id:
		"SEC_037":
			if accept:
				suite.check(m.pending.get("options") == [foe.uid] and m.submit_choice([foe.uid])
					and foe.exhausted and not foe.can_ready() and not reserve.exhausted,
					"The Cruiser exhausts a chosen enemy and prevents its readying")
				m.defeat(source)
				m.pump()
				m.exhaust(foe, false)
				suite.check(not foe.exhausted and foe.can_ready(), "The Cruiser's readying lock leaves with it")
			else:
				suite.check(not foe.exhausted, "Declining the disclosure leaves enemy unit readiness alone")
		"SEC_109":
			m.active = 0
			var recruit: CardInst = suite.put_in_hand(m, "SOR_095")
			suite.check(m.do_action({"a": "play", "uid": recruit.uid}) and recruit.has_kw("ambush") == accept,
				"The disclosed Command gives Ambush to the next friendly unit")
			if accept:
				suite.check(m.submit_choice([foe.uid]) and foe.damage == recruit.printed_power(), "The unit makes the granted Ambush attack")
			m.active = 0
			var another: CardInst = suite.put_in_hand(m, "SOR_095")
			suite.check(m.do_action({"a": "play", "uid": another.uid}) and not another.has_kw("ambush"),
				"The disclosure does not give Ambush to later units")
		"SEC_159":
			var spies: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "Spy")
			suite.check(spies.size() == int(accept) and spies.all(func(unit): return unit.exhausted),
				"The opponent drawing multiple cards offers one Spy after disclosure")
	suite.check(m.pending.is_empty(), "%s completes its disclosure" % id)


static func _verify_gungi(suite, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var gungi: CardInst = suite.add_unit(m, 0, "HMW_166", false)
	var foe: CardInst = suite.add_unit(m, 1, "SOR_095")
	var discard: CardInst = m.players[0].hand[0]
	m.deal_damage(gungi, 1, foe)
	m.pump()
	suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(accept)]), "After surviving damage Gungi may discard")
	if accept:
		suite.check(m.submit_choice([discard.uid]), "Gungi's controller selects the card to discard")
	suite.check(gungi.exhausted != accept and discard.zone == ("discard" if accept else "hand")
		and gungi.power() == gungi.printed_power() + 1 and m.pending.is_empty(),
		"Gungi readies only with the discard and Grit counts the damage he took")
