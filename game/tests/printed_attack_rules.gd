extends RefCounted

const TRAITS := ["bounty hunter", "creature", "fighter", "force", "imperial", "rebel", "republic", "vehicle"]
const RULE := "^(?:(when played|action \\[(?:c=([0-9]+), )?exhaust\\]): )?(you may )?attack with (another |a |an )?(?:friendly )?(?:([a-z ]+) )?unit(, even if it's exhausted)?\\. (.+)\\.$"
const BONUS := "^(?:if (it's (?:an? )?([a-z ]+)(?: unit)?|you have the initiative), )?it gets \\+([0-9]+)/\\+0 for this attack$"


static func run(suite) -> void:
	var reminders := RegEx.create_from_string("\\([^)]*\\)")
	var print_rule := RegEx.create_from_string(RULE)
	var print_bonus := RegEx.create_from_string(BONUS)
	for id in suite.lib.cards:
		var definition: Dictionary = suite.lib.cards[id]
		var kind: String = definition["type"]
		if kind not in ["unit", "event"] or definition.has("pilot") or not definition.get("keywords", []).is_empty():
			continue
		var printed := reminders.sub(definition.get("text", "").to_lower(), "", true).strip_edges()
		var attack := print_rule.search(printed)
		if not attack:
			continue
		var trigger := attack.get_string(1)
		if (kind == "event") != trigger.is_empty():
			continue
		var spec := {"action": trigger.begins_with("action"), "cost": int(attack.get_string(2)), "optional": not attack.get_string(3).is_empty(),
			"trait": attack.get_string(5), "exhausted": not attack.get_string(6).is_empty(), "bonus": 0, "when": "",
			"another": attack.get_string(4) == "another "}
		if spec["trait"] not in TRAITS + ["", "damaged", "heroism", "space"]:
			continue
		var effect := attack.get_string(7)
		var bonus := print_bonus.search(effect)
		if bonus:
			spec["bonus"] = int(bonus.get_string(3))
			var condition := bonus.get_string(1)
			spec["when"] = "initiative" if condition == "you have the initiative" else bonus.get_string(2).trim_suffix(" unit")
		elif effect in ["it can't attack bases for this attack", "that unit can't attack bases for this attack"]:
			spec["units_only"] = true
		else:
			continue
		var ids: Array[String] = [String(id)]
		suite.run_card_case(func(): _verify(suite, id, spec), ids)


static func _verify(suite, id: String, spec: Dictionary) -> void:
	_verify_result(suite, id, spec, true)
	if not spec["when"].is_empty():
		_verify_result(suite, id, spec, false)
	if spec["optional"]:
		_verify_result(suite, id, spec, true, true)


static func _verify_result(suite, id: String, spec: Dictionary, condition_met: bool, decline := false) -> void:
	var m: Match = suite.funded_match()
	var played: CardInst = suite.add_unit(m, 0, id) if spec["action"] else suite.put_in_hand(m, id)
	var tag: String = spec["trait"]
	var condition: String = spec["when"]
	if condition == "initiative":
		m.initiative = 0 if condition_met else 1
	var traits: Array = [tag] if tag in TRAITS else []
	if condition in TRAITS and condition_met and condition not in traits:
		traits.append(condition)
	var arena := "space" if tag == "space" else "ground"
	var attacker := _unit(m, 0, arena)
	attacker.data = attacker.data.merged({"traits": traits, "aspects": ["heroism"] if tag == "heroism" else []}, true)
	attacker.damage = 1 if tag == "damaged" else 0
	attacker.exhausted = spec["exhausted"]
	var enemy := _unit(m, 1, arena)
	var candidates := [attacker.uid]
	if not tag.is_empty():
		_unit(m, 0, "ground")
	if not spec["exhausted"]:
		var tired := _unit(m, 0, arena)
		tired.data = attacker.data.duplicate()
		tired.damage = attacker.damage
		tired.exhausted = true
	var resources: int = m.players[0].ready_resources()
	var action := {"a": "ability", "uid": played.uid, "idx": 0} if spec["action"] else {"a": "play", "uid": played.uid}
	suite.check(m.do_action(action), "%s can use its printed attack effect" % id)
	var expected_cost: int = spec["cost"] if spec["action"] else played.cost()
	suite.check(m.players[0].ready_resources() == resources - expected_cost, "%s pays its printed cost" % id)
	if spec["action"]:
		suite.check(played.exhausted, "%s exhausts its source for the action" % id)
	if spec["exhausted"] and not spec["another"] and played.in_play() and (tag.is_empty() or played.has_trait(tag)):
		candidates.append(played.uid)
	var offered: Array = m.pending.get("options", []).duplicate()
	offered.sort()
	candidates.sort()
	suite.check(m.pending.get("kind") == "target" and offered == candidates
		and m.pending.get("min") == (0 if spec["optional"] else 1), "%s offers exactly the printed attacker choices" % id)
	if decline:
		suite.check(m.submit_choice([]) and attacker.exhausted == spec["exhausted"] and m.attacked_with[0].is_empty(),
			"%s can decline the optional attack" % id)
		return
	var base: CardInst = m.players[1].base
	var units_only: bool = spec.get("units_only", false)
	suite.check(m.submit_choice([attacker.uid]) and enemy.uid in m.pending.get("options", [])
		and (base.uid in m.pending.get("options", [])) == not units_only, "%s limits legal attack targets as printed" % id)
	var defender: CardInst = enemy if units_only else base
	var power := attacker.printed_power()
	suite.check(m.submit_choice([defender.uid]) and attacker.exhausted and m.pending.is_empty()
		and defender.damage == power + (spec["bonus"] if condition_met else 0) and attacker.power() == power,
		"%s applies its printed modifier during combat" % id)


static func _unit(m: Match, owner: int, arena: String) -> CardInst:
	var card := m._new_inst("SOR_095", owner)
	card.data = card.data.merged({"traits": [], "aspects": [], "power": 3 if owner == 0 else 0, "hp": 20, "arena": arena}, true)
	m._put_in_play(card, arena, false)
	return card
