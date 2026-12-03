extends RefCounted

const PrintedEffects = preload("res://tests/printed_effect_rules.gd")
const PrintedPassives = preload("res://tests/printed_passive_rules.gd")
const AttachmentCases = preload("res://tests/catalog_attachment_rules.gd")
const AttackCases = preload("res://tests/printed_attack_rules.gd")
const SearchCases = preload("res://tests/printed_search_rules.gd")
const LeaderCases = preload("res://tests/catalog_leader_rules.gd")
const PilotCases = preload("res://tests/printed_pilot_rules.gd")
const IndirectCases = preload("res://tests/printed_indirect_rules.gd")
const AuraCases = preload("res://tests/printed_aura_rules.gd")
const EconomyCases = preload("res://tests/printed_economy_rules.gd")
const PrintedUpgrades = preload("res://tests/printed_upgrade_rules.gd")
const BoardCases = preload("res://tests/printed_board_rules.gd")
const LeaderFaces = preload("res://tests/printed_leader_faces.gd")
const SequenceCases = preload("res://tests/printed_sequence_rules.gd")
const BountyCases = preload("res://tests/printed_bounty_rules.gd")
const HandPlayCases = preload("res://tests/printed_hand_play_rules.gd")
const ConditionCases = preload("res://tests/printed_condition_rules.gd")
const ChoiceCases = preload("res://tests/printed_choice_rules.gd")
const CombatCases = preload("res://tests/printed_combat_rules.gd")
const CountCases = preload("res://tests/printed_count_rules.gd")
const DeckTopCases = preload("res://tests/printed_deck_top_rules.gd")
const ControlCases = preload("res://tests/printed_control_rules.gd")
const RegroupCases = preload("res://tests/printed_regroup_rules.gd")
const GrantedAttackCases = preload("res://tests/printed_granted_attack_rules.gd")
const EntryCases = preload("res://tests/printed_entry_rules.gd")
const ReactionCases = preload("res://tests/printed_reaction_rules.gd")
const EventSequences = preload("res://tests/printed_event_sequences.gd")
const AttachmentTriggers = preload("res://tests/printed_attachment_triggers.gd")
const DiscardRules = preload("res://tests/printed_discard_rules.gd")
const AttackEndCases = preload("res://tests/printed_attack_end_rules.gd")
const AttackChoices = preload("res://tests/printed_attack_choices.gd")
const ZoneEvents = preload("res://tests/printed_zone_events.gd")
const PlotUnits = preload("res://tests/printed_plot_units.gd")
const ForceAndDisclosure = preload("res://tests/printed_force_and_disclosure.gd")
const UnitZones = preload("res://tests/printed_unit_zones.gd")
const UnitDiscard = preload("res://tests/printed_unit_discard.gd")
const LeaderActions = preload("res://tests/printed_leader_actions.gd")
const PilotLeaders = preload("res://tests/printed_pilot_leaders.gd")
const LeaderCosts = preload("res://tests/printed_leader_costs.gd")

static func run(suite) -> void:
	PrintedEffects.run(suite, _verify_keywords, _verify_exploit, _verify_plot, _verify_smuggle)
	PrintedPassives.run(suite)
	AttachmentCases.run(suite)
	AttackCases.run(suite)
	SearchCases.run(suite, _verify_keywords)
	LeaderCases.run(suite)
	PilotCases.run(suite, _verify_keywords)
	IndirectCases.run(suite)
	AuraCases.run(suite, _verify_keywords)
	EconomyCases.run(suite, _verify_keywords)
	PrintedUpgrades.run(suite)
	BoardCases.run(suite, _verify_keywords)
	LeaderFaces.run(suite)
	SequenceCases.run(suite)
	BountyCases.run(suite, _verify_keywords)
	HandPlayCases.run(suite, _verify_keywords)
	ConditionCases.run(suite, _verify_keywords, _verify_smuggle)
	ChoiceCases.run(suite)
	CombatCases.run(suite, _verify_keywords)
	CountCases.run(suite, _verify_keywords)
	DeckTopCases.run(suite)
	ControlCases.run(suite, _verify_keywords)
	RegroupCases.run(suite, _verify_keywords)
	GrantedAttackCases.run(suite, _verify_keywords)
	EntryCases.run(suite, _verify_keywords)
	ReactionCases.run(suite, _verify_keywords)
	EventSequences.run(suite, _verify_keywords)
	AttachmentTriggers.run(suite, _verify_keywords)
	DiscardRules.run(suite)
	AttackEndCases.run(suite, _verify_keywords)
	AttackChoices.run(suite, _verify_keywords)
	ZoneEvents.run(suite)
	PlotUnits.run(suite)
	ForceAndDisclosure.run(suite, _verify_keywords)
	UnitZones.run(suite, _verify_keywords)
	UnitDiscard.run(suite, _verify_keywords)
	LeaderActions.run(suite)
	PilotLeaders.run(suite)
	LeaderCosts.run(suite)
	var keyword_line := RegEx.create_from_string("^(sentinel|raid|restore|hidden|grit|saboteur|overwhelm|shielded|ambush)(?: (\\d+))?$")
	var reminders := RegEx.create_from_string("\\([^)]*\\)")
	var exploit_line := RegEx.create_from_string("^exploit ([1-9][0-9]*)$")
	var smuggle_line := RegEx.create_from_string("^smuggle \\[c=([0-9]+) ([a-z ]+)\\]$")
	for id in suite.lib.cards:
		var definition: Dictionary = suite.lib.cards[id]
		var case_ids: Array[String] = [String(id)]
		var rules_text: String = definition.get("text", "").strip_edges()
		var kind: String = definition.get("type", "")
		if rules_text == "When Played: Look at an opponent's hand.":
			suite.run_card_case(func(): _verify_hand_inspection(suite, id), case_ids)
			continue
		if kind == "token_upgrade" and definition.get("name") == "Shield":
			suite.run_card_case(func(): _verify_shield_token(suite, id), case_ids)
			continue
		if kind == "token_unit" and id == "SEC_T01":
			suite.run_card_case(func(): _verify_keywords(suite, id, {"raid": 2}), case_ids)
			continue
		if kind == "force_token" and id == "LOF_T03":
			suite.run_card_case(func(): _verify_force_token(suite, id), case_ids)
			continue
		if (rules_text.is_empty() or (id == "KYB_003" and rules_text == "The Death Star's only weakness.")) \
				and definition.get("abilities", []).is_empty():
			if kind in ["unit", "base", "upgrade", "token_unit", "token_upgrade"]:
				suite.run_card_case(func(): _verify_plain_card(suite, id, definition), case_ids)
			continue
		if not definition.get("abilities", []).is_empty() or definition.has("pilot"):
			continue
		var printed_keywords := {}
		var reminder_free := reminders.sub(rules_text.to_lower(), "", true).strip_edges().trim_suffix(".")
		if kind in ["unit", "upgrade"] and reminder_free == "plot":
			suite.run_card_case(func(): _verify_plot(suite, id, kind), case_ids)
			continue
		if kind != "unit":
			continue
		if reminder_free == "support":
			suite.run_card_case(func(): _verify_support(suite, id), case_ids)
			continue
		var exploit := 0
		var plot := false
		var smuggle_cost := -1
		var smuggle_aspects := PackedStringArray()
		var rules_parsed := true
		for line in reminder_free.replace(", ", "\n").split("\n", false):
			var clause := line.strip_edges().trim_suffix(".")
			if clause == "plot":
				plot = true
				continue
			var smuggle := smuggle_line.search(clause)
			if smuggle:
				smuggle_cost = int(smuggle.get_string(1))
				smuggle_aspects = smuggle.get_string(2).split(" ")
				continue
			var found := keyword_line.search(clause)
			if not found:
				var exploit_match := exploit_line.search(line.strip_edges())
				if exploit_match:
					exploit = int(exploit_match.get_string(1))
					continue
				rules_parsed = false
				break
			var value := found.get_string(2)
			printed_keywords[found.get_string(1)] = 1 if value.is_empty() else int(value)
		if rules_parsed and (not printed_keywords.is_empty() or exploit > 0 or plot or smuggle_cost >= 0):
			var test := func():
				_verify_keywords(suite, id, printed_keywords)
				if plot:
					_verify_plot(suite, id, kind)
				if smuggle_cost >= 0:
					_verify_smuggle(suite, id, smuggle_cost, smuggle_aspects)
				if exploit > 0:
					_verify_exploit(suite, id, exploit)
			suite.run_card_case(test, case_ids)


static func _verify_hand_inspection(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var card: CardInst = suite.put_in_hand(m, id)
	var opposing_hand: Array = m.players[1].hand.duplicate()
	var expected := opposing_hand.map(func(held): return held.uid)
	suite.check(m.do_action({"a": "play", "uid": card.uid}) and m.pending.get("player") == 0
		and m.pending.get("reveal") == expected and m.pending.get("max") == 0,
		"%s shows the full opposing hand to its controller" % id)
	suite.check(m.submit_choice([]) and m.pending.is_empty() and m.players[1].hand == opposing_hand,
		"%s lets its controller inspect the cards without moving them" % id)


static func _verify_smuggle(suite, id: String, printed_cost: int, printed_aspects: PackedStringArray) -> void:
	var m: Match = suite.funded_match()
	var card := m._new_inst(id, 0)
	m.move_to_resources(0, card)
	var top: CardInst = m.players[0].deck[0]
	var size: int = m.players[0].resources.size()
	var ready: int = m.players[0].ready_resources()
	m.rules.aspect_penalties = true
	var available: Array = m.players[0].aspect_pool()
	var surcharge := 0
	for aspect in printed_aspects:
		var matched := available.find(aspect)
		if matched < 0:
			surcharge += 2
		else:
			available.remove_at(matched)
	var kind := card.card_type()
	suite.check(m.do_action({"a": "smuggle", "uid": card.uid}), "%s is playable from resources using Smuggle" % id)
	_finish_choices(m, false)
	suite.check((card.in_play() and card.exhausted) if kind == "unit" else card.zone == "discard",
		"%s leaves resources through the normal printed card route" % id)
	suite.check(top.zone == "resource" and top.exhausted and m.players[0].resources.size() == size
		and m.players[0].ready_resources() == ready - printed_cost - surcharge, "%s pays its printed Smuggle price and replaces itself" % id)


static func _verify_plot(suite, id: String, kind: String) -> void:
	var m: Match = suite.funded_match()
	var card := m._new_inst(id, 0)
	var host: CardInst = suite.add_unit(m, 0, "SOR_095")
	m.move_to_resources(0, card)
	var top: CardInst = m.players[0].deck[0]
	var resources: int = m.players[0].resources.size()
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "deploy"}) and m.pending.get("options", []) == [card.uid],
		"%s offers Plot when its controller deploys a leader" % id)
	suite.check(m.submit_choice([card.uid]), "%s accepts the Plot option" % id)
	if kind == "upgrade":
		suite.check(m.submit_choice([host.uid]) and card.attached_to == host, "%s attaches its Plot upgrade" % id)
	else:
		suite.check(card.in_play() and card.exhausted, "%s enters play exhausted" % id)
	_finish_choices(m, false)
	suite.check(top.zone == "resource" and top.exhausted and m.players[0].resources.size() == resources
		and m.players[0].ready_resources() == ready - card.cost(), "%s pays its Plot cost and replaces itself with the top deck card" % id)


static func _verify_support(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var card: CardInst = suite.put_in_hand(m, id)
	var ally: CardInst = suite.add_unit(m, 0, "SOR_095")
	var exhausted: CardInst = suite.add_unit(m, 0, "SOR_095")
	exhausted.exhausted = true
	var arena := ally.arena()
	var enemy: CardInst = suite.add_unit(m, 1, "SOR_095" if arena == "ground" else "SOR_231")
	var power := ally.power()
	suite.check(m.do_action({"a": "play", "uid": card.uid}) and m.pending.get("options", []) == [ally.uid],
		"%s offers only another ready friendly unit for Support" % id)
	suite.check(m.submit_choice([ally.uid]) and enemy.uid in m.pending.get("options", [])
		and m.submit_choice([m.players[1].base.uid]), "%s lets that unit attack" % id)
	suite.check(m.players[1].base.damage == power and ally.power() == power and ally.exhausted and card.exhausted,
		"%s triggers the ally's ordinary attack when there are no other abilities to share" % id)


static func _verify_exploit(suite, id: String, limit: int) -> void:
	var m: Match = suite.funded_match()
	var card: CardInst = suite.put_in_hand(m, id)
	var sacrifices := []
	var spared: CardInst = suite.add_unit(m, 0, "SOR_095")
	var enemy: CardInst = suite.add_unit(m, 1, "SOR_095")
	for i in limit:
		sacrifices.append(suite.add_unit(m, 0, "SOR_095"))
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "play", "uid": card.uid}) and m.pending.get("max") == limit
		and m.pending.get("min") == 0 and enemy.uid not in m.pending.get("options", []),
		"%s offers up to its printed number of friendly sacrifices" % id)
	suite.check(m.submit_choice(sacrifices.map(func(card_instance): return card_instance.uid)), "%s can pay through Exploit" % id)
	_finish_choices(m, false)
	suite.check(sacrifices.all(func(unit): return unit.zone == "discard") and spared.in_play() and enemy.in_play(),
		"%s defeats exactly the chosen units" % id)
	suite.check(card.in_play() and m.players[0].ready_resources() == ready - maxi(0, card.cost() - 2 * limit),
		"%s saves two resources for each chosen unit" % id)


static func _verify_shield_token(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var host: CardInst = suite.add_unit(m, 0, "SOR_095")
	var enemy: CardInst = suite.add_unit(m, 1, "SOR_095")
	var token := m._new_inst(id, 0)
	m.attach_upgrade(token, host)
	m.active = 1
	suite.check(host.shield_count() == 1 and m.do_action({"a": "attack", "uid": enemy.uid, "target": host.uid}),
		"%s can protect its host in combat" % id)
	suite.check(host.damage == 0 and token.zone == "removed" and host.shield_count() == 0,
		"%s prevents the damage and is defeated" % id)


static func _verify_force_token(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, "LOF_123")
	suite.check(suite.lib.token_id("force") == id and m.do_action({"a": "play", "uid": source.uid}),
		"%s is the catalog token created by the Force effect" % id)
	_finish_choices(m, false)
	suite.check(m.players[0].force_token and not m.players[1].force_token, "%s belongs to the player who created it" % id)
	m.active = 0
	var spender: CardInst = suite.put_in_hand(m, "LOF_075")
	var target: CardInst = suite.add_unit(m, 0, "HMW_128")
	target.damage = 1
	suite.check(m.do_action({"a": "play", "uid": spender.uid}), "%s can be used for a printed Force effect" % id)
	_finish_choices(m)
	suite.check(not m.players[0].force_token, "%s is removed when the Force is used" % id)


static func _verify_plain_card(suite, id: String, definition: Dictionary) -> void:
	var m: Match = suite.funded_match()
	var kind: String = definition["type"]
	var printed_hp := int(definition.get("hp", 0))
	var printed_power := int(definition.get("power", 0))
	if kind == "base":
		var base := m._new_inst(id, 1)
		base.zone = "base"
		m.players[1].base = base
		var attacker: CardInst = suite.add_unit(m, 0, "SOR_095")
		m.begin_attack(attacker, base)
		m.pump()
		suite.check(base.remaining_hp() == printed_hp - attacker.printed_power()
			and definition.get("aspects", []).all(func(aspect): return aspect in m.players[1].aspect_pool()),
			"%s uses its printed base HP and aspect in battle" % id)
		return
	if kind.begins_with("token_"):
		var token := m._new_inst(id, 0)
		token.is_token = true
		if kind == "token_unit":
			m._put_in_play(token, token.arena(), true)
			suite.check(token.power() == printed_power and token.max_hp() == printed_hp,
				"%s uses its printed token stats" % id)
		else:
			var host: CardInst = suite.add_unit(m, 0, "SOR_095")
			var power_before := host.power()
			var hp_before := host.max_hp()
			m.attach_upgrade(token, host)
			suite.check(host.power() == power_before + printed_power and host.max_hp() == hp_before + printed_hp,
				"%s applies its printed upgrade statistics" % id)
		m.defeat(token)
		m.pump()
		suite.check(token.zone == "removed", "%s leaves play when its token is defeated" % id)
		return
	var card: CardInst = suite.put_in_hand(m, id)
	var resources: int = m.players[0].ready_resources()
	var host: CardInst = suite.add_unit(m, 0, "SOR_095") if kind == "upgrade" else null
	suite.check(m.do_action({"a": "play", "uid": card.uid}), "%s can be played from the hand" % id)
	if kind == "upgrade":
		if not m.pending.is_empty():
			m.submit_choice([host.uid])
		suite.check(card.attached_to == host and host.power() == host.printed_power() + printed_power
			and host.max_hp() == host.printed_hp() + printed_hp, "%s attaches and adds its printed stats" % id)
		m.defeat(card)
		m.pump()
		suite.check(host.power() == host.printed_power() and host.max_hp() == host.printed_hp(),
			"%s removes its bonuses when defeated" % id)
	else:
		suite.check(card.in_play() and card.exhausted and card.power() == printed_power
			and card.max_hp() == printed_hp and card.zone == definition["arena"], "%s enters exhausted in its printed arena" % id)
	suite.check(m.players[0].ready_resources() == resources - int(definition["cost"]), "%s pays its printed resource cost" % id)


static func _verify_keywords(suite, id: String, printed: Dictionary) -> void:
	for keyword in printed:
		var m: Match = suite.funded_match()
		var value: int = printed[keyword]
		var card: CardInst
		if keyword in ["shielded", "ambush"]:
			card = suite.put_in_hand(m, id)
			if keyword == "ambush":
				var arena := card.arena()
				var defender: CardInst = suite.add_unit(m, 1, "SOR_095" if arena == "ground" else "SOR_231")
				defender.data = defender.data.merged({"hp": 20, "power": 0}, true)
			suite.check(m.do_action({"a": "play", "uid": card.uid}), "%s can play its entry keyword" % id)
			if keyword == "ambush":
				PrintedEffects._resolve_keyword_first(suite, m, card, "Ambush")
			_finish_choices(m, keyword == "ambush")
			if keyword == "shielded":
				suite.check(card.shield_count() == 1, "%s receives a Shield when played" % id)
			else:
				suite.check(card.uid in m.attacked_with[0], "%s can ambush an enemy unit when played" % id)
			continue
		card = suite.add_unit(m, 0, id)
		var opposite: CardInst = suite.add_unit(m, 1, "SOR_095" if card.arena() == "ground" else "SOR_231")
		suite.check(card.kw(keyword) == value, "%s has its printed %s value" % [id, keyword])
		match keyword:
			"sentinel":
				if printed.has("hidden"):
					m.phase_serial += 1
				suite.check(m.attack_targets(opposite) == [card.uid], "%s blocks attacks on its friendly base" % id)
			"hidden":
				suite.check(card.uid not in m.attack_targets(opposite), "%s cannot be targeted during its entry phase" % id)
				m.phase_serial += 1
				suite.check(card.uid in m.attack_targets(opposite), "%s can be targeted after its entry phase" % id)
			"grit":
				card.damage = 1
				suite.check(card.power() == card.printed_power() + 1, "%s adds damage to its power through Grit" % id)
			"raid", "restore":
				m.players[0].base.damage = 10
				var expected_damage := card.printed_power() + int(printed.get("raid", 0))
				m.begin_attack(card, m.players[1].base)
				m.pump()
				if int(printed.get("restore", 0)) > 0 and m.pending.get("effect", {}).get("op") == "_ordered_triggers":
					PrintedEffects._resolve_keyword_first(suite, m, card, "Restore %d" % int(printed["restore"]))
				_finish_choices(m, false)
				suite.check(m.players[1].base.damage == expected_damage and m.players[0].base.damage == 10 - int(printed.get("restore", 0)),
					"%s applies its printed raid and restore during an attack" % id)
			"saboteur", "overwhelm":
				var sentry: CardInst = suite.add_unit(m, 1, "SOR_095" if card.arena() == "ground" else "SOR_231")
				if keyword == "saboteur":
					sentry.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
					m.attach_token(opposite, "shield")
					suite.check(opposite.uid in m.attack_targets(card), "%s can attack through Sentinel" % id)
				else:
					opposite.data = opposite.data.merged({"hp": 1}, true)
					card.mods.append({"p": 3, "dur": "phase"})
				var excess := maxi(0, card.power(true) - opposite.remaining_hp())
				m.begin_attack(card, opposite)
				m.pump()
				_finish_choices(m)
				if keyword == "saboteur":
					suite.check(opposite.shield_count() == 0, "%s removes the defender's Shield before damage" % id)
				else:
					suite.check(m.players[1].base.damage == excess, "%s applies combat excess to the enemy base" % id)


static func _finish_choices(match_state: Match, accept := true) -> void:
	for i in 12:
		if match_state.pending.is_empty():
			return
		if not accept and match_state.pending.get("kind") == "yesno":
			match_state.submit_choice([0])
		elif not accept and match_state.pending.get("min", 1) == 0:
			match_state.submit_choice([])
		else:
			AiBot.choose(match_state)
