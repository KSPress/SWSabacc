extends RefCounted

const INITIATIVE_RULES := ["ASH_125", "ASH_155", "HMW_168", "SEC_168"]
const DRAW_RULES := ["ASH_169", "LAW_052"]
const DAMAGE_RULES := ["ASH_204", "HMW_156", "HMW_211", "JTL_054", "JTL_062", "TS26_073"]
const BOARD_RULES := ["ASH_243", "HMW_073", "HMW_084", "HMW_115", "HMW_117", "TS26_020", "TWI_094"]
const ACTION_RULES := ["ASH_217", "SHD_028", "SHD_080", "JTL_219"]
const DEFEAT_RULES := ["HMW_202", "SOR_036", "SOR_134"]
const KEYWORDS := {"ASH_125": {"hidden": 1}, "HMW_073": {"restore": 1},
	"HMW_084": {"restore": 1}, "TS26_020": {"grit": 1, "raid": 1}}
const AFTERMATH := ["SHD_085", "LAW_159", "JTL_071", "HMW_056", "TS26_042", "HMW_119", "LOF_180", "LOF_231",
	"LOF_045", "IC27_024", "SEC_202", "TWI_114", "TWI_164", "TWI_043"]
const AFTERMATH_KEYWORDS := {"JTL_071": {"restore": 2}, "HMW_056": {"hidden": 1}, "LOF_045": {"restore": 1},
	"TWI_114": {"overwhelm": 1}}


static func run(suite, verify_keywords: Callable) -> void:
	for id in INITIATIVE_RULES + DRAW_RULES + DAMAGE_RULES + BOARD_RULES + ACTION_RULES + DEFEAT_RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			if id in INITIATIVE_RULES:
				_verify_initiative(suite, id)
			elif id in DRAW_RULES:
				_verify_draw(suite, id)
			elif id in DAMAGE_RULES:
				_verify_damage(suite, id)
			elif id in BOARD_RULES:
				_verify_board(suite, id)
			elif id in ACTION_RULES:
				_verify_actions(suite, id)
			else:
				_verify_defeat(suite, id)
			if KEYWORDS.has(id):
				verify_keywords.call(suite, id, KEYWORDS[id]), ids)
	for id in AFTERMATH:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_aftermath(suite, id, true)
			if id in ["SHD_085", "LAW_159", "HMW_056", "LOF_180", "LOF_231"]:
				_verify_aftermath(suite, id, false)
			if AFTERMATH_KEYWORDS.has(id):
				verify_keywords.call(suite, id, AFTERMATH_KEYWORDS[id]), ids)


static func _actor(suite, m: Match, owner: int, arena: String) -> CardInst:
	var unit: CardInst = suite.add_unit(m, owner, "SOR_237" if arena == "space" else "SOR_095")
	unit.data = unit.data.merged({"power": 2, "hp": 10, "traits": [], "abilities": []}, true)
	return unit


static func _verify_initiative(suite, id: String) -> void:
	for accepted in [false, true]:
		var m: Match = suite.funded_match()
		var source: CardInst = suite.add_unit(m, 0, id, false)
		var ally := _actor(suite, m, 0, source.arena())
		var foe := _actor(suite, m, 1, source.arena())
		var enemy_base: CardInst = m.players[1].base
		m.initiative = 1
		suite.check(source.power() == source.printed_power() and m.pending.is_empty(), "%s starts without friendly initiative" % id)
		m.active = int(not accepted) if id == "SEC_168" else 0
		suite.check(m.do_action({"a": "claim", "token": "initiative"}), "%s reaches the ordinary initiative claim" % id)
		match id:
			"ASH_125":
				suite.check(source.power() == source.printed_power() + 2 and source.max_hp() == source.printed_hp(),
					"The shuttle gains only two power when its controller takes initiative")
				m.initiative = 1
				suite.check(source.power() == source.printed_power(), "The shuttle loses the bonus when the opponent has initiative")
			"ASH_155":
				suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [ally.uid]
					and m.submit_choice([ally.uid] if accepted else []), "Grogu offers an optional attack only to the ready friendly unit")
				if accepted:
					suite.check(m.submit_choice([foe.uid]), "Grogu's ready ally can attack a regular defender")
				suite.check(ally.exhausted == accepted and foe.damage == 2 * int(accepted),
					"Only the accepted initiative attack exhausts the attacker and damages the defender")
			"HMW_168":
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(accepted)])
					and m.players[0].base.damage == 3 * int(accepted), "Ezra's initiative ability costs three damage to his own base")
				var beasts: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "Beast")
				suite.check(beasts.size() == int(accepted) and beasts.all(func(unit): return unit.exhausted),
					"Ezra creates exactly one exhausted Beast after accepting")
			"SEC_168":
				if accepted:
					suite.check(m.pending.get("options") == [m.players[0].base.uid, enemy_base.uid]
						and m.submit_choice([enemy_base.uid]), "Ziton can choose either base after taking initiative")
				suite.check(enemy_base.damage == 2 * int(accepted) and m.players[0].base.damage == 0,
					"Ziton deals two only on his controller's claim")
		suite.check(m.pending.is_empty(), "%s resolves initiative without leaving an open choice" % id)


static func _verify_draw(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	m.rules.regroup_resource = 0
	for i in 4:
		var card := m._new_inst("SOR_095", 0)
		card.zone = "deck"
		m.players[0].deck.push_front(card)
	var mandalorian := id == "LAW_052"
	var source: CardInst = suite.put_in_hand(m, id) if mandalorian else suite.add_unit(m, 0, id)
	var token_name := "Shield" if mandalorian else "Advantage"
	if mandalorian:
		var top: CardInst = m.players[0].deck[0]
		suite.check(m.do_action({"a": "play", "uid": source.uid}) and top.zone == "hand" and source.shield_count() == 1,
			"The Mandalorian draws exactly one when played and shields himself in the action phase")
	var initial := source.upgrades.size()
	m.draw(1, 2)
	m.pump()
	suite.check(source.upgrades.size() == initial, "%s ignores opponent draws" % id)
	m.draw(0, 2)
	m.pump()
	suite.check(source.upgrades.size() == initial + 1 and source.upgrades[-1].name() == token_name,
		"%s produces one printed token from a draw of multiple cards" % id)
	suite.check(m.do_action({"a": "pass"}) and m.do_action({"a": "pass"})
		and source.upgrades.size() == initial + (1 if mandalorian else 2) and m.pending.is_empty(),
		"%s observes its printed action-phase or regroup draw timing" % id)


static func _verify_damage(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var played := id in ["JTL_054", "TS26_073"]
	var source: CardInst = suite.put_in_hand(m, id) if played else suite.add_unit(m, 0, id)
	var foe := _actor(suite, m, 1, "space")
	var ally := _actor(suite, m, 0, "ground")
	var base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	if played:
		suite.check(m.do_action({"a": "play", "uid": source.uid}) and source.shield_count() == 1,
			"%s receives its printed Shield when played" % id)
	match id:
		"ASH_204":
			m.deal_damage(enemy_base, 1, ally)
			m.pump()
			suite.check(source.upgrades.is_empty(), "Blade Three ignores damage to the opposing base")
			m.deal_damage(base, 2, foe)
			m.pump()
			suite.check(source.upgrades.size() == 1 and source.upgrades[0].name() == "Advantage",
				"Blade Three creates one Advantage from one instance of friendly base damage")
		"HMW_156", "HMW_211":
			m.deal_damage(source, 1, foe)
			m.pump()
			if id == "HMW_211":
				suite.check(m.pending.get("min") == 0 and m.submit_choice([foe.uid]) and foe.exhausted,
					"Tech may exhaust the selected unit after surviving damage")
			else:
				suite.check(enemy_base.damage == 2 and base.damage == 0, "Acklay deals two damage to the enemy base after surviving damage")
			m.deal_damage(source, source.max_hp(), foe)
			m.pump()
			suite.check(source.zone == "discard" and m.pending.is_empty() and enemy_base.damage == (2 if id == "HMW_156" else 0),
				"%s does not respond to lethal damage" % id)
		"JTL_054":
			m.defeat(source.upgrades[0])
			m.pump()
			m.active = 1
			suite.check(m.do_action({"a": "attack", "uid": foe.uid, "target": source.uid})
				and source.damage == 1 and foe.power() == 2, "Gold Leader reduces the attacking unit's power by one while defending")
			m.exhaust(source, false)
			m.active = 0
			suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": foe.uid}) and source.damage == 3,
				"Gold Leader does not reduce the opposing unit's power when attacking")
		"JTL_062":
			m.heal(source, 1)
			m.pump()
			suite.check(m.pending.is_empty(), "The Silver Angel requires damage to actually be healed")
			source.damage = 2
			m.heal(source, 2)
			m.pump()
			suite.check(m.pending.get("min") == 0 and ally.uid not in m.pending.get("options", [])
				and m.submit_choice([foe.uid]) and foe.damage == 1, "The Silver Angel can deal one to a space unit after being healed")
		"TS26_073":
			m.deal_damage(base, 1, foe)
			m.pump()
			suite.check(m.pending.is_empty(), "Moralo requires combat damage to the base")
			m.active = 1
			suite.check(m.do_action({"a": "attack", "uid": foe.uid, "target": base.uid})
				and m.pending.get("min") == 0 and m.submit_choice([ally.uid]) and ally.damage == 1
				and source.shield_count() == 1 and base.damage == 3,
				"Moralo deals exactly one to the chosen unit after enemy combat hits his base")
	suite.check(m.pending.is_empty(), "%s finishes its reaction without leaving a prompt" % id)


static func _verify_board(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var ally := _actor(suite, m, 0, "ground")
	var foe := _actor(suite, m, 1, "ground")
	var enemy_base: CardInst = m.players[1].base
	var base: CardInst = m.players[0].base
	var source: CardInst
	if id == "HMW_084":
		for condition in ["none", "gungan", "naboo"]:
			m = suite.funded_match()
			var local := _actor(suite, m, 0, "ground")
			var opposing := _actor(suite, m, 1, "ground")
			opposing.data["traits"] = ["gungan"]
			if condition == "gungan":
				local.data["traits"] = ["gungan"]
			elif condition == "naboo":
				base = m.players[0].base
				base.data = base.data.merged({"traits": ["naboo"]}, true)
			source = suite.put_in_hand(m, id)
			suite.check(m.do_action({"a": "play", "uid": source.uid}) and source.shield_count() == int(condition != "none"),
				"Gunga City Guard gets a Shield only from a friendly Gungan or Naboo base")
		return
	if id == "ASH_243":
		source = suite.put_in_hand(m, id)
		suite.check(m.do_action({"a": "play", "uid": source.uid}) and source.exhausted and source.shield_count() == 1
			and not source.has_kw("sentinel"), "Darth Vader enters shielded and lacks Sentinel while exhausted")
		m.exhaust(source, false)
		suite.check(m.attack_targets(foe) == [source.uid], "Ready Vader forces attacks to target him")
		m.exhaust(source, true)
		suite.check(m.attack_targets(foe).has(base.uid), "Exhausting Vader opens attacks on the base")
		return
	source = suite.add_unit(m, 0, id)
	match id:
		"HMW_073":
			var upgrade := m.attach_token(source, "shield")
			suite.check(source.power() == source.printed_power() + 1 and source.max_hp() == source.printed_hp() + 1
				and ally.power() == 2, "Upgraded Peppi Bow gains exactly +1/+1")
			m.defeat(upgrade)
			m.pump()
			suite.check(source.power() == source.printed_power() and source.max_hp() == source.printed_hp(),
				"Peppi loses the bonus after the last upgrade leaves")
		"HMW_115":
			base.damage = 5
			for cost in [4, 3]:
				var recruit: CardInst = suite.put_in_hand(m, "SOR_095")
				recruit.data = recruit.data.merged({"cost": cost}, true)
				m.active = 0
				suite.check(m.do_action({"a": "play", "uid": recruit.uid}) and base.damage == (5 if cost == 4 else 4),
					"Leia heals one only for a friendly unit costing no more than three")
		"HMW_117":
			var count: int = m.players[0].resources.size()
			for i in count:
				m.players[0].resources[i].exhausted = true
				suite.check(source.kw("raid") == i + 1 and source.has_kw("overwhelm") == (i == count - 1),
					"Chewbacca gains Raid per exhausted resource and Overwhelm only when all are exhausted")
			foe.data["hp"] = 1
			suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": foe.uid})
				and foe.zone == "discard" and enemy_base.damage == count - 1,
				"Chewbacca's scaled raid damage carries over to the base through Overwhelm")
		"TS26_020":
			suite.check(m.attack_targets(foe) == [source.uid], "Undamaged 501st Veteran screens the base")
			m.deal_damage(source, 1, foe)
			m.pump()
			suite.check(m.attack_targets(foe).has(base.uid), "The damaged Veteran loses Sentinel")
			m.heal(source, 1)
			m.pump()
			suite.check(m.attack_targets(foe) == [source.uid], "The healed Veteran regains Sentinel")
		"TWI_094":
			var enemy_token := m.create_unit_token(1, "clone_trooper")
			m.pump()
			suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": enemy_base.uid}), "Shaak Ti attacks normally")
			var tokens: Array = m.players[0].units.filter(func(unit): return unit.is_token)
			suite.check(tokens.size() == 1 and tokens[0].name() == "Clone Trooper" and tokens[0].exhausted
				and tokens[0].power() == tokens[0].printed_power() + 1
				and enemy_token.power() == enemy_token.printed_power() and ally.power() == 2,
				"Shaak Ti creates a Clone Trooper and buffs only friendly tokens")


static func _verify_actions(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var played := id in ["JTL_219", "SHD_080"]
	var source: CardInst = suite.put_in_hand(m, id) if played else suite.add_unit(m, 0, id)
	var ally := _actor(suite, m, 0, "ground")
	var foe := _actor(suite, m, 1, "ground")
	var ship := _actor(suite, m, 1, "space")
	var base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	base.damage = 4
	if played:
		suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s enters through ordinary play" % id)
	if id == "JTL_219":
		var ready_after_cost: int = m.players[0].resources.size() - source.cost()
		suite.check(foe.uid not in m.pending.get("options", []) and m.submit_choice([ally.uid])
			and ally.damage == 1 and m.players[0].ready_resources() == ready_after_cost + 1,
			"Rafa deals one to a friendly unit and readies one resource when played")
		m.active = 0
		m.exhaust(source, false)
		m.players[0].resources[0].exhausted = true
		var before: int = m.players[0].ready_resources()
		suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": enemy_base.uid})
			and m.submit_choice([ally.uid]) and ally.damage == 2 and m.players[0].ready_resources() == before + 1
			and enemy_base.damage == source.printed_power(), "Rafa repeats both effects on attack before dealing combat damage")
		return
	if id == "SHD_080":
		suite.check(base.damage == 3, "Crumb heals one damage when played")
		m.active = 0
		m.exhaust(source, false)
	suite.check(m.do_action({"a": "ability", "uid": source.uid, "idx": 0}), "%s can pay for its printed action" % id)
	match id:
		"ASH_217":
			var discarded: CardInst = m.players[0].hand[0]
			suite.check(source.exhausted and m.submit_choice([discarded.uid]) and discarded.zone == "discard"
				and m.submit_choice([foe.uid]) and foe.exhausted and not ally.exhausted,
				"The Majordomo exhausts and discards one card to exhaust the selected unit")
		"SHD_028":
			var top: CardInst = m.players[0].deck[0]
			suite.check(source.exhausted and foe.uid not in m.pending.get("options", [])
				and m.submit_choice([ally.uid]) and ally.damage == 1 and top.zone == "hand",
				"Pershing exhausts and deals one to a friendly unit to draw the top card")
		"SHD_080":
			suite.check(source.zone == "hand" and ship.uid not in m.pending.get("options", [])
				and m.submit_choice([foe.uid]) and foe.damage == 1 and ally.damage == 0,
				"Crumb returns to hand as the cost of dealing exactly one to a ground unit")
	suite.check(m.pending.is_empty(), "%s finishes its action without leaving a prompt" % id)


static func _verify_defeat(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var enemy := _actor(suite, m, 1, "ground")
	var ally := _actor(suite, m, 0, "ground")
	var base: CardInst = m.players[1].base
	if id == "SOR_036":
		var hask: CardInst = suite.add_unit(m, 0, id)
		m.defeat(_actor(suite, m, 0, "ground"))
		m.pump()
		suite.check(m.pending.is_empty(), "Hask ignores friendly defeat")
		m.defeat(enemy)
		m.pump()
		suite.check(m.pending.get("options").size() == 2 and m.submit_choice([ally.uid])
			and ally.upgrades.size() == 1 and ally.upgrades[0].name() == "Experience" and hask.upgrades.is_empty(),
			"Hask grants exactly one Experience to a chosen friendly unit after an opponent defeat")
		return
	var source: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s enters through ordinary play" % id)
	for timing in ["entry", "defeat"]:
		if timing == "defeat":
			m.defeat(source)
			m.pump()
		if id == "SOR_134":
			suite.check(m.pending.get("options") == [enemy.uid] and m.submit_choice([enemy.uid])
				and enemy.damage == (2 if timing == "entry" else 4) and base.damage == enemy.damage,
				"Ruthless Raider deals two to both an enemy unit and the enemy base on %s" % timing)
		else:
			suite.check(m.pending.get("min") == 0 and ally.uid in m.pending.get("options", []) and m.submit_choice([enemy.uid])
				and enemy.damage == (1 if timing == "entry" else 2) and enemy.upgrades.size() == enemy.damage
				and enemy.upgrades.all(func(token): return token.name() == "Weakness"),
				"Inferno Squad can deal one damage and one Weakness to the same unit on %s" % timing)
	suite.check(m.pending.is_empty(), "%s completes both printed triggers" % id)


static func _verify_aftermath(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var ally := _actor(suite, m, 0, "ground")
	var foe := _actor(suite, m, 1, "ground")
	var enemy_ship := _actor(suite, m, 1, "space")
	var base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	var top: CardInst = m.players[0].deck[0]
	var source: CardInst
	base.damage = 5
	enemy_base.damage = 5
	if id in ["LOF_231", "TS26_042", "IC27_024", "SEC_202"]:
		source = suite.put_in_hand(m, id)
		if id == "LOF_231" and enabled:
			m.players[0].force_token = true
		suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s is normally playable from hand" % id)
	else:
		source = suite.add_unit(m, 0, id)
	match id:
		"SHD_085", "LAW_159":
			var starting: int = m.players[0].resources.size()
			m.defeat(source)
			m.pump()
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(enabled)])
				and source.zone == ("resource" if enabled else "discard") and m.players[0].resources.size() == starting + int(enabled)
				and (not enabled or source.exhausted == (id == "LAW_159")),
				"%s optionally becomes a resource with exactly its printed ready state" % id)
		"JTL_071", "HMW_056":
			m.defeat(source)
			m.pump()
			if id == "JTL_071":
				suite.check(enemy_base.uid in m.pending.get("options", []) and ally.uid in m.pending.get("options", [])
					and m.submit_choice([enemy_base.uid]) and m.pending.get("options") == [3, 2, 1, 0]
					and m.submit_choice([3]) and enemy_base.damage == 2 and base.damage == 5,
					"The Relief Runner can heal up to three from any selected unit or base")
			else:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(enabled)]), "Yoda can elect to return to the top of his deck")
				if enabled:
					suite.check(m.submit_choice([enemy_base.uid]), "Yoda may heal either base after returning")
				suite.check(m.players[0].deck[0] == (source if enabled else top) and source.zone == ("deck" if enabled else "discard")
					and enemy_base.damage == (3 if enabled else 5), "Returning Yoda heals two from the selected base")
		"TS26_042":
			var options: Array = m.pending.get("options", [])
			suite.check(options.size() == 2 and base.uid in options and enemy_base.uid in options and m.submit_choice([enemy_base.uid]),
				"The Relief Frigate offers either base to exclude")
			suite.check(enemy_base.damage == 5 and base.damage == 2,
				"The Relief Frigate heals three from every other base (%d/%d damage)" % [base.damage, enemy_base.damage])
		"HMW_119":
			var friendly: CardInst = suite.put_in_hand(m, "SOR_126")
			suite.check(m.do_action({"a": "play", "uid": friendly.uid}) and friendly.zone == "resource" and top.zone == "deck",
				"The friendly event resources itself without triggering Saw")
			var rival := m._new_inst("SOR_126", 1)
			rival.zone = "hand"
			m.players[1].hand.append(rival)
			m.move_to_resources(1, m._new_inst("SOR_095", 1))
			m.active = 1
			suite.check(m.do_action({"a": "play", "uid": rival.uid})
				and top.zone == "resource" and top.exhausted and top.controller == 0,
				"Saw resources the top card exhausted only in response to the opposing event")
		"LOF_180":
			m.defeat(source if enabled else enemy_ship)
			m.pump()
			var child: CardInst = suite.put_in_hand(m, "SOR_095")
			suite.check(m.do_action({"a": "play", "uid": child.uid}) and child.has_kw("ambush") == enabled,
				"The Shade's defeat grants Ambush to the next friendly unit")
			if enabled:
				suite.check(m.submit_choice([foe.uid]) and foe.damage == child.printed_power(), "The recipient can make an Ambush attack")
			m.active = 0
			var later: CardInst = suite.put_in_hand(m, "SOR_095")
			suite.check(m.do_action({"a": "play", "uid": later.uid}) and not later.has_kw("ambush"),
				"The Ambush grant is consumed by just one play")
		"LOF_231":
			var order := preload("res://tests/printed_effect_rules.gd")
			if enabled:
				order._resolve_keyword_first(suite, m, source, "Shielded")
				suite.check(source.shield_count() == 1 and m.submit_choice([foe.uid]) and foe.damage == source.printed_power(),
					"Tyranus gains Ambush while the Force is with you")
			else:
				suite.check(source.shield_count() == 1 and foe.damage == 0 and not source.has_kw("ambush"),
					"Tyranus remains Shielded even without the Force")
		"LOF_045":
			ally.data["traits"] = ["jedi"]
			foe.data["traits"] = ["jedi"]
			suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": enemy_base.uid}), "Yaddle attacks normally")
			preload("res://tests/printed_effect_rules.gd")._resolve_keyword_first(suite, m, source, "Restore 1")
			suite.check(ally.kw("restore") == 1 and source.kw("restore") == 1 and not foe.has_kw("restore") and base.damage == 4,
				"Yaddle grants Restore 1 to each other friendly Jedi")
			m._expire("phase")
			suite.check(not ally.has_kw("restore"), "Yaddle's allied bonus ends with the phase")
		"IC27_024", "SEC_202":
			var thrawn := id == "IC27_024"
			var times := ["play", "attack", "defeat"] if thrawn else ["play", "defeat"]
			for timing in times:
				if timing == "attack":
					m.active = 0
					m.exhaust(source, false)
					suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": enemy_base.uid}),
						"Thrawn repeats the effect on attack")
				elif timing == "defeat":
					m.defeat(source)
					m.pump()
				var difference := ally.upgrades.size()
				var power := ally.power()
				suite.check(m.pending.get("min") == int(not thrawn) and m.pending.get("options") == [ally.uid]
					and m.submit_choice([ally.uid]), "Only the other friendly unit can receive the %s effect" % timing)
				suite.check(ally.has_kw("sentinel" if thrawn else "saboteur") and ally.power() == power + 1
					and ally.upgrades.size() == difference + int(thrawn), "The selected ally receives the exact power, token and keyword")
				m._expire("phase")
				suite.check(not ally.has_kw("sentinel" if thrawn else "saboteur"), "Each keyword grant ends with the phase")
		"TWI_114", "TWI_164":
			var cody := id == "TWI_114"
			suite.check(not ally.has_kw("overwhelm") and source.kw("raid") == 0, "Two friendly units do not activate Coordinate")
			var guard := _actor(suite, m, 0, "space")
			if cody:
				suite.check(ally.power() == 3 and ally.max_hp() == 11 and guard.has_kw("overwhelm") and ally.has_kw("overwhelm")
					and not foe.has_kw("overwhelm") and source.power() == source.printed_power(),
					"Cody grants +1/+1 and Overwhelm to other friendly units at three")
			else:
				suite.check(source.kw("raid") == 2 and not ally.has_kw("raid"), "Hevy gains Raid 2 at three friendly units")
			m.defeat(guard)
			m.pump()
			suite.check(not ally.has_kw("overwhelm") and not source.has_kw("raid"), "Coordinate ends below three units")
			if not cody:
				m.defeat(source)
				m.pump()
				suite.check(foe.damage == 1 and enemy_ship.damage == 0 and ally.damage == 0, "Hevy's defeat damages only enemy ground units")
		"TWI_043":
			foe.data["traits"] = ["republic"]
			suite.check(not source.has_kw("sentinel"), "An opposing Republic unit cannot grant Sentinel")
			ally.data["traits"] = ["republic"]
			suite.check(source.has_kw("sentinel"), "Another friendly Republic unit grants Sentinel")
			m.defeat(source)
			m.pump()
			var clones: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "Clone Trooper")
			suite.check(clones.size() == 1 and clones[0].exhausted, "The Representative creates one exhausted Clone Trooper on defeat")
	suite.check(m.pending.is_empty(), "%s completes its printed ability" % id)
