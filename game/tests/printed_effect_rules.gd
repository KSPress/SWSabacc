extends RefCounted
## Table-driven gameplay cases for cards whose full printed text is covered by
## these fixtures. Expectations are derived from the printed rules.

const NUMBER := "(a|an|[1-9][0-9]*)"
const TARGET_PATTERN := "^(a |an |each |(?:each of )?up to ([1-9][0-9]*) |all )?((?:[a-z]+(?:-[a-z]+)? )*?)(unit or base|units?|bases?|upgrades?)(?: with ([0-9]+) or (less|more) (power|remaining hp)| that (?:each )?costs? ([0-9]+) or (less|more)| with (sentinel|hidden|grit|overwhelm|saboteur|ambush))?$"
const GRANTED_KEYWORDS := "(sentinel|hidden|grit|saboteur|overwhelm|raid|restore)(?: ([0-9]+))?"
const ASPECTS := ["vigilance", "command", "aggression", "cunning", "villainy", "heroism"]
const TRAITS := ["bounty hunter", "capital ship", "clone", "creature", "droid", "ewok", "fighter", "first order", "force", "gungan", "imperial", "inquisitor",
	"jawa", "mandalorian", "night", "official", "rebel", "spectre", "transport", "trooper", "underworld", "vehicle", "wookiee"]
const CONDITION_TAGS := ["jedi", "republic", "sith", "separatist", "resistance", "ground", "space", "damaged",
	"non-unique", "leader", "sith leader"]
const STAGE_UPGRADE := "SOR_069"
const DAMAGE_PAIRS := {
	"SOR_033": ["when played", [["friendly ground", 2], ["enemy ground", 2]]],
	"SEC_030": ["when played", [["friendly ground", 2], ["enemy ground", 2]]],
	"SHD_030": ["when played", [["friendly ground", 2], ["enemy ground", 2]]],
	"IBH_005": ["event", [["enemy ground", 1], ["different enemy", 1]]],
	"IBH_039": ["event", [["enemy ground", 1], ["different enemy", 1]]],
	"LAW_184": ["on attack", [["enemy ground", 2], ["base", 2]]],
	"ASH_071": ["when played", [["this unit", 1], ["enemy space", 1]]],
	"HMW_186": ["when played", [["base", 2], ["enemy ground", 2]]],
}


static func run(suite, verify_keywords: Callable, verify_exploit: Callable, verify_plot: Callable,
		verify_smuggle: Callable) -> void:
	for id in DAMAGE_PAIRS:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_damage_pair(suite, id, DAMAGE_PAIRS[id]), ids)
	var reminders := RegEx.create_from_string("\\([^)]*\\)")
	var spacing := RegEx.create_from_string("[ \\t]+")
	var punctuation := RegEx.create_from_string("[ \\t]+([:,.\\]])")
	var timing := "(?:when played|when defeated|on attack|when this unit is attacked|when this unit completes an attack|" \
		+ "when you play an upgrade on this unit|when this unit deals combat damage to a base|" \
		+ "when an opponent plays an event|when you play (?:an? |another )(?:[a-z]+ )?(?:card|unit|event))"
	var rule := RegEx.create_from_string("^(?:(" + timing + "(?:/" + timing + ")*|action \\[(?:c=([0-9]+), )?exhaust(?:, use the force)?\\]): )?(you may )?([^.!?\\n]+)\\.?$")
	var force_sequence := RegEx.create_from_string("use the force\\s*\\. if you do, ")
	var resource_sequence := RegEx.create_from_string("pay ([0-9]+)\\. if you do, ")
	var discard_sequence := RegEx.create_from_string("discard a card from your hand\\. if you do, ")
	var disclosure_sequence := RegEx.create_from_string("disclose ([a-z ]+)\\. if you do, ")
	var state_conditions := "you have the initiative|a friendly unit was defeated this phase|an enemy unit was defeated this phase" \
		+ "|you played (?:a force card|an event) this phase|this unit is upgraded|this unit has (?:[1-9][0-9]*) or more power" \
		+ "|an opponent controls more (?:units|resources) than you|you control fewer units than an opponent" \
		+ "|a base has (?:[1-9][0-9]*) or more damage on it"
	var initiative := RegEx.create_from_string("^if (" + state_conditions + "), (you may )?(.+)$")
	var control := RegEx.create_from_string("^if you control (another |an? |([0-9]+) or more )([a-z-]+(?: hunter)?(?: leader)?) units?, (you may )?(.+)$")
	var keyword_rule := RegEx.create_from_string("^(shielded|grit|sentinel|hidden|saboteur|overwhelm|raid|restore|ambush|exploit|plot)(?: ([1-9][0-9]*))?$")
	var smuggle_rule := RegEx.create_from_string("^smuggle \\[c=([0-9]+) ([a-z ]+)\\]$")
	var targeting := RegEx.create_from_string(TARGET_PATTERN)
	var effects := {
		"draw": RegEx.create_from_string("^draw " + NUMBER + " cards?$"),
		"draw_discard": RegEx.create_from_string("^draw " + NUMBER + " cards?, then discard " + NUMBER + " cards? from your hand$"),
		"discard_hand": RegEx.create_from_string("^(?:(each player|each opponent|an opponent) discards? |discard )" + NUMBER + " cards? from (?:your|their) hand$"),
		"mill": RegEx.create_from_string("^discard " + NUMBER + " cards? from your deck$"),
		"damage": RegEx.create_from_string("^deal ([0-9]+) damage to (.+)$"),
		"heal": RegEx.create_from_string("^heal ([0-9]+) damage from (.+)$"),
		"buff": RegEx.create_from_string("^give (.+) ([+-][0-9]+)/([+-][0-9]+) for this phase$"),
		"keyword": RegEx.create_from_string("^give (.+) " + GRANTED_KEYWORDS + " for this phase$"),
		"grant_keyword": RegEx.create_from_string("^(.+) gains? " + GRANTED_KEYWORDS + " for this phase$"),
		"remove_keyword": RegEx.create_from_string("^(.+) loses? " + GRANTED_KEYWORDS + " for this phase$"),
		"attach": RegEx.create_from_string("^give " + NUMBER + " (advantage|experience|shield|weakness) tokens? to (.+)$"),
		"create": RegEx.create_from_string("^create " + NUMBER + " (beast|battle droid|clone trooper|credit|spy|tie fighter|x-wing|mandalorian) tokens?( and ready (?:it|them))?$"),
		"defeat": RegEx.create_from_string("^defeat (.+)$"),
		"exhaust": RegEx.create_from_string("^exhaust (.+)$"),
		"ready": RegEx.create_from_string("^ready (.+)$"),
		"bounce": RegEx.create_from_string("^return (.+) to (?:its|their) owner's hand$"),
	}
	for id in suite.lib.cards:
		var definition: Dictionary = suite.lib.cards[id]
		var kind: String = definition.get("type", "")
		if kind not in ["unit", "event", "upgrade", "base"] or definition.has("pilot"):
			continue
		var printed := punctuation.sub(spacing.sub(reminders.sub(definition.get("text", "").to_lower(), "", true),
			" ", true), "$1", true).strip_edges()
		var keywords := {}
		var clauses := PackedStringArray()
		for line in printed.split("\n", false):
			var bare := line.strip_edges().trim_suffix(".")
			var kw := keyword_rule.search(bare)
			var smuggle := smuggle_rule.search(bare)
			if kind == "unit" and kw:
				keywords[kw.get_string(1)] = maxi(1, int(kw.get_string(2)))
			elif kind in ["unit", "event"] and smuggle:
				keywords["smuggle"] = [int(smuggle.get_string(1)), smuggle.get_string(2).split(" ")]
			else:
				clauses.append(line)
		if keywords.size() != definition.get("keywords", []).size():
			continue
		printed = force_sequence.sub("\n".join(clauses), "use the force then ", true).replace(" ]", "]")
		printed = resource_sequence.sub(printed, "pay $1 then ", true)
		printed = discard_sequence.sub(printed, "discard a card from your hand then ", true)
		printed = disclosure_sequence.sub(printed, "disclose $1 then ", true)
		var cases := _parse_printed_rules(printed, kind, rule, effects, targeting, control, initiative)
		if cases.is_empty():
			continue
		var ids: Array[String] = [String(id)]
		suite.run_card_case(func():
			var combat_keywords := keywords.duplicate()
			if combat_keywords.has("smuggle"):
				verify_smuggle.call(suite, id, combat_keywords["smuggle"][0], combat_keywords["smuggle"][1])
				combat_keywords.erase("smuggle")
			if combat_keywords.has("exploit"):
				verify_exploit.call(suite, id, combat_keywords["exploit"])
				combat_keywords.erase("exploit")
			if combat_keywords.has("plot"):
				verify_plot.call(suite, id, kind)
				combat_keywords.erase("plot")
			if not combat_keywords.is_empty():
				verify_keywords.call(suite, id, combat_keywords)
			for branch in cases:
				branch["spec"]["keywords"] = keywords
				_verify(suite, id, kind, branch["trigger"], branch["optional"], branch["spec"]), ids)


static func _parse_printed_rules(printed: String, kind: String, rule: RegEx,
		effects: Dictionary, targeting: RegEx, control: RegEx, initiative: RegEx) -> Array[Dictionary]:
	var cases: Array[Dictionary] = []
	# Restrict splitting to sentence/line boundaries. A compound effect without
	# a fresh timing clause must have an explicit fixture of its own.
	for raw in printed.split("\n", false):
		for sentence in raw.split(". ", false):
			var line := rule.search(sentence.strip_edges())
			if not line:
				return []
			var timings := line.get_string(1)
			if (kind == "event") != timings.is_empty() or (kind == "event" and not cases.is_empty()):
				return []
			var effect := line.get_string(4).strip_edges()
			var optional := not line.get_string(3).is_empty()
			var uses_force := effect.begins_with("use the force then ")
			var optional_force := uses_force and optional
			if uses_force:
				effect = effect.trim_prefix("use the force then ")
				optional = false
			var paid := 0
			var discard_cost := false
			var disclosed := PackedStringArray()
			if optional and effect.begins_with("pay ") and effect.contains(" then "):
				paid = int(effect.get_slice(" ", 1))
				effect = effect.get_slice(" then ", 1)
				optional = false
			elif optional and effect.begins_with("disclose ") and effect.contains(" then "):
				disclosed = effect.get_slice(" then ", 0).trim_prefix("disclose ").split(" ", false)
				if Array(disclosed).any(func(aspect): return aspect not in ASPECTS):
					return []
				effect = effect.get_slice(" then ", 1)
				optional = false
			elif optional and effect.begins_with("discard a card from your hand then "):
				discard_cost = true
				effect = effect.trim_prefix("discard a card from your hand then ")
				optional = false
			var condition := control.search(effect)
			if condition:
				effect = condition.get_string(5)
				optional = optional or not condition.get_string(4).is_empty()
			var state_requirement := initiative.search(effect)
			if state_requirement:
				effect = state_requirement.get_string(3)
				optional = optional or not state_requirement.get_string(2).is_empty()
			var spec := _parse_effect(effects, targeting, effect)
			if spec.is_empty() or (spec.get("target") == "attached unit" and kind != "upgrade"):
				return []
			if uses_force:
				spec["force_payment"] = "optional" if optional_force else "required"
			if paid > 0:
				spec["additional_resources"] = paid
			if discard_cost:
				spec["discard_cost"] = true
			if not disclosed.is_empty():
				spec["disclosed_aspects"] = disclosed
			if state_requirement:
				spec["board_state"] = state_requirement.get_string(1)
			if condition:
				var tag := condition.get_string(3)
				if tag not in ASPECTS and tag not in TRAITS and tag not in CONDITION_TAGS:
					return []
				spec["control"] = {"tag": tag, "count": maxi(1, int(condition.get_string(2))),
					"other": condition.get_string(1) == "another "}
			for trigger in timings.split("/"):
				var is_action := trigger.begins_with("action ")
				if (kind == "upgrade" and trigger != "when played") or (kind == "base" and not is_action):
					return []
				if spec.get("target") == "the defender" and trigger != "on attack":
					return []
				if is_action:
					spec["action_cost"] = int(line.get_string(2))
					if trigger.ends_with("use the force]"):
						spec["force_payment"] = "action"
				cases.append({"trigger": "action" if is_action else trigger, "optional": optional, "spec": spec})
	return cases


static func _verify_damage_pair(suite, id: String, pair: Array) -> void:
	var m: Match = suite.funded_match()
	var trigger: String = pair[0]
	var source: CardInst = suite.add_unit(m, 0, id) if trigger == "on attack" else suite.put_in_hand(m, id)
	var friendly := _fixture_unit(m, 0, {"op": "damage"}, "ground")
	var enemy := _fixture_unit(m, 1, {"op": "damage"}, "ground")
	var next_enemy := _fixture_unit(m, 1, {"op": "damage"}, "ground")
	var ship: CardInst
	if id == "ASH_071":
		ship = _fixture_unit(m, 1, {"op": "damage"}, "space")
	var opposing_base: CardInst = m.players[1].base
	var own_base: CardInst = m.players[0].base
	var action := {"a": "attack", "uid": source.uid, "target": opposing_base.uid} if trigger == "on attack" else {"a": "play", "uid": source.uid}
	suite.check(m.do_action(action), "%s can use its two damage effects" % id)
	var targets := {"friendly ground": friendly, "enemy ground": enemy, "different enemy": next_enemy,
		"enemy space": ship, "this unit": source, "base": own_base}
	var expected_damage := {}
	for packet in pair[1]:
		var target: CardInst = targets[packet[0]]
		if packet[0] != "this unit":
			var expected := []
			match packet[0]:
				"friendly ground":
					expected = [friendly.uid]
					if source.in_play() and source.arena() == "ground":
						expected.append(source.uid)
				"enemy ground": expected = [enemy.uid, next_enemy.uid]
				"different enemy": expected = [next_enemy.uid]
				"enemy space": expected = [ship.uid]
				"base": expected = [own_base.uid, opposing_base.uid]
			var offered: Array = m.pending.get("options", []).duplicate()
			offered.sort()
			expected.sort()
			suite.check(offered == expected and m.submit_choice([target.uid]),
				"%s applies each damage packet to a separately eligible target" % id)
		expected_damage[target.uid] = packet[1]
	for card in [source, friendly, enemy, next_enemy, own_base, opposing_base, ship]:
		if not card:
			continue
		var combat: int = source.printed_power() if trigger == "on attack" and card == opposing_base else 0
		suite.check(card.damage == expected_damage.get(card.uid, 0) + combat, "%s deals exactly its printed damage to %d" % [id, card.uid])
	suite.check(m.pending.is_empty() and m.frames.is_empty(), "%s finishes both damage packets" % id)


static func _parse_effect(patterns: Dictionary, targeting: RegEx, printed: String) -> Dictionary:
	if printed == "the force is with you":
		return {"op": "force"}
	if printed == "put this event into play as a resource":
		return {"op": "resource"}
	if printed == "put this card into play as a resource":
		return {"op": "resource"}
	if printed == "put the top card of your deck into play as a resource":
		return {"op": "resource_top"}
	if printed == "ready a resource":
		return {"op": "ready_resource"}
	for op in patterns:
		var found: RegExMatch = patterns[op].search(printed)
		if not found:
			continue
		var first := found.get_string(1)
		var spec := {"op": op}
		var target := first
		match op:
			"draw_discard", "discard_hand":
				var second := found.get_string(2)
				return {"op": op, "amount": 1 if second in ["a", "an"] else int(second),
					"draw_count": (1 if first in ["a", "an"] else int(first)) if op == "draw_discard" else 0,
					"who": "self" if op == "draw_discard" or first.is_empty() else first}
			"draw", "mill", "create", "attach":
				spec["amount"] = 1 if first in ["a", "an"] else int(first)
				if op == "draw" or op == "mill":
					return spec
				spec["token"] = found.get_string(2).replace(" ", "_").replace("-", "_")
				if op == "create":
					spec["ready"] = not found.get_string(3).is_empty()
					return spec
				target = found.get_string(3)
			"damage", "heal":
				spec["amount"] = int(first)
				target = found.get_string(2)
			"buff":
				spec["power"] = int(found.get_string(2))
				spec["hp"] = int(found.get_string(3))
			"keyword", "grant_keyword", "remove_keyword":
				spec["keyword"] = found.get_string(2)
				spec["amount"] = maxi(1, int(found.get_string(3)))
				if op == "grant_keyword":
					spec["op"] = "keyword"
		spec["target"] = target
		if target in ["this unit", "your base", "an enemy base", "that player's base", "attached unit", "the defender"]:
			return spec
		var selection := targeting.search(target.replace(" or a base", " or base"))
		if not selection:
			return {}
		var attributes := selection.get_string(3)
		for label in TRAITS:
			if " " in label:
				attributes = attributes.replace(label, label.replace(" ", "_"))
		var tags := Array(attributes.split(" ", false)).map(func(label): return label.replace("_", " "))
		var alternative := tags.find("or")
		if alternative >= 0:
			if alternative == 0 or alternative + 1 >= tags.size() or tags[alternative - 1] not in TRAITS or tags[alternative + 1] not in TRAITS:
				return {}
			spec["traits_any"] = [tags[alternative - 1], tags[alternative + 1]]
			tags = tags.slice(0, alternative - 1) + tags.slice(alternative + 2)
		tags.erase("different")
		if tags.any(func(tag): return tag not in ["other", "another", "friendly", "enemy", "non-leader", "ground", "space",
				"damaged", "exhausted", "upgraded", "non-unique", "unique", "non-vehicle"] and tag not in TRAITS and tag not in ASPECTS):
			return {}
		spec["tags"] = tags
		spec["kind"] = selection.get_string(4).trim_suffix("s")
		var quantifier := selection.get_string(1)
		spec["each"] = quantifier in ["each ", "all "]
		spec["up_to"] = int(selection.get_string(2))
		spec["threshold"] = int(selection.get_string(5)) if not selection.get_string(5).is_empty() else int(selection.get_string(8))
		spec["stat"] = selection.get_string(7) if not selection.get_string(7).is_empty() else ("cost" if not selection.get_string(8).is_empty() else "")
		spec["at_least"] = selection.get_string(6) == "more" or selection.get_string(9) == "more"
		spec["with_keyword"] = selection.get_string(10)
		return spec
	return {}


static func _fixture_unit(m: Match, p: int, spec: Dictionary, arena: String, invalid_tag := "",
		for_attack := false, alternative := 0) -> CardInst:
	var unit := m._new_inst("SOR_095", p)
	var tags: Array = spec.get("tags", []).filter(func(tag): return tag != invalid_tag)
	var stats := {"arena": arena, "traits": tags.filter(func(tag): return tag in TRAITS),
		"aspects": tags.filter(func(tag): return tag in ASPECTS), "power": 9, "hp": 30, "cost": 2,
		"abilities": [], "keywords": [], "unique": "unique" in tags}
	var initial_damage := 7 if "damaged" in tags or spec["op"] == "heal" else 0
	if for_attack:
		stats["power"] = 0
	if invalid_tag == "non-unique":
		stats["unique"] = true
	if invalid_tag == "non-vehicle":
		stats["traits"].append("vehicle")
	if spec.has("traits_any") and invalid_tag != "trait alternative":
		stats["traits"].append(spec["traits_any"][alternative])
	if not spec.get("with_keyword", "").is_empty() and invalid_tag != "keyword":
		stats["keywords"].append({"k": spec["with_keyword"]})
	if spec["op"] == "remove_keyword":
		stats["keywords"].append({"k": spec["keyword"], "v": spec["amount"]})
	if not for_attack and not spec.get("stat", "").is_empty():
		var value: int = spec["threshold"]
		if invalid_tag == "threshold":
			value += -1 if spec["at_least"] else 1
		match spec["stat"]:
			"power": stats["power"] = value
			"remaining hp": stats["hp"] = value + initial_damage
			"cost": stats["cost"] = value
	if spec["op"] == "ready" and invalid_tag != "exhausted":
		tags.append("exhausted")
	unit.data = unit.data.merged(stats, true)
	m._put_in_play(unit, arena, "exhausted" in tags)
	unit.damage = initial_damage
	if "upgraded" in tags:
		m.attach_upgrade(m._new_inst(STAGE_UPGRADE, p), unit)
	if invalid_tag == "non-leader":
		unit.data["type"] = "leader"
		unit.data["leader_unit"] = {"hp": stats["hp"], "power": stats["power"], "abilities": [], "keywords": []}
		unit.deployed = true
	return unit


static func _verify(suite, id: String, kind: String, trigger: String, optional: bool, spec: Dictionary) -> void:
	_verify_outcome(suite, id, kind, trigger, optional, spec)
	if optional:
		_verify_outcome(suite, id, kind, trigger, optional, spec, true)
	if spec.has("control") or spec.has("board_state"):
		_verify_outcome(suite, id, kind, trigger, optional, spec, false, false)
	if spec.get("force_payment") == "optional":
		_verify_outcome(suite, id, kind, trigger, optional, spec, true)
	if spec.has("force_payment"):
		_verify_outcome(suite, id, kind, trigger, optional, spec, false, false)
	if spec.has("additional_resources"):
		_verify_outcome(suite, id, kind, trigger, optional, spec, true)
		_verify_outcome(suite, id, kind, trigger, optional, spec, false, false)
	if spec.has("disclosed_aspects"):
		_verify_outcome(suite, id, kind, trigger, optional, spec, true)
		_verify_outcome(suite, id, kind, trigger, optional, spec, false, false)
	if spec.has("discard_cost"):
		_verify_outcome(suite, id, kind, trigger, optional, spec, true)
		_verify_outcome(suite, id, kind, trigger, optional, spec, false, false)


static func _verify_outcome(suite, id: String, kind: String, trigger: String, optional: bool,
		spec: Dictionary, decline := false, supply_requirement := true) -> void:
	var m: Match = suite.funded_match()
	var force_payment: String = spec.get("force_payment", "")
	if not force_payment.is_empty():
		m.players[0].force_token = supply_requirement
		m.players[1].force_token = true
	var card: CardInst
	if kind == "base":
		card = m._new_inst(id, 0)
		card.zone = "base"
		m.players[0].base = card
	elif trigger in ["", "when played"]:
		card = suite.put_in_hand(m, id)
	else:
		card = suite.add_unit(m, 0, id)
	var disclosure_cards: Array[CardInst] = []
	if spec.has("disclosed_aspects"):
		disclosure_cards = _stage_disclosure(m, card, spec["disclosed_aspects"], supply_requirement)
	var discard_costs: Array[CardInst] = []
	if spec.has("discard_cost"):
		m.players[0].hand.clear()
		if card.zone == "hand":
			m.players[0].hand.append(card)
		if supply_requirement:
			for i in 2:
				discard_costs.append(suite.put_in_hand(m, "SOR_095"))
	var host: CardInst
	var defender: CardInst
	var attacker: CardInst
	var candidates: Array[CardInst] = []
	var excluded: Array[CardInst] = []
	var kind_target: String = spec.get("kind", "")
	var tags: Array = spec.get("tags", [])
	var arena: String = "space" if "space" in tags else "ground"
	var target: String = spec.get("target", "")
	var op: String = spec["op"]
	var player: int = 1 if "enemy" in tags else 0
	var unit_targets := kind_target in ["unit", "unit or base", "upgrade"]
	if unit_targets:
		for n in maxi(2, int(spec.get("up_to", 0)) + 1):
			var owner := player if "friendly" in tags or "enemy" in tags else n % 2
			var unit := _fixture_unit(m, owner, spec, arena, "", false, n % 2)
			if kind_target == "upgrade":
				var upgrade := m._new_inst(STAGE_UPGRADE, owner)
				upgrade.data = upgrade.data.merged({"cost": spec.get("threshold", 2), "unique": "unique" in tags}, true)
				m.attach_upgrade(upgrade, unit)
				candidates.append(upgrade)
			else:
				candidates.append(unit)
		if kind_target != "upgrade":
			if "friendly" in tags or "enemy" in tags:
				excluded.append(_fixture_unit(m, 1 - player, spec, arena))
			if "ground" in tags or "space" in tags:
				excluded.append(_fixture_unit(m, player, spec, "ground" if arena == "space" else "space"))
			for tag in tags:
				if tag in TRAITS or tag in ASPECTS or tag in ["damaged", "exhausted", "upgraded", "non-leader",
						"unique", "non-unique", "non-vehicle"]:
					excluded.append(_fixture_unit(m, player, spec, arena, tag))
			if not spec.get("stat", "").is_empty():
				excluded.append(_fixture_unit(m, player, spec, arena, "threshold"))
			if not spec.get("with_keyword", "").is_empty():
				excluded.append(_fixture_unit(m, player, spec, arena, "keyword"))
			if spec.has("traits_any"):
				excluded.append(_fixture_unit(m, player, spec, arena, "trait alternative"))
	if kind_target in ["base", "unit or base"]:
		candidates.append_array([m.players[0].base, m.players[1].base])
	if target == "your base":
		candidates.append(m.players[0].base)
	if target == "an enemy base" or target == "that player's base":
		candidates.append(m.players[1].base)
	if target == "this unit":
		candidates.append(card)
	if kind == "upgrade":
		host = _fixture_unit(m, 0, spec, "ground")
		if target == "attached unit":
			candidates.append(host)
		if kind_target == "upgrade" and _upgrade_matches(card, spec):
			candidates.append(card)
		if kind_target in ["unit", "unit or base"] and _source_matches(host, tags, spec):
			candidates.append(host)
	var attacks := trigger in ["on attack", "when this unit completes an attack", "when this unit deals combat damage to a base"]
	if attacks:
		# Attack a base except when the text interacts with the defending unit.
		defender = m.players[1].base
		if target == "the defender":
			defender = _fixture_unit(m, 1, spec, card.arena(), "", true)
			candidates.append(defender)
		if (spec.get("with_keyword") == "sentinel" or spec["op"] == "remove_keyword" and spec.get("keyword") == "sentinel"):
			var sentries := candidates.filter(func(c): return c.controller == 1 and c.in_play() and c.arena() == card.arena() and c.has_kw("sentinel"))
			if not sentries.is_empty():
				defender = sentries[0]
	elif trigger == "when this unit is attacked":
		attacker = _fixture_unit(m, 1, spec, card.arena(), "", true)
		attacker.exhausted = false
		if unit_targets and kind_target != "upgrade" and _source_matches(attacker, tags, spec, false):
			candidates.append(attacker)
	for base in [m.players[0].base, m.players[1].base]:
		base.damage = 7 if op == "heal" else 0
	if op == "ready_resource":
		m.players[0].resources[0].exhausted = true
	var hand_snapshot: Array[Array] = [[], []]
	if op in ["draw_discard", "discard_hand"]:
		for holder in [0, 1]:
			hand_snapshot[holder] = m.players[holder].hand.filter(func(c): return c != card)
			for i in int(spec["amount"]) + 1:
				var held := m._new_inst("SOR_095", holder)
				held.zone = "hand"
				m.players[holder].hand.append(held)
				hand_snapshot[holder].append(held)
	var condition_met := true
	var board_state: String = spec.get("board_state", "")
	match board_state:
		"you have the initiative":
			m.initiative = 0 if supply_requirement else 1
			condition_met = supply_requirement
		"a friendly unit was defeated this phase", "an enemy unit was defeated this phase":
			var required_owner := int(spec["board_state"].begins_with("an enemy"))
			var casualty := _fixture_unit(m, required_owner if supply_requirement else 1 - required_owner, {"op": "history"}, "ground")
			m.defeat(casualty)
			m.pump()
			condition_met = supply_requirement
		"you played a force card this phase", "you played an event this phase":
			var p := 0 if supply_requirement else 1
			var history := m._new_inst("SOR_172", p)
			history.data = history.data.merged({"cost": 0, "traits": ["force"], "abilities": []}, true)
			history.zone = "hand"
			m.players[p].hand.append(history)
			m.active = p
			suite.check(m.do_action({"a": "play", "uid": history.uid}), "%s has the printed play history in its fixture" % id)
			m.active = 0
			condition_met = supply_requirement
		"this unit is upgraded":
			suite.check(card.in_play(), "%s checks its current upgrade state" % id)
			if supply_requirement:
				m.attach_token(card, "shield")
			condition_met = supply_requirement
		"an opponent controls more units than you", "you control fewer units than an opponent":
			var entering := int(trigger == "when played" and kind == "unit")
			var difference: int = m.players[0].units.size() + entering - m.players[1].units.size()
			if supply_requirement:
				for i in maxi(0, difference + 1):
					var rival := _fixture_unit(m, 1, {"op": "board"}, "ground")
					if kind_target in ["unit", "unit or base"]:
						(candidates if _fixture_matches(rival, 0, tags, spec) else excluded).append(rival)
			else:
				for i in maxi(0, -difference):
					var ally := _fixture_unit(m, 0, {"op": "board"}, "ground")
					if kind_target in ["unit", "unit or base"]:
						(candidates if _fixture_matches(ally, 0, tags, spec) else excluded).append(ally)
			condition_met = supply_requirement
		"an opponent controls more resources than you":
			var count: int = m.players[0].resources.size() - m.players[1].resources.size() + int(supply_requirement)
			for i in maxi(0, count):
				m.move_to_resources(1, m._new_inst("SOR_095", 1), true)
			condition_met = supply_requirement
		_:
			if board_state.begins_with("this unit has "):
				var power := int(board_state.get_slice(" ", 3)) - int(not supply_requirement)
				card.grant_modifier({"p": power - card.power(), "dur": "phase"})
				condition_met = supply_requirement
			elif board_state.begins_with("a base has "):
				m.players[1].base.damage = int(board_state.get_slice(" ", 3)) - int(not supply_requirement)
				condition_met = supply_requirement
	if spec.has("control"):
		var control: Dictionary = spec["control"]
		var tag: String = control["tag"]
		var control_arena := "space" if tag == "space" else "ground"
		var trace := {"op": "condition", "tags": [tag]}
		# A matching opposing unit should never satisfy a control requirement.
		# Include it in target fixtures if the printed effect can select it.
		for i in control["count"]:
			var leader_requirement := tag in ["leader", "sith leader"]
			var requirement := _fixture_unit(m, (0 if supply_requirement else 1), trace, control_arena,
				"non-leader" if leader_requirement else "")
			if tag not in ASPECTS and tag not in TRAITS and tag not in ["space", "ground", "damaged", "non-unique"]:
				requirement.data = requirement.data.merged({"traits": [tag.trim_suffix(" leader")]}, true)
			if kind_target in ["unit", "unit or base"]:
				(candidates if _fixture_matches(requirement, 0, tags, spec) else excluded).append(requirement)
		var controlled: Array = m.players[0].units.filter(func(unit):
			return (unit != card or not control["other"] and trigger != "when defeated") and _has_condition_tag(unit, tag))
		if trigger == "when played" and kind == "unit" and not control["other"] and _has_condition_tag(card, tag):
			controlled.append(card)
		condition_met = controlled.size() >= int(control["count"])
		suite.check(condition_met or not supply_requirement, "%s has the printed qualifying board state" % id)
	var before := {}
	for c in m.players[0].units + m.players[1].units + candidates + [card, m.players[0].base, m.players[1].base]:
		before[c.uid] = [c.damage, c.power(), c.max_hp(), c.exhausted, c.zone, _matching_tokens(c, spec),
			c.kw(spec["keyword"]) if spec.has("keyword") else 0]
	var deck_needed := maxi(int(spec.get("amount", 1)), int(spec.get("draw_count", 0)))
	while m.players[0].deck.size() < deck_needed:
		var reserve := m._new_inst("SOR_095", 0)
		reserve.zone = "deck"
		m.players[0].deck.append(reserve)
	var deck_size: int = m.players[0].deck.size()
	var deck_top: Array = m.players[0].deck.slice(0, deck_needed)
	var resources: int = m.players[0].resources.size()
	var resource_payment: int = spec.get("additional_resources", 0)
	var played_cost := m.play_cost(0, card) if trigger in ["", "when played"] else 0
	if resource_payment > 0 and not supply_requirement:
		for i in resources:
			m.players[0].resources[i].exhausted = i >= played_cost
	var ready: int = m.players[0].ready_resources()
	var combat_power := card.power(true)
	if attacks:
		suite.check(m.do_action({"a": "attack", "uid": card.uid, "target": defender.uid}), "%s can declare its attack" % id)
		before[card.uid][3] = true
		var restore: int = spec["keywords"].get("restore", 0)
		if restore > 0:
			_resolve_keyword_first(suite, m, card, "Restore %d" % restore)
			var base: CardInst = m.players[0].base
			before[base.uid][0] = maxi(0, before[base.uid][0] - restore)
	elif trigger == "when this unit is attacked":
		m.active = 1
		suite.check(m.do_action({"a": "attack", "uid": attacker.uid, "target": card.uid}), "%s triggers when defending" % id)
		before[attacker.uid][3] = true
	elif trigger == "action":
		var use := {"a": "ability", "uid": card.uid, "idx": 0}
		card.exhausted = true
		suite.check(use not in m.legal_actions(0), "%s cannot pay its exhaust cost twice" % id)
		card.exhausted = false
		if force_payment == "action" and not supply_requirement:
			suite.check(use not in m.legal_actions(0) and not card.exhausted, "%s cannot pay its action without the Force" % id)
			condition_met = false
		else:
			suite.check(m.do_action(use) and card.exhausted, "%s exhausts to use its printed action" % id)
			before[card.uid][3] = true
	elif trigger == "when you play an upgrade on this unit":
		var upgrade: CardInst = suite.put_in_hand(m, STAGE_UPGRADE)
		suite.check(m.do_action({"a": "play", "uid": upgrade.uid}) and m.submit_choice([card.uid])
			and upgrade.attached_to == card, "%s triggers when an upgrade is played on it" % id)
	elif trigger.begins_with("when you play ") or trigger == "when an opponent plays an event":
		var rival := trigger == "when an opponent plays an event"
		var terms := trigger.split(" ")
		var form: String = terms[-1]
		var qualifier: String = terms[-2] if terms[-2] not in ["a", "an", "another"] else ""
		var played := m._new_inst("SOR_095", int(rival))
		played.data = played.data.merged({"type": form if form != "card" else "event",
			"cost": 0, "aspects": [qualifier] if qualifier in ASPECTS else [],
			"traits": [qualifier] if qualifier in TRAITS else [], "abilities": []}, true)
		played.zone = "hand"
		m.players[int(rival)].hand.append(played)
		m.active = int(rival)
		suite.check(m.do_action({"a": "play", "uid": played.uid}), "%s reacts to the printed card play" % id)
		if played.in_play() and kind_target in ["unit", "unit or base"]:
			(candidates if _fixture_matches(played, 0, tags, spec) else excluded).append(played)
			before[played.uid] = [played.damage, played.power(), played.max_hp(), played.exhausted, played.zone,
				_matching_tokens(played, spec), played.kw(spec["keyword"]) if spec.has("keyword") else 0]
	elif trigger == "when defeated":
		m.defeat(card)
		m.pump()
	else:
		suite.check(m.do_action({"a": "play", "uid": card.uid}), "%s can play its printed effect" % id)
		if spec["keywords"].has("exploit") and m.pending.get("op") == "optional_play_cost":
			suite.check(m.submit_choice([]), "%s can decline to pay via Exploit" % id)
		if spec["keywords"].has("ambush"):
			_resolve_keyword_first(suite, m, card, "Ambush")
			if String(m.pending.get("prompt", "")).begins_with("Ambush:"):
				suite.check(m.submit_choice([]), "%s can decline an Ambush attack" % id)
		if spec["keywords"].has("shielded"):
			_resolve_keyword_first(suite, m, card, "Shielded")
			suite.check(card.shield_count() == 1, "%s enters with a Shield token" % id)
			before[card.uid][5] = _matching_tokens(card, spec)
		if host:
			suite.check(m.submit_choice([host.uid]) and card.attached_to == host, "%s attaches to the chosen host" % id)
			if card in candidates:
				before[card.uid][4] = "upgrade"
			before[host.uid][1] += card.printed_power()
			before[host.uid][2] += card.printed_hp()
	if not force_payment.is_empty():
		if force_payment == "optional" and supply_requirement:
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(not decline)]),
				"%s offers the optional Force payment" % id)
		condition_met = supply_requirement and not (force_payment == "optional" and decline)
		suite.check(m.players[0].force_token == (supply_requirement and not condition_met)
			and m.players[1].force_token, "%s pays only with its controller's available Force token" % id)
	if resource_payment > 0:
		if supply_requirement:
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(not decline)]),
				"%s offers to pay its printed additional cost" % id)
		condition_met = supply_requirement and not decline
		suite.check(m.players[0].ready_resources() == ready - played_cost - (resource_payment if condition_met else 0),
			"%s spends exactly the accepted additional resources" % id)
	if spec.has("disclosed_aspects"):
		condition_met = supply_requirement and not decline
		if supply_requirement:
			_verify_disclosure(suite, m, id, disclosure_cards, not decline)
	if spec.has("discard_cost"):
		condition_met = supply_requirement and not decline
		_verify_discard_payment(suite, m, id, discard_costs, condition_met)
	if spec.has("kind") and card.in_play() and _source_matches(card, tags, spec):
		candidates.append(card)
	if trigger == "when played" and card.in_play():
		before[card.uid][3] = true
		before[card.uid][4] = card.zone
	if op in ["draw_discard", "discard_hand"] and condition_met:
		if op == "draw_discard":
			var drawn: Array = deck_top.slice(0, spec["draw_count"])
			suite.check(m.players[0].deck.size() == deck_size - spec["draw_count"]
				and drawn.all(func(c): return c.zone == "hand"), "%s draws its printed cards before asking for a discard" % id)
			hand_snapshot[0].append_array(drawn)
		_verify_discard(suite, m, id, spec, hand_snapshot, optional, decline)
	elif not condition_met:
		decline = true
	var chosen: Array[CardInst] = []
	if not condition_met:
		suite.check(m.pending.is_empty(), "%s does not offer its effect when the control requirement fails" % id)
	elif spec.has("kind") and not spec["each"]:
		var options: Array = m.pending.get("options", [])
		# The source can be a legal target when entering play. Other candidates
		# deliberately represent each restriction using one ineligible unit.
		var expected := candidates.map(func(c): return c.uid)
		options.sort()
		expected.sort()
		suite.check(m.pending.get("kind") == "target" and options == expected, "%s offers exactly the eligible targets" % id)
		var count := maxi(1, int(spec["up_to"]))
		suite.check(int(m.pending.get("max", 0)) == count and int(m.pending.get("min", -1)) == (0 if optional or spec["up_to"] else count),
			"%s offers the printed target count and optionality" % id)
		if not decline:
			chosen.assign(candidates.slice(0, count))
			if count > 1 and not m.pending.is_empty():
				var repeated := []
				repeated.resize(count)
				repeated.fill(chosen[0].uid)
				suite.check(not m.submit_choice(repeated), "%s rejects duplicate targets in the same selection" % id)
		if not m.pending.is_empty():
			suite.check(m.submit_choice(chosen.map(func(c): return c.uid)), "%s accepts the legal target choice" % id)
	else:
		if not decline:
			chosen.assign(candidates)
		if optional:
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([0 if decline else 1]), "%s offers its optional effect" % id)
	suite.check(m.pending.is_empty() and m.frames.is_empty(), "%s finishes its printed effect" % id)
	var amount: int = spec.get("amount", 1)
	if trigger == "action":
		var recovered := int(op == "ready_resource" and not decline)
		var spent: int = spec["action_cost"] if force_payment != "action" or supply_requirement else 0
		suite.check(m.players[0].ready_resources() == ready - spent + recovered,
			"%s pays the printed action cost" % id)
	match op:
		"draw_discard", "discard_hand":
			if not condition_met:
				suite.check(hand_snapshot.all(func(hand): return hand.all(func(c): return c.zone == "hand")),
					"%s preserves both hands when its condition fails" % id)
		"draw", "mill":
			suite.check(m.players[0].deck.size() == deck_size - (0 if decline else amount), "%s %s exactly the printed number of cards" % [id, op])
			for top in deck_top:
				var zone: String = "deck" if decline else ("hand" if op == "draw" else "discard")
				suite.check(top.zone == zone, "%s %s the expected top cards" % [id, op])
		"create":
			if spec["token"] == "credit":
				suite.check(m.players[0].credits == (0 if decline else amount) and m.players[1].credits == 0, "%s creates the printed Credits" % id)
			else:
				var tokens: Array = m.players[0].units.filter(func(c): return c.is_token)
				suite.check(tokens.size() == (0 if decline else amount) and tokens.all(func(c):
					return c.name().to_lower().replace(" ", "_").replace("-", "_") == spec["token"] and c.exhausted == not spec["ready"]),
					"%s creates the right tokens in the printed ready state" % id)
		"force":
			suite.check(m.players[0].force_token == not decline and not m.players[1].force_token, "%s creates only its controller's Force token" % id)
		"resource":
			suite.check(m.players[0].resources.size() == resources + int(not decline)
				and (card in m.players[0].resources) == not decline and (decline or card.exhausted),
				"%s becomes an exhausted resource" % id)
		"resource_top":
			var top: CardInst = deck_top[0]
			suite.check(m.players[0].resources.size() == resources + int(not decline)
				and top.zone == ("deck" if decline else "resource") and (decline or top.exhausted),
				"%s resources exactly the top card, exhausted" % id)
		"ready_resource":
			var spent: int = spec.get("action_cost", card.cost() if trigger in ["", "when played"] else 0)
			suite.check(m.players[0].ready_resources() == ready - spent + int(not decline), "%s readies exactly one resource when accepted" % id)
		_:
			for c in candidates + excluded:
				var old: Array = before[c.uid]
				var applies := c in chosen
				var combat_damage := combat_power if c == defender or c == attacker else 0
				var valid := false
				match op:
					"damage": valid = c.damage == old[0] + combat_damage + (amount if applies else 0)
					"heal": valid = c.damage == maxi(0, old[0] - (amount if applies else 0)) + combat_damage
					"attach": valid = _matching_tokens(c, spec) == old[5] + (amount if applies else 0)
					"buff": valid = c.power() == maxi(0, old[1] + (spec["power"] if applies else 0)) and c.max_hp() == old[2] + (spec["hp"] if applies else 0)
					"keyword": valid = c.kw(spec["keyword"]) == old[6] + (amount if applies else 0)
					"remove_keyword": valid = c.kw(spec["keyword"]) == (0 if applies else old[6])
					"ready": valid = c.exhausted == (false if applies else old[3])
					"exhaust": valid = c.exhausted == (true if applies else old[3])
					"defeat": valid = c.zone == ("discard" if applies else old[4])
					"bounce": valid = c.zone == ("hand" if applies else old[4])
				suite.check(valid, "%s applies %s only to the expected targets (%s %d: %s -> %s, chosen=%s)" %
					[id, op, c.id, c.uid, old[4], c.zone, applies])
			if op in ["keyword", "remove_keyword", "buff"]:
				m._expire("phase")
				for c in chosen:
					if op in ["keyword", "remove_keyword"]:
						suite.check(c.kw(spec["keyword"]) == before[c.uid][6], "%s removes the granted keyword at phase end" % id)
					else:
						suite.check(c.power() == before[c.uid][1] and c.max_hp() == before[c.uid][2],
							"%s removes its temporary stat bonus at phase end" % id)


static func _matching_tokens(card: CardInst, spec: Dictionary) -> int:
	var token: String = spec.get("token", "")
	return card.upgrades.filter(func(upgrade): return upgrade.is_token and upgrade.name().to_lower() == token).size()


static func _upgrade_matches(upgrade: CardInst, spec: Dictionary) -> bool:
	var tags: Array = spec["tags"]
	var unique := bool(upgrade.data.get("unique", false))
	if "non-unique" in tags and unique or "unique" in tags and not unique:
		return false
	if spec["stat"] == "cost":
		return upgrade.cost() >= spec["threshold"] if spec["at_least"] else upgrade.cost() <= spec["threshold"]
	return true


static func _source_matches(card: CardInst, tags: Array, spec: Dictionary, is_source := true) -> bool:
	var player := card.controller if is_source else 1 - card.controller
	return _fixture_matches(card, player, tags, spec, is_source)


static func _fixture_matches(card: CardInst, player: int, tags: Array, spec: Dictionary, is_source := false) -> bool:
	if card.is_base() or spec["kind"] == "base" or spec["kind"] == "upgrade":
		return false
	if (is_source and ("other" in tags or "another" in tags)
			or "friendly" in tags and card.controller != player or "enemy" in tags and card.controller == player):
		return false
	if spec.has("traits_any") and not spec["traits_any"].any(func(label): return card.has_trait(label)):
		return false
	if not spec.get("with_keyword", "").is_empty() and not card.has_kw(spec["with_keyword"]):
		return false
	for tag in tags:
		if tag in TRAITS and not card.has_trait(tag) or tag in ASPECTS and tag not in card.aspects():
			return false
		match tag:
			"ground", "space":
				if card.arena() != tag:
					return false
			"upgraded":
				if card.upgrades.is_empty():
					return false
			"damaged":
				if card.damage == 0:
					return false
			"exhausted":
				if not card.exhausted:
					return false
			"non-leader":
				if card.is_leader_unit():
					return false
			"non-vehicle":
				if card.has_trait("vehicle"):
					return false
			"unique", "non-unique":
				if bool(card.data.get("unique", false)) != (tag == "unique"):
					return false
	var value: int
	match spec["stat"]:
		"power": value = card.power()
		"remaining hp": value = card.remaining_hp()
		"cost": value = card.cost()
		_: return true
	return value >= spec["threshold"] if spec["at_least"] else value <= spec["threshold"]


static func _has_condition_tag(card: CardInst, tag: String) -> bool:
	if tag in ASPECTS:
		return tag in card.aspects()
	match tag:
		"ground", "space": return card.arena() == tag
		"damaged": return card.damage > 0
		"non-unique": return not card.unique()
		"leader": return card.is_leader_unit()
		"sith leader": return card.is_leader_unit() and card.has_trait("sith")
	return card.has_trait(tag)


static func _stage_disclosure(m: Match, source: CardInst, aspects: PackedStringArray, eligible := true) -> Array[CardInst]:
	var hand: Array = m.players[0].hand
	hand.clear()
	if source.zone == "hand":
		hand.append(source)
	var result: Array[CardInst] = []
	var count := aspects.size() if eligible else aspects.size() - 1
	for i in count + 1:
		var card := m._new_inst("SOR_095", 0)
		card.data = card.data.merged({"aspects": [aspects[i]] if i < count else []}, true)
		card.zone = "hand"
		hand.append(card)
		if i < count:
			result.append(card)
	return result


static func _verify_disclosure(suite, m: Match, id: String, cards: Array[CardInst], accept: bool) -> void:
	var uids := cards.map(func(c): return c.uid)
	suite.check(m.pending.get("kind") == "disclose" and m.pending.get("player") == 0
		and m.pending.get("options") == uids and m.pending.get("min") == 0,
		"%s offers only cards that can contribute to the exact printed aspects" % id)
	if uids.size() > 1:
		suite.check(not m.submit_choice(uids.slice(0, uids.size() - 1)),
			"%s rejects a partial disclosure missing a printed aspect icon" % id)
	suite.check(m.submit_choice(uids if accept else []), "%s accepts the printed disclosure choice" % id)
	if accept:
		suite.check(m.pending.get("kind") == "disclosure_reveal" and m.pending.get("player") == 1
			and m.pending.get("reveal") == uids and m.submit_choice([]), "%s reveals only the chosen cards to the opponent" % id)
	suite.check(cards.all(func(c): return c.zone == "hand"), "%s leaves disclosed cards in their owner's hand" % id)


static func _verify_discard_payment(suite, m: Match, id: String, cards: Array[CardInst], accept: bool) -> void:
	if m.pending.get("kind") == "yesno":
		suite.check(m.submit_choice([int(accept)]), "%s offers the optional discard cost" % id)
	elif not accept and not m.pending.is_empty():
		suite.check(m.pending.get("min") == 0 and m.submit_choice([]), "%s can decline the discard selection" % id)
	if cards.is_empty():
		suite.check(m.pending.is_empty(), "%s cannot pay the discard cost with an empty hand" % id)
		return
	if accept:
		suite.check(m.pending.get("player") == 0 and m.pending.get("options") == cards.map(func(c): return c.uid)
			and m.submit_choice([cards[0].uid]), "%s selects one card from its controller's hand to discard" % id)
	suite.check(cards[0].zone == ("discard" if accept else "hand") and cards[1].zone == "hand",
		"%s discards only the chosen cost card" % id)


static func _verify_discard(suite, m: Match, id: String, spec: Dictionary, hands: Array[Array],
		optional: bool, decline: bool) -> void:
	var order := [0]
	if spec["who"] == "each player":
		order = [0, 1]
	elif spec["who"] in ["an opponent", "each opponent"]:
		order = [1]
	for player in order:
		var offered: Array = m.pending.get("options", [])
		var count: int = spec["amount"]
		var chosen: Array = [] if decline else hands[player].slice(0, count).map(func(c): return c.uid)
		suite.check(m.pending.get("player") == player and offered == hands[player].map(func(c): return c.uid)
			and m.pending.get("min") == (0 if optional else count) and m.pending.get("max") == count,
			"%s asks each affected player to choose the printed number from their own hand" % id)
		suite.check(m.submit_choice(chosen), "%s accepts the discard selection" % id)
		for c in hands[player]:
			suite.check(c.zone == ("discard" if c.uid in chosen else "hand"), "%s discards only the selected cards" % id)
	for player in [0, 1]:
		if player not in order:
			suite.check(hands[player].all(func(c): return c.zone == "hand"), "%s leaves the unaffected hand intact" % id)


static func _resolve_keyword_first(suite, m: Match, card: CardInst, keyword: String) -> void:
	if m.pending.get("effect", {}).get("op") == "_ordered_triggers":
		var labels: Array = m.pending.get("labels", [])
		var index := labels.find_custom(func(label): return label.ends_with(" · " + keyword))
		suite.check(index >= 0 and m.submit_choice([m.pending["options"][index]]),
			"%s offers to resolve %s first" % [card.id, keyword])
