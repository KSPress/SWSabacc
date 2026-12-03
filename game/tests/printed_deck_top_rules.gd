extends RefCounted


static func run(suite) -> void:
	for id in ["SOR_236", "SOR_238", "LAW_115", "SHD_057"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_variants(suite, id), ids)


static func _verify_variants(suite, id: String) -> void:
	if id in ["SOR_236", "SOR_238"]:
		for played in [false, true]:
			for outcome in range(2 if id == "SOR_236" else 3):
				_verify(suite, id, played, outcome)
	else:
		for outcome in 3:
			_verify(suite, id, false, outcome)


static func _verify(suite, id: String, played: bool, outcome: int) -> void:
	var m: Match = suite.funded_match()
	var ps: PlayerState = m.players[0]
	var reserve := m._new_inst("SOR_095", 0)
	reserve.zone = "deck"
	ps.deck.push_front(reserve)
	var first := m._new_inst("SOR_172" if outcome != 1 else "SOR_095", 0)
	first.zone = "deck"
	ps.deck.push_front(first)
	var opponent_top: CardInst = m.players[1].deck[0]
	var source: CardInst = suite.put_in_hand(m, id) if played else suite.add_unit(m, 0, id)
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var opponent: CardInst = suite.add_unit(m, 1, "SOR_095")
	m.take_events()
	if played:
		suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s looks at its controller's deck when played" % id)
	else:
		suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": m.players[1].base.uid}),
			"%s uses its deck rule during its attack" % id)
	match id:
		"SOR_236":
			suite.check(m.pending.get("player") == 0 and m.pending.get("reveal") == [first.uid]
				and m.pending.get("min") == 0 and m.submit_choice([first.uid] if outcome == 0 else []),
				"R2-D2 lets its controller inspect and optionally move only the top card")
			suite.check((ps.deck[-1] == first and ps.deck[0] == reserve if outcome == 0 else ps.deck[0] == first)
				and first.zone == "deck", "R2-D2 leaves the inspected card on top or moves it to the bottom")
		"SOR_238":
			var hit := outcome != 1
			suite.check(m.pending.get("kind") == "option" and not m.pending.has("reveal")
				and m.submit_choice([first.cost() if hit else first.cost() + 1]), "C-3PO names the cost before seeing the top card")
			suite.check(m.pending.get("reveal") == [first.uid] and m.pending.get("max") == int(hit)
				and m.submit_choice([first.uid] if outcome == 0 else []), "C-3PO draws optionally and only for a correct guess")
			suite.check(first.zone == ("hand" if outcome == 0 else "deck")
				and ps.deck[0] == (reserve if outcome == 0 else first), "C-3PO leaves the card on top unless drawn")
		_:
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([0 if outcome == 2 else 1]),
				"The Quadjumper offers to reveal the top card without moving it")
			if outcome == 0:
				var targets: Array = m.pending.get("options", [])
				suite.check(targets.size() == 2 and ally.uid in targets and opponent.uid in targets
					and source.uid not in targets and m.submit_choice([ally.uid]),
					"The Quadjumper offers Experience to another unit after revealing a non-unit")
			suite.check(ally.upgrades.size() == int(outcome == 0) and opponent.upgrades.is_empty()
				and ps.deck[0] == first and first.zone == "deck", "The Quadjumper rewards only a revealed non-unit and leaves the top card in place")
	var exposed: Array = m.take_events().filter(func(event): return event.get("t") == "reveal_top")
	var public_reveal := (id == "SOR_238" and outcome == 0) or (id in ["LAW_115", "SHD_057"] and outcome != 2)
	suite.check(exposed.size() == int(public_reveal) and (not public_reveal or exposed[0].get("uid") == first.uid),
		"%s reveals exactly the card intended by its printed rule" % id)
	suite.check(m.players[1].deck[0] == opponent_top and m.pending.is_empty(), "%s leaves the opposing deck and choice state intact" % id)
