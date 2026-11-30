extends RefCounted
## Exact assertions for printed rules that have a complete fixture here.
## Other cards stay explicitly unverified by this test scenario.

var reminder := RegEx.create_from_string("\\([^)]*\\)")
var draw_rule := RegEx.create_from_string("^draw (a|[1-9][0-9]*) cards?$")
var damage_rule := RegEx.create_from_string("^deal ([1-9][0-9]*) damage to (a unit|an enemy unit|your base|an enemy base|this unit)$")
var heal_rule := RegEx.create_from_string("^heal ([1-9][0-9]*) damage from (a unit|a unit or base|your base)$")
var trigger_rule := RegEx.create_from_string("^(?:(when played|when defeated|on attack): )?([^.\\n]+)\\.?$")
var keyword_rule := RegEx.create_from_string("^(sentinel|raid|restore|hidden|grit|saboteur|overwhelm|shielded|ambush)(?: ([1-9][0-9]*))?$")
var arena_damage := RegEx.create_from_string("^when played: (you may )?deal ([1-9][0-9]*) damage to a (ground|space) unit\\.$")
var create_rule := RegEx.create_from_string("^create (a|an|[1-9][0-9]*) (battle droid|clone trooper|tie fighter|x-wing|spy|mandalorian|beast|credit) tokens?( and ready (?:it|them))?$")
var upgrade_token_rule := RegEx.create_from_string("^give (a|an|[1-9][0-9]*) (shield|experience|advantage|weakness) tokens? to a unit$")
var stat_rule := RegEx.create_from_string("^give a unit ([+-][0-9]+)/([+-][0-9]+) for this phase$")


func verify(audit, id: String, printed: Dictionary, decline := false) -> Dictionary:
	var result := {"steps": [], "issues": []}
	if id == "SEC_053":
		return _verify_plot_only_event(audit, result)
	var kind: String = printed["type"]
	var text := reminder.sub(printed.get("text", "").to_lower(), "", true).strip_edges()
	if kind in ["unit", "base", "upgrade"] and text.is_empty() and printed.get("keywords", []).is_empty() and not printed.has("pilot"):
		return _verify_plain(audit, id, printed, result)
	var keyword := keyword_rule.search(text.trim_suffix("."))
	if kind == "unit" and keyword and not printed.has("pilot"):
		return _verify_keyword(audit, id, keyword, result)
	var arena_rule := arena_damage.search(text)
	if kind == "unit" and arena_rule and printed.get("keywords", []).is_empty() and not printed.has("pilot"):
		return _verify_arena_damage(audit, id, arena_rule, result)
	if kind not in ["event", "unit"] or not printed.get("keywords", []).is_empty() or printed.has("pilot"):
		result["unverified"] = "No exact printed-rule fixture"
		return result
	var rule := trigger_rule.search(text)
	if not rule or (kind == "event") != rule.get_string(1).is_empty():
		result["unverified"] = "No exact printed-rule fixture"
		return result
	var clause := rule.get_string(2).strip_edges()
	var optional := clause.begins_with("you may ")
	clause = clause.trim_prefix("you may ")
	var draw := draw_rule.search(clause)
	var damage := damage_rule.search(clause)
	var heal := heal_rule.search(clause)
	var create := create_rule.search(clause)
	var upgrade_token := upgrade_token_rule.search(clause)
	var stats := stat_rule.search(clause)
	var inspect := clause == "look at an opponent's hand"
	var readiness := clause in ["exhaust a unit", "ready a unit"]
	var resource := clause == "put this event into play as a resource"
	if not draw and not damage and not heal and not create and not upgrade_token and not inspect \
			and not stats and not readiness and not resource and clause != "the force is with you":
		result["unverified"] = "No exact printed-rule fixture"
		return result
	var m: Match = audit.new_match()
	_fund(m)
	var source: CardInst = audit.give_card(m, id)
	if kind == "unit" and m.arena_for(source) not in m.rules.arenas:
		result["excluded"] = "Unit arena unavailable"
		return result
	var trigger := rule.get_string(1)
	var arena: String = m.rules.arenas[0]
	var friend := _target(m, 0, arena)
	var enemy := _target(m, 1, arena)
	var enemy_base: CardInst = m.players[1].base
	var own_base: CardInst = m.players[0].base
	var targets := {"a unit": friend, "an enemy unit": enemy, "your base": own_base, "an enemy base": enemy_base,
		"a unit or base": own_base, "this unit": source}
	var packet := damage if damage else heal
	var target: CardInst = targets[packet.get_string(2)] if packet else null
	var amount := int(packet.get_string(1)) if packet else 0
	if heal:
		target.damage = amount + 1
	var original_damage := target.damage if target else 0
	var deck_before: Array = m.players[0].deck.duplicate()
	var opposing_hand: Array = m.players[1].hand.duplicate()
	var starting_credits: int = m.players[0].credits
	var resource_count: int = m.players[0].resources.size()
	friend.exhausted = clause == "ready a unit"
	if stats:
		friend.data = friend.data.merged({"power": 10}, true)
	var initial_power := friend.power()
	var initial_hp := friend.max_hp()
	var action := {"a": "play", "uid": source.uid}
	if trigger in ["when defeated", "on attack"]:
		m._put_in_play(source, source.arena(), false)
		if trigger == "when defeated":
			m.defeat(source)
			m.pump()
		else:
			action = {"a": "attack", "uid": source.uid, "target": enemy_base.uid}
	if trigger != "when defeated" and not m.do_action(action):
		result["issues"].append("printed test action unavailable")
		return result
	var targeted := upgrade_token != null or stats != null or readiness \
		or (packet != null and packet.get_string(2) in ["a unit", "an enemy unit", "a unit or base"])
	if targeted:
		if upgrade_token or stats or readiness:
			target = friend
		var choice := [] if decline else [target.uid]
		if m.pending.get("player") != 0 or (optional and m.pending.get("min") != 0) or not m.submit_choice(choice):
			result["issues"].append("printed effect rejected an eligible target")
			return result
	elif inspect:
		var shown := opposing_hand.map(func(card): return card.uid)
		if m.pending.get("player") != 0 or m.pending.get("reveal") != shown or not m.submit_choice([]):
			result["issues"].append("printed effect did not show the opponent's hand")
			return result
	elif optional:
		if m.pending.get("kind") != "yesno" or not m.submit_choice([0 if decline else 1]):
			return _outcome(result, false)
	if not m.pending.is_empty() or not m.frames.is_empty():
		result["issues"].append("printed effect left unresolved choices")
		return result
	var correct := false
	if draw:
		var count := 0 if decline else (1 if draw.get_string(1) == "a" else int(draw.get_string(1)))
		correct = m.players[0].deck == deck_before.slice(count) and deck_before.slice(0, count).all(
			func(card): return card in m.players[0].hand)
	elif damage:
		var hits: Array = m.events.filter(func(event):
			return event["t"] == "damage" and event["uid"] == target.uid and event["src"] == source.uid)
		var expected := [] if decline else [amount]
		if target == enemy_base and trigger == "on attack" and source.printed_power() > 0:
			expected.append(source.printed_power())
		correct = hits.map(func(hit): return hit["n"]) == expected
	elif heal:
		correct = target.damage == original_damage - (0 if decline else amount)
	elif create:
		correct = _verify_tokens(m, create, starting_credits, decline, result)
		if result.has("excluded") and correct:
			return result
	elif upgrade_token:
		var count := 0 if decline else (1 if upgrade_token.get_string(1) in ["a", "an"] else int(upgrade_token.get_string(1)))
		correct = target.upgrades.size() == count and target.upgrades.all(func(upgrade):
			return upgrade.is_token and upgrade.name().to_lower() == upgrade_token.get_string(2))
	elif inspect:
		correct = m.players[1].hand == opposing_hand
	elif stats:
		var power := initial_power + (0 if decline else int(stats.get_string(1)))
		var hp := initial_hp + (0 if decline else int(stats.get_string(2)))
		correct = friend.power() == power and friend.max_hp() == hp and enemy.max_hp() == 20
		m._expire("phase")
		correct = correct and friend.power() == initial_power and friend.max_hp() == initial_hp
	elif readiness:
		correct = friend.exhausted == ((clause == "exhaust a unit") != decline) and not enemy.exhausted
	elif resource:
		correct = source.zone == "resource" and source.exhausted and m.players[0].resources.size() == resource_count + 1
	else:
		correct = m.players[0].force_token == not decline and not m.players[1].force_token
	if correct and optional and not decline:
		correct = not verify(audit, id, printed, true)["steps"].is_empty()
	return _outcome(result, correct)


func _verify_plain(audit, id: String, printed: Dictionary, result: Dictionary) -> Dictionary:
	var kind: String = printed["type"]
	if kind == "base":
		if audit.mode.begins_with("conquest"):
			result["excluded"] = "Commanders replace printed bases"
			return result
		var battle: Match = audit.new_match("SEC_015", id)
		var base: CardInst = battle.players[0].base
		var hp: int = battle.rules.base_hp_override if battle.rules.base_hp_override > 0 else printed.get("hp", 0)
		return _outcome(result, base.max_hp() == hp and Array(base.aspects()) == printed.get("aspects", []))
	var m: Match = audit.new_match()
	var card: CardInst = audit.give_card(m, id)
	if kind == "unit" and m.arena_for(card) not in m.rules.arenas:
		result["excluded"] = "Unit arena unavailable"
		return result
	_fund(m)
	var ps: PlayerState = m.players[0]
	var ready := ps.ready_resources()
	var cost := _printed_cost(m, printed)
	var host := _target(m, 0, m.rules.arenas[0]) if kind == "upgrade" else null
	var played := m.do_action({"a": "play", "uid": card.uid})
	if kind == "upgrade":
		played = played and m.submit_choice([host.uid]) and card.attached_to == host
		played = played and host.power() == int(printed["power"]) and host.max_hp() == 20 + int(printed["hp"])
	else:
		played = played and card.zone == m.arena_for(card) and card.exhausted
		played = played and card.power() == int(printed["power"]) and card.max_hp() == int(printed["hp"])
	return _outcome(result, played and ready - ps.ready_resources() == cost and m.pending.is_empty())


func _verify_keyword(audit, id: String, keyword: RegExMatch, result: Dictionary) -> Dictionary:
	var m: Match = audit.new_match()
	var card: CardInst = audit.give_card(m, id)
	var arena := m.arena_for(card)
	if arena not in m.rules.arenas:
		result["excluded"] = "Unit arena unavailable"
		return result
	var key := keyword.get_string(1)
	var amount := maxi(1, int(keyword.get_string(2)))
	_fund(m)
	var enemy := _target(m, 1, arena)
	var base: CardInst = m.players[1].base
	var own_base: CardInst = m.players[0].base
	if key == "shielded":
		return _outcome(result, m.do_action({"a": "play", "uid": card.uid}) and card.shield_count() == 1)
	if key == "ambush":
		var played := m.do_action({"a": "play", "uid": card.uid})
		var offered: Array = m.pending.get("options", [])
		var commander_target := base.is_commander() and base.zone == card.zone
		return _outcome(result, played and m.pending.get("min") == 0 and enemy.uid in offered
			and (base.uid in offered) == commander_target
			and m.submit_choice([enemy.uid]) and card.uid in m.attacked_with[0] and enemy.damage == card.printed_power())
	m._put_in_play(card, arena, false)
	if card.kw(key) != amount:
		return _outcome(result, false)
	var correct := false
	match key:
		"sentinel":
			correct = m.attack_targets(enemy) == [card.uid]
		"hidden":
			correct = card.uid not in m.attack_targets(enemy)
			m.phase_serial += 1
			correct = correct and card.uid in m.attack_targets(enemy)
		"grit":
			card.damage = 1
			correct = card.power() == card.printed_power() + 1
		"raid", "restore":
			own_base.damage = 10
			correct = m.do_action({"a": "attack", "uid": card.uid, "target": base.uid}) \
				and base.damage == card.printed_power() + (amount if key == "raid" else 0) \
				and own_base.damage == 10 - (amount if key == "restore" else 0)
		"saboteur":
			var sentry := _target(m, 1, arena)
			sentry.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
			m.attach_token(enemy, "shield")
			correct = enemy.uid in m.attack_targets(card) \
				and m.do_action({"a": "attack", "uid": card.uid, "target": enemy.uid}) \
				and enemy.shield_count() == 0 and enemy.damage == card.printed_power()
		"overwhelm":
			enemy.data = enemy.data.merged({"hp": 1}, true)
			card.mods.append({"p": 2, "dur": "phase"})
			correct = m.do_action({"a": "attack", "uid": card.uid, "target": enemy.uid}) \
				and not enemy.in_play() and base.damage == card.printed_power() + 1
	return _outcome(result, correct and m.pending.is_empty())


func _verify_tokens(m: Match, rule: RegExMatch, starting_credits: int, decline: bool, result: Dictionary) -> bool:
	var name := rule.get_string(2)
	var amount := 0 if decline else (1 if rule.get_string(1) in ["a", "an"] else int(rule.get_string(1)))
	if name == "credit":
		return m.players[0].credits == starting_credits + amount and m.players[1].credits == 0
	var arena := m.arena_for(null, "space" if name in ["tie fighter", "x-wing"] else "ground")
	var units: Array = m.players[0].units.filter(func(unit): return unit.is_token)
	if not arena in m.rules.arenas:
		result["excluded"] = "Produced token's arena unavailable"
		return units.is_empty()
	var exhausted := rule.get_string(3).is_empty()
	return units.size() == amount and units.all(func(unit):
		return unit.name().to_lower() == name and unit.zone == arena and unit.exhausted == exhausted)


func _outcome(result: Dictionary, correct: bool) -> Dictionary:
	if correct:
		result["steps"].append("printed rule verified")
	else:
		result["issues"].append("printed rule produced a different outcome")
	return result


func _verify_arena_damage(audit, id: String, rule: RegExMatch, result: Dictionary) -> Dictionary:
	var arena := rule.get_string(3)
	var other := "ground" if arena == "space" else "space"
	var amount := int(rule.get_string(2))
	var m: Match = audit.new_match()
	var source: CardInst = audit.give_card(m, id)
	if m.arena_for(source) not in m.rules.arenas or (not m.rules.single_lane and arena not in m.rules.arenas):
		result["excluded"] = "Source or required target arena unavailable"
		return result
	_fund(m)
	var expected := _target(m, 1, arena)
	var invalid: CardInst = null
	if m.rules.single_lane or other in m.rules.arenas:
		invalid = _target(m, 1, other)
	if not m.do_action({"a": "play", "uid": source.uid}):
		return _outcome(result, false)
	var choices: Array = m.pending.get("options", [])
	return _outcome(result, expected.uid in choices and (not invalid or invalid.uid not in choices)
		and m.submit_choice([expected.uid]) and expected.damage == amount and (not invalid or invalid.damage == 0))


func _verify_plot_only_event(audit, result: Dictionary) -> Dictionary:
	var rules: RuleSet = audit.rules_for_mode()
	var leader := "HMW_004" if rules.arenas == ["space"] else "SEC_015"
	var m: Match = audit.new_match(leader)
	_fund(m)
	var event: CardInst = audit.give_card(m, "SEC_053")
	if m.legal_actions(0).any(func(action): return action["a"] == "play" and action["uid"] == event.uid):
		return _outcome(result, false)
	if m.players[0].leader.is_commander():
		result["excluded"] = "Conquest starts with the commander deployed, before this staged resource exists"
		return result
	m.move_to_resources(0, event)
	var replace: CardInst = m.players[0].deck[0]
	var cost := _printed_cost(m, event.data)
	var ready: int = m.players[0].ready_resources() - cost
	var target := _target(m, 1, rules.arenas[0])
	var another := _target(m, 1, rules.arenas[0])
	var decoy := _target(m, 1, rules.arenas[0])
	target.data = target.data.merged({"power": ready, "hp": ready}, true)
	another.data = another.data.merged({"power": ready, "hp": ready}, true)
	decoy.data = decoy.data.merged({"power": ready, "hp": ready + 1}, true)
	var deployed: bool = m.do_action({"a": "deploy"}) and event.uid in m.pending.get("options", [])
	if not deployed:
		result["issues"].append("leader deployment did not offer the Plot card")
		return result
	var played: bool = m.submit_choice([event.uid]) and m.players[0].ready_resources() == ready
	if not played:
		result["issues"].append("Plot did not pay the printed resource cost (%d expected ready, %d actual)" %
			[ready, m.players[0].ready_resources()])
		return result
	if m.pending.get("options") != [target.uid, another.uid]:
		result["issues"].append("Plot did not offer exactly the units with matching power and remaining HP")
		return result
	var selected := m.submit_choice([target.uid])
	return _outcome(result, selected and target.zone == "discard" and decoy.in_play() and another.in_play()
		and event.zone == "discard" and replace.zone == "resource" and replace.exhausted)


func _printed_cost(m: Match, printed: Dictionary) -> int:
	var cost := int(printed.get("cost", 0))
	if m.rules.aspect_penalties:
		var available: Array = m.players[0].aspect_pool()
		for aspect in printed.get("aspects", []):
			var index := available.find(aspect)
			if index >= 0:
				available.remove_at(index)
			else:
				cost += 2
	return cost


func _fund(m: Match) -> void:
	while m.players[0].resources.size() < 16:
		m.move_to_resources(0, m.players[0].deck[0])


func _target(m: Match, owner: int, arena: String) -> CardInst:
	var target := m._new_inst("SOR_095", owner)
	target.data = target.data.merged({"hp": 20, "power": 0, "arena": arena}, true)
	m._put_in_play(target, arena, false)
	return target
