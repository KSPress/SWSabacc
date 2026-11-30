extends RefCounted

const RULES := {
	"SOR_093": ["unit", "unit", 1, [], []],
	"SOR_177": ["unit", "event", 1, [], []],
	"LOF_094": ["unit", "unit", 2, [], ["force_cost"]],
	"TS26_032": ["event", "unit", 4, [], ["damage"]],
	"LOF_225": ["event", "unit", 0, [], ["hidden", "experience", "shield"]],
	"LOF_076": ["event", "unit", 0, ["force"], ["shield"]],
	"LAW_264": ["event", "card", 0, [], ["ignore_aspects"]],
	"LOF_013": ["leader", "event", 1, [], ["force_cost"]],
	"LOF_018": ["leader", "non-unit", 0, [], ["force_cost", "villainy", "ignore_aspects"]],
	"LOF_123": ["event", "unit", 0, [], ["force_grant", "optional"]],
}


static func run(suite, verify_keywords: Callable) -> void:
	for id in RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id, false)
			if RULES[id][0] == "leader":
				_verify(suite, id, true)
			if id == "LOF_123":
				_verify(suite, id, false, true)
			if id == "SOR_177":
				verify_keywords.call(suite, id, {"shielded": 1}), ids)


static func _verify(suite, id: String, deployed: bool, decline := false) -> void:
	var m: Match = suite.funded_match()
	var rule: Array = RULES[id]
	var source_kind: String = rule[0]
	var recipient_kind: String = rule[1]
	var perks: Array = rule[4]
	var ps: PlayerState = m.players[0]
	ps.hand.clear()
	var source: CardInst
	match source_kind:
		"leader":
			source = m._new_inst(id, 0)
			ps.leader = source
			source.zone = "leader"
			if deployed:
				suite.check(m.do_action({"a": "deploy"}) and source.in_play(), "%s deploys before using the unit face" % id)
				m.active = 0
		"unit":
			source = suite.add_unit(m, 0, id)
		_:
			source = suite.put_in_hand(m, id)
	var child_aspects := ["villainy"] if "villainy" in perks else []
	if "ignore_aspects" in perks:
		m.rules.aspect_penalties = true
		for aspect in ["heroism", "cunning", "vigilance", "command", "aggression"]:
			if aspect not in ps.aspect_pool() and not ("villainy" in perks and aspect == "heroism"):
				child_aspects.append(aspect)
				break
	var chosen_kind := "unit" if recipient_kind == "unit" else "event"
	var recipient := _hand_card(m, chosen_kind, rule[3], child_aspects)
	var opposing_unit: CardInst = suite.add_unit(m, 1, "SOR_095")
	var eligible := [recipient.uid]
	var wrong_kind := "event" if recipient_kind in ["unit", "non-unit"] else "unit"
	var wrong := _hand_card(m, wrong_kind, [], [])
	if recipient_kind == "card":
		eligible.append(wrong.uid)
	elif "villainy" in perks:
		var wrong_unit := _hand_card(m, "unit", [], ["villainy"])
		suite.check(wrong_unit.zone == "hand", "Anakin's fixture includes the wrong card type with the right aspect")
	if "force" in rule[3]:
		_hand_card(m, "unit", [], [])
	var too_costly := _hand_card(m, chosen_kind, rule[3], child_aspects, 30)
	if "ignore_aspects" in perks:
		suite.check(m.play_cost(0, recipient) > recipient.cost(), "%s has an aspect penalty to waive" % id)
	var ready := ps.ready_resources()
	var card_cost := m.play_cost(0, source) if source_kind == "event" else 0
	if source_kind == "event":
		suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s plays its printed event" % id)
	else:
		var use := {"a": "ability", "uid": source.uid, "idx": 0}
		if "force_cost" in perks:
			suite.check(use not in m.legal_actions(0), "%s requires the Force to use the action" % id)
			ps.force_token = true
		suite.check(m.do_action(use) and source.exhausted != deployed, "%s uses the action with the printed exhaust cost" % id)
		if "force_cost" in perks:
			suite.check(not ps.force_token, "%s consumes the Force token for the action" % id)
	if "force_grant" in perks:
		suite.check(ps.force_token and not m.players[1].force_token, "%s creates the Force token before the play choice" % id)
	var offered: Array = m.pending.get("options", [])
	suite.check(offered == eligible and too_costly.uid not in offered and m.pending.get("min") == int("optional" not in perks)
		and m.submit_choice([] if decline else [recipient.uid]), "%s offers exactly the eligible and affordable hand cards" % id)
	var child_cost: int = maxi(0, recipient.cost() - rule[2])
	suite.check(ps.ready_resources() == ready - card_cost - (0 if decline else child_cost)
		and recipient.zone == ("hand" if decline else ("ground" if chosen_kind == "unit" else "discard"))
		and wrong.zone == "hand" and too_costly.zone == "hand" and m.pending.is_empty(),
		"%s pays the printed price and moves only the selected card" % id)
	if decline:
		suite.check(ps.force_token, "%s keeps the Force token when declining play" % id)
		return
	suite.check(recipient.damage == (4 if "damage" in perks else 0)
		and recipient.shield_count() == int("shield" in perks)
		and recipient.power() == recipient.printed_power() + int("experience" in perks),
		"%s applies only the printed damage and tokens to the played card" % id)
	if "hidden" in perks:
		suite.check(recipient.has_kw("hidden") and recipient.uid not in m.attack_targets(opposing_unit),
			"The played unit gains Hidden and cannot be attacked this phase")
		m._expire("phase")
		m.phase_serial += 1
		suite.check(not recipient.has_kw("hidden") and recipient.uid in m.attack_targets(opposing_unit),
			"The granted Hidden expires and attacks become legal")


static func _hand_card(m: Match, kind: String, tags: Array, aspects: Array, cost := 4) -> CardInst:
	var card := m._new_inst("SOR_095", 0)
	card.data = card.data.merged({"type": kind, "cost": cost, "hp": 8, "traits": tags,
		"aspects": aspects, "abilities": [], "keywords": []}, true)
	card.zone = "hand"
	m.players[0].hand.append(card)
	return card
