extends RefCounted

const TIMING := "(?:when played|when defeated|on attack)"
const RULE := "^(?:(" + TIMING + "(?:/" + TIMING + ")*|when you play another unit): )?(?:(you may (?:use the force|discard a card from your hand|deal 2 damage to your base|exhaust this unit))\\. if you do, )?search the top ([0-9]+) cards of your deck for (?:an? |up to ([0-9]+) )(.+?)(, reveal (?:it|them),)? and (draw|resource) (?:it|them)\\.( create a spy token\\.)?$"
const TRAITS := ["bounty hunter", "droid", "force", "imperial", "item", "law", "mandalorian", "official", "rebel", "tactic", "underworld", "vehicle"]


static func run(suite, verify_keywords: Callable) -> void:
	var reminders := RegEx.create_from_string("\\([^)]*\\)")
	var cleanup := RegEx.create_from_string("\\s+([.:])")
	var whitespace := RegEx.create_from_string("\\s+")
	var search_print := RegEx.create_from_string(RULE)
	var restore_line := RegEx.create_from_string("^restore ([0-9]+)\\s+")
	for id in suite.lib.cards:
		var card: Dictionary = suite.lib.cards[id]
		var kind: String = card["type"]
		if kind not in ["event", "unit", "upgrade"] or card.has("pilot"):
			continue
		var printed := cleanup.sub(reminders.sub(card.get("text", "").to_lower(), "", true), "$1", true).strip_edges()
		printed = whitespace.sub(printed, " ", true)
		if printed.ends_with(".."):
			printed = printed.trim_suffix(".")
		var intrinsic := {}
		var restore := restore_line.search(printed)
		if restore:
			intrinsic["restore"] = int(restore.get_string(1))
			printed = printed.trim_prefix(restore.get_string(0))
		if intrinsic.size() != card.get("keywords", []).size():
			continue
		if kind == "upgrade":
			if not printed.begins_with("attach to a non-vehicle unit. "):
				continue
			printed = printed.trim_prefix("attach to a non-vehicle unit. ")
		var found := search_print.search(printed)
		if not found or (kind == "event") != found.get_string(1).is_empty():
			continue
		var scope := found.get_string(5).trim_suffix("s")
		var kind_to_find := scope.get_slice(" ", scope.get_slice_count(" ") - 1)
		var trait_to_find := scope.trim_suffix(kind_to_find).strip_edges()
		if kind_to_find not in ["unit", "upgrade", "card"] or (not trait_to_find.is_empty() and trait_to_find not in TRAITS):
			continue
		var spec := {"depth": int(found.get_string(3)), "max": maxi(1, int(found.get_string(4))),
			"kind": kind_to_find, "trait": trait_to_find, "card_kind": kind, "pay": found.get_string(2),
			"reveal_result": not found.get_string(6).is_empty(), "destination": found.get_string(7),
			"spy": not found.get_string(8).is_empty()}
		var ids: Array[String] = [String(id)]
		var timings := found.get_string(1).split("/")
		suite.run_card_case(func():
			for timing in timings:
				_verify(suite, id, timing, spec)
			if not intrinsic.is_empty():
				verify_keywords.call(suite, id, intrinsic), ids)
	for id in ["ASH_107", "ASH_110", "ASH_118", "LAW_063", "LAW_229", "SEC_112", "SOR_181", "TS26_039"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_special_search(suite, id, true)
			if id == "ASH_110":
				_verify_special_search(suite, id, false)
			if id in ["ASH_118", "LAW_063", "TS26_039"]:
				verify_keywords.call(suite, id, {"grit": 1} if id == "TS26_039" else {"hidden": 1}), ids)


static func _verify_special_search(suite, id: String, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var ps: PlayerState = m.players[0]
	var staged := id in ["ASH_118", "TS26_039"]
	var unit: CardInst = suite.add_unit(m, 0, id) if staged else suite.put_in_hand(m, id)
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var foe: CardInst = suite.add_unit(m, 1, "SOR_095")
	var depth := 10
	var trait_filter := ""
	var playing := id in ["ASH_110", "LAW_063"]
	match id:
		"ASH_107", "ASH_118":
			depth = 5
			if id == "ASH_107":
				trait_filter = "trooper"
				ally.data = ally.data.merged({"traits": [trait_filter]}, true)
				foe.data = foe.data.merged({"traits": ["jedi"]}, true)
		"LAW_063":
			trait_filter = "droid"
		"LAW_229", "SOR_181":
			depth = 8
			trait_filter = "gambit" if id == "LAW_229" else "trick"
		"SEC_112":
			trait_filter = "law"
		"TS26_039":
			depth = 3
	var candidates: Array = []
	var deck: Array = []
	ps.deck.clear()
	for i in depth + 2:
		var eligible := i in [0, 1, 2] or i >= depth
		var type := "unit" if playing or id == "ASH_118" else "event"
		if id == "ASH_118" and not eligible or id == "LAW_063" and i == 3:
			type = "event"
		if id == "SOR_181" and i == 3:
			type = "unit"
		var card := m._new_inst("SOR_095", 0)
		var tags := [trait_filter] if not trait_filter.is_empty() and (eligible or i == 3 and id in ["LAW_063", "SOR_181"]) else []
		if id == "ASH_107" and not eligible:
			tags = ["jedi"]
		card.data = card.data.merged({"type": type, "arena": "space" if id == "ASH_110" and eligible else "ground",
			"traits": tags, "cost": i + 2 if i < 3 else 2, "abilities": [], "keywords": []}, true)
		card.zone = "deck"
		ps.deck.append(card)
		deck.append(card.uid)
		if i < depth and (eligible or id == "TS26_039"):
			candidates.append(card.uid)
	var ready := ps.ready_resources()
	if id == "ASH_118":
		suite.check(m.do_action({"a": "ability", "uid": unit.uid, "idx": 0}) and unit.exhausted
			and m.pending.get("options") == [ally.uid] and m.submit_choice([ally.uid]) and ally.damage == 1,
			"8D8 exhausts and hits another friendly unit for one before searching")
	elif id == "TS26_039":
		m.defeat(unit)
		m.pump()
	else:
		suite.check(m.do_action({"a": "play", "uid": unit.uid}), "%s searches when played" % id)
	if id == "ASH_110":
		suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(accept)])
			and (unit.zone == "discard" if accept else unit.in_play()), "Ackbar can decline to sacrifice himself for the search")
		if not accept:
			suite.check(m.pending.is_empty() and ps.deck.map(func(card): return card.uid) == deck, "Declining keeps the entire deck in place")
			return
	suite.check(m.pending.get("reveal") == deck.slice(0, depth) and m.pending.get("options") == candidates,
		"%s offers the exact eligible cards within its printed search depth" % id)
	if playing:
		suite.check(m.pending.get("min") == 0 and not m.submit_choice([candidates[1], candidates[2]])
			and m.submit_choice(candidates.slice(0, 2)), "The search excludes combinations over five and permits the two cards costing exactly five")
		suite.check(candidates.slice(0, 2).all(func(uid): return m.card(uid).in_play() and m.card(uid).exhausted)
			and m.card(candidates[2]).zone == "deck" and ps.ready_resources() == ready - unit.cost(),
			"Only the selected two units enter exhausted and both are free")
	else:
		var chosen := m.card(candidates[0])
		suite.check(m.submit_choice([chosen.uid]) and chosen.zone == "hand", "The searched card moves into the player's hand")
		if m.pending.get("effect", {}).get("op") == "_acknowledge_disclosure":
			suite.check(m.submit_choice([]), "The opponent can acknowledge the public selection")
		if id == "TS26_039":
			var outgoing: CardInst = ps.hand[0]
			suite.check(m.pending.get("options").has(chosen.uid) and m.submit_choice([outgoing.uid])
				and ps.deck[0] == outgoing and outgoing.zone == "deck", "Captain Vaughn can topdeck any card from hand after drawing")
		if id in ["SOR_181", "LAW_229"]:
			var second := m._new_inst("SOR_095", 0)
			second.data = second.data.merged({"type": "event", "traits": [trait_filter], "abilities": []}, true)
			var ordinary := m._new_inst("SOR_126", 0)
			suite.check(m.play_cost(0, chosen) == chosen.cost() - 1 and m.play_cost(0, ordinary) == ordinary.cost(),
				"The source discounts only its printed card filter")
			m.active = 0
			suite.check(m.do_action({"a": "play", "uid": chosen.uid})
				and m.play_cost(0, second) == second.cost() - int(id == "SOR_181"), "Gambit discounts only the first play per round, while Trick discounts every play")
		if id == "SEC_112":
			var law := m._new_inst("SOR_095", 0)
			law.data = law.data.merged({"traits": ["law"]}, true)
			law.zone = "discard"
			ps.discard.append(law)
			suite.check(unit.power() == unit.printed_power() + 1 and unit.max_hp() == unit.printed_hp(),
				"Orn gains exactly one power per Law card in the friendly discard pile")
	var next_outside := m.card(deck[depth])
	var outside_index := 1 if id == "TS26_039" else 0
	suite.check(ps.deck[outside_index] == next_outside and m.pending.is_empty(),
		"%s leaves cards outside the search window in order and finishes resolving" % id)


static func _verify(suite, id: String, trigger: String, spec: Dictionary) -> void:
	for decline in [false, true]:
		var m: Match = suite.funded_match()
		var ps: PlayerState = m.players[0]
		var source: CardInst = suite.put_in_hand(m, id) if trigger in ["", "when played"] else suite.add_unit(m, 0, id)
		var depth: int = spec["depth"]
		var cap: int = spec["max"]
		var kind: String = spec["kind"]
		var printed_trait: String = spec["trait"]
		var host: CardInst
		var discarded: CardInst
		var cost: String = spec["pay"]
		if spec["card_kind"] == "upgrade":
			host = suite.add_unit(m, 0, "SOR_095")
			suite.add_unit(m, 0, "SOR_237")
		if cost == "you may use the force":
			ps.force_token = true
		elif cost == "you may discard a card from your hand":
			discarded = suite.put_in_hand(m, "SOR_095")
		ps.deck.clear()
		var expected: Array[int] = []
		var upper_window: Array[int] = []
		var skipped: Array[int] = []
		for i in depth + 2:
			var card := m._new_inst("SOR_095", 0)
			var match_filter := i % 2 == 0 or i >= depth
			var type := kind if kind != "card" else ("event" if i % 2 == 0 else "unit")
			if not match_filter and printed_trait.is_empty() and kind != "card":
				type = "event"
			card.data = card.data.merged({"type": type, "traits": [printed_trait] if match_filter and not printed_trait.is_empty() else []}, true)
			card.zone = "deck"
			ps.deck.append(card)
			if i < depth:
				upper_window.append(card.uid)
				if match_filter or (kind == "card" and printed_trait.is_empty()):
					expected.append(card.uid)
			else:
				skipped.append(card.uid)
		m.take_events()
		match trigger:
			"when defeated":
				m.defeat(source)
				m.pump()
			"on attack":
				suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": m.players[1].base.uid}),
					"%s starts its search from an attack" % id)
			"when you play another unit":
				var another: CardInst = suite.put_in_hand(m, "SOR_095")
				suite.check(m.do_action({"a": "play", "uid": another.uid}) and another.in_play(),
					"%s starts its search when another unit is played" % id)
			_:
				suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s starts its search when played" % id)
		if host:
			suite.check(m.pending.get("options") == [host.uid] and m.submit_choice([host.uid]) and source.attached_to == host,
				"%s searches after attaching only to a non-Vehicle unit" % id)
		if not cost.is_empty():
			var pick := [] if decline else ([discarded.uid] if discarded else [1])
			if not discarded and decline:
				pick = [0]
			if discarded and m.pending.get("kind") == "yesno":
				suite.check(m.submit_choice([int(not decline)]), "%s asks whether to discard for its search" % id)
				if not decline:
					suite.check(m.submit_choice(pick), "%s lets the player choose which card to discard" % id)
			else:
				suite.check(m.submit_choice(pick), "%s offers its printed optional cost before searching" % id)
			match cost:
				"you may use the force":
					suite.check(ps.force_token == decline, "%s consumes the Force only when accepted" % id)
				"you may discard a card from your hand":
					suite.check(discarded.zone == ("hand" if decline else "discard"), "%s discards only the chosen cost" % id)
				"you may deal 2 damage to your base":
					suite.check(ps.base.damage == (0 if decline else 2), "%s deals the printed damage to its own base" % id)
				"you may exhaust this unit":
					suite.check(source.exhausted != decline, "%s exhausts itself only when paying for the search" % id)
			if decline:
				suite.check(m.pending.is_empty() and ps.deck.size() == depth + 2, "%s skips its search when payment is declined" % id)
				continue
		suite.check(m.pending.get("kind") == "search" and m.pending.get("options") == expected
			and m.pending.get("reveal") == upper_window and m.pending.get("player") == 0,
			"%s searches the printed depth with the printed filters" % id)
		suite.check(m.pending.get("max") == mini(cap, expected.size()), "%s offers the printed choice limit" % id)
		var picked := [] if decline else expected.slice(0, cap)
		suite.check(m.submit_choice(picked) and m.pending.is_empty(), "%s accepts the chosen results" % id)
		if spec["destination"] == "resource":
			suite.check(picked.all(func(uid): return m.card(uid) in ps.resources and m.card(uid).exhausted),
				"%s resources the chosen card exhausted" % id)
		else:
			var results: Array = m.take_events().filter(func(event):
				return event["t"] == "draw" and event.get("reveal", false) == spec["reveal_result"])
			suite.check(results.map(func(event): return event["uid"]) == picked
				and picked.all(func(uid): return m.card(uid) in ps.hand), "%s draws the chosen cards with the printed visibility" % id)
		if spec["spy"]:
			var tokens: Array = ps.units.filter(func(c): return c.is_token and c.name() == "Spy")
			suite.check(tokens.size() == 1 and tokens[0].exhausted, "%s creates one exhausted Spy after searching" % id)
		var bottom: Array = ps.deck.slice(2).map(func(card): return card.uid)
		var remaining := upper_window.filter(func(uid): return uid not in picked)
		bottom.sort()
		remaining.sort()
		suite.check(ps.deck.slice(0, 2).map(func(card): return card.uid) == skipped and bottom == remaining,
			"%s moves only the unchosen searched cards to the bottom" % id)
