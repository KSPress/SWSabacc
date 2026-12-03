extends RefCounted

const DISCOUNTS := {
	"SOR_056": [["attack"], 2, "card", "unaligned"],
	"LAW_058": [["defeated"], 1, "unit", ""],
	"LAW_158": [["played", "attack"], 1, "unit", "underworld"],
	"SEC_261": [["defeated"], 1, "unit", "official"],
	"ASH_237": [["played"], 1, "unit", "imperial"],
	"JTL_098": [["played", "attack"], 1, "card", "resistance"],
}
const RECOVERY := {
	"LAW_261": ["played", "card", "underworld", true, false],
	"SHD_260": ["played", "card", "underworld", true, false],
	"ASH_097": ["defeated", "unit", "imperial", true, false],
	"SOR_183": ["played", "event", "", true, true],
	"SOR_101": ["played", "unit", "", false, false],
	"SEC_105": ["event", "unit", "", false, false],
}


static func run(suite, verify_keywords: Callable) -> void:
	for id in DISCOUNTS:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_discount_rules(suite, id, verify_keywords), ids)
	for id in RECOVERY:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_recovery_rules(suite, id, verify_keywords), ids)


static func _verify_discount_rules(suite, id: String, verify_keywords: Callable) -> void:
	for timing in DISCOUNTS[id][0]:
		_verify_discount(suite, id, timing, false)
		_verify_discount(suite, id, timing, true)
	match id:
		"SOR_056": verify_keywords.call(suite, id, {"sentinel": 1})
		"ASH_237": verify_keywords.call(suite, id, {"raid": 1})
		"LAW_058": _verify_partisan_play(suite)
		"JTL_098": _verify_snap_pilot(suite)


static func _verify_recovery_rules(suite, id: String, verify_keywords: Callable) -> void:
	_verify_recovery(suite, id, false)
	if RECOVERY[id][3]:
		_verify_recovery(suite, id, true)
	if id == "ASH_097":
		verify_keywords.call(suite, id, {"sentinel": 1})
	if id in ["SOR_183", "SOR_101"]:
		verify_keywords.call(suite, id, {"ambush": 1})


static func _start(suite, m: Match, id: String, timing: String) -> void:
	match timing:
		"attack":
			var attacker: CardInst = suite.add_unit(m, 0, id)
			suite.check(m.do_action({"a": "attack", "uid": attacker.uid, "target": m.players[1].base.uid}),
				"%s starts its printed trigger on attack" % id)
		"defeated":
			var actor: CardInst = suite.add_unit(m, 0, id)
			m.deal_damage(actor, actor.remaining_hp(), null)
			m.pump()
			suite.check(actor.zone == "discard", "%s starts its printed trigger on defeat" % id)
		_:
			var source: CardInst = suite.put_in_hand(m, id)
			suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s starts its printed trigger on play" % id)


static func _verify_discount(suite, id: String, timing: String, expire: bool) -> void:
	var m: Match = suite.funded_match()
	var rule: Array = DISCOUNTS[id]
	var required_trait: String = rule[3]
	var traits := [] if required_trait in ["", "unaligned"] else [required_trait]
	var qualifying_kind := "event" if rule[2] == "card" else "unit"
	var target := _card_at(m, 0, "hand", qualifying_kind, traits, [], 4)
	var second := _card_at(m, 0, "hand", "unit", traits, [], 4)
	var unrelated := _card_at(m, 0, "hand", "event", [], ["heroism"], 1)
	_start(suite, m, id, timing)
	suite.check(m.play_cost(0, target) == 4 - rule[1] and m.play_cost(0, second) == 4 - rule[1]
		and m.play_cost(0, unrelated) == 1, "%s discounts only the printed category" % id)
	if required_trait == "unaligned":
		var villain := _card_at(m, 0, "hand", "unit", [], ["villainy"], 4)
		suite.check(m.play_cost(0, villain) == 4, "Bendu also excludes Villainy cards")
	elif not required_trait.is_empty():
		var ordinary := _card_at(m, 0, "hand", "unit", [], [], 4)
		suite.check(m.play_cost(0, ordinary) == 4, "%s does not discount units lacking its printed trait" % id)
	if expire:
		m.phase_serial += 1
		suite.check(m.play_cost(0, target) == 4, "%s loses its unused discount after the phase" % id)
		return
	m.active = 0
	suite.check(m.do_action({"a": "play", "uid": unrelated.uid}) and m.play_cost(0, target) == 4 - rule[1],
		"%s preserves its discount after an ineligible play" % id)
	m.active = 0
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "play", "uid": target.uid}) and m.players[0].ready_resources() == ready - 4 + rule[1]
		and m.play_cost(0, second) == 4, "%s gives its printed discount to exactly one eligible play" % id)


static func _verify_partisan_play(suite) -> void:
	var m: Match = suite.funded_match()
	_start(suite, m, "LAW_058", "played")
	var base: CardInst = m.players[1].base
	suite.check(m.pending.get("options", []).size() == 2 and m.submit_choice([base.uid]) and base.damage == 1
		and m.players[0].base.damage == 0, "Honor-Bound Partisan deals one to the chosen base when played")


static func _verify_snap_pilot(suite) -> void:
	var m: Match = suite.funded_match()
	var ps: PlayerState = m.players[0]
	ps.deck.clear()
	var top: Array[CardInst] = []
	for i in 7:
		top.append(_card_at(m, 0, "deck", "event" if i == 1 else "unit", ["resistance"] if i in [1, 3, 5] else []))
	var host: CardInst = suite.add_unit(m, 0, "SOR_237")
	var power := host.power()
	var hp := host.max_hp()
	var ready := ps.ready_resources()
	var pilot: CardInst = suite.put_in_hand(m, "JTL_098")
	suite.check(m.do_action({"a": "pilot", "uid": pilot.uid, "target": host.uid})
		and host.power() == power + 2 and host.max_hp() == hp + 2 and ps.ready_resources() == ready - 2,
		"Snap pays Piloting's cost and buffs the attached unit")
	suite.check(m.pending.get("kind") == "search" and m.pending.get("options") == [top[1].uid, top[3].uid]
		and m.pending.get("reveal") == top.slice(0, 5).map(func(c): return c.uid) and m.submit_choice([top[1].uid]),
		"Snap searches five cards for any Resistance card")
	suite.check(top[1].zone == "hand" and ps.deck.slice(0, 2) == top.slice(5)
		and m.events.any(func(event): return event.get("t") == "draw" and event.get("uid") == top[1].uid and event.get("reveal", false)),
		"Snap reveals and draws the selected Resistance card, putting unchosen results on the bottom")


static func _verify_recovery(suite, id: String, decline: bool) -> void:
	var m: Match = suite.funded_match()
	var rule: Array = RECOVERY[id]
	var kind: String = "unit" if rule[1] == "card" else rule[1]
	var traits := [rule[2]] if rule[2] != "" else []
	var own := _card_at(m, 0, "discard", kind, traits)
	var other := _card_at(m, 1, "discard", kind, traits)
	var unrelated := _card_at(m, 0, "discard", "upgrade" if rule[1] != "card" else "unit", [])
	var excluded: CardInst
	if id == "ASH_097":
		excluded = _card_at(m, 0, "discard", "unit", traits)
		excluded.data["unique"] = true
	elif id == "SOR_101":
		excluded = _card_at(m, 0, "discard", "unit", traits, [], 3)
	var expected := [own.uid]
	if rule[4]:
		expected.append(other.uid)
	elif rule[1] == "card":
		expected.append(_card_at(m, 0, "discard", "event", traits).uid)
	_start(suite, m, id, rule[0])
	if id in ["SOR_183", "SOR_101"] and m.pending.get("effect", {}).get("op") == "_ordered_triggers":
		var labels: Array = m.pending.get("labels", [])
		var ambush := labels.find_custom(func(label): return label.ends_with(" · Ambush"))
		suite.check(ambush >= 0 and m.submit_choice([m.pending["options"][ambush]]),
			"%s can resolve Ambush before its discard recovery" % id)
	suite.check(m.pending.get("options") == expected and m.pending.get("min") == (0 if rule[3] else 1),
		"%s offers exactly the printed subset of discard cards" % id)
	var choice := other if rule[4] else own
	suite.check(m.submit_choice([] if decline else [choice.uid]) and m.pending.is_empty()
		and choice.zone == ("discard" if decline else "hand") and unrelated.zone == "discard"
		and (not excluded or excluded.zone == "discard"), "%s returns only the selected card to its owner's hand" % id)
	if id == "SEC_105":
		var tokens: Array = m.players[0].units.filter(func(c): return c.is_token)
		suite.check(tokens.size() == 2 and tokens.all(func(c): return c.name() == "Spy" and c.exhausted),
			"Renewed Friendship creates exactly two exhausted Spies")


static func _card_at(m: Match, player: int, zone: String, kind: String, traits: Array,
		aspects := [], cost := 2) -> CardInst:
	var card := m._new_inst("SOR_095", player)
	card.data = card.data.merged({"type": kind, "traits": traits, "aspects": aspects,
		"cost": cost, "abilities": [], "keywords": [], "unique": false}, true)
	card.zone = zone
	var owner: PlayerState = m.players[player]
	match zone:
		"hand": owner.hand.append(card)
		"discard": owner.discard.append(card)
		"deck": owner.deck.append(card)
	return card
