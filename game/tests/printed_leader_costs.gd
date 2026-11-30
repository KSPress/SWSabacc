extends RefCounted

const Faces = preload("res://tests/printed_leader_faces.gd")
const Attacks = preload("res://tests/printed_attack_choices.gd")
const RULES := ["HMW_014", "LAW_008", "LAW_010", "LAW_013", "SEC_008", "SEC_007", "SOR_011", "SHD_018"]


static func run(suite) -> void:
	for id in RULES:
		suite.run_card_case(func():
			for deployed in [false, true]:
				_verify(suite, id, deployed, true)
				if id in ["HMW_014", "LAW_013", "SEC_008", "SOR_011", "SHD_018"]:
					_verify(suite, id, deployed, false)
			if id in ["LAW_010", "SEC_007"]:
				_overwhelm(suite, id), Faces._id_list(id))


static func _overwhelm(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var leader := Faces._leader(m, id)
	var foe := Attacks._actor(suite, m, 1, "ground")
	foe.data["hp"] = 1
	Faces._deploy(suite, m, leader)
	if id == "LAW_010":
		m.submit_choice([leader.uid])
	m.active = 0
	var excess := leader.power(true) - 1
	suite.check(m.do_action({"a": "attack", "uid": leader.uid, "target": foe.uid})
		and excess > 0 and foe.zone == "discard" and m.players[1].base.damage == excess,
		"%s deals excess combat damage to the base when deployed" % id)


static func _verify(suite, id: String, deployed: bool, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var leader := Faces._leader(m, id)
	var friend := Attacks._actor(suite, m, 0, "ground")
	var foe := Attacks._actor(suite, m, 1, "ground")
	var home: CardInst = m.players[0].base
	var base: CardInst = m.players[1].base
	var top: CardInst = m.players[0].deck[0]
	var reserve: CardInst = m.players[0].resources[-1]
	var available: int = m.players[0].ready_resources()
	var use := {"a": "ability", "uid": leader.uid, "idx": 0}
	var attack := {"a": "attack", "uid": leader.uid, "target": base.uid}
	if id == "LAW_010":
		friend.data["aspects"] = ["aggression", "aggression", "command"]
		foe.data["aspects"] = ["cunning", "cunning", "vigilance"]
	if deployed:
		Faces._deploy(suite, m, leader)
		m.active = 0
	match id:
		"HMW_014":
			friend.data["cost"] = 3 if enabled else 4
			foe.data["cost"] = 4 if enabled else 3
			if deployed:
				suite.check(m.do_action(attack) and (top in m.players[0].hand) == enabled,
					"Deployed Wicket draws on attack only while controlling a unit that costs three or less")
			else:
				suite.check(m.do_action({"a": "attack", "uid": friend.uid, "target": foe.uid}),
					"A friendly unit attacks an enemy unit with a controlled printed cost")
				if enabled:
					suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1])
						and leader.exhausted and top in m.players[0].hand, "Wicket may exhaust to draw after the lower-cost unit attacks")
				else:
					suite.check(m.pending.is_empty() and not leader.exhausted and top.zone == "deck",
						"Wicket does not react when the defender costs less")
		"LAW_008":
			if deployed:
				suite.check(m.pending.get("options") == [friend.uid] and m.submit_choice([friend.uid])
					and m.pending.get("options") == [foe.uid] and m.submit_choice([foe.uid])
					and foe.damage == 4 and friend.damage == 0, "Krennic uses another friendly unit's power to damage an enemy")
			else:
				suite.check(m.do_action(use) and m.pending.get("options") == [friend.uid]
					and m.submit_choice([friend.uid]) and friend.zone == "discard"
					and leader.exhausted and m.players[0].credits == 1, "Krennic exhausts and defeats a friendly unit for one Credit")
		"LAW_010":
			if deployed:
				var aspects := {}
				for unit in m.players[0].units:
					for aspect in unit.aspects():
						aspects[aspect] = true
				suite.check(m.submit_choice([foe.uid]) and foe.upgrades.size() == aspects.size()
					and foe.upgrades.all(func(card): return card.name() == "Experience"),
					"Leia grants a chosen unit Experience for each distinct friendly unit aspect")
			else:
				suite.check(m.do_action(use) and m.submit_choice([foe.uid]) and leader.exhausted
					and m.players[0].ready_resources() == available - 2 and foe.power() == 6 and foe.max_hp() == 22,
					"Leia pays two and gives the chosen unit +1/+1 per distinct aspect")
				m._expire("phase")
				suite.check(foe.power() == 4 and foe.max_hp() == 20, "Leia's bonus expires after this phase")
		"LAW_013":
			suite.check(m.do_action(attack if deployed else use), "Chewbacca starts the resource sacrifice")
			if m.pending.get("kind") == "yesno":
				suite.check(m.submit_choice([1 if enabled else 0]), "Chewbacca can accept or decline the sacrifice")
				if not enabled:
					suite.check(reserve.zone == "resource" and m.players[0].credits == 0 and foe.damage == 0,
						"Declining the sacrifice leaves the resource and target untouched")
					return
			if deployed and not enabled:
				suite.check(m.submit_choice([]) and reserve.zone == "resource" and m.players[0].credits == 0
					and foe.damage == 0, "Deployed Chewbacca may decline the entire effect")
				return
			suite.check(m.submit_choice([reserve.uid]) and reserve.zone == "discard",
				"Chewbacca defeats the chosen friendly resource")
			suite.check(m.submit_choice([foe.uid]) and foe.damage == 2 and m.players[0].credits == 1
				and m.players[0].ready_resources() == available - (1 if deployed else 2),
				"Chewbacca deals exactly two damage and creates one Credit")
		"SEC_008":
			if deployed:
				home.damage = 6
				var play: CardInst = suite.put_in_hand(m, "SHD_204")
				if enabled:
					m.move_to_resources(0, play)
				suite.check(m.do_action({"a": "smuggle" if enabled else "play", "uid": play.uid})
					and home.damage == (5 if enabled else 6) and play.in_play(),
					"Deployed Bail heals the base for a card played from resources")
			else:
				m.defeat(friend if enabled else foe)
				m.pump()
				suite.check(m.do_action(use) and leader.exhausted and m.players[0].ready_resources() == available - 1,
					"Bail's leader action pays one and exhausts")
				if enabled:
					suite.check(m.submit_choice([reserve.uid]) and reserve in m.players[0].hand and top.zone == "resource",
						"Bail replaces the returned resource with the original top card")
				else:
					suite.check(m.pending.is_empty() and top.zone == "deck" and reserve.zone == "resource",
						"An enemy defeat does not enable Bail's resource exchange")
		"SEC_007":
			var cost: CardInst = suite.put_in_hand(m, "TWI_165" if not deployed else "SOR_126")
			var recruit: CardInst = suite.put_in_hand(m, "SOR_095")
			var expensive: CardInst = suite.put_in_hand(m, "SOR_095")
			m.players[0].hand.assign([cost, recruit, expensive])
			expensive.data = expensive.data.merged({"cost": 6}, true)
			var chosen: CardInst = expensive if deployed else recruit
			suite.check(m.do_action(use), "Dryden uses his %s action" % ("deployed" if deployed else "undeployed"))
			suite.check((recruit.uid in m.pending.get("options", [])) == deployed
				and m.submit_choice([cost.uid]) and cost.zone == "discard", "Dryden pays the printed discard cost for the current face")
			suite.check((expensive.uid in m.pending.get("options", [])) == deployed
				and m.submit_choice([chosen.uid]) and chosen.in_play()
				and m.players[0].ready_resources() == available - chosen.cost(), "Dryden plays the eligible unit for its normal cost")
			suite.check(m.submit_choice([foe.uid]) and foe.damage == chosen.power(),
				"Dryden grants Ambush in time for the chosen unit to attack")
			m._expire("phase")
			suite.check(chosen.kw("ambush") == 0, "Dryden's granted Ambush expires after this phase")
		"SOR_011":
			friend.data["power"] = 3 if enabled else 4
			friend.exhausted = true
			if not deployed and not enabled:
				suite.check(m.do_action(use) and m.pending.is_empty() and friend.damage == 0 and friend.exhausted,
					"The Inquisitor cannot select a unit above three power")
				return
			suite.check(m.do_action(attack if deployed else use), "The Inquisitor resolves the printed effect")
			if enabled:
				suite.check(m.pending.get("options") == [friend.uid] and m.submit_choice([friend.uid])
					and friend.damage == (1 if deployed else 2) and not friend.exhausted,
					"The Inquisitor damages and readies only the eligible friendly unit")
			else:
				suite.check(m.pending.is_empty() and friend.damage == 0 and friend.exhausted,
					"Deployed Inquisitor cannot select itself or a unit above three power")
		"SHD_018":
			var limit := 6 if deployed else 4
			foe.damage = foe.max_hp() - limit
			var large := Attacks._actor(suite, m, 1, "ground")
			large.damage = large.max_hp() - limit - 1
			var play: CardInst = suite.put_in_hand(m, "SOR_166" if enabled else "SOR_095")
			suite.check(m.do_action({"a": "play", "uid": play.uid}), "The friendly card is played")
			if not enabled:
				suite.check(m.pending.is_empty() and not leader.exhausted and not foe.exhausted,
					"Playing a unit does not trigger the Mandalorian's upgrade ability")
				return
			suite.check(m.submit_choice([friend.uid]), "The upgrade attaches to the chosen friendly unit")
			if not deployed:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]) and leader.exhausted,
					"Leader Mando may exhaust himself to use the ability")
			suite.check(m.pending.get("options") == [foe.uid] and m.submit_choice([foe.uid]) and foe.exhausted
				and not large.exhausted and leader.exhausted != deployed, "Mando exhausts an enemy at the current HP threshold")
