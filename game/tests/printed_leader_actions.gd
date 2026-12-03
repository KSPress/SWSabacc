extends RefCounted

const Faces = preload("res://tests/printed_leader_faces.gd")
const RULES := ["ASH_002", "LAW_003", "LAW_009", "SOR_008", "LOF_010", "HMW_010", "JTL_016", "LAW_005", "LOF_017"]


static func run(suite) -> void:
	for id in RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id, false)
			_verify(suite, id, true), ids)


static func _verify(suite, id: String, deployed: bool) -> void:
	var m: Match = suite.funded_match()
	var leader := Faces._leader(m, id)
	var ally := Faces._fixture_unit(m, 0, false, "")
	var foe := Faces._fixture_unit(m, 1, false, "")
	var base: CardInst = m.players[0].base
	var rival_base: CardInst = m.players[1].base
	base.damage = 5
	if deployed:
		Faces._deploy(suite, m, leader)
		m.active = 0
	var use := {"a": "ability", "uid": leader.uid, "idx": 0}
	var attack := {"a": "attack", "uid": leader.uid, "target": rival_base.uid}
	var ready: int = m.players[0].ready_resources()
	var recruit: CardInst
	match id:
		"ASH_002":
			m.players[0].hand.clear()
			recruit = suite.put_in_hand(m, "SOR_095")
			suite.put_in_hand(m, "SOR_126")
			var payment := leader if deployed else ally
			suite.check(m.do_action(use) and leader.exhausted == not deployed and foe.uid not in m.pending.get("options", [])
				and m.submit_choice([payment.uid]) and payment.exhausted and m.pending.get("options") == [recruit.uid]
				and m.submit_choice([recruit.uid]), "Fennec exhausts as printed and any eligible friendly unit pays the extra exhaust cost")
			suite.check(recruit.in_play() and not recruit.exhausted and m.players[0].ready_resources() == ready - recruit.cost() - 1
				and leader.has_kw("saboteur") == deployed, "Fennec pays one plus the unit's cost and the recruit enters ready")
		"LAW_003":
			m.rules.aspect_penalties = true
			m.players[0].hand.clear()
			recruit = suite.put_in_hand(m, "SOR_095")
			recruit.data = recruit.data.merged({"aspects": ["heroism", "villainy", "vigilance", "command", "cunning", "aggression"]}, true)
			suite.check(m.play_cost(0, recruit) > recruit.cost() and m.do_action(use)
				and m.submit_choice([recruit.uid]) and recruit.in_play() and leader.exhausted == not deployed
				and m.players[0].ready_resources() == ready - recruit.cost() - 1,
				"Kallus ignores aspect penalties and pays one plus the card's normal cost")
			suite.check(base.damage == (3 if deployed else 5), "Deployed Kallus heals two when a Heroism card is played")
		"LAW_009", "SOR_008":
			_verify_hera(suite, m, leader, ally, foe, deployed)
		"LOF_010":
			recruit = suite.put_in_hand(m, "SOR_095")
			if deployed:
				suite.check(leader.has_kw("hidden") and leader.uid not in m.attack_targets(foe), "Third Sister deploys Hidden")
				suite.check(m.do_action(attack), "Third Sister's attack grants the next-unit effect")
				m.active = 0
				suite.check(m.do_action({"a": "play", "uid": recruit.uid}), "Another unit follows her attack")
			else:
				suite.check(m.do_action(use) and leader.exhausted and m.submit_choice([recruit.uid]), "Third Sister can exhaust to play the unit")
			suite.check(recruit.in_play() and recruit.has_kw("hidden") and recruit.uid not in m.attack_targets(foe)
				and m.players[0].ready_resources() == ready - recruit.cost(), "The new unit gets Hidden for the phase at its normal cost")
			m._expire("phase")
			m.phase_serial += 1
			suite.check(not recruit.has_kw("hidden") and recruit.uid in m.attack_targets(foe), "The Hidden bonus expires")
		"HMW_010":
			if deployed:
				suite.check(leader.has_kw("sentinel") and m.attack_targets(foe) == [leader.uid], "Deployed Tarfful protects his other units")
				suite.check(m.do_action(attack) and m.pending.get("kind") == "yesno" and m.submit_choice([1])
					and m.players[0].ready_resources() == ready - 1, "Tarfful may pay one on attack")
			else:
				var discard: CardInst = m.players[0].hand[0]
				suite.check(m.do_action(use) and leader.exhausted and m.submit_choice([discard.uid]) and discard.zone == "discard"
					and m.players[0].ready_resources() == ready - 2, "Leader Tarfful pays two, exhausts and discards a card")
			var beasts: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "Beast")
			suite.check(beasts.size() == 1 and beasts[0].exhausted, "The paid Tarfful ability creates exactly one exhausted Beast")
		"JTL_016":
			var enemy_leader: CardInst = m.players[1].leader
			enemy_leader.deployed = true
			m._put_in_play(enemy_leader, "ground", false)
			if deployed:
				suite.check(m.do_action(attack) and m.pending.get("min") == 0 and m.submit_choice([enemy_leader.uid])
					and enemy_leader.exhausted and not foe.exhausted, "Deployed Ackbar can optionally exhaust a leader")
			else:
				suite.check(m.do_action(use) and leader.exhausted and m.players[0].ready_resources() == ready - 1
					and enemy_leader.uid not in m.pending.get("options", []) and m.submit_choice([foe.uid]) and foe.exhausted,
					"Leader Ackbar pays one and exhausts an eligible non-leader")
			var wings: Array = m.players[1].units.filter(func(unit): return unit.is_token and unit.name() == "X-Wing")
			suite.check(wings.size() == 1 and wings[0].exhausted and m.players[0].units.all(func(unit): return not unit.is_token),
				"The exhausted unit's controller creates exactly one exhausted X-Wing")
		"LAW_005":
			_verify_rebel_search(suite, m, leader, ally, deployed)
		"LOF_017":
			foe.damage = 5
			suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": foe.uid}) and foe.zone == "discard",
				"Revan reacts to a friendly unit defeating its defender")
			if not deployed:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]) and leader.exhausted,
					"Leader Revan exhausts to grant the Experience")
			else:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]) and not leader.exhausted,
					"Deployed Revan may grant the Experience without exhausting")
			suite.check(ally.upgrades.size() == 1 and ally.upgrades[0].name() == "Experience", "Exactly one Experience goes to the attacker")
			if deployed:
				m.active = 0
				suite.check(m.do_action(attack) and base.damage == 4, "Deployed Revan's Restore heals one on attack")
	suite.check(m.pending.is_empty(), "%s completes the printed action for this face" % id)


static func _verify_hera(suite, m: Match, leader: CardInst, ally: CardInst, foe: CardInst, deployed: bool) -> void:
	var spectre := leader.id == "SOR_008"
	var recruit: CardInst = suite.put_in_hand(m, "SOR_095")
	var decoy: CardInst = suite.put_in_hand(m, "SOR_126")
	var aspects := ["heroism", "villainy", "command", "aggression", "vigilance", "cunning"]
	recruit.data = recruit.data.merged({"aspects": aspects, "traits": ["spectre"] if spectre else []}, true)
	decoy.data = decoy.data.merged({"aspects": aspects, "traits": []}, true)
	m.rules.aspect_penalties = true
	if not spectre and not deployed:
		suite.check(m.play_cost(0, recruit) > recruit.cost(), "Leader Hera needs two friendly units before waiving the penalty")
		Faces._fixture_unit(m, 0, false, "")
	suite.check(m.play_cost(0, recruit) == recruit.cost() and m.play_cost(0, decoy) > decoy.cost(),
		"Both faces ignore aspect penalties for precisely the printed trait or card type")
	if deployed:
		if spectre:
			ally.data["unique"] = true
			foe.data["unique"] = true
		suite.check(m.do_action({"a": "attack", "uid": leader.uid, "target": m.players[1].base.uid}), "Deployed Hera attacks normally")
		if spectre:
			var options: Array = m.pending.get("options", [])
			suite.check(options.size() == 2 and ally.uid in options and foe.uid in options and m.pending.get("min") == 0
				and m.submit_choice([foe.uid]) and foe.upgrades.size() == 1 and foe.upgrades[0].name() == "Experience",
				"Deployed Spectre Hera offers one Experience to another unique unit on either side")
		else:
			suite.check(m.players[0].base.damage == 4, "Deployed Heroism Hera heals one through Restore")


static func _verify_rebel_search(suite, m: Match, leader: CardInst, ally: CardInst, deployed: bool) -> void:
	for i in 3:
		var card := m._new_inst("SOR_095", 0)
		card.zone = "deck"
		m.players[0].deck.push_front(card)
	var deck: Array = m.players[0].deck.duplicate()
	var search: Array = deck.slice(0, 3).map(func(card): return card.uid)
	var dead := Faces._fixture_unit(m, 0, false, "")
	dead.data["traits"] = ["rebel"]
	m.defeat(dead)
	m.pump()
	var ready: int = m.players[0].ready_resources()
	var action := {"a": "attack", "uid": leader.uid, "target": m.players[1].base.uid} if deployed else {"a": "ability", "uid": leader.uid, "idx": 0}
	suite.check(m.do_action(action) and leader.exhausted and m.pending.get("options") == search
		and m.pending.get("reveal") == search and m.submit_choice([search[1]])
		and deck[1].zone == "hand" and m.players[0].ready_resources() == ready - int(not deployed),
		"After a friendly Rebel defeat both leader faces search exactly three and draw the chosen card")
	suite.check(ally.in_play() and m.players[0].deck[0] == deck[3], "The unchosen searched cards do not remain above the rest of the deck")
