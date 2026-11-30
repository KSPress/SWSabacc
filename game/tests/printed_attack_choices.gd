extends RefCounted

const PrintedEffects = preload("res://tests/printed_effect_rules.gd")

const CASES := ["JTL_037", "LAW_031", "LAW_068", "HMW_061", "JTL_186", "SEC_162", "SEC_164",
	"SHD_048", "SEC_208", "SEC_224", "HMW_065", "ASH_043", "TWI_165", "SHD_216"]
const KEYWORDS := {"SHD_048": {"grit": 1}, "SEC_208": {"saboteur": 1}, "SEC_224": {"raid": 2},
	"TWI_165": {"saboteur": 1}, "SHD_216": {"ambush": 1}}
const MORE := ["HMW_124", "JTL_202", "JTL_097", "SHD_220", "SHD_118", "SEC_096", "TWI_082", "HMW_182",
	"LOF_065", "TWI_202", "SHD_246"]
const MORE_KEYWORDS := {"JTL_097": {"restore": 1}, "SHD_220": {"ambush": 1},
	"SHD_118": {"overwhelm": 1}, "HMW_182": {"grit": 1}}


static func run(suite, verify_keywords: Callable) -> void:
	for id in CASES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id, false)
			_verify(suite, id, true)
			if KEYWORDS.has(id):
				verify_keywords.call(suite, id, KEYWORDS[id]), ids)
	for id in MORE:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_extra(suite, id, false)
			_verify_extra(suite, id, true)
			if MORE_KEYWORDS.has(id):
				verify_keywords.call(suite, id, MORE_KEYWORDS[id]), ids)


static func _actor(suite, m: Match, owner: int, arena: String) -> CardInst:
	var unit: CardInst = suite.add_unit(m, owner, "SOR_237" if arena == "space" else "SOR_095")
	unit.data = unit.data.merged({"power": 4, "hp": 20, "abilities": [], "keywords": [], "traits": []}, true)
	return unit


static func _verify(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.add_unit(m, 0, id)
	var ally := _actor(suite, m, 0, "ground")
	var space := _actor(suite, m, 1, "space")
	var ground := _actor(suite, m, 1, "ground")
	var base: CardInst = m.players[0].base
	var target: CardInst = m.players[1].base
	var top: CardInst = m.players[0].deck[0]
	var proof: CardInst
	match id:
		"JTL_037", "SHD_048":
			source.damage = 2
			ground.damage = 5
		"HMW_061":
			m.attach_upgrade(m._new_inst("HMW_081", 0 if enabled else 1), base if enabled else target)
		"JTL_186":
			var previous: CardInst = suite.put_in_hand(m, "SOR_095")
			previous.data = previous.data.merged({"traits": ["pilot"] if enabled else ["trooper"]}, true)
			suite.check(m.do_action({"a": "play", "uid": previous.uid}), "The required trait comes from an actual prior play")
			m.active = 0
		"SEC_164":
			m.players[0].hand.clear()
			proof = suite.put_in_hand(m, "SOR_095")
			proof.data = proof.data.merged({"aspects": ["aggression"]}, true)
		"SEC_208", "SEC_224", "SHD_216":
			target = ground
			ground.exhausted = enabled
			if id == "SHD_216":
				ground.data["power"] = 2
				if enabled:
					ground.data["abilities"] = [{"trigger": "bounty", "effects": [{"op": "draw", "n": 1}]}]
		"ASH_043":
			ground.data["power"] = 2
		"TWI_165":
			if enabled:
				_actor(suite, m, 0, "space")
	var attack_power := source.power(true)
	suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": target.uid}),
		"%s starts combat through a normal attack" % id)
	match id:
		"JTL_037", "SHD_048":
			suite.check(m.pending.get("min") == 0 and (source.uid in m.pending.get("options", [])) == (id == "JTL_037")
				and m.submit_choice([ground.uid] if enabled else []), "%s offers its printed optional damage-based choice" % id)
			suite.check(ground.damage == 5 + (2 if id == "JTL_037" else -2) * int(enabled)
				and target.damage == attack_power and source.damage == 2, "%s uses exactly the source's damage amount" % id)
		"LAW_031":
			suite.check(m.submit_choice([ally.uid]) and m.pending.get("min") == 0
				and m.submit_choice([ground.uid] if enabled else []), "Bossk applies the mandatory buff before the optional penalty")
			suite.check(ally.power() == 5 and ally.max_hp() == 21 and ground.power() == 4 - int(enabled)
				and ground.max_hp() == 20 - int(enabled), "Bossk applies both printed stat values")
			m._expire("phase")
			suite.check(ally.power() == 4 and ground.max_hp() == 20, "Bossk's stat changes last for the phase")
		"LAW_068":
			suite.check(m.pending.get("min") == 0 and ground.uid not in m.pending.get("options", [])
				and m.submit_choice([space.uid] if enabled else []), "The Falcon's optional penalty only targets space")
			suite.check(m.pending.get("min") == 0 and space.uid not in m.pending.get("options", [])
				and m.submit_choice([] if enabled else [ground.uid]), "The Falcon's optional bonus only targets ground")
			suite.check(space.power() == (2 if enabled else 4) and ground.power() == (4 if enabled else 6)
				and space.max_hp() == 20 and ground.max_hp() == 20, "The Falcon changes only the chosen power values by two")
			m._expire("phase")
			suite.check(space.power() == 4 and ground.power() == 4, "The Falcon's bonuses end with the phase")
		"HMW_061", "JTL_186":
			if enabled and id == "JTL_186":
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]), "Mist Hunter offers an optional draw")
			suite.check(top.zone == ("hand" if enabled else "deck"), "%s draws only with its printed prior play or base upgrade" % id)
		"SEC_162":
			suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [ally.uid]
				and m.submit_choice([ally.uid] if enabled else []), "Crosshair can damage only another friendly unit")
			suite.check(ally.damage == int(enabled) and target.damage == attack_power + 2 * int(enabled),
				"Only accepting the shot to an ally adds two damage to the defending player's base")
		"SEC_164":
			suite.check(m.pending.get("kind") == "disclose" and m.submit_choice([proof.uid] if enabled else []), "Clan Ordo may disclose Aggression")
			if enabled:
				suite.check(m.pending.get("player") == 1 and m.submit_choice([]), "The opponent can inspect the revealed card")
			suite.check(base.damage == (0 if enabled else 2) and target.damage == attack_power,
				"Declining to disclose alone deals two to the attacking player's base")
		"SEC_208", "SEC_224", "SHD_216":
			if id == "SEC_208":
				PrintedEffects._resolve_keyword_first(suite, m, source, "Saboteur")
			var original := 2 if id == "SHD_216" else 4
			var reduction := (2 if id == "SEC_224" else 4) if enabled else 0
			var expected := maxi(0, original - reduction)
			suite.check(target.damage == attack_power and target.power() == original
				and (source.damage == expected or (expected >= source.printed_hp() and source.zone == "discard")),
				"%s applies the retaliation penalty only during the matching exhausted or Bounty combat" % id)
		"HMW_065":
			suite.check(ally.power() == 2 and ally.max_hp() == 18 and source.power() == attack_power,
				"The Zillo Beast only penalizes other friendly units")
			suite.check(m.pending.get("min") == 0 and m.submit_choice([ground.uid] if enabled else [])
				and ground.upgrades.size() == int(enabled) and ground.power() == 4 - int(enabled),
				"The Zillo Beast may give exactly one Weakness during its attack")
		"ASH_043":
			suite.check(m.pending.get("min") == 0 and m.submit_choice([ground.uid] if enabled else []),
				"Corona Four offers the optional power reduction on attack")
			suite.check(ground.power() == (0 if enabled else 2) and ground.max_hp() == 20, "Corona Four reduces only power by two")
			m.defeat(source)
			m.pump()
			if enabled:
				suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [ground.uid]
					and m.submit_choice([ground.uid]) and ground.zone == "discard",
					"Corona Four's defeat ability can select a non-leader at zero power")
			else:
				suite.check(ground.in_play() and m.pending.is_empty(), "A positive-power unit cannot be defeated by Corona Four")
		"TWI_165":
			if enabled:
				suite.check(m.pending.get("min") == 0 and space.uid not in m.pending.get("options", [])
					and m.submit_choice([ground.uid]), "Kit Fisto can elect to damage a ground unit with Coordinate")
			suite.check(ground.damage == 3 * int(enabled), "Only three friendly units enable Kit Fisto's printed damage")
	suite.check(m.pending.is_empty(), "%s finishes its attack trigger" % id)


static func _verify_extra(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, id) if id in ["JTL_097", "HMW_124"] else suite.add_unit(m, 0, id)
	var ally := _actor(suite, m, 0, "ground")
	var reserve := _actor(suite, m, 0, "space")
	var foe := _actor(suite, m, 1, source.arena())
	foe.data["power"] = 0
	var enemy_base: CardInst = m.players[1].base
	var friendly_base: CardInst = m.players[0].base
	var top: CardInst = m.players[0].deck[0]
	friendly_base.damage = 4
	var action := {"a": "attack", "uid": source.uid, "target": enemy_base.uid}
	match id:
		"HMW_124", "JTL_097", "JTL_202", "TWI_082":
			_verify_command(suite, m, source, ally, reserve, foe, enabled)
		"SHD_220":
			for cost in [2, 2, 4, 5] if enabled else [2, 2, 2, 2]:
				var discard := m._new_inst("SOR_095", 0)
				discard.data = discard.data.merged({"cost": cost}, true)
				discard.zone = "discard"
				m.players[0].discard.append(discard)
			if enabled:
				action["target"] = foe.uid
			suite.check(m.do_action(action) and (foe.damage == source.printed_power() + 3 if enabled
				else enemy_base.damage == source.printed_power()), "Fennec adds separate damage for each distinct discarded cost only against a unit")
		"SHD_118":
			suite.check(m.do_action(action) and source.uid not in m.pending.get("options", []) and m.pending.get("min") == 0
				and m.submit_choice([ally.uid] if enabled else []), "Kihraxz can exhaust another friendly unit as the cost")
			suite.check(ally.exhausted == enabled and enemy_base.damage == source.printed_power() + 3 * int(enabled)
				and source.power() == source.printed_power(), "The accepted exhaust grants exactly three power for one attack")
		"SEC_096":
			m.players[0].hand.clear()
			var proof: CardInst = suite.put_in_hand(m, "SOR_095")
			proof.data = proof.data.merged({"aspects": ["command", "heroism"]}, true)
			suite.check(m.do_action(action) and enemy_base.damage == source.printed_power()
				and m.pending.get("kind") == "disclose" and m.pending.get("min") == 0
				and m.submit_choice([proof.uid] if enabled else []), "After Ahsoka's attack, the dual disclosure is optional")
			if enabled:
				suite.check(m.submit_choice([]) and source.uid not in m.pending.get("options", [])
					and m.submit_choice([ally.uid]) and m.submit_choice([enemy_base.uid]),
					"After disclosure, another ready ally can attack")
			suite.check(ally.exhausted == enabled and enemy_base.damage == source.printed_power() + 4 * int(enabled),
				"The second attack resolves only after the required disclosure")
		"HMW_182":
			ally.data["traits"] = ["creature"]
			foe.data["traits"] = ["creature"]
			suite.check(m.do_action(action) and foe.uid not in m.pending.get("options", []) and reserve.uid not in m.pending.get("options", [])
				and source.uid in m.pending.get("options", []) and m.submit_choice([ally.uid] if enabled else []),
				"Nexu can damage itself or another friendly Creature, including the chosen ally")
			suite.check(ally.damage == 3 * int(enabled) and source.exhausted != enabled, "Three damage to the ally readies Nexu when accepted")
			if enabled:
				m.active = 0
				suite.check(m.do_action(action) and m.pending.is_empty() and source.exhausted and ally.damage == 3,
					"The second attack in the same round cannot repeat Nexu's ability")
		"LOF_065":
			suite.check(m.do_action(action) and m.pending.get("player") == 1 and m.pending.get("options") == [0, 1]
				and m.submit_choice([int(enabled)]), "Watto's opponent chooses which effect resolves")
			if not enabled:
				suite.check(m.pending.get("player") == 0 and m.submit_choice([ally.uid]) and ally.upgrades.size() == 1
					and ally.upgrades[0].name() == "Experience", "The attacking player chooses their ally to receive one Experience")
			suite.check(top.zone == ("hand" if enabled else "deck") and ally.upgrades.size() == int(not enabled),
				"Only the selected Watto result is paid out")
		"TWI_202":
			m.rng.seed = 17 if enabled else 39
			suite.check(m.do_action(action), "Jar Jar's random damage needs no target prompt")
			var combat_start := m.events.find_custom(func(entry): return entry.get("t") == "attack")
			var spell_packets := m.events.slice(0, combat_start if combat_start >= 0 else m.events.size()).filter(func(entry):
				return entry.get("t") == "damage" and entry.get("src") == source.uid)
			suite.check(spell_packets.size() == 1 and spell_packets[0]["n"] == 2
				and [source.uid, ally.uid, reserve.uid, foe.uid, enemy_base.uid, friendly_base.uid].has(spell_packets[0]["uid"]),
				"Jar Jar's random effect hits exactly a board unit or base with two damage")
		"SHD_246":
			suite.check(m.do_action(action) and m.pending.get("player") == 1
				and friendly_base.uid not in m.pending.get("options", []) and m.submit_choice([foe.uid]),
				"The opponent chooses a unit or base on their own side")
			suite.check(m.pending.get("kind") == "yesno" and m.pending.get("player") == 0
				and m.submit_choice([int(enabled)]) and foe.damage == 2 * int(enabled),
				"The attacker then decides whether to deal two damage to that selection")
	suite.check(m.pending.is_empty(), "%s finishes the printed attack sequence" % id)


static func _verify_command(suite, m: Match, source: CardInst, ally: CardInst, reserve: CardInst, foe: CardInst, enabled: bool) -> void:
	var base: CardInst = m.players[1].base
	var own: CardInst = m.players[0].base
	match source.id:
		"HMW_124":
			suite.check(m.do_action({"a": "play", "uid": source.uid}) and m.pending.get("min") == 0
				and m.submit_choice([ally.uid] if enabled else []), "Luminara offers an attack from her own play")
			if enabled:
				suite.check(m.submit_choice([base.uid]) and base.damage == 6 and ally.power() == 4,
					"Luminara adds two power to that attack only")
			else:
				m.active = 0
				var child: CardInst = suite.put_in_hand(m, "SOR_095")
				suite.check(m.do_action({"a": "play", "uid": child.uid}) and m.pending.get("min") == 0
					and m.submit_choice([reserve.uid]) and m.submit_choice([base.uid]) and base.damage == 6,
					"Luminara repeats the optional attack on a later friendly unit play")
		"JTL_202":
			var upgrade: CardInst = suite.put_in_hand(m, "SOR_069")
			var host := source if enabled else ally
			suite.check(m.do_action({"a": "play", "uid": upgrade.uid}) and m.submit_choice([host.uid]) and upgrade.attached_to == host,
				"The upgrade is paid for and attached normally")
			if enabled:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]) and m.submit_choice([base.uid])
					and base.damage == source.printed_power() + upgrade.printed_power() + 1,
					"The Scout Wing may attack with +1 power when upgraded")
			else:
				suite.check(m.pending.is_empty() and not source.exhausted and base.damage == 0,
					"An upgrade attached to a different unit does not trigger the Scout Wing")
		"JTL_097":
			ally.data["traits"] = ["pilot"] if enabled else ["vehicle"]
			if not enabled:
				var pilot: CardInst = suite.put_in_hand(m, "JTL_246")
				suite.check(m.do_action({"a": "pilot", "uid": pilot.uid, "target": ally.uid}) and pilot.attached_to == ally,
					"The non-Pilot unit has a paid Piloting upgrade")
				m.active = 0
			var power := ally.power()
			suite.check(m.do_action({"a": "play", "uid": source.uid}) and m.pending.get("options") == [ally.uid]
				and m.pending.get("min") == 0 and m.submit_choice([ally.uid]) and m.submit_choice([base.uid]),
				"Leia offers either a Pilot unit or a unit with a Pilot")
			suite.check(base.damage == power + 1 and own.damage == 3 and ally.power() == power and not ally.has_kw("restore"),
				"Leia lends +1 power and Restore 1 only for the chosen attack")
		"TWI_082":
			ally.data["traits"] = ["droid"]
			reserve.data["traits"] = ["droid"]
			var use := {"a": "ability", "uid": source.uid, "idx": 0}
			var first := ally if enabled else reserve
			var second := reserve if enabled else ally
			suite.check(m.do_action(use) and foe.uid not in m.pending.get("options", [])
				and m.submit_choice([first.uid]) and m.submit_choice([base.uid]) and base.damage == 4,
				"The wing leader selects a friendly Droid for the first attack")
			suite.check(first.uid not in m.pending.get("options", []) and m.submit_choice([second.uid])
				and m.submit_choice([base.uid]) and base.damage == 8 and first.exhausted and second.exhausted,
				"A different Droid attacks after the first attack finishes")
			m.exhaust(first, false)
			m.exhaust(second, false)
			m.active = 0
			suite.check(use not in m.legal_actions(0), "The unit can use its printed action only once per round")
