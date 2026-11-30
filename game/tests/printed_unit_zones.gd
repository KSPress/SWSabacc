extends RefCounted

const RULES := ["SHD_204", "JTL_249", "HMW_204", "SHD_214", "SOR_197", "SHD_154", "SHD_102",
	"LAW_144", "LOF_036", "LOF_200"]
const KEYWORDS := {"SOR_197": {"saboteur": 1}, "SHD_154": {"overwhelm": 1}, "LOF_200": {"ambush": 1}}


static func run(suite, verify_keywords: Callable) -> void:
	for id in RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id, true)
			if id not in ["JTL_249", "SOR_197"]:
				_verify(suite, id, false)
			if KEYWORDS.has(id):
				verify_keywords.call(suite, id, KEYWORDS[id]), ids)


static func _discard(m: Match, id: String, owner := 0) -> CardInst:
	var card := m._new_inst(id, owner)
	card.zone = "discard"
	m.players[owner].discard.append(card)
	return card


static func _verify(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, id)
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var enemy: CardInst = suite.add_unit(m, 1, "SOR_095")
	var ship: CardInst = suite.add_unit(m, 1, "SOR_237")
	enemy.data = enemy.data.merged({"hp": 20, "power": 0}, true)
	ship.data = ship.data.merged({"hp": 20, "power": 0}, true)
	var top: CardInst = m.players[0].deck[0]
	var reserve: CardInst = m.players[0].resources[0]
	var initial: int = m.players[0].resources.size()
	var desired: CardInst
	var decoy: CardInst
	var uses_smuggle := id == "SHD_204" and not enabled
	match id:
		"SHD_204":
			if uses_smuggle:
				m.move_to_resources(0, source)
		"HMW_204":
			desired = _discard(m, "SOR_095")
			desired.data = desired.data.merged({"cost": 4}, true)
			m.rules.regroup_draw = 0
			m.rules.regroup_resource = 0
		"SOR_197":
			desired = m._new_inst("SOR_095", 1)
			m.move_to_resources(0, desired)
			initial += 1
		"SHD_102":
			desired = _discard(m, "SOR_095")
			decoy = _discard(m, "SOR_237")
		"LAW_144":
			m.players[0].hand.assign([source])
			desired = suite.put_in_hand(m, "SOR_095")
			desired.data = desired.data.merged({"aspects": ["heroism"]}, true)
			decoy = suite.put_in_hand(m, "SOR_095")
			decoy.data = decoy.data.merged({"aspects": []}, true)
		"LOF_036":
			ally.data = ally.data.merged({"traits": ["night"]}, true)
			decoy = suite.add_unit(m, 0, "SOR_095")
			decoy.data = decoy.data.merged({"name": "Old Daka", "traits": ["night"], "unique": false}, true)
			enemy.data["traits"] = ["night"]
			desired = _discard(m, "SOR_095")
			desired.data = desired.data.merged({"traits": ["night"]}, true)
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "smuggle" if uses_smuggle else "play", "uid": source.uid}), "%s is playable through its printed route" % id)
	match id:
		"SHD_204":
			if enabled:
				suite.check(source.has_kw("ambush") and m.pending.get("min") == 0 and m.submit_choice([ship.uid])
					and ship.damage == source.power() and top.zone == "deck", "A Falcon played from hand can Ambush")
			else:
				suite.check(source.in_play() and source.exhausted and not source.has_kw("ambush")
					and m.players[0].ready_resources() == ready - 6 and top.zone == "resource" and top.exhausted,
					"Smuggling the Falcon costs six and replaces the resource without granting Ambush")
		"JTL_249":
			var plain: CardInst = suite.add_unit(m, 0, "SOR_237")
			var power := source.power()
			for i in 2:
				m.active = 0
				var pilot: CardInst = suite.put_in_hand(m, "JTL_246")
				suite.check(m.do_action({"a": "pilot", "uid": pilot.uid, "target": source.uid})
					and pilot.attached_to == source and source.power() == power + (i + 1) * (pilot.printed_power() + 1),
					"The Falcon takes an additional Pilot and gains one power beyond each Pilot's own stats")
			var third: CardInst = suite.put_in_hand(m, "JTL_246")
			var hosts := Effects.upgrade_targets(m, 0, third, true)
			suite.check(plain in hosts and source not in hosts and source.upgrades.size() == 2,
				"The Falcon remains limited to two Pilots")
		"HMW_204":
			suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [desired.uid]
				and m.submit_choice([desired.uid] if enabled else []), "Nightbrother may play a unit from the discard pile")
			suite.check(m.players[0].ready_resources() == ready - source.cost() - int(enabled)
				and (desired.in_play() and not desired.exhausted if enabled else desired.zone == "discard"),
				"The recovered four-cost unit enters ready for one")
			if enabled:
				m.active = 0
				suite.check(m.do_action({"a": "attack", "uid": desired.uid, "target": m.players[1].base.uid}),
					"The recovered unit can immediately take an action")
				suite.check(m.do_action({"a": "pass"}) and m.do_action({"a": "pass"}) and desired.zone == "discard",
					"The temporary unit is defeated at the next regroup")
		"SHD_214":
			suite.check(m.pending.get("min") == 0 and m.submit_choice([reserve.uid] if enabled else []),
				"The Trader can return one chosen controlled resource to its owner")
			if enabled:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]), "Returning a resource offers its optional replacement")
			suite.check(reserve.zone == ("hand" if enabled else "resource") and top.zone == ("resource" if enabled else "deck")
				and (not enabled or top.exhausted) and m.players[0].resources.size() == initial,
				"The Trader replaces the selected card with the top card exhausted")
		"SOR_197":
			suite.check(m.pending.get("min") == 0 and m.pending.get("max") == 2 and m.submit_choice([reserve.uid, desired.uid])
				and desired in m.players[1].hand and reserve in m.players[0].hand and m.players[0].resources.size() == initial - 2,
				"Lando returns up to two controlled resources to their respective owners' hands")
		"SHD_154":
			suite.check(m.pending.get("min") == 0 and m.submit_choice([reserve.uid] if enabled else []),
				"Wrecker may defeat one friendly resource")
			if enabled:
				suite.check(ship.uid not in m.pending.get("options", []) and m.submit_choice([enemy.uid]), "Wrecker deals damage only to a ground unit")
			suite.check(enemy.damage == 5 * int(enabled) and m.players[0].resources.size() == initial - int(enabled)
				and reserve.zone == ("discard" if enabled else "resource"), "Wrecker deals five damage only after the resource is lost")
		"SHD_102":
			preload("res://tests/printed_effect_rules.gd")._resolve_keyword_first(suite, m, source, "Ambush")
			suite.check(m.submit_choice([ship.uid]) and ship.damage == source.power(), "The Marauder can Ambush in space")
			var selected := desired if enabled else decoy
			suite.check(m.pending.get("options") == [desired.uid, decoy.uid] and m.submit_choice([selected.uid]),
				"The Marauder can choose either discarded card")
			suite.check(desired.zone == ("resource" if enabled else "discard") and (not enabled or desired.exhausted)
				and decoy.zone == "discard", "Only a card with a name shared by a friendly unit becomes a resource")
		"LAW_144":
			suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [desired.uid]
				and m.submit_choice([desired.uid] if enabled else []), "The Phantom can optionally play only a Heroism unit")
			suite.check(m.players[0].ready_resources() == ready - source.cost() - desired.cost() * int(enabled)
				and (desired.in_play() and desired.upgrades.size() == 1 and desired.upgrades[0].name() == "Experience"
					if enabled else desired.zone == "hand"), "The Phantom pays the selected unit's normal cost and gives it one Experience")
		"LOF_036":
			suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [ally.uid]
				and m.submit_choice([ally.uid] if enabled else []), "Daka can sacrifice only a friendly Night unit with a different name")
			if enabled:
				suite.check(m.pending.get("options") == [ally.uid] and m.pending.get("min") == 0
					and m.submit_choice([ally.uid]) and ally.in_play() and ally.exhausted,
					"Only the specifically defeated card may be replayed for free")
			suite.check(ally.in_play() and desired.zone == "discard" and m.players[0].ready_resources() == ready - source.cost(),
				"Daka's follow-up spends no extra resources")
		"LOF_200":
			suite.check(m.submit_choice([]) and source.exhausted, "Qui-Gon can decline his optional Ambush")
			m.defeat(source)
			m.pump()
			suite.check(m.pending.get("min") == 0 and ship.uid not in m.pending.get("options", [])
				and m.submit_choice([enemy.uid]) and m.pending.get("player") == 1
				and m.submit_choice([0 if enabled else 1]), "The owner of the selected non-leader ground unit chooses top or bottom")
			suite.check(enemy.zone == "deck" and m.players[1].deck[0 if enabled else -1] == enemy,
				"The unit goes to the owner's chosen deck position")
	suite.check(m.pending.is_empty(), "%s resolves its printed play and movement rules" % id)
