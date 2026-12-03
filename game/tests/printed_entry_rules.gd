extends RefCounted

const RULES := [
	"ASH_065", "ASH_079", "ASH_124", "ASH_158", "ASH_171", "ASH_176", "ASH_197", "ASH_220",
	"ASH_221", "ASH_226", "HMW_079", "HMW_080", "HMW_136", "HMW_153", "HMW_154", "HMW_199",
	"HMW_231", "HMW_250", "HMW_262", "LAW_151", "JTL_051",
]
const DAMAGE_COUNTS := {"HMW_046": "resources minus three", "JTL_102": "space units", "JTL_153": "hand", "SOR_090": "resources"}
const CONDITIONS := ["IBH_068", "IBH_088", "LAW_083", "LAW_075", "JTL_199", "JTL_072", "SEC_155", "TWI_084", "TS26_036"]
const REACTIONS := ["HMW_077", "TWI_035", "TWI_033", "TWI_048", "TS26_077", "SHD_049", "SHD_103",
	"SEC_136", "SEC_215", "TS26_076", "SEC_165", "SEC_139", "SEC_171", "SEC_051", "SEC_048", "SOR_051"]


static func run(suite, verify_keywords: Callable) -> void:
	for id in RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id, true)
			if id in ["ASH_079", "ASH_124", "ASH_171", "ASH_176", "ASH_220", "ASH_221", "ASH_226", "HMW_079",
					"HMW_136", "HMW_153", "HMW_154", "HMW_231", "JTL_051"]:
				_verify(suite, id, false)
			if id in ["ASH_065", "ASH_158"]:
				verify_keywords.call(suite, id, {"sentinel": 1} if id == "ASH_065" else {"saboteur": 1}), ids)
	for id in DAMAGE_COUNTS:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_count(suite, id, true)
			_verify_count(suite, id, false)
			if id == "SOR_090":
				verify_keywords.call(suite, id, {"sentinel": 1, "overwhelm": 1}), ids)
	for id in CONDITIONS:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_condition(suite, id, true)
			if id in ["IBH_068", "IBH_088", "LAW_083", "LAW_075", "JTL_199"]:
				_verify_condition(suite, id, false)
			if id == "JTL_072":
				verify_keywords.call(suite, id, {"sentinel": 1}), ids)
	for id in REACTIONS:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_entry_reaction(suite, id, true)
			if id in ["TWI_035", "TS26_077", "SHD_049", "SEC_136", "SEC_215", "TS26_076", "SEC_165", "SEC_139", "SOR_051"]:
				_verify_entry_reaction(suite, id, false)
			if id in ["SHD_049", "SOR_051"]:
				verify_keywords.call(suite, id, {"sentinel": 1} if id == "SHD_049" else {"restore": 3}), ids)


static func _fixture(suite, m: Match, owner: int, arena: String) -> CardInst:
	var actor: CardInst = suite.add_unit(m, owner, "SOR_237" if arena == "space" else "SOR_095")
	actor.data = actor.data.merged({"power": 3, "hp": 8, "abilities": [], "keywords": []}, true)
	return actor


static func _verify(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, id)
	var ally := _fixture(suite, m, 0, "ground")
	var ship := _fixture(suite, m, 0, "space")
	var foe := _fixture(suite, m, 1, "space" if id == "ASH_221" and enabled else "ground")
	var top: CardInst = m.players[0].deck[0]
	var hostile_top: CardInst = m.players[1].deck[0]
	var base: CardInst = m.players[0].base
	var upgrade: CardInst
	var opposing_upgrade: CardInst
	var own_hand: Array = m.players[0].hand.duplicate()
	own_hand.erase(source)
	var opposing_hand: Array = m.players[1].hand.duplicate()
	match id:
		"ASH_065":
			for unit in [ally, ship, foe, base]:
				unit.damage = 4
		"ASH_079":
			m.defeat(ally if enabled else foe)
			m.pump()
		"ASH_124", "HMW_231":
			ally.data["unique"] = enabled
		"ASH_171", "ASH_197":
			upgrade = m._new_inst("SOR_069", 0)
			m.attach_upgrade(upgrade, ally)
			opposing_upgrade = m._new_inst("SOR_069", 1)
			m.attach_upgrade(opposing_upgrade, foe)
		"ASH_176":
			foe.damage = 5 if enabled else 4
		"HMW_080":
			m.attach_token(ally, "shield")
			_fixture(suite, m, 0, "ground")
		"HMW_136":
			if not enabled:
				m.defeat(ship)
				m.pump()
		"HMW_154":
			ally.data["cost"] = 1 if enabled else 2
			ship.data["cost"] = 2
			foe.data["cost"] = 1
		"HMW_262":
			base.damage = 5
	var hand_count := own_hand.size()
	suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s plays from hand through its normal action" % id)
	match id:
		"ASH_065":
			suite.check(ally.damage == 0 and ship.damage == 0 and foe.damage == 4 and base.damage == 4,
				"Home One heals all friendly units across both arenas and leaves the foe and base alone")
		"ASH_079", "ASH_124":
			_check_token(suite, m, "Mandalorian", int(enabled), 0)
			if id == "ASH_079":
				suite.check(source.has_kw("sentinel") == enabled, "Koska has Sentinel only while a friendly token unit is present")
				if enabled:
					for unit in m.players[0].units.duplicate():
						if unit.is_token:
							m.defeat(unit)
					m.pump()
					suite.check(not source.has_kw("sentinel"), "Koska loses Sentinel when the last friendly token leaves")
		"ASH_158":
			suite.check(source.damage == 3 and m.submit_choice([foe.uid]) and foe.upgrades.size() == 3
				and foe.upgrades.all(func(token): return token.name() == "Advantage") and ally.upgrades.is_empty(),
				"Han takes three damage and grants precisely three Advantage to any chosen unit")
		"ASH_171":
			suite.check(m.pending.get("options") == [upgrade.uid] and m.pending.get("min") == 0
				and m.submit_choice([upgrade.uid] if enabled else []) and source.exhausted != enabled
				and upgrade.zone == ("discard" if enabled else "upgrade") and opposing_upgrade.zone == "upgrade",
				"The Tri-Wing readies only after defeating an eligible friendly upgrade")
		"ASH_176":
			suite.check(ship.uid not in m.pending.get("options", []) and m.pending.get("min") == 0 and m.submit_choice([foe.uid])
				and (foe.zone == "discard" if enabled else foe.in_play() and foe.damage == 7)
				and source.upgrades.size() == 3 * int(enabled)
				and source.upgrades.all(func(token): return token.name() == "Advantage"),
				"The Scout Walker hits only ground units and creates three Advantage only on a kill")
		"ASH_197":
			suite.check(ally.upgrades.size() == 2 and ally.upgrades[1].name() == "Advantage"
				and ship.upgrades.size() == 1 and ship.upgrades[0].name() == "Advantage" and foe.upgrades.size() == 1
				and source.upgrades.is_empty() and source.power() == source.printed_power() + 3,
				"Executor gives other friendly units Advantage and counts only their upgrades for its power")
			m.attach_token(source, "shield")
			suite.check(source.power() == source.printed_power() + 3, "Executor excludes its own upgrades")
		"ASH_220":
			var selected: CardInst = opposing_hand[0]
			suite.check(m.pending.get("player") == 0 and m.pending.get("options") == opposing_hand.map(func(card): return card.uid)
				and m.pending.get("min") == 0 and m.submit_choice([selected.uid] if enabled else [])
				and selected.zone == ("discard" if enabled else "hand")
				and hostile_top.zone == ("hand" if enabled else "deck") and m.players[1].hand.size() == opposing_hand.size(),
				"The Lookouts reveal the opponent's hand and replace exactly the card chosen for discard")
		"ASH_221":
			suite.check(source.shield_count() == int(enabled) and source.upgrades.size() == (1 if enabled else 2)
				and (enabled or source.upgrades.all(func(token): return token.name() == "Advantage")),
				"The Helix Fighter gains a Shield against an opposing space unit or two Advantage otherwise")
		"ASH_226":
			var discard: CardInst = own_hand[0]
			suite.check(source.power() == maxi(0, source.printed_power() - hand_count)
				and m.pending.get("kind") == "yesno" and m.submit_choice([int(enabled)]),
				"Qi'ra loses a power per card in hand and can decline her discard")
			if enabled:
				suite.check(m.pending.get("options") == own_hand.map(func(card): return card.uid)
					and m.submit_choice([discard.uid]) and m.submit_choice([foe.uid]), "Qi'ra can target a unit after discarding a chosen card")
			suite.check(foe.damage == 3 * int(enabled) and discard.zone == ("discard" if enabled else "hand")
				and source.power() == maxi(0, source.printed_power() - hand_count + int(enabled)),
				"Qi'ra deals three damage only after the discard and recalculates her power")
		"HMW_079", "JTL_051":
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(enabled)])
				and source.damage == (3 if id == "HMW_079" else 2) * int(enabled),
				"%s takes its printed damage only when the controller agrees" % id)
			if id == "HMW_079":
				suite.check(source.shield_count() == int(enabled), "Radiant VII receives a Shield after taking the damage")
			else:
				suite.check(top.zone == ("hand" if enabled else "deck")
					and m.players[0].hand.size() == hand_count + int(enabled), "The X-Wing draws exactly one card after taking the damage")
		"HMW_080":
			suite.check(m.players[0].units_in("ground").all(func(unit): return unit.shield_count() == 1)
				and ship.shield_count() == 0 and foe.shield_count() == 0,
				"The Fambaa team gives one Shield to each unshielded friendly ground unit, including itself")
		"HMW_136":
			if enabled:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]), "The Lifetree Caravan offers to resource the top card")
			suite.check(top.zone == ("resource" if enabled else "deck") and (not enabled or top.exhausted),
				"The Caravan needs three units including itself and resources the top card exhausted")
		"HMW_153":
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(enabled)])
				and source.in_play() != enabled, "The Starfighter is defeated only when the controller agrees")
			_check_token(suite, m, "Beast", int(enabled), 1)
		"HMW_154":
			if enabled:
				suite.check(m.pending.get("player") == 1 and m.submit_choice([opposing_hand[0].uid]),
					"The Sailer lets the opponent choose their own discard")
			suite.check(m.players[1].hand.size() == opposing_hand.size() - int(enabled)
				and m.players[0].hand.size() == hand_count, "The Sailer requires a friendly unit with cost one or less")
		"HMW_199":
			_check_token(suite, m, "Beast", 1, 0)
			suite.check(foe.uid not in m.pending.get("options", []) and m.submit_choice([ally.uid])
				and ally.upgrades.size() == 1 and ally.upgrades[0].name() == "Weakness",
				"The Picador gives one Weakness to a friendly unit after creating the Beast")
		"HMW_231":
			suite.check(m.pending.get("min") == 0 and m.submit_choice([ally.uid]) and ally.exhausted == enabled
				and ally.upgrades.size() == 1 and ally.upgrades[0].name() == "Weakness",
				"The Dragonboat applies Weakness to any unit and exhausts it only if it is unique")
		"HMW_250":
			_check_token(suite, m, "Beast", 1, 0)
			suite.check(m.pending.get("options") == [foe.uid] and m.submit_choice([foe.uid]) and foe.damage == 1,
				"Imperial Cavalry deals one damage to an enemy unit after creating the Beast")
		"HMW_262":
			_check_token(suite, m, "Beast", 1, 0)
			suite.check(base.damage == 3 and m.players[1].base.damage == 0, "Mylaya Rider heals exactly two from its own base")
		"LAW_151":
			suite.check(m.pending.get("options") == [ally.uid, ship.uid] and m.submit_choice([ally.uid])
				and ally.power() == 4 and ally.max_hp() == 9 and ship.power() == 3,
				"The Hunter buffs a chosen other friendly unit by +1/+1 across either arena")
			m._expire("phase")
			suite.check(ally.power() == 3 and ally.max_hp() == 8, "The Hunter's bonus expires at phase end")
	suite.check(m.pending.is_empty(), "%s finishes its on-play effect" % id)


static func _check_token(suite, m: Match, name: String, count: int, damage: int) -> void:
	var tokens: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == name)
	suite.check(tokens.size() == count and tokens.all(func(unit): return unit.exhausted and unit.damage == damage),
		"The card creates exactly %d exhausted %s token(s) with %d damage" % [count, name, damage])


static func _verify_count(suite, id: String, accepted: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _fixture(suite, m, 0, "ground")
	var ship := _fixture(suite, m, 0, "space")
	var foe := _fixture(suite, m, 1, "ground")
	foe.data["hp"] = 30
	var rival := _fixture(suite, m, 1, "space")
	var amount := 0
	match DAMAGE_COUNTS[id]:
		"resources minus three":
			amount = m.players[0].resources.size() - 3
		"resources":
			amount = m.players[0].resources.size()
		"space units":
			amount = 2
		"hand":
			amount = m.players[0].hand.size()
	var source: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": source.uid}) and m.pending.get("min") == 0,
		"%s offers optional damage after entering play" % id)
	var targets: Array = m.pending.get("options", [])
	suite.check(ally.uid in targets and foe.uid in targets and (ship.uid in targets) == (id != "HMW_046")
		and (rival.uid in targets) == (id != "HMW_046") and m.submit_choice([foe.uid] if accepted else []),
		"%s offers units from the printed arena or either arena as appropriate" % id)
	suite.check(foe.damage == (amount if accepted else 0) and ally.damage == 0 and rival.damage == 0
		and m.pending.is_empty(), "%s sets its damage precisely from the printed count" % id)


static func _verify_condition(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _fixture(suite, m, 0, "ground")
	var ship := _fixture(suite, m, 0, "space")
	var foe := _fixture(suite, m, 1, "ground")
	var rival := _fixture(suite, m, 1, "space")
	var top: CardInst = m.players[0].deck[0]
	var second: CardInst = m.players[0].deck[1]
	var home: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	var discard: CardInst = m.players[1].hand[0]
	var prior: Array[CardInst] = []
	home.damage = 5
	match id:
		"IBH_068", "IBH_088":
			ally.data["aspects"] = ["vigilance"] if enabled else []
			foe.data["aspects"] = ["vigilance"]
		"LAW_083":
			if enabled:
				var resource_count: int = m.players[0].resources.size()
				while m.players[1].resources.size() <= resource_count:
					m.move_to_resources(1, m._new_inst("SOR_095", 1))
				var extra := m._new_inst("SOR_095", 1)
				extra.zone = "hand"
				m.players[1].hand.append(extra)
		"LAW_075":
			foe.data["cost"] = 3 if enabled else 4
		"JTL_199":
			var third := _fixture(suite, m, 1, "ground")
			foe.exhausted = true
			rival.exhausted = true
			third.exhausted = enabled
			ally.exhausted = true
		"JTL_072":
			ally.data["traits"] = ["fringe"]
			rival.data["traits"] = ["fringe"]
		"SEC_155":
			ally.data["unique"] = true
			foe.data["unique"] = true
		"TS26_036":
			for i in 2:
				var previous: CardInst = suite.put_in_hand(m, "SOR_095")
				suite.check(m.do_action({"a": "play", "uid": previous.uid}), "Play a regular card toward Tribunal's cost")
				m.active = 0
				prior.append(previous)
	var ready: int = m.players[0].ready_resources()
	var source: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s enters through its normal action" % id)
	match id:
		"IBH_068", "IBH_088":
			suite.check(home.damage == 5 - 2 * int(enabled) and enemy_base.damage == 2 * int(enabled),
				"Veers heals two from the friendly base and deals two to the enemy base only with a friendly Vigilance unit")
		"LAW_083":
			suite.check(top.zone == ("hand" if enabled else "deck") and second.zone == ("resource" if enabled else "deck")
				and (not enabled or second.exhausted), "Broken Horn draws one and resources the next card exhausted when the respective counts are lower")
		"LAW_075":
			suite.check(ally.uid not in m.pending.get("options", []) and m.submit_choice([foe.uid]) and foe.exhausted,
				"Interrogation Droid exhausts the selected enemy unit")
			if enabled:
				suite.check(m.pending.get("player") == 1 and m.submit_choice([discard.uid]), "The controller of a low-cost target chooses their discard")
			suite.check(discard.zone == ("discard" if enabled else "hand"), "Only a unit costing three or less causes a discard")
		"JTL_199":
			if enabled:
				suite.check(m.submit_choice([ship.uid]), "Three exhausted enemy units enable a choice of unit for the Shield")
			suite.check(ship.shield_count() == int(enabled), "A third exhausted friendly unit cannot enable Blade Squadron's Shield")
		"JTL_072":
			var choices: Array = m.pending.get("options", [])
			suite.check(m.pending.get("min") == 0 and m.pending.get("max") == 2
				and ally.uid in choices and rival.uid in choices and foe.uid not in choices and ship.uid not in choices
				and m.submit_choice([ally.uid, rival.uid]) and ally.shield_count() == 1 and rival.shield_count() == 1,
				"The Wing Guard Shields up to two Fringe units on either side")
		"SEC_155":
			suite.check(m.pending.get("min") == 0 and m.pending.get("max") == 3
				and ship.uid not in m.pending.get("options", []) and rival.uid not in m.pending.get("options", [])
				and m.submit_choice([source.uid, ally.uid, foe.uid]) and [source, ally, foe].all(func(card): return card.damage == 2),
				"Kallus deals two damage to each of up to three selected ground units")
			m.initiative = 0
			suite.check(ally.kw("raid") == 2 and [source, ship, foe].all(func(card): return not card.has_kw("raid")),
				"Kallus grants Raid 2 only to other friendly unique units with the initiative")
			m.initiative = 1
			suite.check(not ally.has_kw("raid"), "The Raid bonus expires when initiative changes")
		"TWI_084":
			_check_token(suite, m, "Battle Droid", 2, 0)
			var opposition := m.create_unit_token(1, "battle_droid")
			m.pump()
			m.active = 0
			m.exhaust(source, false)
			suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": enemy_base.uid}), "Kraken can attack the enemy base")
			for token in m.players[0].units.filter(func(card): return card.is_token):
				suite.check(token.power() == token.printed_power() + 1 and token.max_hp() == token.printed_hp() + 1,
					"Kraken gives each friendly token +1/+1 on attack")
			suite.check(ally.power() == 3 and opposition.power() == opposition.printed_power(),
				"The buff excludes regular friendly units and opposing tokens")
			m._expire("phase")
			suite.check(m.players[0].units.filter(func(card): return card.is_token).all(func(token): return token.power() == token.printed_power()),
				"The tokens lose the Kraken buff at phase end")
		"TS26_036":
			suite.check(m.players[0].ready_resources() == ready - source.cost() + 4,
				"Two earlier plays each reduce Tribunal's cost by two")
			suite.check([ally, ship, foe, rival].all(func(card): return card.power() == 1 and card.max_hp() == 6)
				and source.power() == source.printed_power() and prior.all(func(card): return card.power() == card.printed_power() - 2),
				"Tribunal gives -2/-2 to all other units in both arenas")
			m._expire("phase")
			suite.check(ally.power() == 3 and foe.max_hp() == 8, "The Tribunal penalty only lasts this phase")
	suite.check(m.pending.is_empty(), "%s completes its printed entry trigger" % id)


static func _verify_entry_reaction(suite, id: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, id)
	var ally := _fixture(suite, m, 0, "ground")
	var foe := _fixture(suite, m, 1, "ground")
	var space := _fixture(suite, m, 1, "space")
	var friendly_base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	var top: CardInst = m.players[0].deck[0]
	friendly_base.damage = 4
	var payment: CardInst
	var initial_ready: int = m.players[0].ready_resources()
	match id:
		"HMW_077":
			ally.data["traits"] = ["gungan"]
			m.attach_token(foe, "shield")
			payment = m.attach_token(ally, "shield")
		"SHD_049":
			ally.damage = 4
			foe.data["cost"] = 3
		"SEC_215", "TS26_076":
			payment = m.players[1].resources[0]
			payment.exhausted = true
			m.players[0].resources[0].exhausted = true
		"SEC_165":
			ally.data["power"] = 2
			ally.exhausted = true
			foe.data["power"] = 2
		"SEC_139":
			foe.damage = 6 if accept else 0
			foe.data["hp"] = 8 if accept else 2
		"SEC_171":
			ally.damage = 1
		"SEC_051":
			foe.data["hp"] = 3
		"SOR_051":
			foe.data["power"] = 7
			if accept:
				m.defeat(_fixture(suite, m, 0, "ground"))
				m.pump()
	if id == "TS26_077":
		foe.data["power"] = 0
	suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s enters play normally" % id)
	match id:
		"HMW_077", "TWI_048", "SHD_103", "SEC_171", "SEC_048":
			for step in [1, 2]:
				if step == 2:
					m.active = 0
					m.exhaust(source, false)
					if id == "HMW_077":
						payment = m.attach_token(ally, "shield")
					var target := foe if id == "SEC_048" else enemy_base
					suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": target.uid}),
						"%s also triggers during or after an ordinary attack" % id)
				match id:
					"HMW_077":
						suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [payment.uid]
							and m.submit_choice([payment.uid]) and ally.shield_count() == 0 and foe.shield_count() == 1,
							"Nass can sacrifice only a Shield on a friendly Gungan")
						var beasts: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "Beast")
						suite.check(beasts.size() == step and beasts.all(func(unit): return unit.shield_count() == 1 and unit.exhausted),
							"Nass creates and Shields exactly one Beast per payment")
					"TWI_048":
						suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1])
							and m.pending.get("options") == [space.uid] and m.submit_choice([space.uid])
							and source.damage == step and space.damage == 2 * step,
							"Aethersprite takes one and deals two to the other space unit each time")
					"SHD_103":
						suite.check(foe.uid not in m.pending.get("options", []) and m.submit_choice([ally.uid]) and ally.has_kw("sentinel")
							and ally.upgrades.size() == step - 1 and (step == 1 or ally.upgrades[0].name() == "Experience"),
							"Rieekan grants Sentinel first and then one Experience to an ally already holding Sentinel")
					"SEC_171":
						var victim := foe if step == 1 else space
						suite.check(m.pending.get("min") == 0 and m.submit_choice([victim.uid])
							and victim.damage == 1 and source.kw("raid") == step,
							"Punishing One deals one and counts damaged enemies for its Raid only")
					"SEC_048":
						var marked := foe if step == 1 else space
						suite.check(m.pending.get("options") == [foe.uid, space.uid] and m.submit_choice([marked.uid])
							and marked.has_kw("sentinel") and source.has_kw("sentinel") and not ally.has_kw("sentinel"),
							"Rex gives himself and the selected enemy Sentinel at both printed timings")
			if id in ["SHD_103", "SEC_048"]:
				m._expire("phase")
				suite.check(not ally.has_kw("sentinel") and not source.has_kw("sentinel")
					and not foe.has_kw("sentinel") and not space.has_kw("sentinel"), "The granted Sentinel ends after the phase")
		"TWI_035":
			m.active = 0
			m.exhaust(source, false)
			suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": enemy_base.uid}), "Morgan can attack normally")
			preload("res://tests/printed_effect_rules.gd")._resolve_keyword_first(suite, m, source, "Restore 1")
			suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [ally.uid]
				and m.submit_choice([ally.uid] if accept else []) and friendly_base.damage == 3
				and top.zone == ("hand" if accept else "deck") and ally.in_play() != accept,
				"Morgan restores one and draws only after an optional allied sacrifice")
		"TWI_033":
			suite.check(source.has_kw("sentinel"), "MagnaGuard gains Sentinel when played")
			m._expire("phase")
			m.defeat(foe)
			m.pump()
			suite.check(not source.has_kw("sentinel"), "An enemy defeat does not restore Sentinel")
			m.defeat(ally)
			m.pump()
			suite.check(source.has_kw("sentinel"), "A friendly defeat restores Sentinel for this phase")
		"TS26_077":
			preload("res://tests/printed_effect_rules.gd")._resolve_keyword_first(suite, m, source, "Ambush")
			suite.check(m.submit_choice([foe.uid]) and foe.damage == source.printed_power()
				and m.pending.get("kind") == "yesno" and m.submit_choice([int(accept)]),
				"Droideka can Ambush an enemy and separately agree to its optional purchase")
			suite.check(source.shield_count() == int(accept) and source.upgrades.size() == 2 * int(accept)
				and (not accept or source.upgrades.any(func(token): return token.name() == "Experience"))
				and m.players[0].ready_resources() == initial_ready - source.cost() - 2 * int(accept),
				"Two resources grant one Experience and one Shield")
		"SHD_049":
			suite.check(m.pending.get("min") == 0 and foe.uid not in m.pending.get("options", [])
				and m.submit_choice([ally.uid] if accept else []) and ally.damage == (0 if accept else 4)
				and ally.shield_count() == 2 * int(accept), "The Mandalorian fully heals and grants two Shields to a unit costing two or less")
		"SEC_136":
			m.defeat(source)
			m.pump()
			suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [ally.uid]
				and m.submit_choice([ally.uid] if accept else []) and enemy_base.damage == 4 * int(accept)
				and ally.in_play() != accept and friendly_base.damage == 4, "Pryce optionally sacrifices another ally to deal four to the opposing base")
		"SEC_215", "TS26_076":
			m.defeat(source)
			m.pump()
			suite.check(m.pending.get("player") == 1 and m.pending.get("min") == 0 and m.pending.get("options") == [payment.uid]
				and m.submit_choice([payment.uid] if accept else []) and payment.exhausted != accept
				and m.players[0].resources[0].exhausted, "%s lets only the opponent ready one selected resource" % id)
		"SEC_165":
			suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [ally.uid]
				and m.submit_choice([ally.uid] if accept else []) and ally.damage == int(accept) and ally.exhausted != accept,
				"The Disciplinarian readies the same two-power ally after dealing one damage")
		"SEC_139":
			suite.check(m.pending.get("min") == 0 and (foe.uid not in m.pending.get("options", [])) == accept
				and m.submit_choice([space.uid]) and space.damage == 3, "Miraj's entry damage can only target an undamaged unit")
			m.active = 0
			suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": foe.uid}) and foe.zone == "discard"
				and enemy_base.damage == int(accept) and not ally.has_kw("overwhelm"),
				"Miraj grants a friendly attacker Overwhelm only against a damaged defender")
		"SEC_051":
			suite.check(foe.zone == "discard" and space.power() == 0 and space.max_hp() == 5
				and ally.power() == 3 and m.submit_choice([ally.uid]) and ally.upgrades.size() == 1
				and ally.upgrades[0].name() == "Experience", "Bo-Katan reduces opposing units by three and awards the chosen ally one Experience on an opposing defeat")
			m._expire("phase")
			suite.check(space.power() == 3 and space.max_hp() == 8, "Bo-Katan's reduction lasts one phase")
		"SOR_051":
			var penalty := 6 if accept else 3
			suite.check(ally.uid not in m.pending.get("options", []) and m.submit_choice([foe.uid])
				and foe.power() == 7 - penalty and foe.max_hp() == 8 - penalty and space.power() == 3,
				"Luke reduces the selected enemy by the larger amount only after a friendly defeat")
			m._expire("phase")
			suite.check(foe.power() == 7 and foe.max_hp() == 8, "Luke's debuff expires at phase end")
	suite.check(m.pending.is_empty(), "%s completes its printed entry, attack or defeat triggers" % id)
