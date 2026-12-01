class_name Effects
extends RefCounted
## Interpreter for the effect DSL produced by tools/import_cards.py.
##
## An effect is a Dictionary: {"op": "damage", "n": 3, "t": <selector>, "optional": bool,
## "if": <condition>, "if_did": bool}. Ops prefixed "_" are engine-internal steps
## (setup, regroup, combat...). exec() returns DONE or SUSPEND; on SUSPEND,
## Match.pending describes the choice and the same effect re-runs once
## Match.submit_choice() stores the answer in ctx["_choice"].

const DONE := 0
const SUSPEND := 1
const DamageReplacements = preload("res://engine/damage_replacements.gd")
const HOSTILE_OPS := ["damage", "damage_from_it", "defeat", "exhaust", "bounce", "lose_kw", "opponent_defeat", "take_control"]


static func exec(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var result := _exec(m, e, ctx)
	if result == DONE:
		ctx.erase("_optional_accepted")
		if e.has("save_success"):
			ctx[e["save_success"]] = ctx.get("did", false)
	return result


static func _exec(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var op: String = e.get("op", "")
	if op == "damage" and ctx.has("_damage_batch"):
		return _resolve_damage_batch(m, e, ctx)
	if op == "defeat" and ctx.has("_defeat_work"):
		return _resolve_defeat_effect(m, e, ctx, [])
	if e.get("if_did", false) and not ctx.get("did", false):
		return DONE
	if e.get("if_not_did", false) and ctx.get("did", false):
		return DONE
	if e.has("if") and not ctx.has("_choice") and not condition(m, e["if"], ctx):
		if e["if"].get("was_ready_when_defeated", false) and not ctx.get("lki_ready", false):
			var upgrade := m.card(ctx.get("grant_source", 0))
			if upgrade:
				m._log("%s did not trigger because %s was exhausted." % [upgrade.name(), ctx["name"]])
		ctx["did"] = false
		return DONE
	if e.get("unit_defender", false):
		var defender := m.card(m.attack.get("t", 0))
		if not defender or not defender.in_play():
			ctx["did"] = false
			return DONE
	if op.begins_with("_"):
		return _system(m, e, ctx)
	if op == "choose_one":
		return _choose_one(m, e, ctx)
	if op == "sequence_if_paid":
		m.push_frame(e["effects"], ctx.duplicate())
		return DONE
	if op == "repeat_power_damage":
		var hits: Array = []
		for index in floori(float(ctx.get("resources_paid_now", 0)) / 3.0):
			hits.append({"op": "damage", "count_from": "source_power",
				"t": {"s": "choose", "kind": "unit", "side": "enemy"}, "resolve_defeat": true})
		m.push_frame(hits, ctx.duplicate())
		return DONE
	if op == "hand_to_deck_end":
		return _hand_to_deck_end(m, ctx)
	if op == "player_may":
		if ctx.has("_choice"):
			ctx["did"] = ctx["_choice"][0] == 1
			ctx.erase("_choice")
			return DONE
		_ask(m, ctx, "yesno", e["label"], [1, 0], 1, 1, e, _effect_player(m, e["who"], ctx))
		return SUSPEND
	if op == "opponent_may_pay":
		var opponent := m.opp(ctx["ctl"])
		var cost := int(e["n"])
		if m.players[opponent].available() < m.payment_cost(opponent, cost):
			ctx["did"] = false
			return DONE
		if ctx.has("_choice"):
			ctx["did"] = ctx["_choice"][0] == 1
			ctx.erase("_choice")
			if ctx["did"]:
				m.pay(opponent, cost)
			return DONE
		_ask(m, ctx, "yesno", "Pay %d resources?" % cost, [1, 0], 1, 1, e, opponent)
		return SUSPEND
	if op == "choose_damage_amount":
		if ctx.has("_choice"):
			ctx["chosen_damage"] = ctx["_choice"][0]
			ctx.erase("_choice")
			return DONE
		var amounts := range(int(e["n"]), -1, -1)
		_ask(m, ctx, "option", "Choose the damage amount", amounts, 1, 1, e)
		m.pending["labels"] = amounts.map(func(amount): return "Deal %d damage" % amount)
		return SUSPEND
	if op == "reveal_own_hand_card":
		return _reveal_own_hand_card(m, e, ctx)
	if op == "transfer_upgrade":
		return _transfer_upgrade(m, e, ctx)
	if op == "arrange_top_cards":
		return _arrange_top_cards(m, e, ctx)
	if op == "show_hand_to_other":
		var showing := _effect_player(m, e.get("who", "self"), ctx)
		if ctx.has("_choice"):
			ctx.erase("_choice")
			m.player_trigger(showing, "hand_revealed_or_discarded")
			return DONE
		var cards: Array = m.players[showing].hand.map(func(card): return card.uid)
		_ask(m, ctx, "search", "Inspect the revealed hand", [], 0, 0, e, m.opp(showing))
		m.pending["reveal"] = cards
		return SUSPEND
	if op == "each_discards_from_right":
		var discard := {"op": "discard", "who": "opponent", "chooser": "self", "look_at_hand": true}
		for player in [m.opp(m.initiative), m.initiative]:
			m.push_frame([discard], ctx.merged({"ctl": player}, true))
		return DONE
	if op == "split_return_units":
		var options: Array = ctx.get("selected_group", [])
		if not ctx.has("_choice"):
			_ask(m, ctx, "target", "Choose the unit to return to hand", options, 1, 1, e, m.opp(ctx["ctl"]))
			return SUSPEND
		var returned: int = ctx["_choice"][0]
		ctx.erase("_choice")
		for uid in options:
			var unit := m.card(uid)
			if uid == returned:
				m.return_to_hand(unit)
			else:
				m.put_unit_on_bottom(unit)
		return DONE
	if op == "choose_cost":
		if ctx.has("_choice"):
			ctx["chosen_cost"] = ctx["_choice"][0]
			ctx.erase("_choice")
			return DONE
		var greatest := 0
		for printed in m.lib.cards.values():
			greatest = maxi(greatest, int(printed.get("cost", 0)))
		var numbers := range(greatest + 2)
		_ask(m, ctx, "option", "Choose a number", numbers, 1, 1, e)
		m.pending["labels"] = numbers.map(func(number): return str(number) if number <= greatest else "Higher than %d" % greatest)
		return SUSPEND
	if op == "inspect_enemy_resources":
		return _inspect_enemy_resources(m, e, ctx)
	if op == "offer_revealed_play":
		return _offer_revealed_play(m, e, ctx)
	if op == "choose_friendly_abilities":
		return _choose_friendly_abilities(m, e, ctx)
	if op == "assign_unit_damage":
		return _assign_unit_damage(m, ctx)
	if op == "damage_from_exploited_units":
		var hits: Array = []
		for power in ctx.get("exploited_powers", []):
			if power > 0:
				hits.append({"op": "damage", "n": power, "t": {"s": "choose", "kind": "unit", "side": "enemy", "opt": true},
					"resolve_defeat": true})
		m.push_frame(hits, ctx.duplicate())
		return DONE
	if op == "recover_defeated_attachment":
		var former: Array = ctx.get("lki_upgrades", []).filter(func(uid):
			var upgrade := m.card(uid)
			return upgrade != null and upgrade.zone == "discard")
		if ctx.has("_choice"):
			var picked: Array = ctx["_choice"]
			ctx.erase("_choice")
			if not picked.is_empty():
				m.return_to_hand(m.card(picked[0]))
		elif not former.is_empty():
			_ask(m, ctx, "search", "Return an upgrade to its owner's hand?", former, 0, 1, e)
			return SUSPEND
		return DONE
	if op == "reveal_and_play_resources":
		if ctx.has("_choice"):
			var plays: Array = []
			for uid in ctx["_choice"]:
				var resource := m.card(uid)
				m.events.append({"t": "reveal_top", "uid": uid, "p": ctx["ctl"]})
				if resource.card_type() == "unit":
					plays.append({"op": "_play_revealed_resource", "uid": uid})
			ctx.erase("_choice")
			m.push_frame(plays, ctx.duplicate())
			return DONE
		var resources: Array = m.players[ctx["ctl"]].resources.map(func(resource): return resource.uid)
		if resources.is_empty():
			return DONE
		_ask(m, ctx, "resource", "Reveal resources and play their units for free", resources, 0, resources.size(), e)
		return SUSPEND
	if op == "return_unit_and_upgrades":
		var unit := m.card(ctx.get("it", 0))
		if not unit or not unit.in_play():
			return DONE
		var upgrades := unit.upgrades.filter(func(upgrade): return not upgrade.is_leader())
		if not upgrades.is_empty() and not ctx.has("_choice"):
			_ask(m, ctx, "target", "Return any non-leader upgrades with the unit", upgrades.map(func(upgrade): return upgrade.uid),
				0, upgrades.size(), e)
			return SUSPEND
		for uid in ctx.get("_choice", []):
			m.return_to_hand(m.card(uid))
		ctx.erase("_choice")
		if e.get("grant_free_copy", false):
			m.players[ctx["ctl"]].free_copies[unit.title()] = m.phase_serial
		m.return_to_hand(unit)
		return DONE
	if op == "take_enemy_resource":
		return _take_enemy_resource(m, e, ctx)
	if op == "return_linked_control":
		var target := m.card(e["uid"])
		if target and target.entry_serial == int(e["entry"]) and (target.zone == "resource" if e["zone"] == "resource" else target.in_play()):
			if target.zone == "resource":
				m.change_resource_controller(target, target.owner)
			else:
				m.take_control(target, target.owner)
		return DONE
	if op == "disclose":
		return _disclose(m, e, ctx)
	if op == "choose_resources":
		return _choose_resources(m, e, ctx)
	if op == "choose_host_upgrades":
		return _choose_host_upgrades(m, e, ctx)
	if op == "choose_captive":
		return _choose_captive(m, e, ctx)
	if op == "choose_ready_resources":
		var who := _effect_player(m, e.get("who", "self"), ctx)
		var resources: Array = m.players[who].resources
		if ctx.has("_choice"):
			for uid in ctx["_choice"]:
				m.exhaust(m.card(uid), false)
			ctx["did"] = not ctx["_choice"].is_empty()
			ctx.erase("_choice")
			return DONE
		var exhausted := resources.filter(func(card): return card.exhausted).map(func(card): return card.uid)
		if exhausted.is_empty():
			ctx["did"] = false
			return DONE
		_ask(m, ctx, "ready_resources", "Choose resources to ready", exhausted, 0, mini(int(e["n"]), exhausted.size()), e, who)
		return SUSPEND
	if op == "choose_player":
		if not ctx.has("_choice"):
			var chooser: int = ctx.get("ctl", 0)
			_ask(m, ctx, "option", "Choose a player", [chooser, m.opp(chooser)], 1, 1, e)
			m.pending["labels"] = ["You", "Opponent"]
			return SUSPEND
		ctx["selected_player"] = ctx["_choice"][0]
		ctx.erase("_choice")
		return DONE
	if op == "choose_aspect":
		var aspects := ["vigilance", "command", "aggression", "cunning", "heroism", "villainy"]
		if not ctx.has("_choice"):
			_ask(m, ctx, "option", "Choose an aspect", range(aspects.size()), 1, 1, e)
			m.pending["labels"] = aspects.map(func(aspect): return aspect.capitalize())
			return SUSPEND
		ctx["named_aspect"] = aspects[ctx["_choice"][0]]
		ctx.erase("_choice")
		return DONE
	if op == "defeat_friendly_credits":
		return _defeat_friendly_credits(m, e, ctx)
	if op == "choose_payment":
		var player: int = ctx["ctl"]
		var ps: PlayerState = m.players[player]
		if ctx.has("_choice"):
			ctx["resources_paid_now"] = m.pay(player, ctx["_choice"][0])
			ctx.erase("_choice")
			ctx["did"] = ctx["resources_paid_now"] > 0
			return DONE
		var max_cost := mini(int(e.get("n", ps.available() * 2)), ps.available() * 2)
		var amounts := range(max_cost, -1, -1).filter(func(cost): return m.payment_cost(player, cost) <= ps.available())
		_ask(m, ctx, "option", "Choose how much to pay", amounts, 1, 1, e)
		m.pending["labels"] = amounts.map(func(amount): return "Pay %d" % amount)
		return SUSPEND
	if op == "play_from_hand":
		return _play_from_hand(m, e, ctx)
	if op == "capture":
		return _capture(m, e, ctx)
	if op == "split_unit_damage":
		return _split_unit_damage(m, e, ctx)
	if op == "choose_base_damage":
		var controller: int = ctx["ctl"]
		if ctx.has("_choice"):
			var packet := damage_packet(m.players[controller].base, ctx["_choice"][0], m.card(ctx["src"]))
			ctx.erase("_choice")
			queue_damage(m, [packet], {"track_applied": true, "minimum_dealt": 2}, [], ctx)
			return DONE
		var amounts := range(int(e["n"]), -1, -1)
		_ask(m, ctx, "option", "Choose how much damage to deal to your base", amounts, 1, 1, e)
		m.pending["labels"] = amounts.map(func(amount): return "Deal %d damage" % amount)
		return SUSPEND
	if op == "heal_up_to":
		return _heal_up_to(m, e, ctx)
	if op == "exhaust_unless_paid":
		return _exhaust_unless_paid(m, e, ctx)
	if op == "inspect_deck_top":
		return _inspect_deck_top(m, e, ctx)
	if op == "name_card":
		return _name_card(m, e, ctx)
	if op == "select_unit_pair":
		return _select_unit_pair(m, e, ctx)
	if op == "owner_chooses_deck_position":
		return _owner_chooses_deck_position(m, e, ctx)
	if op == "guess_top_cost":
		return _guess_top_cost(m, e, ctx)
	if op == "cocky_reveal":
		return _cocky_reveal(m, e, ctx)
	if op in ["scan_resources", "childsen_reveal", "reveal_disaster"]:
		return _campaign_zone_reveal(m, e, ctx)
	if op in ["return_resources", "defeat_owned_resource"]:
		return _return_resources(m, e, ctx)
	if op == "hunter_resource":
		return _hunter_resource(m, e, ctx)
	if op == "transfer_attacked_upgrade":
		return _transfer_attacked_upgrade(m, e, ctx)
	if op == "name_enemy_trait":
		return _name_enemy_trait(m, e, ctx)
	if op == "use_force" and not m.players[ctx.get("ctl", 0)].force_token:
		ctx["did"] = false
		return DONE
	if op == "pay_resources" and m.players[ctx.get("ctl", 0)].available() < m.payment_cost(ctx.get("ctl", 0), int(e["n"])):
		ctx["did"] = false
		return DONE
	# Optional effect with no target to pick => ask yes/no first.
	var chooses_target: bool = e.has("t") and e["t"].get("s", "choose") == "choose"
	if op == "attack_with" and not chooses_target and not ctx.has("_attacker"):
		var attackers: Array = _targets(m, e, ctx)
		var selector: Dictionary = e["t"]
		if attackers.is_empty() or attackers[0].controller != ctx["ctl"] or m.attack_targets(attackers[0], selector.get("allow_exhausted", false), selector.get("units_only", false)).is_empty():
			ctx["did"] = false
			return DONE
	if e.get("optional", false) and op != "recover" and not e.has("chooser") and not chooses_target and not ctx.get("_optional_accepted", false):
		if op == "exhaust":
			var source := m.card(ctx.get("src", 0))
			if source == null or source.exhausted:
				ctx["did"] = false
				return DONE
		if not ctx.has("_choice"):
			_ask(m, ctx, "yesno", "Use: %s?" % _label(ctx, e), [1, 0], 1, 1, e)
			return SUSPEND
		var yes: bool = ctx["_choice"][0] == 1
		ctx.erase("_choice")
		if not yes:
			ctx["did"] = false
			return DONE
		ctx["_optional_accepted"] = true
	var targets: Array = []
	if ctx.has("_token_targets"):
		targets = ctx["_token_targets"]
	elif e.has("t") and not ctx.has("_attacker"):
		var r = _targets(m, e, ctx)
		if r == null:
			return SUSPEND
		targets = r
		if targets.is_empty() and op not in ["token", "draw"]:
			if e.get("track_defeats", false):
				ctx["effect_defeats"] = 0
			if e.get("track_friendly_applied", false):
				ctx["damaged_friendly"] = false
			ctx["did"] = false
			return DONE
	var ctl: int = ctx.get("ctl", 0)
	var src: CardInst = m.card(ctx.get("src", 0))
	var n: int = int(ctx.get("trigger_amount", 0)) if e.get("use_trigger_amount", false) else int(e.get("n", 1))
	if e.has("unique_source_n") and src and src.unique():
		n = int(e["unique_source_n"])
	var multiplier := _effect_count(m, e, ctx, src, targets) if e.has("count_from") or e.has("count_targets") else 1
	n = maxi(0, floori(float(n * multiplier + int(e.get("count_offset", 0))) / int(e.get("count_divisor", 1))))
	if op in ["token", "shield", "experience", "advantage", "weakness"] and n > 0:
		var token_player := _effect_player(m, e.get("who", e.get("creator", "self")), ctx)
		if token_player >= 0:
			var doubled = _token_production_count(m, ctx, token_player, n, targets)
			if doubled == null:
				return SUSPEND
			n = doubled
	match op:
		"attack_group", "capture_group", "exhaust_group_unless_paid":
			var steps: Array = []
			for unit in targets:
				if op == "capture_group":
					steps.append({"op": "capture", "guard_uid": unit.uid, "guard_entry": unit.entry_serial})
					continue
				if op == "exhaust_group_unless_paid":
					steps.append({"op": "exhaust_unless_paid", "n": e["n"],
						"t": {"s": "entry", "uid": unit.uid, "serial": unit.entry_serial}})
					continue
				var selector: Dictionary = e["t"]
				var step := {"op": "attack_with", "t": {"s": "entry", "uid": unit.uid, "serial": unit.entry_serial,
					"allow_exhausted": selector.get("allow_exhausted", false), "units_only": selector.get("units_only", false)},
					"prevent_attack_combat": e.get("prevent_combat", false)}
				if e.has("bounty_hunter_bonus") and unit.has_trait("bounty hunter"):
					step["pre"] = [{"op": "buff", "p": e["bounty_hunter_bonus"]}]
				steps.append(step)
			m.push_frame(steps, ctx.duplicate())
		"damage":
			if e.get("track_applied", false):
				ctx["damage_dealt"] = 0
			if e.get("track_friendly_applied", false):
				ctx["damaged_friendly"] = false
			var damage_source: CardInst = src.attached_to if src and e.get("attached_is_source", false) else src
			match e.get("amount", ""):
				"healed": n = int(ctx.get("healed_amount", 0))
				"discarded_cost": n = int(ctx.get("discarded_cost", 0))
				"chosen_damage": n = int(ctx.get("chosen_damage", 0))
				"defeated_power": n = int(ctx.get("defeated_power", 0))
				"combat_excess": n = int(ctx.get("combat", {}).get("excess_damage", 0))
				"attached_power": n = src.attached_to.power() if src and src.attached_to else 0
				"selected_printed_power":
					var selected := m.card(ctx.get("it", 0))
					n = selected.printed_power() if selected else 0
			if not targets.is_empty():
				ctx["it_arena"] = targets[0].arena()
			var damage_targets := targets
			if e.get("include_enemy_namesakes", false):
				damage_targets = targets + m.players[m.opp(ctl)].units.filter(func(unit):
					return unit != targets[0] and unit.name() == targets[0].name())
			var packets: Array = []
			for t in damage_targets:
				var amount := n
				match e.get("amount", ""):
					"target_controller_hand": amount = m.players[t.controller].hand.size()
					"guard_damage": amount = 3 if t.flags.get("captives", []).is_empty() else 6
					"half_target_hp": amount = floori(float(t.remaining_hp()) / 2.0)
				packets.append(damage_packet(t, t.remaining_hp() - 1 if e.get("leave_at_one", false) else amount, damage_source,
					e.get("unpreventable", false)))
			ctx["it"] = damage_targets[0].uid
			ctx["_damage_batch"] = {"packets": packets, "index": 0, "trigger_frames": [], "clone_players": []}
			return _resolve_damage_batch(m, e, ctx)
		"select":
			if e.get("record_targets", false):
				ctx["selected_group"] = targets.map(func(unit): return unit.uid)
		"force_next_attack":
			var unit: CardInst = targets[0]
			m.forced_attacks[unit.controller] = {"uid": unit.uid, "entry": unit.entry_serial, "phase": m.phase_serial}
		"grant_damage_reduction":
			for target in targets:
				target.mods.append({"dur": "phase", "incoming_damage_reduction": e["n"], "once": e.get("once", false),
					"text": ctx.get("name", "Prevent damage")})
		"redirect_incoming_damage":
			if src and src.in_play():
				src.mods.append({"dur": "attack", "redirect_damage_to": targets[0].uid, "redirect_entry": targets[0].entry_serial})
		"attack_protect_controller":
			for unit in targets:
				unit.mods.append({"dur": "phase", "cannot_attack_controller": ctl})
		"ban_events_phase":
			m.event_play_banned_phase[m.opp(ctl)] = m.phase_serial
		"duplicate_token_upgrade":
			var chosen: CardInst = targets[0]
			if chosen.attached_to:
				m.attach_token(chosen.attached_to, chosen.name().to_lower(), true, ctl)
		"reattach_source":
			if src and src.zone == "discard":
				m.attach_upgrade(src, targets[0], {"ctl": ctl, "moved": true})
		"pilot_to_ground":
			for pilot in targets:
				if "ground" in m.rules.arenas and pilot.is_pilot_upgrade() and pilot.attached_to:
					m.detach_upgrade(pilot)
					m._put_in_play(pilot, "ground", true)
		"remember_target":
			ctx[e["key"]] = ctx.get("it", 0)
		"capture_selected_friendly":
			var guard := m.card(ctx.get("capture_guard", 0))
			var captive := m.card(ctx.get("it", 0))
			ctx["did"] = guard != null and captive != null and m.capture(guard, captive, guard.controller, false)
			return DONE
		"capture_for_enemy":
			var guard := m.card(ctx.get("capture_guard", 0))
			ctx["did"] = guard != null and m.capture(guard, targets[0], ctl, false)
			return DONE
		"set_printed_hp":
			for t in targets:
				t.mods.append({"printed_hp": n, "dur": e.get("dur", "phase")})
		"damage_from_it":
			var dealer := m.card(ctx.get(e.get("dealer", "it"), 0))
			if dealer and dealer.in_play():
				var damage := dealer.damage + 1 if e.get("amount") == "damage_plus_one" else dealer.power()
				if e.get("amount") == "raid":
					damage = dealer.kw("raid")
				elif e.get("amount") == "remaining_hp":
					damage = dealer.remaining_hp()
				elif e.get("amount") == "jabba_action":
					damage = 2 if dealer.damage >= 3 else 1
				elif e.get("amount") == "trigger_amount":
					damage = int(ctx.get("trigger_amount", 0))
				var packets: Array = []
				for t in targets:
					var packet := damage_packet(t, damage, dealer)
					if e.get("overwhelm", false) and t.controller != dealer.controller and dealer.has_kw("overwhelm"):
						packet["overflow"] = t.remaining_hp()
						packet["original_target"] = t.uid
					packets.append(packet)
				queue_damage(m, packets, {}, [], ctx)
		"vehicle_salvo":
			var victim: CardInst = targets[0]
			var vehicles: Array = m.players[ctl].units_in(victim.arena()).filter(func(unit): return unit.has_trait("vehicle"))
			queue_damage(m, vehicles.map(func(vehicle): return damage_packet(victim, vehicle.power(), vehicle)), {}, [], ctx)
		"heal":
			var healed := 0
			for t in targets:
				healed += m.heal(t, t.damage if e.get("all_damage", false) else n)
			if e.get("track_applied", false):
				ctx["did"] = healed > 0
				return DONE
		"draw":
			var who: String = e.get("who", "self")
			var recipient := _effect_player(m, who, ctx)
			if recipient >= 0:
				m.draw(recipient, n)
			if who == "all":
				m.draw(m.opp(ctl), n)
		"pay_resources":
			m.pay(ctl, n)
		"discount_next":
			var recipient := _effect_player(m, e.get("who", "self"), ctx)
			if recipient >= 0:
				m.players[recipient].next_play_discounts.append({"phase": m.phase_serial,
					"filter": e["filter"], "n": -int(e["surcharge"]) if e.has("surcharge") else n,
					"uses": e.get("uses", 1), "unlimited": e.get("unlimited", false),
					"plot_only": e.get("plot_only", false), "shared_unit_keyword": e.get("shared_unit_keyword", false)})
		"grant_next_exploit":
			m.players[ctl].next_exploit.append({"phase": m.phase_serial, "n": n, "trait": e["trait"]})
		"flip_leader_face":
			if src and src.data.has("leader_faces"):
				src.leader_face = 1 - src.leader_face
				m.events.append({"t": "leader_flip", "uid": src.uid, "p": ctl})
		"repeat_next_when_played":
			var player: PlayerState = m.players[ctl]
			if player.repeat_when_played_phase != m.phase_serial:
				player.repeat_when_played_phase = m.phase_serial
				player.repeat_when_played_count = 0
			player.repeat_when_played_count += 1
		"repeat_bounty":
			var original: Dictionary = ctx.get("collected_bounty", {})
			if original.is_empty():
				ctx["did"] = false
				return DONE
			m.push_frame(original["effects"] + [{"op": "_bounty_collected", "original": original}], original["context"].duplicate())
		"repeat_resolved_ability":
			var original: Dictionary = ctx.get("resolved_ability", {})
			if original.is_empty():
				ctx["did"] = false
				return DONE
			m.push_frame(original["effects"], original["context"].duplicate())
		"use_defeat_abilities":
			if e.get("repeat_subject", false):
				var subject := m.card(ctx.get("subject", 0))
				if subject:
					var abilities: Array = ctx.get("subject_defeat_abilities", [])
					for index in range(abilities.size() - 1, -1, -1):
						m.push_ability(subject, abilities[index],
							ctx.get("subject_last_known", {}).merged({"ctl": ctl, "replayed_ability": true}))
			elif not targets.is_empty():
				var unit: CardInst = targets[0]
				var abilities := unit.abilities_with("when_defeated")
				if abilities.size() == 1:
					m.push_ability(unit, abilities[0])
				elif not abilities.is_empty():
					var options := abilities.map(func(ability):
						return {"label": ability["text"], "effects": ability["effects"]})
					m.push_frame([{"op": "choose_one", "options": options}], {"ctl": ctl, "src": unit.uid})
		"modify_next_unit":
			var modifier := e.duplicate()
			modifier["phase"] = m.phase_serial
			m.players[ctl].next_unit_modifiers.append(modifier)
		"indirect_damage":
			return _indirect_damage(m, e, ctx)
		"mill":
			var player := _effect_player(m, e.get("who", "self"), ctx)
			var deck: Array = m.players[player].deck
			if not e.get("append_discards", false):
				ctx["discarded_uids"] = []
			ctx.erase("discarded_kind")
			ctx.erase("discarded_cost")
			ctx["did"] = not deck.is_empty()
			for i in mini(n, deck.size()):
				var discarded: CardInst = deck.pop_front()
				ctx["discarded_kind"] = discarded.card_type()
				ctx["discarded_cost"] = discarded.cost()
				ctx["discarded_uid"] = discarded.uid
				ctx["discarded_uids"].append(discarded.uid)
				m.discard_from_hand_or_deck(player, discarded)
			return DONE
		"reveal_deck_tops":
			ctx["revealed_cost_matches"] = 0
			for player in [ctl, m.opp(ctl)]:
				var deck: Array = m.players[player].deck
				if not deck.is_empty():
					var top: CardInst = deck[0]
					m.events.append({"t": "reveal_top", "uid": top.uid, "p": player})
					if top.cost() >= int(e["min_cost"]):
						ctx["revealed_cost_matches"] += 1
		"reveal_deck_cards":
			var owner: int = ctx.get("selected_player", ctl)
			var revealed_cards: Array = m.players[owner].deck.slice(0, n)
			ctx["revealed_cards"] = revealed_cards.map(func(card): return card.uid)
			for revealed in revealed_cards:
				m.events.append({"t": "reveal_top", "uid": revealed.uid, "p": owner})
			ctx["did"] = not revealed_cards.is_empty()
			return DONE
		"bottom_revealed_cards":
			var owner: int = ctx.get("selected_player", ctl)
			var deck: Array = m.players[owner].deck
			var to_bottom: Array = []
			for uid in ctx.get("revealed_cards", []):
				var revealed := m.card(uid)
				if revealed in deck:
					deck.erase(revealed)
					to_bottom.append(revealed)
			m._shuffle(to_bottom)
			deck.append_array(to_bottom)
		"exhaust_defender_resource":
			var ps: PlayerState = m.players[_effect_player(m, "defending_player", ctx)]
			for resource in ps.resources:
				if not resource.exhausted:
					m.exhaust(resource)
					break
		"recover", "reveal_hand", "opponent_defeat":
			return _zone_choice(m, e, ctx)
		"recover_self":
			ctx["did"] = src != null and src.zone == "discard" and int(ctx.get("lki_power", 0)) >= int(e.get("minimum_power", 0))
			if ctx["did"]:
				if e.get("top", false):
					m.players[src.owner].discard.erase(src)
					m.players[src.owner].deck.push_front(src)
					src.zone = "deck"
					src.controller = src.owner
				else:
					m.return_to_hand(src)
			return DONE
		"grant_discard_play":
			var ids: Array = []
			match e["cards"]:
				"source": ids = [ctx.get("src", 0)]
				"selected": ids = [ctx.get("it", 0)]
				"discarded": ids = [ctx.get("discarded_uid", 0)]
				"searched": ids = ctx.get("searched_discard_ids", [])
			for uid in ids:
				var candidate := m.card(uid)
				if not candidate or candidate.zone != "discard":
					continue
				var player := candidate.owner if e.get("player") == "owner" else _effect_player(m, e.get("player", "self"), ctx)
				var permissions: Dictionary = candidate.flags.get("discard_play_permissions", {})
				var options := {"free": e.get("free", false), "discount": int(e.get("discount", 0)),
					"ignore_aspects": e.get("ignore_aspects", false), "give_weakness": int(e.get("weakness", 0))}
				var existing := m.discard_play_options(player, candidate)
				if existing.is_empty() or m.play_cost(player, candidate, false, options) <= m.play_cost(player, candidate, false, existing):
					permissions[player] = {"phase": m.phase_serial, "options": options}
					candidate.flags["discard_play_permissions"] = permissions
		"resource_selected_discard":
			var selected := m.card(ctx.get("it", 0))
			ctx["did"] = selected != null and selected.zone == "discard"
			if ctx["did"]:
				m.move_to_resources(_effect_player(m, e.get("who", "self"), ctx), selected, true)
			return DONE
		"resource_self":
			ctx["did"] = src != null and src.zone == "discard"
			if src and src.zone == "discard":
				m.move_to_resources(ctl, src, not e.get("ready", false))
			return DONE
		"resource_defender":
			var defender := m.card(ctx.get("combat_defender", 0))
			if defender and defender.zone == "discard" and not defender.is_token:
				m.move_to_resources(ctl, defender, true)
		"play_defeated_source":
			ctx["did"] = (src != null and (src.zone == "discard" or (src.zone == "captured" and e.get("from_capture", false)))
				and (not e.get("owner_only", false) or src.owner == ctl))
			if ctx["did"] and m.arena_for(src) in m.rules.arenas:
				if src.zone == "captured":
					m.unlink_captive(src)
				m._play_card(ctl, src, false, {"free": true, "ready": e.get("ready", false),
					"defeat_at_regroup": e.get("defeat_at_regroup", false)})
				ctx["it"] = src.uid
				ctx["did"] = src.in_play()
			else:
				ctx["did"] = false
			return DONE
		"resource_top":
			var recipient := _effect_player(m, e.get("who", "self"), ctx)
			var deck: Array = m.players[recipient].deck
			var count := mini(n, deck.size())
			ctx["did"] = count > 0
			for _i in count:
				m.move_to_resources(recipient, deck[0], not e.get("ready", false))
			return DONE
		"discard":
			return _discard(m, e, ctx)
		"shield", "experience", "advantage", "weakness":
			var creator := _effect_player(m, e.get("creator", "self"), ctx)
			if e.get("track_enemy_shield", false):
				ctx["gave_enemy_shield"] = false
			if e.get("record_targets", false):
				ctx["selected_group"] = targets.map(func(unit): return unit.uid)
			if e.has("chooser"):
				ctx["did"] = not targets.is_empty() and n > 0
			for t in targets:
				for _i in n:
					var token := m.attach_token(t, op, false, creator)
					if token and e.get("defeat_created_at_regroup", false):
						m._schedule_regroup_defeat(token, creator)
				if n > 0 and t.in_play():
					if e.get("track_enemy_shield", false) and t.controller != ctl:
						ctx["gave_enemy_shield"] = true
					m.notify_upgrades_attached(t)
		"give_pair":
			for t in targets:
				for token in e["tokens"]:
					m.attach_token(t, token, false, ctl)
				if t.in_play():
					m.notify_upgrades_attached(t)
		"exhaust":
			ctx["did"] = false
			ctx["exhausted_count"] = 0
			if e.get("record_all_targets", false):
				ctx["selected_group"] = targets.map(func(unit): return unit.uid)
			for t in targets:
				if not t.exhausted and not _enemy_effect_immune(t, ctl, op):
					m.exhaust(t, true)
					ctx["did"] = true
					ctx["exhausted_count"] += 1
			if not targets.is_empty():
				ctx["it"] = targets[0].uid
			return DONE
		"ready":
			var readied := false
			for t in targets:
				readied = readied or (t.exhausted and t.can_ready())
				m.exhaust(t, false)
			if e.get("record_all_targets", false):
				ctx["selected_group"] = targets.map(func(unit): return unit.uid)
			if e.get("track_ready", false):
				ctx["did"] = readied
				ctx["it"] = targets[0].uid
				return DONE
		"no_base_attack":
			for t in targets:
				t.mods.append({"no_base_attack": true, "dur": "phase"})
		"prevent_ready":
			for t in targets:
				var modifier := {"cannot_ready": true, "dur": e.get("dur", "round")}
				if e.get("while_source", false) and src:
					modifier.merge({"while_source": src.uid, "source_entry": src.entry_serial, "dur": ""}, true)
				t.mods.append(modifier)
		"prevent_base_heal":
			for player in m.players:
				player.base.mods.append({"cannot_heal": true, "dur": "phase"})
		"grant_temporary_ability":
			for unit in targets:
				unit.grant_modifier({"dur": e.get("dur", "phase"), "abilities": [e["ability"]]})
		"defeat":
			return _resolve_defeat_effect(m, e, ctx, targets)
		"purge_defeated_namesakes":
			var defeated_card := m.card(ctx.get("it", 0))
			if defeated_card:
				var victim: PlayerState = m.players[ctx["defeated_controller"]]
				for copy in victim.hand + victim.deck:
					if copy.name() == defeated_card.name():
						m.discard_from_hand_or_deck(victim.index, copy)
				m._shuffle(victim.deck)
		"capture_selected":
			ctx["did"] = m.capture(targets[0], m.card(ctx.get("it", 0)), ctl)
			return DONE
		"buy_attached_upgrade":
			var upgrade: CardInst = targets[0]
			m.pay(ctl, upgrade.cost())
			if src and src.in_play() and src in upgrade_targets(m, ctl, upgrade, upgrade.is_pilot_upgrade()):
				m.detach_upgrade(upgrade)
				m.attach_upgrade(upgrade, src, {"ctl": ctl, "moved": true})
			else:
				m.defeat(upgrade)
		"capture_defeated_subject":
			var subject := m.card(ctx.get("subject", 0))
			ctx["did"] = subject != null and subject.zone == "discard" and subject.owner == ctl and src != null and src.in_play()
			if ctx["did"]:
				m.players[ctl].discard.erase(subject)
				m.hold_captive(src, subject)
			return DONE
		"defeat_target_upgrades":
			for t in targets:
				for upgrade in t.upgrades.duplicate():
					m.defeat(upgrade)
		"return_target_upgrades":
			for t in targets:
				for upgrade in t.upgrades.duplicate():
					if upgrade.cost() <= int(e.get("max_cost", 9999)) and not _enemy_effect_immune(upgrade, ctl, "bounce"):
						m.return_to_hand(upgrade)
		"defeat_shields":
			for target in targets:
				for upgrade in target.upgrades.duplicate():
					if upgrade.is_token and upgrade.name() == "Shield":
						m.defeat(upgrade)
		"bounce":
			ctx["did"] = false
			var return_targets := targets
			if e.get("include_enemy_namesakes", false):
				return_targets = targets + m.players[m.opp(ctl)].units.filter(func(unit):
					return unit != targets[0] and not unit.is_leader_unit() and unit.name() == targets[0].name())
			for t in return_targets:
				if not _enemy_effect_immune(t, ctl, op):
					var bounties: Array = t.abilities_with("bounty") if e.get("collect_bounties", false) else []
					m.return_to_hand(t)
					ctx["did"] = ctx["did"] or not t.in_play()
					if not t.in_play():
						for bounty in bounties:
							m.push_ability(t, bounty, {"ctl": ctl})
			if not targets.is_empty():
				ctx["it"] = targets[0].uid
			return DONE
		"bottom_unit":
			for t in targets:
				m.put_unit_on_bottom(t, e.get("top", false))
		"move_arena":
			ctx["did"] = false
			for t in targets:
				if m.move_unit_arena(t, e["arena"]):
					ctx["did"] = true
			return DONE
		"linked_bonus":
			for t in targets:
				var modifier := {"p": e["p"], "h": e.get("h", 0), "while_source": src.uid, "source_entry": src.entry_serial}
				if e.has("kw"):
					modifier["kw"] = e["kw"]
				t.mods.append(modifier)
		"skip_regroup_ready":
			for t in targets:
				t.flags["skip_regroup_ready"] = true
		"reveal_top":
			var deck: Array = m.players[ctl].deck
			if not deck.is_empty():
				ctx["revealed"] = deck[0].uid
				m.events.append({"t": "reveal_top", "uid": deck[0].uid})
			else:
				ctx.erase("revealed")
				ctx["did"] = false
				return DONE
		"draw_revealed":
			var revealed := m.card(ctx.get("revealed", 0))
			if revealed and revealed.zone == "deck" and m.players[ctl].deck.has(revealed):
				m.players[ctl].deck.erase(revealed)
				m.players[ctl].deck.push_front(revealed)
				m.draw(ctl, 1)
		"take_control":
			var target: CardInst = targets[0]
			var controller := m.opp(ctl) if e.get("who") == "opponent" else ctl
			ctx["it"] = target.uid
			ctx["did"] = m.take_control(target, controller)
			if ctx["did"] and e.get("until_source_leaves", false) and src:
				m.link_control_to_source(target, src)
			if target.controller == controller:
				if e.get("regroup_return", false):
					target.flags["return_control_at_regroup"] = true
				if e.get("ready", false):
					m.exhaust(target, false)
			return DONE
		"buff":
			var power := int(e.get("p", 0)) * multiplier
			var hp := int(e.get("h", 0)) * multiplier if condition(m, e.get("hp_if", {}), ctx) else 0
			for t in targets:
				t.mods.append({"p": power, "h": hp, "dur": e.get("dur", "phase")})
				m.events.append({"t": "buff", "uid": t.uid, "p": power, "h": hp})
		"gain_kw":
			for t in targets:
				t.grant_modifier({"kw": e["kw"], "v": int(e.get("v", 1)), "dur": e.get("dur", "phase")})
				m.events.append({"t": "buff", "uid": t.uid, "kw": e["kw"]})
		"blank_abilities":
			for t in targets:
				t.mods.append({"blank_abilities": true, "dur": e.get("dur", "round")})
		"combat_first_strike":
			for t in targets:
				t.grant_modifier({"abilities": [{"trigger": "constant", "flag": "first_strike"}], "dur": "attack"})
		"reduce_attackers_power":
			for t in targets:
				t.grant_modifier({"abilities": [{"trigger": "constant", "flag": "enemy_attack_power", "p": -n}], "dur": "phase"})
		"cannot_be_attacked":
			for t in targets:
				t.mods.append({"cannot_be_attacked": true, "dur": "phase"})
		"block_combat_damage":
			for t in targets:
				t.mods.append({"no_combat_damage": true, "dur": "phase"})
		"prevent_attack_damage":
			for t in targets:
				t.mods.append({"prevent_combat_damage": e.get("combat_only", false),
					"prevent_all_damage": not e.get("combat_only", false), "dur": "attack"})
		"extra_action":
			m._extra_action = true
		"lose_kw":
			for t in targets:
				t.mods.append({"lose_kw": e["kw"], "dur": e.get("dur", "phase")})
		"suppress_keywords":
			for t in targets:
				t.mods.append({"suppress_keywords": true, "dur": "phase"})
		"lose_trait":
			for t in targets:
				t.mods.append({"lose_trait": e["trait"], "dur": e.get("dur", "phase")})
		"defeat_credit":
			m.players[m.opp(ctl)].credits -= 1
			m.events.append({"t": "credits", "p": m.opp(ctl), "n": -1})
			if e.get("transfer", false):
				m.players[ctl].credits += 1
				m.events.append({"t": "credits", "p": ctl, "n": 1})
		"token":
			var recipient := _effect_player(m, e.get("who", "self"), ctx)
			if recipient < 0:
				return DONE
			if e.get("name", "") == "credit":
				m.players[recipient].credits += n
				if n > 0:
					m.token_created_this_phase[recipient] = true
				m.events.append({"t": "credits", "p": recipient, "n": n})
			else:
				ctx.erase("it")
				ctx["did"] = false
				for index in n:
					var created := m.create_unit_token(recipient, e.get("name", "battle_droid"))
					if created:
						if e.has("grant_keyword"):
							created.grant_modifier({"kw": e["grant_keyword"], "v": 1, "dur": "phase"})
						if e.get("give_experience", false):
							m.attach_token(created, "experience")
						if e.get("ready", false) or index < int(e.get("ready_count", 0)):
							m.exhaust(created, false)
						if e.get("no_base_attack", false):
							created.mods.append({"no_base_attack": true, "dur": "phase"})
						ctx["it"] = created.uid
						ctx["did"] = true
				return DONE
		"summon":
			for _i in n:
				m.summon(ctl, e["id"], e.get("ready", false))
		"force_token":
			if not m.players[ctl].force_token:
				m.players[ctl].force_token = true
				m.token_created_this_phase[ctl] = true
				m.events.append({"t": "force", "p": ctl})
		"use_force":
			if not m.players[ctl].force_token:
				ctx["did"] = false
				return DONE
			m.players[ctl].force_token = false
			m.events.append({"t": "force_used", "p": ctl})
			m.player_trigger(ctl, "force_used")
		"ready_resource":
			var left := n
			if e.get("amount") == "odd_permanent":
				left = m.trigger_sources().filter(func(c):
					return c.controller == ctl and (c.in_play() or c.zone == "upgrade") and c.cost() % 2 == 1).size()
			for r in m.players[ctl].resources:
				if left > 0 and r.exhausted:
					r.exhausted = false
					left -= 1
		"scry":
			return _scry(m, e, ctx)
		"search":
			return _search(m, e, ctx)
		"attack_with", "support":
			return _attack_with(m, e, ctx, targets)
		"base_damage":
			queue_damage(m, [damage_packet(m.players[m.opp(ctl)].base, n, src)], {}, [], ctx)
		"schedule_selected_regroup":
			var selected := m.card(ctx.get("it", 0))
			if selected and selected.in_play():
				m._schedule_entry_effect(m.next_regroup_effects, selected, ctl, e["effect"])
		"schedule_regroup", "schedule_action_start", "schedule_initiative":
			var delayed_context := {"ctl": ctl, "src": ctx.get("src", 0), "text": ctx.get("text", ""), "name": ctx.get("name", "")}
			var schedule := m.next_regroup_effects if op == "schedule_regroup" else m.next_action_effects
			if op == "schedule_initiative":
				schedule = m.next_initiative_effects
			schedule.append({"effects": e["effects"], "context": delayed_context})
		"game_result":
			m.set_winner(ctl if e.get("win", false) else m.opp(ctl), ctx.get("name", "Card ability"))
		_:
			push_warning("Effects: unknown op %s" % op)
	ctx["did"] = true
	if not targets.is_empty() and not e.get("preserve_it", false):
		ctx["it"] = targets[0].uid
	return DONE


static func damage_packet(target: CardInst, amount: int, source: CardInst, unpreventable := false, combat := false) -> Dictionary:
	return {"target": target.uid, "amount": amount, "source": source.uid if source else 0,
		"unpreventable": unpreventable, "combat": combat, "used": []}


static func queue_damage(m: Match, packets: Array, options := {}, continuation := [], ctx := {}) -> void:
	if not packets.is_empty() or not continuation.is_empty():
		m.push_frame([{"op": "_damage_packets", "packets": packets}.merged(options)] + continuation, ctx)


static func _token_production_count(m: Match, ctx: Dictionary, player: int, count: int, targets: Array):
	var candidates: Array = m.players[player].units.filter(func(unit): return unit.has_constant("double_tokens_on_defeat"))
	if candidates.is_empty() and not ctx.has("_token_targets"):
		return count
	if not ctx.has("_token_targets"):
		ctx["_token_targets"] = targets
		_ask(m, ctx, "target", "Defeat Moff Jerjerrod to double the tokens?", candidates.map(func(unit): return unit.uid),
			0, 1, {"op": "defeat"}, player)
		return null
	var selected: Array = ctx.get("_choice", [])
	ctx.erase("_choice")
	ctx.erase("_token_targets")
	if selected.is_empty():
		return count
	var cost := m.card(selected[0])
	if cost and cost.in_play():
		m.defeat(cost)
		if not cost.in_play():
			return count * 2
	return count


static func resolve_damage_packet(m: Match, packet: Dictionary, ctx: Dictionary, trigger_frames: Array):
	var depth := m.frames.size()
	while int(packet["amount"]) > 0:
		var target := m.card(packet["target"])
		var source := m.card(packet["source"])
		if not m.can_deal_damage(target, source, packet["combat"]):
			break
		if packet.has("sacrifice"):
			var proposal: Dictionary = packet["sacrifice"]
			var chosen: Array = ctx["_choice"]
			ctx.erase("_choice")
			packet.erase("sacrifice")
			DamageReplacements.apply(m, packet, proposal, m.card(chosen[0]) if not chosen.is_empty() else null)
			_hold_created_frames(m, depth, trigger_frames)
			continue
		var options := DamageReplacements.options(m, packet)
		if options.is_empty():
			var dealt := m.deal_damage(target, packet["amount"], source, packet["unpreventable"], packet["combat"], true)
			_hold_created_frames(m, depth, trigger_frames)
			return dealt
		var chooser: int = m.active if options.any(func(rule): return rule["card"].controller == m.active) else options[0]["card"].controller
		options = options.filter(func(rule): return rule["card"].controller == chooser)
		var optional := options.all(func(rule): return rule.get("optional", false))
		if not ctx.has("_choice") and (optional or options.size() > 1):
			var labels := options.map(func(rule): return "%s · %s" % [rule["card"].name(), rule["text"]])
			var picks := range(options.size())
			if optional:
				picks.append(-1)
				labels.append("Decline")
			_ask(m, ctx, "option", "Resolve damage to %s (%d)" % [target.name(), packet["amount"]], picks, 1, 1,
				{"op": "damage_replacement"}, chooser)
			m.pending["labels"] = labels
			return null
		var index: int = ctx.get("_choice", [0])[0]
		ctx.erase("_choice")
		if index < 0:
			packet["used"].append_array(options.map(func(rule): return rule["key"]))
			continue
		var selected: Dictionary = options[index]
		packet["used"].append(selected["key"])
		if selected["mode"] == "sacrifice":
			packet["sacrifice"] = selected
			_ask(m, ctx, "target", "Defeat a unit to prevent this damage", selected["eligible"].map(func(unit): return unit.uid),
				0, 1, {"op": "defeat"}, chooser)
			return null
		DamageReplacements.apply(m, packet, selected)
		_hold_created_frames(m, depth, trigger_frames)
	return 0


static func _hold_created_frames(m: Match, depth: int, held: Array) -> void:
	if m.frames.size() > depth:
		held.append_array(m.frames.slice(depth))
		m.frames.resize(depth)


static func _resolve_defeat_effect(m: Match, e: Dictionary, ctx: Dictionary, targets: Array) -> int:
	if not ctx.has("_defeat_work"):
		ctx.erase("defeated_power")
		ctx.erase("defeated_upgrade_count")
		ctx["_defeat_work"] = {"targets": targets, "index": 0, "defeated": 0, "enemies": 0,
			"power": 0, "protected": 0, "triggers": []}
	var work: Dictionary = ctx["_defeat_work"]
	var source := m.card(ctx.get("src", 0))
	var depth := m.frames.size()
	while int(work["index"]) < work["targets"].size():
		var target: CardInst = work["targets"][work["index"]]
		if _enemy_effect_immune(target, ctx["ctl"], "defeat"):
			work["index"] += 1
			continue
		var protectors := m.base_upgrade_protectors(target)
		if not protectors.is_empty() and not ctx.has("_choice"):
			_ask(m, ctx, "target", "Defeat a friendly unit instead of the base upgrade?", protectors.map(func(unit): return unit.uid),
				0, 1, {"op": "defeat"}, target.attached_to.controller)
			return SUSPEND
		var choice: Array = ctx.get("_choice", [])
		ctx.erase("_choice")
		if not choice.is_empty():
			m.defeat(m.card(choice[0]))
			work["protected"] += 1
		else:
			if e.get("remember_host", false) and target.attached_to:
				ctx["defeated_upgrade_host"] = target.attached_to.uid
			ctx["defeated_power"] = target.power()
			if e.get("remember_upgrade_count", false):
				ctx["defeated_upgrade_count"] = target.upgrades.size()
			if target.is_base():
				m.deal_damage(target, target.remaining_hp(), source, true)
			else:
				var previous_zone := target.zone
				var original_controller := target.controller
				if target.in_play():
					target.flags["lethal_source"] = source.uid if source and source.controller != target.controller else 0
				m.defeat(target, false, not protectors.is_empty())
				if target.zone != previous_zone:
					work["defeated"] += 1
					work["enemies"] += int(original_controller != ctx["ctl"])
					work["power"] += int(ctx["defeated_power"])
					ctx["defeated_controller"] = original_controller
		_hold_created_frames(m, depth, work["triggers"])
		work["index"] += 1
	m.frames.append_array(work["triggers"])
	if e.get("track_defeats", false):
		ctx["effect_defeats"] = work["defeated"]
	if e.get("track_enemy_defeats", false):
		ctx["effect_enemy_defeats"] = work["enemies"]
	if e.get("track_defeated_power", false):
		ctx["combined_defeated_power"] = work["power"]
	ctx["it"] = work["targets"][0].uid
	ctx["did"] = work["defeated"] > 0 if e.get("must_defeat", false) or work["protected"] > 0 else true
	ctx.erase("_defeat_work")
	return DONE


static func _resolve_damage_batch(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var batch: Dictionary = ctx["_damage_batch"]
	while int(batch["index"]) < batch["packets"].size():
		var packet: Dictionary = batch["packets"][batch["index"]]
		var applied = resolve_damage_packet(m, packet, ctx, batch["trigger_frames"])
		if applied == null:
			return SUSPEND
		var target := m.card(packet["target"])
		if packet.has("overflow") and packet["original_target"] == packet["target"] and applied > int(packet["overflow"]):
			var overflow := damage_packet(m.players[target.controller].base, int(applied) - int(packet["overflow"]), m.card(packet["source"]))
			batch["packets"].insert(int(batch["index"]) + 1, overflow)
		if applied > 0 and target:
			if e.get("indirect", false):
				m.indirect_damage_phase[ctx["ctl"]] = m.phase_serial
				if target.is_base():
					ctx["indirect_base_hit"] = true
				else:
					ctx["indirect_units"].append(target)
					var depth := m.frames.size()
					for player in m.players:
						m.player_trigger(player.index, "indirect_damage_to_unit", {"subject": target.uid, "it": target.uid})
					_hold_created_frames(m, depth, batch["trigger_frames"])
			if e.get("defeated_clone", false) and target.in_play() and m._would_defeat_from_hp(target):
				batch["clone_players"].append(target.controller)
			if e.get("track_friendly_applied", false) and target.controller == ctx["ctl"]:
				ctx["damaged_friendly"] = true
		if e.get("track_applied", false):
			ctx["damage_dealt"] += int(applied)
		if e.get("remember_damaged", false):
			var remembered: Array = ctx.get("prior_damage_targets", [])
			remembered.append(packet["target"])
			ctx["prior_damage_targets"] = remembered
		batch["index"] += 1
	if not m.is_over():
		m.frames.append_array(batch["trigger_frames"])
		if e.get("resolve_defeat", false):
			m._state_based()
		for player in batch["clone_players"]:
			m.create_unit_token(player, "clone_trooper")
	ctx.erase("_damage_batch")
	ctx["did"] = int(ctx.get("damage_dealt", 0)) >= int(e["minimum_dealt"]) if e.has("minimum_dealt") else true
	return DONE


# ---------------------------------------------------------------- targeting

static func _effect_count(m: Match, e: Dictionary, ctx: Dictionary, src: CardInst, targets: Array) -> int:
	if e.has("count_targets"):
		var count_context := ctx.duplicate()
		count_context["static_filter"] = true
		return candidates(m, e["count_targets"], count_context).size()
	var p: int = ctx["ctl"]
	var ps: PlayerState = m.players[p]
	match e.get("count_from", ""):
		"defender_cost": return int(ctx.get("combat", {}).get("defender_cost", 0))
		"resources": return ps.resources.size()
		"enemy_resources": return m.players[m.opp(p)].resources.size()
		"hand": return ps.hand.size()
		"subject_cost":
			var subject := m.card(ctx.get("subject", 0))
			return subject.cost() if subject else 0
		"source_remaining_hp": return maxi(0, src.remaining_hp()) if src else 0
		"own_base_damage": return ps.base.damage
		"hand_discard_count": return int(ctx.get("hand_discard_count", 0))
		"effect_enemy_defeats": return int(ctx.get("effect_enemy_defeats", 0))
		"combined_defeated_power": return int(ctx.get("combined_defeated_power", 0))
		"milled_odd":
			return ctx.get("discarded_uids", []).filter(func(uid): return m.card(uid).cost() % 2 != 0).size()
		"discarded_cost_difference":
			var discarded: Array = ctx.get("discarded_uids", [])
			return absi(m.card(discarded[0]).cost() - m.card(discarded[1]).cost()) if discarded.size() == 2 else 0
		"milled_distinct_aspects":
			var aspects := {}
			for uid in ctx.get("discarded_uids", []):
				for aspect in m.card(uid).aspects():
					aspects[aspect] = true
			return aspects.size()
		"heavily_damaged_bases": return m.players.filter(func(player): return player.base.damage >= 15).size()
		"discard_selected_count": return int(ctx.get("discard_selected_count", 0))
		"defeated_upgrade_count": return int(ctx.get("defeated_upgrade_count", 0))
		"republic_leaders": return ps.leaders().filter(func(leader): return leader.has_trait("republic")).size()
		"milled_force":
			return ctx.get("discarded_uids", []).filter(func(uid):
				var milled := m.card(uid)
				return milled != null and milled.has_trait("force")).size()
		"friendly_target_arena": return ps.units_in(targets[0].arena()).size() if not targets.is_empty() else 0
		"target_damage": return targets[0].damage if not targets.is_empty() else 0
		"source_damage": return int(ctx.get("lki_damage", src.damage)) if src else 0
		"source_cost": return src.cost() if src else 0
		"non_advantage_upgrades_on_host":
			return src.attached_to.upgrades.filter(func(upgrade): return upgrade.name().to_lower() != "advantage").size() if src and src.attached_to else 0
		"friendly_credits": return ps.credits
		"distinct_friendly_names":
			var names := {}
			for unit in ps.units:
				names[unit.name().to_lower()] = true
			return names.size()
		"defeated_credits": return int(ctx.get("defeated_credits", 0))
		"resources_paid_now": return int(ctx.get("resources_paid_now", 0))
		"force_debuff": return 3 if ps.units.any(func(unit): return unit.has_trait("force")) else 2
		"experience_by_friendly_aspect":
			return 2 if condition(m, {"friendly_unit_any_aspect": ["cunning", "vigilance"]}, ctx) else 1
		"returned_resources": return int(ctx.get("returned_resources", 0))
		"friendly_unit_damage":
			var total := 0
			for unit in ps.units:
				total += unit.damage
			return total
		"one_plus_source_upgraded": return 2 if src and not src.upgrades.is_empty() else 1
		"weaker_friendly_units":
			var power: int = targets[0].power()
			return ps.units.filter(func(unit): return unit.power() < power).size()
		"selected_cost":
			var selected := m.card(ctx.get("it", 0))
			return selected.cost() if selected else 0
		"naboo_base_weakness": return 2 if ps.base.has_trait("naboo") else 1
		"source_power": return int(ctx["lki_power"]) if ctx.has("lki_power") else (src.power(m.attack.get("a", 0) == src.uid) if src else 0)
		"exhausted_count": return int(ctx.get("exhausted_count", 0))
		"healed": return int(ctx.get("healed_amount", 0))
		"damage_dealt": return int(ctx.get("damage_dealt", 0))
		"revealed_cost_matches": return int(ctx.get("revealed_cost_matches", 0))
		"named_cards_in_hand":
			var owner := _effect_player(m, e["count_player"], ctx)
			return m.players[owner].hand.filter(func(card): return card.name().to_lower() == ctx.get("named_card", "")).size()
		"effect_defeats": return int(ctx.get("effect_defeats", 0))
		"effect_defeated_tokens": return int(ctx.get("effect_defeats", 0)) + int(ctx.get("defeated_credits", 0))
		"target_aspects":
			var icons := {}
			if not targets.is_empty():
				for aspect in targets[0].aspects():
					icons[aspect] = true
			return icons.size()
		"cards_drawn": return m.cards_drawn_this_phase[p]
		"other_cards_played": return m.played_this_phase[p].filter(func(card): return card != src).size()
		"enemy_defeated": return m.defeated_this_phase[m.opp(p)]
		"friendly_defeated": return m.defeated_this_phase[p]
		"source_weakness":
			return src.upgrades.filter(func(upgrade): return upgrade.is_token and upgrade.name() == "Weakness").size() if src else 0
		"friendly_experience":
			var count := 0
			for unit in ps.units:
				count += unit.upgrades.filter(func(upgrade): return upgrade.is_token and upgrade.name() == "Experience").size()
			return count
		"friendly_unit_aspects":
			var aspects := {}
			for unit in ps.units:
				for aspect in unit.aspects():
					aspects[aspect] = true
			return aspects.size()
		"discard_costs":
			var costs := {}
			for card in ps.discard:
				costs[card.cost()] = true
			return costs.size()
	return 0

static func _zone_choice(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var ctl: int = ctx.get("ctl", 0)
	var op: String = e["op"]
	var subject := _effect_player(m, e.get("who", "opponent"), ctx)
	var pool: Array = m.players[ctl].discard if op == "recover" else (m.players[m.opp(ctl)].units if op == "opponent_defeat" else m.players[subject].hand)
	if op == "recover" and e.get("other_discard", false):
		pool = pool + m.players[m.opp(ctl)].discard
	if op == "recover" and e.get("only_enemy_discard", false):
		pool = m.players[m.opp(ctl)].discard
	var options: Array = []
	for card in pool:
		if op == "recover":
			if e.get("only_selected", false) and card.uid != ctx.get("it", 0):
				continue
			if e.get("discarded_by_effect", false) and card.uid not in ctx.get("discarded_uids", []):
				continue
			if e.has("not_name") and card.name().to_lower() == e["not_name"]:
				continue
			if e.get("kind", "card") != "card" and card.card_type() != e["kind"]:
				continue
			if e.get("trait", "") != "" and not card.has_trait(e["trait"]):
				continue
			if e.has("not_trait") and card.has_trait(e["not_trait"]):
				continue
			if e.has("unique") and card.unique() != e["unique"]:
				continue
			if e.has("aspect") and not e["aspect"] in card.aspects():
				continue
			if e.get("exclude_source", false) and card.uid == ctx.get("src", 0):
				continue
			if card.cost() > int(e.get("max_cost", 999)):
				continue
			if e.get("defeated_this_phase", false) and not m.defeated_cards_this_phase.any(func(cards): return card in cards):
				continue
		if op == "opponent_defeat" and e.get("nonleader", false) and card.is_leader_unit():
			continue
		options.append(card.uid)
	if ctx.has("_choice") or e.get("all", false):
		var selection: Array = ctx.get("_choice", options).duplicate()
		ctx.erase("_choice")
		if e.get("random_one", false) and not selection.is_empty():
			selection = [selection[m.rng.randi_range(0, selection.size() - 1)]]
		if op == "recover":
			ctx["it"] = selection[0] if not selection.is_empty() else 0
			ctx["discard_selected_count"] = selection.size()
			if e.get("random_order", false):
				m._shuffle(selection)
		for uid in selection:
			var card := m.card(uid)
			if card == null:
				continue
			if op == "recover" and card.zone == "discard":
				if e.get("select_only", false):
					continue
				m._remove_from_zones(card)
				card.zone = e.get("destination", "hand")
				if card.zone == "deck":
					if e.get("bottom", false):
						m.players[card.owner].deck.append(card)
					else:
						m.players[card.owner].deck.push_front(card)
				else:
					m.players[card.owner].hand.append(card)
			elif op == "opponent_defeat" and card.in_play():
				m.defeat(card)
		ctx["did"] = not selection.is_empty() or op == "reveal_hand"
		return DONE
	if options.is_empty():
		ctx["did"] = false
		return DONE
	if e.get("different_selection_names", false):
		var names := {}
		for uid in options:
			names[m.card(uid).name().to_lower()] = true
		if names.size() < int(e["count"]):
			ctx["did"] = false
			return DONE
	var chooser: int = m.opp(ctl) if op == "opponent_defeat" else ctl
	var saved_ctl: int = ctx.get("ctl", 0)
	ctx["ctl"] = chooser
	var prompt := "Opponent's hand · Continue" if op == "reveal_hand" else ("Choose a unit to defeat" if op == "opponent_defeat" else "Recover a card from your discard pile")
	if op == "recover" and (e.get("select_only", false) or e.get("destination") == "deck"):
		prompt = "Choose from your discard pile"
	var max_select := 0 if op == "reveal_hand" else mini(options.size(), int(e.get("count", 1)))
	var min_select := 0 if (op == "reveal_hand" or e.get("optional", false) or e.get("upto", false)) else max_select
	_ask(m, ctx, "search" if op != "opponent_defeat" else "target", prompt, options, min_select, max_select, e)
	ctx["ctl"] = saved_ctl
	if op == "reveal_hand":
		m.pending["reveal"] = options
	return SUSPEND


static func _heal_up_to(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	if ctx.has("_heal_target"):
		var target := m.card(ctx["_heal_target"])
		var healed := m.heal(target, ctx["_choice"][0])
		ctx["healed_amount"] = healed
		ctx["did"] = healed > 0
		ctx["it"] = target.uid
		ctx.erase("_heal_target")
		ctx.erase("_choice")
		return DONE
	var targets = _targets(m, e, ctx)
	if targets == null:
		return SUSPEND
	if targets.is_empty() or targets[0].damage == 0:
		ctx["healed_amount"] = 0
		ctx["did"] = false
		return DONE
	var target: CardInst = targets[0]
	ctx["_heal_target"] = target.uid
	var amounts := range(mini(target.damage, int(e["n"])), -1, -1)
	_ask(m, ctx, "option", "Choose how much damage to heal", amounts, 1, 1, e)
	m.pending["labels"] = amounts.map(func(amount): return "Heal %d" % amount)
	return SUSPEND


static func _select_unit_pair(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var selected: Array = ctx.get("_paired_units", [])
	var require_both: bool = e.get("require_both", false)
	var selectors: Array = e["selectors"]
	if selected.is_empty() and require_both and candidates(m, selectors[1].merged({"arena_of_it": false}, true), ctx).is_empty():
		return DONE
	for index in range(selected.size(), selectors.size()):
		var chooser := "opponent" if e.get("each_player", false) and index == 1 else "self"
		var picked = _targets(m, {"op": "select", "t": selectors[index], "chooser": chooser}, ctx)
		if picked == null:
			ctx["_paired_units"] = selected
			return SUSPEND
		if picked.is_empty():
			if require_both:
				ctx.erase("_paired_units")
				return DONE
			selected.append(0)
		else:
			var unit: CardInst = picked[0]
			ctx["it"] = unit.uid
			selected.append(unit.uid)
	ctx.erase("_paired_units")
	var action: Dictionary = e["effect"]
	var source := m.card(ctx.get("src", 0))
	if action["op"] == "exchange_damage":
		var first := m.card(selected[0])
		var second := m.card(selected[1])
		var first_power := first.power()
		var second_power := second.power()
		queue_damage(m, [damage_packet(second, first_power, first), damage_packet(first, second_power, second)], {}, [], ctx)
		return DONE
	if action["op"] == "exchange":
		var first := m.card(selected[0])
		var second := m.card(selected[1])
		if not m.exchange_control(first, second):
			return DONE
		if action.get("until_regroup", false):
			first.flags["return_control_at_regroup"] = true
			second.flags["return_control_at_regroup"] = true
		if action.get("difference_credits", false) and first.cost() != second.cost():
			var cheaper := first if first.cost() < second.cost() else second
			m.players[cheaper.controller].credits += absi(first.cost() - second.cost())
			m.token_created_this_phase[cheaper.controller] = true
			m.events.append({"t": "credits", "p": cheaper.controller, "n": absi(first.cost() - second.cost())})
		return DONE
	var affected := selected
	var damage: Array = []
	if action["op"] == "damage_others":
		affected = m.all_units().map(func(unit): return unit.uid).filter(func(uid): return uid not in selected)
	for uid in affected:
		var unit := m.card(uid)
		if not unit or not unit.in_play():
			continue
		if action["op"] == "defeat":
			if not _enemy_effect_immune(unit, ctx["ctl"], "defeat"):
				unit.flags["lethal_source"] = source.uid if source and source.controller != unit.controller else 0
				m.defeat(unit)
		elif action["op"] == "buff_group":
			unit.mods.append({"dur": "phase", "p": action["p"], "h": action["h"]})
			unit.grant_modifier({"dur": "phase", "kw": action["kw"], "v": 1})
			m.events.append({"t": "buff", "uid": unit.uid})
		else:
			damage.append(damage_packet(unit, action["n"], source))
	queue_damage(m, damage, {}, [], ctx)
	return DONE


static func _hand_to_deck_end(m: Match, ctx: Dictionary) -> int:
	var player: PlayerState = m.players[ctx["ctl"]]
	if ctx.has("_choice"):
		var pick: int = ctx["_choice"][0]
		ctx.erase("_choice")
		if ctx.has("_deck_card"):
			var chosen := m.card(ctx["_deck_card"])
			ctx.erase("_deck_card")
			player.hand.erase(chosen)
			chosen.zone = "deck"
			if pick == 0:
				player.deck.push_front(chosen)
			else:
				player.deck.append(chosen)
			return DONE
		ctx["_deck_card"] = pick
		_ask(m, ctx, "option", "Put the card on your deck", [0, 1], 1, 1)
		m.pending["labels"] = ["Top", "Bottom"]
		return SUSPEND
	if player.hand.is_empty():
		return DONE
	_ask(m, ctx, "hand", "Choose a card from your hand", player.hand.map(func(card): return card.uid), 1, 1)
	return SUSPEND


static func _arrange_top_cards(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var player: PlayerState = m.players[ctx["ctl"]]
	var mode: String = e["mode"]
	var state: Dictionary = ctx.get("_arrange_top", {})
	if state.is_empty():
		var top := player.deck.slice(0, int(e["n"]))
		if top.is_empty():
			return DONE
		var ids := top.map(func(card): return card.uid)
		state = {"ids": ids, "stage": 0}
		ctx["_arrange_top"] = state
		if e.has("damage_aspect") or mode == "split":
			for card in top:
				m.events.append({"t": "reveal_top", "uid": card.uid, "p": player.index})
			if e.has("damage_aspect"):
				var damage := top.filter(func(card): return e["damage_aspect"] in card.aspects()).size()
				if damage > 0:
					queue_damage(m, [damage_packet(m.players[m.opp(player.index)].base, damage, m.card(ctx.get("src", 0)))], {}, [e], ctx)
					return DONE
	var options: Array = state["ids"]
	if ctx.has("_choice"):
		var chosen: Array = ctx["_choice"]
		ctx.erase("_choice")
		if state["stage"] == 0:
			for uid in chosen:
				var card := m.card(uid)
				if mode == "bottom":
					m.put_unit_on_bottom(card)
				else:
					m.discard_from_hand_or_deck(player.index, card)
				options.erase(uid)
			state["stage"] = 1
		else:
			if mode == "split":
				var drawn := m.card(chosen[0])
				player.deck.erase(drawn)
				player.deck.push_front(drawn)
				m.draw(player.index, 1)
				for uid in options:
					if uid != drawn.uid:
						m.discard_from_hand_or_deck(player.index, m.card(uid))
			else:
				chosen.reverse()
				for uid in chosen:
					m.put_unit_on_bottom(m.card(uid), true)
			ctx.erase("_arrange_top")
			return DONE
	if options.is_empty():
		ctx.erase("_arrange_top")
		return DONE
	if state["stage"] == 0:
		var count := mini(options.size(), 2 if mode == "split" else int(e.get("max_discard", options.size())))
		_ask(m, ctx, "search", "Choose cards for the bottom" if mode == "bottom" else "Choose cards to discard",
			options, count if mode == "split" else 0, count, e, m.opp(player.index) if mode == "split" else player.index)
	else:
		var count := 1 if mode == "split" else options.size()
		_ask(m, ctx, "search", "Choose one to draw" if mode == "split" else "Choose the remaining cards in top-to-bottom order",
			options, count, count, e)
	return SUSPEND


static func _reveal_own_hand_card(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var player: PlayerState = m.players[ctx["ctl"]]
	if ctx.has("_choice"):
		var selected: Array = ctx["_choice"]
		ctx.erase("_choice")
		ctx["did"] = not selected.is_empty()
		if not selected.is_empty():
			ctx["revealed"] = selected[0]
			m._log("%s revealed %s." % [player.display_name, m.card(selected[0]).title()])
			m.player_trigger(player.index, "hand_revealed_or_discarded")
			if not m.players[m.opp(player.index)].is_ai:
				m.push_frame([{"op": "_acknowledge_disclosure", "cards": selected}], {"ctl": m.opp(player.index)})
		return DONE
	var eligible := player.hand.filter(func(card):
		if e.get("source_only", false):
			return card.uid == ctx["src"]
		return card.card_type() == e["kind"])
	var options := eligible.map(func(card): return card.uid)
	if options.is_empty():
		ctx["did"] = false
		return DONE
	_ask(m, ctx, "hand", "Reveal a card from your hand", options, 0 if e.get("optional", false) else 1, 1, e)
	return SUSPEND


static func _owner_chooses_deck_position(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	if ctx.has("_deck_position_unit"):
		var unit := m.card(ctx["_deck_position_unit"])
		m.put_unit_on_bottom(unit, ctx["_choice"][0] == 0)
		ctx.erase("_deck_position_unit")
		ctx.erase("_choice")
		return DONE
	var targets = _targets(m, e, ctx)
	if targets == null:
		return SUSPEND
	if targets.is_empty():
		return DONE
	var unit: CardInst = targets[0]
	ctx["_deck_position_unit"] = unit.uid
	_ask(m, ctx, "option", "Return %s to the top or bottom of the deck?" % unit.name(), [0, 1], 1, 1, e, unit.owner)
	m.pending["labels"] = ["Top of deck", "Bottom of deck"]
	return SUSPEND


static func _name_card(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var player: int = ctx["ctl"]
	if ctx.has("_choice"):
		var selected: String = ctx["_card_names"][ctx["_choice"][0]]
		ctx.erase("_choice")
		ctx.erase("_card_names")
		ctx["named_card"] = selected.to_lower()
		m._log("Named %s." % selected)
		if e.has("rule"):
			var rule := {"effect": e["rule"], "name": ctx["named_card"], "player": player}
			if e["rule"] == "phase_ban":
				rule["phase"] = m.phase_serial
			else:
				var source := m.card(ctx["src"])
				if not source or not source.in_play():
					return DONE
				rule["source"] = source.uid
				rule["entry"] = source.entry_serial
			m.named_card_rules.append(rule)
		return DONE
	var names := {}
	for data in m.lib.cards.values():
		var name: String = data.get("name", "")
		if not name.is_empty():
			names[name.to_lower()] = name
	for unit in m.all_units():
		names[unit.name().to_lower()] = unit.name()
	for token_name in ["Shield", "Experience", "Advantage", "Weakness", "Credit"]:
		names[token_name.to_lower()] = token_name
	var labels := names.values()
	labels.sort_custom(func(left, right): return left.naturalnocasecmp_to(right) < 0)
	ctx["_card_names"] = labels
	_ask(m, ctx, "name_card", "Search by card name", range(labels.size()), 1, 1, e)
	m.pending["labels"] = labels
	if e.get("look_at_hand", false):
		m.pending["reveal"] = m.players[m.opp(player)].hand.map(func(card): return card.uid)
	return SUSPEND


static func _inspect_deck_top(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var controller: int = ctx["ctl"]
	var resolution: String = e["resolution"]
	var play_effect := {"op": "play_from_hand", "source_zone": "deck_top", "kind": "card",
		"discount": int(e.get("discount", 0)),
		"free": m.players[controller].base.remaining_hp() <= int(e.get("free_at_base_hp", -1))}
	if ctx.has("_inspected_top"):
		var selected: Array = ctx["_choice"]
		var uid: int = ctx["_inspected_top"]
		ctx["revealed"] = uid
		var player: int = ctx.get("_inspected_player", controller)
		ctx.erase("_choice")
		ctx.erase("_inspected_top")
		ctx.erase("_inspected_player")
		if selected.is_empty() or resolution == "inspect":
			return DONE
		var top := m.card(uid)
		match resolution:
			"draw_named":
				m.events.append({"t": "reveal_top", "uid": uid, "p": player})
				m.draw(player, 1)
			"play", "play_or_discard":
				if selected[0] == 0:
					m.push_frame([play_effect], {"ctl": controller, "src": ctx["src"], "_choice": [uid]})
				elif selected[0] == 1:
					m.discard_from_hand_or_deck(player, top)
			"discard":
				m.discard_from_hand_or_deck(player, top)
			"bottom":
				m.players[player].deck.pop_front()
				m.players[player].deck.append(top)
			"draw_or_discard":
				if selected[0] == 0:
					m.draw(player, 1)
				else:
					m.discard_from_hand_or_deck(player, top)
					m.heal(m.players[player].base, 3)
		return DONE
	var available := [controller, m.opp(controller)].filter(func(player): return not m.players[player].deck.is_empty())
	if e["deck"] == "self":
		available = available.filter(func(player): return player == controller)
	if available.is_empty():
		ctx["did"] = false
		return DONE
	var optional: bool = e.get("optional", false)
	if e["deck"] == "choose" and (available.size() > 1 or optional) and not ctx.has("_choice"):
		_ask(m, ctx, "option", "Choose a deck to reveal from" if resolution == "reveal" else "Choose a deck to inspect",
			available, 0 if optional else 1, 1, e)
		m.pending["labels"] = available.map(func(player): return m.players[player].display_name)
		return SUSPEND
	if ctx.has("_choice") and ctx["_choice"].is_empty():
		ctx.erase("_choice")
		ctx["did"] = false
		return DONE
	var player: int = ctx["_choice"][0] if ctx.has("_choice") else available[0]
	ctx.erase("_choice")
	if resolution == "reveal":
		var top: CardInst = m.players[player].deck[0]
		ctx["revealed"] = top.uid
		ctx["did"] = true
		m.events.append({"t": "reveal_top", "uid": top.uid, "p": player})
		return DONE
	var top_cards := available.map(func(owner): return m.players[owner].deck[0].uid) if e["deck"] == "all" else [m.players[player].deck[0].uid]
	ctx["_inspected_top"] = top_cards[0]
	ctx["_inspected_player"] = player
	match resolution:
		"draw_named":
			var top := m.card(top_cards[0])
			var matches_name: bool = top.name().to_lower() == ctx.get("named_card", "")
			_ask(m, ctx, "search", "Reveal and draw the named card?" if matches_name else "The top card has a different name",
				top_cards if matches_name else [], 0, 1 if matches_name else 0, e)
		"play", "play_or_discard":
			var choices: Array = [2]
			var labels: Array = ["Leave on top"]
			var top := m.card(top_cards[0])
			if not _hand_play_modes(m, controller, top, play_effect, _hand_play_options(play_effect)).is_empty():
				choices.push_front(0)
				labels.push_front("Play for free" if play_effect["free"] else ("Play with a %d cost reduction" % play_effect["discount"] if play_effect["discount"] > 0 else "Play"))
			if resolution == "play_or_discard":
				choices.insert(choices.size() - 1, 1)
				labels.insert(labels.size() - 1, "Discard")
			_ask(m, ctx, "option", "Choose what to do with the top card", choices, 1, 1, e)
			m.pending["labels"] = labels
		"draw_or_discard":
			_ask(m, ctx, "option", "Choose what to do with the top card", [0, 1], 1, 1, e)
			m.pending["labels"] = ["Draw", "Discard and heal 3"]
		"inspect":
			_ask(m, ctx, "search", "Top cards of both decks" if e["deck"] == "all" else "Top card of the deck", [], 0, 0, e)
		_:
			_ask(m, ctx, "search", "Discard the top card?" if resolution == "discard" else "Put the top card on the bottom?",
				top_cards, 0, 1, e)
	m.pending["reveal"] = top_cards
	return SUSPEND


static func _exhaust_unless_paid(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var cost := int(e["n"])
	if ctx.has("_exhaust_tax_target"):
		var target := m.card(ctx["_exhaust_tax_target"])
		if ctx["_choice"][0] == 1 and m.players[target.controller].available() >= m.payment_cost(target.controller, cost):
			m.pay(target.controller, cost)
		elif not _enemy_effect_immune(target, ctx["ctl"], "exhaust"):
			m.exhaust(target)
		ctx.erase("_choice")
		ctx.erase("_exhaust_tax_target")
		return DONE
	var targets = _targets(m, e, ctx)
	if targets == null:
		return SUSPEND
	if targets.is_empty():
		return DONE
	var target: CardInst = targets[0]
	if m.players[target.controller].available() < m.payment_cost(target.controller, cost):
		if not _enemy_effect_immune(target, ctx["ctl"], "exhaust"):
			m.exhaust(target)
		return DONE
	ctx["_exhaust_tax_target"] = target.uid
	_ask(m, ctx, "yesno", "Pay %d resources to keep %s ready?" % [cost, target.title()], [1, 0], 1, 1, e, target.controller)
	return SUSPEND

## Returns Array[CardInst], or null when the controller must choose (pending set).
static func _targets(m: Match, e: Dictionary, ctx: Dictionary):
	var t: Dictionary = e["t"]
	var s: String = t.get("s", "choose")
	var ctl: int = ctx.get("ctl", 0)
	var src: CardInst = m.card(ctx.get("src", 0))
	match s:
		"entry":
			var card := m.card(t["uid"])
			return [card] if card and card.entry_serial == t["serial"] and (card.in_play() or card.zone == "upgrade") else []
		"self":
			return [src] if src and (src.in_play() or src.zone in ["leader", "upgrade", "base"]) else []
		"source_card":
			return [src] if src else []
		"it":
			var it := m.card(ctx.get("it", 0))
			return [it] if it and (it.in_play() or it.zone == "base") else []
		"subject":
			var subject := m.card(ctx.get("subject", 0))
			return [subject] if subject and subject.in_play() else []
		"remembered":
			var remembered := m.card(ctx.get(t["key"], 0))
			return [remembered] if remembered and remembered.in_play() else []
		"selected_group":
			var units := []
			for uid in ctx.get("selected_group", []):
				var unit := m.card(uid)
				if unit and unit.in_play():
					units.append(unit)
			return units
		"subject_base":
			var subject_player: int = ctx.get("subject_player", -1)
			return [m.players[subject_player].base] if subject_player >= 0 else []
		"indirect_units":
			return ctx.get("indirect_units", []).filter(func(unit): return unit.in_play())
		"own_base":
			return [m.players[ctl].base]
		"enemy_base":
			return [m.players[m.opp(ctl)].base]
		"defending_base":
			return [m.players[_effect_player(m, "defending_player", ctx)].base]
		"defender":
			return m.attack.get("defenders", [m.attack.get("t", 0)]).map(func(uid): return m.card(uid)).filter(
				func(defender): return defender != null and defender.in_play())
		"combat_damaged_unit", "any_combat_damaged_unit":
			var key := "combat_unit_uid" if s == "any_combat_damaged_unit" else "nonleader_combat_uid"
			var d := m.card(ctx.get("combat", {}).get(key, 0))
			return [d] if d and d.in_play() and not _enemy_effect_immune(d, ctl, "defeat") else []
		"attacker":
			var a := m.card(m.attack.get("a", 0))
			return [a] if a and a.in_play() else []
		"attached":
			if src and src.zone == "upgrade" and src.attached_to:
				return [src.attached_to]
			return [src] if src and src.in_play() else []
		"attached_unit":
			return [src.attached_to] if src and src.attached_to and src.attached_to.in_play() else []
		"each":
			return candidates(m, t, ctx)
	# choose
	if ctx.has("_choice"):
		var picked: Array = []
		for uid in ctx["_choice"]:
			var c := m.card(uid)
			if c:
				picked.append(c)
		ctx.erase("_choice")
		return picked
	var cands := candidates(m, t, ctx)
	if e.get("op") in ["defeat", "bounce", "exhaust"]:
		cands = cands.filter(func(c): return not _enemy_effect_immune(c, ctl, e["op"]))
	var optional: bool = e.get("optional", false) or t.get("opt", false) or t.get("upto", false)
	if cands.is_empty():
		if src and e.get("op") == "experience" and not optional:
			var detail := "No eligible unit for Experience."
			if t.get("other", false) and t.get("side") == "friendly" and t.get("trait") == "imperial":
				detail = "No other friendly Imperial unit in play."
			var message := "%s: %s" % [src.name(), detail]
			m._log(message)
			if not m.players[ctl].is_ai:
				m.events.append({"t": "target_unavailable", "text": message})
		return []
	var count := int(ctx.get("discard_selected_count", 0)) if t.get("count_from_discard", false) else int(t.get("count", 1))
	if e.get("op") in ["exhaust", "ready"] and e.has("count_targets"):
		count = _effect_count(m, e, ctx, src, [])
	if t.get("count_on_attack", false):
		var attacker := m.card(ctx.get("it", 0))
		count = attacker.abilities_with("on_attack").size() + int(attacker.has_kw("restore")) + int(attacker.has_kw("saboteur")) if attacker else 0
	if t.get("count_from_selected_aspects", false):
		var selected := m.card(ctx.get("it", 0))
		var icons := {}
		for aspect in selected.aspects() if selected else []:
			icons[aspect] = true
		count = icons.size()
		if count == 0:
			return []
	if t.get("all_available", false):
		count = cands.size()
	if t.has("count_from_effect_defeats"):
		count = int(t["count_from_effect_defeats"]) * int(ctx.get("effect_defeats", 0))
	if t.has("count_with_initiative") and m.initiative == ctl:
		count = int(t["count_with_initiative"])
	if e.has("count_if") and condition(m, e["count_if"], ctx):
		count = int(e["matching_count"])
	if t.get("random", false):
		var pick: Array = []
		for _i in mini(count, cands.size()):
			var c: CardInst = cands[m.rng.randi_range(0, cands.size() - 1)]
			cands.erase(c)
			pick.append(c)
		return pick
	var mx := mini(count, cands.size())
	if mx <= 0:
		return []
	if t.get("require_count", false) and mx < count:
		return []
	var mn := 0 if optional else mx
	var uids: Array = []
	for c in cands:
		uids.append(c.uid)
	var chooser := _effect_player(m, e.get("chooser", "self"), ctx)
	if not optional and cands.size() == mx and m.players[chooser].is_ai:
		return cands
	var choice_effect := e
	if e.get("combined_power_from_source", false):
		choice_effect = e.merged({"combined_power": src.power() if src else 0}, true)
	_ask(m, ctx, "target", e.get("prompt", _label(ctx, e)), uids, mn, mx, choice_effect, chooser)
	return null


static func _capture(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var controller: int = ctx.get("ctl", 0)
	var same_arena: bool = e.get("same_arena", true)
	var friendly_allowed: bool = e.get("allow_friendly", false)
	var base_allowed: bool = e.get("base_captures", false)
	var pool: Array = m.all_units() if friendly_allowed else m.players[m.opp(controller)].units
	if not ctx.has("_captor"):
		if e.has("guard_uid"):
			var expected := m.card(e["guard_uid"])
			if expected == null or expected.entry_serial != int(e["guard_entry"]):
				ctx["did"] = false
				return DONE
			ctx["_captor"] = expected.uid
		elif e.get("source_captures", false):
			ctx["_captor"] = ctx["src"]
		elif e.get("host_is_it", false):
			ctx["_captor"] = ctx.get("it", 0)
		elif base_allowed:
			ctx["_captor"] = m.players[controller].base.uid
		elif e.get("attached_host_captures", false):
			var upgrade := m.card(ctx.get("src", 0))
			if not upgrade or not upgrade.attached_to:
				return DONE
			ctx["_captor"] = upgrade.attached_to.uid
		elif ctx.has("_choice"):
			var selection: Array = ctx["_choice"]
			ctx.erase("_choice")
			if selection.is_empty():
				ctx["did"] = false
				return DONE
			ctx["_captor"] = selection[0]
		else:
			var hosts: Array = []
			for unit in m.players[controller].units:
				if e.get("exclude_source_host", false) and unit.uid == ctx.get("src", 0):
					continue
				for enemy in pool:
					if enemy != unit and not enemy.is_leader_unit() and (not same_arena or enemy.zone == unit.zone) and not enemy.flags.get("objective_target", false) and not _enemy_effect_immune(enemy, controller, "capture") and matches(m, enemy, e.get("target_filter", {}), ctx.merged({"it": unit.uid}, true)):
						hosts.append(unit.uid)
						break
			if hosts.is_empty():
				ctx["did"] = false
				return DONE
			_ask(m, ctx, "target", "Choose the friendly guarding unit", hosts, 0 if e.get("optional", false) else 1, 1, {"op": "capture"})
			return SUSPEND
	var host := m.card(ctx["_captor"])
	if not host or (not host.in_play() and not (base_allowed and host.is_base())):
		ctx.erase("_captor")
		ctx["did"] = false
		return DONE
	if ctx.has("_choice"):
		var chosen: Array = ctx["_choice"]
		ctx.erase("_choice")
		ctx.erase("_captor")
		ctx["did"] = false
		for uid in chosen:
			var enemy := m.card(uid)
			var enemy_cost := enemy.cost() if enemy else 0
			var captured := m.capture(host, enemy, controller, same_arena, friendly_allowed, base_allowed)
			if captured:
				ctx["captive_cheaper"] = enemy_cost < host.cost()
			if captured and enemy.zone == "captured" and e.get("rescue_at_regroup", false):
				m.next_regroup_effects.append({"effects": [{"op": "_rescue_from_guard", "uid": uid, "guard": host.uid}],
					"context": {"ctl": controller, "src": ctx.get("src", 0)}})
			ctx["did"] = ctx["did"] or captured
		return DONE
	var targets: Array = []
	for enemy in pool:
		if e.get("friendly_only", false) and enemy.controller != controller:
			continue
		if e.get("not_vehicle", false) and enemy.has_trait("vehicle"):
			continue
		if e.has("max_cost") and enemy.cost() > int(e["max_cost"]):
			continue
		if e.get("less_hp_than_guard", false) and enemy.remaining_hp() >= host.remaining_hp():
			continue
		if not matches(m, enemy, e.get("target_filter", {}), ctx.merged({"it": host.uid}, true)):
			continue
		if enemy != host and not enemy.is_leader_unit() and enemy.remaining_hp() <= int(e.get("combined_hp", 999999)) and (not same_arena or enemy.zone == host.zone) and not enemy.flags.get("objective_target", false) \
			and not _enemy_effect_immune(enemy, controller, "capture"):
			targets.append(enemy.uid)
	if targets.is_empty():
		ctx.erase("_captor")
		ctx["did"] = false
		return DONE
	if e.get("capture_all", false):
		ctx["_choice"] = targets
		return _capture(m, e, ctx)
	if e.has("combined_hp"):
		_ask(m, ctx, "target", "Choose units to capture", targets, 0, mini(int(e["max_targets"]), targets.size()),
			{"op": "defeat", "combined_hp": e["combined_hp"]})
	else:
		_ask(m, ctx, "target", "Choose the unit to capture" if friendly_allowed else "Choose the enemy unit to capture",
			targets, 0 if e.get("optional_capture", false) else 1, 1, {"op": "defeat"},
			_effect_player(m, e.get("target_chooser", "self"), ctx))
	return SUSPEND


static func candidates(m: Match, t: Dictionary, ctx: Dictionary) -> Array:
	var out: Array = []
	var pool: Array = []
	var kind: String = t.get("kind", "unit")
	if kind == "unit" or kind == "unit_or_base":
		pool.append_array(m.all_units())
	if kind == "base" or kind == "unit_or_base":
		for player in m.players:
			if not player.base in pool:
				pool.append(player.base)
	if kind == "leader" or t.get("include_undeployed_leader", false):
		for player in m.players:
			for leader in player.leaders():
				if not leader.deployed and leader.zone == "leader":
					pool.append(leader)
	if kind == "upgrade":
		for instance in m.by_uid.values():
			if instance.zone == "upgrade":
				pool.append(instance)
	if kind == "token":
		pool = _friendly_tokens(m, ctx["ctl"]).filter(func(uid): return uid != 0).map(func(uid): return m.card(uid))
	for c in pool:
		if matches(m, c, t, ctx):
			out.append(c)
	return out


static func matches(m: Match, c: CardInst, t: Dictionary, ctx: Dictionary) -> bool:
	var ctl: int = ctx.get("ctl", 0)
	if t.has("uid") and c.uid != int(t["uid"]):
		return false
	if t.get("not_subject", false) and c.uid == int(ctx.get("subject", 0)):
		return false
	if t.get("exclude_prior_damage_targets", false) and c.uid in ctx.get("prior_damage_targets", []):
		return false
	if t.get("exclude_selected_group", false) and c.uid in ctx.get("selected_group", []):
		return false
	if t.get("attacking_unit_or_base", false) and c.uid != int(ctx.get("subject", 0)) and not c.is_base():
		return false
	if t.get("defender_or_base", false) and c.uid != int(m.attack.get("t", 0)) and not c.is_base():
		return false
	var src: CardInst = m.card(ctx.get("src", 0))
	var side: String = t.get("side", "any")
	if t.get("attack_arena", false) and c.arena() != ctx.get("combat", {}).get("attack_arena", ""):
		return false
	if t.get("ground_or_base", false) and not c.is_base():
		var ground_arena := c.printed_arena() if t.get("printed_arena_in_one_lane", false) and m.rules.single_lane else c.zone
		if ground_arena != "ground":
			return false
	if side == "enemy" and c.controller == ctl:
		return false
	if side == "friendly" and c.controller != ctl:
		return false
	if t.get("defending_player_only", false) and c.controller != _effect_player(m, "defending_player", ctx):
		return false
	if t.get("owned_by_self", false) and c.owner != ctl:
		return false
	if t.get("other", false) and src and (c == src or (src.is_pilot_upgrade() and c == src.attached_to)):
		return false
	if t.get("not_it", false) and c.uid == int(ctx.get("it", 0)):
		return false
	if t.has("exclude_remembered") and c.uid == int(ctx.get(t["exclude_remembered"], 0)):
		return false
	if c.zone == "base" or (c.is_commander() and t.get("kind") == "base"):
		return c.remaining_hp() <= int(t.get("max_hp", 999999)) and (not t.has("trait") or c.has_trait(t["trait"]))
	if t.get("controlled_by_selected_player", false) and c.controller != int(ctx.get("selected_player", -1)):
		return false
	if t.get("not_attached_to_source", false) and c.attached_to and c.attached_to.uid == ctx.get("src", 0):
		return false
	if c.flags.get("story_duelist", false):
		return false
	if c.flags.get("untargetable", false) and side != "friendly" and not ctx.get("static_filter", false):
		return false
	if t.get("attached_to_defender", false) and (c.attached_to == null or c.attached_to.uid != m.attack.get("t", 0)):
		return false
	if t.get("attached_to_subject", false) and (c.attached_to == null or c.attached_to.uid != ctx.get("subject", 0)):
		return false
	if t.get("other_non_vehicle_host", false) and (not c.attached_to or c.attached_to == src or c.attached_to.has_trait("vehicle")):
		return false
	if t.get("affordable_printed_cost", false) and m.payment_cost(ctl, c.cost()) > m.players[ctl].available():
		return false
	if t.get("host_kind", "") == "base" and (c.attached_to == null or not c.attached_to.is_base()):
		return false
	if t.get("host_kind", "") == "unit" and (c.attached_to == null or not c.attached_to.in_play()):
		return false
	if t.get("host_side", "") == "friendly" and (c.attached_to == null or c.attached_to.controller != ctl):
		return false
	if t.has("attached_arena") and (c.attached_to == null or c.attached_to.zone != t["attached_arena"]):
		return false
	if t.get("attacked_this_phase", false) and not m.attacked_with.any(func(attackers): return c.uid in attackers):
		return false
	if t.has("arena"):
		var physical_arena := "ground" if not m.linked_duel_cards.is_empty() and c.in_play() else c.zone
		if m.rules.single_lane and t.get("printed_arena_in_one_lane", false):
			physical_arena = c.printed_arena()
		if physical_arena != t["arena"]:
			return false
	if t.get("arena_of_it", false) and not (t.get("any_base_arena", false) and c.is_base()):
		var previous := m.card(ctx.get("it", 0))
		if not previous or c.arena() != ctx.get("it_arena", previous.arena()):
			return false
	if t.get("power_at_most_it", false) or t.get("power_below_it", false):
		var comparison := m.card(ctx.get("it", 0))
		if not comparison or c.power() + int(t.get("power_below_it", false)) > comparison.power():
			return false
	if t.get("cost_below_it", false):
		var comparison := m.card(ctx.get("it", 0))
		if not comparison or c.cost() >= comparison.cost():
			return false
	if t.get("cost_at_most_it", false):
		var comparison := m.card(ctx.get("it", 0))
		if not comparison or c.cost() > comparison.cost():
			return false
	if t.get("cost_matches_revealed", false):
		var comparison := m.card(ctx.get("revealed", 0))
		if not comparison or c.cost() != comparison.cost():
			return false
	if t.get("cost_at_most_paid", false) and c.cost() > int(ctx.get("resources_paid", 0)):
		return false
	if t.get("cost_at_most_discarded", false):
		var comparison := m.card(ctx.get("discarded_uid", 0))
		if not comparison or c.cost() > comparison.cost():
			return false
	if t.get("without_pilot", false) and c.upgrades.any(func(upgrade): return upgrade.is_pilot_upgrade()):
		return false
	if t.get("requires_enemy_in_arena", false) and not m.players[m.opp(ctl)].units.any(func(unit): return unit.zone == c.zone):
		return false
	if t.get("same_arena", false) and src and c.arena() != src.arena():
		return false
	if t.get("different_arena", false) and src and c.arena() == src.arena():
		if not (m.lando_space_campaign and src.id == "JTL_003" and c.zone == "space"):
			return false
	if t.get("sole_friendly_in_arena", false) and m.players[ctl].units_in(c.arena()).any(
		func(unit): return unit != c and (not t.get("nonleader", false) or not unit.is_leader_unit())):
		return false
	if t.get("nonleader", false) and c.is_leader() and c.zone == "upgrade":
		return false
	if t.get("nonleader", false) and c.is_leader_unit():
		return false
	if t.get("leader", false) and not c.is_leader_unit():
		return false
	if t.get("damaged", false) and c.damage <= 0:
		return false
	if t.get("undamaged", false) and c.damage > 0:
		return false
	if t.get("damaged_this_phase", false) and c.flags.get("last_damaged_phase", -1) != m.phase_serial:
		return false
	if t.get("damaged_a_base", false) and c.flags.get("last_base_damage_phase", -1) != m.phase_serial:
		return false
	if t.get("damaged_enemy_base", false) and c.flags.get("last_enemy_base_damage_phase", -1) != m.phase_serial:
		return false
	if t.get("attacked_your_base", false):
		var base_attack_phases: Dictionary = c.flags.get("base_attack_phases", {})
		if base_attack_phases.get(ctl) != m.phase_serial:
			return false
	if t.get("exhausted", false) and not c.exhausted:
		return false
	if t.get("ready", false) and c.exhausted:
		return false
	if t.get("can_attack", false) and m.attack_targets(c, t.get("allow_exhausted", false),
			t.get("units_only", false), t.get("attack_modifiers", [])).is_empty():
		return false
	if t.has("max_hp") and c.remaining_hp() > int(t["max_hp"]):
		return false
	if t.has("min_hp") and c.remaining_hp() < int(t["min_hp"]):
		return false
	if t.has("max_power") and c.power() > int(t["max_power"]):
		return false
	if t.has("max_cost") and c.cost() > int(t["max_cost"]):
		if not c.exhausted or c.cost() > int(t.get("max_if_exhausted", t["max_cost"])):
			return false
	if t.get("max_cost_from_subject", false) or t.get("same_cost_as_subject", false):
		var subject := m.card(ctx.get("subject", 0))
		if not subject or c.cost() > subject.cost() or (t.get("same_cost_as_subject", false) and c.cost() != subject.cost()):
			return false
	if t.get("stats_equal_ready_resources", false):
		var ready: int = m.players[ctl].ready_resources()
		if c.power() != ready or c.remaining_hp() != ready:
			return false
	if t.has("highest_power_from") and candidates(m, t["highest_power_from"], ctx).any(func(unit): return unit.power() > c.power()):
		return false
	if t.has("lowest_hp_from") and candidates(m, t["lowest_hp_from"], ctx).any(func(unit): return unit.remaining_hp() < c.remaining_hp()):
		return false
	if t.has("trait_or_upgrade_trait"):
		var trait_name: String = t["trait_or_upgrade_trait"]
		if not c.has_trait(trait_name) and not c.upgrades.any(func(upgrade): return upgrade.has_trait(trait_name)):
			return false
	if t.get("cost_at_most_revealed", false):
		var revealed := m.card(ctx.get("revealed", 0))
		if not revealed or c.cost() > revealed.cost():
			return false
	if t.get("cost_below_trigger_amount", false) and c.cost() >= int(ctx.get("trigger_amount", 0)):
		return false
	if t.get("exclude_subject", false) and c.uid == int(ctx.get("subject", 0)):
		return false
	if t.has("min_cost") and c.cost() < int(t["min_cost"]):
		return false
	if t.has("cost_at_most_friendly_icons"):
		var icons := 0
		for unit in m.players[ctl].units:
			icons += unit.aspects().count(t["cost_at_most_friendly_icons"])
		if c.cost() > icons:
			return false
	if t.get("cost_above_discarded", false) and c.cost() <= int(ctx.get("discarded_cost", 999999)):
		return false
	if t.has("name") and c.name().to_lower() != t["name"]:
		return false
	if t.has("not_name") and c.name().to_lower() == t["not_name"]:
		return false
	if t.get("healed_this_phase", false) and int(c.flags.get("last_healed_phase", -1)) != m.phase_serial:
		return false
	if t.has("trait") and not c.has_trait(t["trait"]):
		return false
	if t.has("attached_trait") and (not c.attached_to or not c.attached_to.has_trait(t["attached_trait"])):
		return false
	if t.get("shares_leader_trait", false) and not m.players[ctl].leaders().any(
			func(leader): return leader.traits().any(func(trait_name): return c.has_trait(trait_name))):
		return false
	if t.get("pilot_or_piloted", false) and not c.has_trait("pilot") and not c.upgrades.any(func(upgrade): return upgrade.has_trait("pilot")):
		return false
	if t.get("pilot_upgrade", false) and not c.is_pilot_upgrade():
		return false
	if t.has("keyword") and not c.has_kw(t["keyword"]):
		return false
	if t.get("has_shield_token", false) and c.shield_count() == 0:
		return false
	if t.get("has_token_upgrade", false) and not c.upgrades.any(func(upgrade): return upgrade.is_token):
		return false
	if t.get("has_defeat_ability", false) and c.abilities_with("when_defeated").is_empty():
		return false
	if t.get("has_keyword", false) and c.keyword_list().is_empty():
		return false
	if t.get("no_abilities", false) and (not c.abilities().is_empty() or not c.keyword_list().is_empty()):
		return false
	if t.has("min_keyword_count") and c.keyword_list().size() < int(t["min_keyword_count"]):
		return false
	if t.has("traits_any"):
		var any_ok := false
		for tr in t["traits_any"]:
			if c.has_trait(tr):
				any_ok = true
		if not any_ok:
			return false
	if t.get("shares_revealed_trait", false) and not ctx.get("revealed_cards", []).any(func(uid):
		var revealed := m.card(uid)
		return revealed != null and revealed.traits().any(c.has_trait)):
		return false
	if t.has("token") and c.is_token != t["token"]:
		return false
	if t.get("upgraded", false) and c.upgrades.is_empty():
		return false
	if t.get("not_upgraded", false) and not c.upgrades.is_empty():
		return false
	if t.get("different", false) and ctx.has("it") and c.uid == int(ctx["it"]):
		return false
	if t.has("min_hp") and c.remaining_hp() < int(t["min_hp"]):
		return false
	if t.has("min_power") and c.power() < int(t["min_power"]):
		return false
	if t.get("less_power_than_source", false) and (src == null or c.power() >= src.power()):
		return false
	if t.get("less_power_than_friendly", false) and not m.players[ctl].units.any(func(unit): return unit.power() > c.power()):
		return false
	if t.get("hp_less_than_source_power", false) and (src == null or c.remaining_hp() >= src.power()):
		return false
	if t.has("token_name") and (not c.is_token or c.name().to_lower() != t["token_name"]):
		return false
	if t.get("attached_to_source", false) and (src == null or c.attached_to != src):
		return false
	if t.get("attached_to_sources_host", false) and (src == null or src.attached_to == null or c.attached_to != src.attached_to):
		return false
	if t.has("without_token"):
		for up in c.upgrades:
			if str(up.data.get("name", "")).to_lower() == t["without_token"]:
				return false
	if t.has("with_token") and not c.upgrades.any(func(up):
		return up.is_token and up.name().to_lower() == t["with_token"]):
		return false
	if t.has("not_trait") and c.has_trait(t["not_trait"]):
		return false
	if t.has("trait_or_name"):
		var alternative: Dictionary = t["trait_or_name"]
		if c.name().to_lower() != alternative["name"] and (c.zone == "leader" or not c.has_trait(alternative["trait"])):
			return false
	if t.has("aspect") and not (t["aspect"] in c.aspects()):
		return false
	if t.get("named_aspect", false) and ctx.get("named_aspect", "") not in c.aspects():
		return false
	if t.get("no_shared_aspect_disclosed", false) and c.aspects().any(func(aspect): return aspect in ctx.get("disclosed_card_aspects", [])):
		return false
	if t.get("matches_discarded_name", false):
		var discarded := m.card(ctx.get("discarded_uid", 0))
		if not discarded or discarded.name() != c.name():
			return false
	if t.get("power_at_most_enemy_upgrades", false):
		var upgrade_count := 0
		for enemy in m.players[m.opp(ctl)].units:
			upgrade_count += enemy.upgrades.size()
		if c.power() > upgrade_count:
			return false
	if t.get("played_this_phase", false) and not m.played_this_phase[ctl].has(c):
		return false
	if t.has("attacked_keyword_discount"):
		if not c.uid in m.attacked_with[ctl] or not has_hand_play(m, ctl, {"kind": "unit", "discount": t["attacked_keyword_discount"]}, 0, c):
			return false
	if t.get("played_by_either", false) and not m.played_this_phase.any(func(cards): return c in cards):
		return false
	if t.get("idle_this_phase", false) and (c.entered_phase == m.phase_serial or m.attacked_with.any(func(attackers): return c.uid in attackers)):
		return false
	if t.get("entered_this_phase", false) and c.entered_phase != m.phase_serial:
		return false
	if t.has("unique") and c.unique() != t["unique"]:
		return false
	return true


static func condition(m: Match, cond: Dictionary, ctx: Dictionary) -> bool:
	var ctl: int = ctx.get("ctl", 0)
	if cond.has("min_trigger_amount"):
		return int(ctx.get("trigger_amount", 0)) >= int(cond["min_trigger_amount"])
	if cond.get("defeated_by_combat", false):
		return ctx.get("defeated_by_combat", false)
	if cond.get("was_on_friendly_night_unit", false):
		return ctx.get("was_on_friendly_night_unit", false)
	if cond.get("source_ready", false):
		var source := m.card(ctx.get("src", 0))
		return source != null and not source.exhausted
	if cond.get("discarded_matches_named_card", false):
		var discarded := m.card(ctx.get("discarded_uid", 0))
		return discarded != null and discarded.name().to_lower() == ctx.get("named_card", "")
	if cond.has("exhausted_units_min"):
		return m.players[ctl].units.filter(func(unit): return unit.exhausted).size() >= int(cond["exhausted_units_min"])
	if cond.has("units_min"):
		return m.players[ctl].units.size() >= int(cond["units_min"])
	if cond.get("enemy_credit", false):
		return m.players[m.opp(ctl)].credits > 0
	if cond.get("played_from_hand", false):
		return ctx.get("played_from_hand", false)
	if cond.get("played_without_resources", false):
		return ctx.get("resources_paid", -1) == 0
	if cond.get("selected_unit_friendly", false):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and selected.controller == ctl
	if cond.has("distinct_discard_costs_min"):
		var distinct := {}
		for card in m.players[ctl].discard:
			distinct[card.cost()] = true
		return distinct.size() >= int(cond["distinct_discard_costs_min"])
	if cond.has("source_min_hp"):
		var source := m.card(ctx.get("src", 0))
		return source != null and source.remaining_hp() >= int(cond["source_min_hp"])
	if cond.has("source_last_power_min"):
		return int(ctx.get("lki_power", 0)) >= int(cond["source_last_power_min"])
	if cond.has("selected_keyword"):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and selected.has_kw(cond["selected_keyword"])
	if cond.get("friendly_defeated_this_phase", false):
		return m.defeated_this_phase[ctl] > 0
	if cond.get("was_ready_when_defeated", false):
		return ctx.get("lki_ready", false)
	if cond.has("available_resources"):
		return m.players[ctl].available() >= int(cond["available_resources"])
	if cond.get("discarded_odd_cost", false):
		return ctx.has("discarded_cost") and int(ctx["discarded_cost"]) % 2 == 1
	if cond.has("combat_result") and not ctx.get("combat", {}).get(cond["combat_result"], false):
		return false
	if cond.has("discarded_max_cost"):
		return int(ctx.get("discarded_cost", 9999)) <= int(cond["discarded_max_cost"])
	if cond.has("any"):
		return cond["any"].any(func(option): return condition(m, option, ctx))
	if cond.has("not"):
		return not condition(m, cond["not"], ctx)
	if cond.get("force_token", false):
		return m.players[ctl].force_token
	if cond.get("disclose_declined", false):
		return not ctx.get("did", false)
	if cond.has("units_left_play"):
		var side: String = cond["units_left_play"]
		return (side != "enemy" and m.units_left_this_phase[ctl] > 0) or (side != "friendly" and m.units_left_this_phase[m.opp(ctl)] > 0)
	if cond.get("attack_defender_is_unit", false):
		var defender := m.card(ctx.get("attack_defender", 0))
		return defender != null and defender.in_play()
	if cond.has("enemy_base_damage_dealt"):
		return m.enemy_base_damage_dealt[ctl] >= int(cond["enemy_base_damage_dealt"])
	if cond.get("your_base_attacked", false):
		return m.base_attacked_this_phase[ctl]
	if cond.get("exhausted_older_defender", false):
		var defender := m.card(m.attack.get("t", 0))
		return defender != null and defender.in_play() and defender.exhausted and defender.entered_phase != m.phase_serial
	if cond.has("defender_state"):
		var defender := m.card(m.attack.get("t", 0))
		return defender != null and defender.in_play() and (defender.exhausted if cond["defender_state"] == "exhausted" else defender.has_kw("bounty"))
	if cond.has("defender_excludes_traits"):
		var defender := m.card(m.attack.get("t", 0))
		return defender != null and defender.in_play() and not cond["defender_excludes_traits"].any(defender.has_trait)
	if cond.has("played_kind"):
		return m.players[ctl].played_for_cost.any(func(record): return record["phase"] == m.phase_serial and record["kind"] == cond["played_kind"])
	if cond.has("round_is"):
		return m.round_num == int(cond["round_is"])
	if cond.has("leader_trait"):
		var leader: CardInst = m.players[ctl].leader
		return leader != null and leader.controller == ctl and leader.has_trait(cond["leader_trait"])
	if cond.has("compare_units"):
		var ours: int = m.players[ctl].units.size()
		var theirs: int = m.players[m.opp(ctl)].units.size()
		match cond["compare_units"]:
			"more": return ours > theirs
			"equal": return ours == theirs
			_: return ours < theirs
	if cond.get("all_resources_exhausted", false):
		return m.players[ctl].ready_resources() == 0
	if cond.has("hand_min"):
		return m.players[ctl].hand.size() >= int(cond["hand_min"])
	if cond.get("more_hand_cards", false):
		return m.players[ctl].hand.size() > m.players[m.opp(ctl)].hand.size()
	if cond.has("other_unit_aspects_min"):
		var seen := {}
		for unit in m.players[ctl].units:
			if unit.uid != ctx.get("src", 0):
				for aspect in unit.aspects():
					seen[aspect] = true
		return seen.size() >= int(cond["other_unit_aspects_min"])
	if cond.has("any_base_damage_min"):
		return m.players.any(func(player): return player.base.damage >= int(cond["any_base_damage_min"]))
	if cond.has("own_base_damage_min"):
		return m.players[ctl].base.damage >= int(cond["own_base_damage_min"])
	if cond.get("own_base_more_damaged", false):
		return m.players[ctl].base.damage > m.players[m.opp(ctl)].base.damage
	if cond.has("selected_min_damage"):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and selected.damage >= int(cond["selected_min_damage"])
	if cond.get("piloted", false):
		var host := m.card(ctx.get("src", 0))
		return host != null and host.upgrades.any(func(upgrade): return upgrade.has_trait("pilot"))
	if cond.get("upgraded", false):
		var source := m.card(ctx.get("src", 0))
		return source != null and not source.upgrades.is_empty()
	if cond.has("source_min_power"):
		var source := m.card(ctx.get("src", 0))
		return source != null and source.power() >= int(cond["source_min_power"])
	if cond.get("undamaged", false):
		var source := m.card(ctx.get("src", 0))
		return source != null and source.damage == 0
	if cond.get("exhausted", false):
		var source := m.card(ctx.get("src", 0))
		return source != null and source.exhausted
	if cond.has("base_trait"):
		return m.players[ctl].base.has_trait(cond["base_trait"])
	if cond.has("leader_or_base_aspect"):
		var player: PlayerState = m.players[ctl]
		return cond["leader_or_base_aspect"] in player.leader.aspects() or cond["leader_or_base_aspect"] in player.base.aspects()
	if cond.get("hand_card_revealed", false):
		return ctx.has("revealed")
	if cond.get("defeated_tokens", false):
		return int(ctx.get("effect_defeats", 0)) + int(ctx.get("defeated_credits", 0)) > 0
	if cond.get("effect_damaged", false):
		return int(ctx.get("damage_dealt", 0)) > 0
	if cond.get("matched_chosen_cost", false):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and selected.cost() == int(ctx.get("chosen_cost", -1))
	if cond.has("attached_name"):
		var upgrade := m.card(ctx.get("src", 0))
		return upgrade != null and upgrade.attached_to != null and upgrade.attached_to.name().to_lower() == cond["attached_name"]
	if cond.get("base_upgraded", false):
		return not m.players[ctl].base.upgrades.is_empty()
	if cond.has("fewer_units_in"):
		var arena: String = cond["fewer_units_in"]
		return m.players[ctl].units_in(arena).size() < m.players[m.opp(ctl)].units_in(arena).size()
	if cond.has("more_units_in"):
		var arena: String = cond["more_units_in"]
		return m.players[ctl].units_in(arena).size() > m.players[m.opp(ctl)].units_in(arena).size()
	if cond.get("other_friendly_unit_entered", false):
		var source := m.card(ctx.get("src", 0))
		return m.units_entered_this_phase[ctl].any(func(entry):
			return not source or entry != [source.uid, source.entry_serial])
	if cond.get("discarded_from_hand_or_deck", false):
		return m.discarded_from_hand_or_deck_this_phase[ctl]
	if cond.get("created_token_this_phase", false):
		return m.token_created_this_phase[ctl]
	if cond.get("no_other_units_attacked", false):
		var attacker: int = m.attack.get("a", ctx.get("src", 0))
		return not m.attacked_with.any(func(attackers): return attackers.any(func(uid): return uid != attacker))
	if cond.get("exactly_one_friendly_unit", false):
		return m.players[ctl].units.size() == 1
	if cond.get("revealed_shares_friendly_trait", false):
		var revealed := m.card(ctx.get("revealed", 0))
		return revealed != null and m.players[ctl].units.any(func(unit): return revealed.traits().any(unit.has_trait))
	if cond.get("selected_shares_other_friendly_trait", false):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and m.players[ctl].units.any(func(unit):
			return unit != selected and selected.traits().any(unit.has_trait))
	if cond.get("friendly_unit_shares_leader_trait", false):
		var ps: PlayerState = m.players[ctl]
		var leaders := ps.leaders()
		for unit in ps.units:
			if unit.is_leader_unit() and unit not in leaders:
				leaders.append(unit)
		return ps.units.any(func(unit):
			return not unit.is_leader_unit() and leaders.any(func(leader): return unit.traits().any(leader.has_trait)))
	if cond.get("discarded_matches_aspect", false):
		var discarded := m.card(ctx.get("discarded_uid", 0))
		return discarded != null and ctx.get("named_aspect", "") in discarded.aspects()
	if cond.has("unique_trait_card"):
		return m.trigger_sources().any(func(card):
			return card.controller == ctl and card.unique() and card.has_trait(cond["unique_trait_card"]))
	if cond.has("enemy_base_traits"):
		var enemy_base: CardInst = m.players[m.opp(ctl)].base
		return cond["enemy_base_traits"].any(func(trait_name): return enemy_base.has_trait(trait_name))
	if cond.has("enemy_cards_played_min"):
		return m.played_this_phase[m.opp(ctl)].size() >= int(cond["enemy_cards_played_min"])
	if cond.has("controls_name"):
		var title := str(cond["controls_name"]).to_lower()
		return m.trigger_sources().any(func(card): return card.controller == ctl and card.name().to_lower().replace("�", "é") == title)
	if cond.has("revealed_aspect"):
		var revealed := m.card(ctx.get("revealed", 0))
		return revealed != null and cond["revealed_aspect"] in revealed.aspects()
	if cond.has("revealed_kind_not"):
		var revealed := m.card(ctx.get("revealed", 0))
		return revealed != null and revealed.card_type() != cond["revealed_kind_not"]
	if cond.has("discarded_kind"):
		return ctx.get("discarded_kind", "") == cond["discarded_kind"]
	if cond.has("discarded_trait"):
		var discarded := m.card(ctx.get("discarded_uid", 0))
		return discarded != null and discarded.has_trait(cond["discarded_trait"])
	if cond.has("discarded_aspect"):
		var discarded := m.card(ctx.get("discarded_uid", 0))
		return discarded != null and cond["discarded_aspect"] in discarded.aspects()
	if cond.has("discarded_lacks_aspect"):
		var discarded := m.card(ctx.get("discarded_uid", 0))
		return discarded != null and cond["discarded_lacks_aspect"] not in discarded.aspects()
	if cond.get("discarded_shares_base_aspect", false):
		var discarded := m.card(ctx.get("discarded_uid", 0))
		return discarded != null and discarded.aspects().any(func(aspect): return aspect in m.players[ctl].base.aspects())
	if cond.has("discard_min"):
		return m.players[ctl].discard.size() >= int(cond["discard_min"])
	if cond.has("imperial_discard_keyword"):
		return m.players[ctl].discard.any(func(card):
			return card.card_type() == "unit" and card.has_trait("imperial") and card.has_kw(cond["imperial_discard_keyword"]))
	if cond.get("attacker_damaged_base", false):
		return ctx.get("combat", {}).get("attacker_damaged_base", false)
	if cond.get("attack_combat_base_damage", false):
		return int(ctx.get("combat", {}).get("base_combat_damage", 0)) > 0
	if cond.has("friendly_command_icons_min"):
		var icons := 0
		for card in m.trigger_sources():
			if card.controller == ctl and (card.in_play() or card.zone == "upgrade"):
				icons += card.aspects().count("command")
		return icons >= int(cond["friendly_command_icons_min"])
	if cond.get("friendly_upgrade_defeated", false):
		return m.friendly_upgrade_defeated_phase[ctl] == m.phase_serial
	if cond.get("gave_token_upgrade", false):
		return m.gave_token_upgrade_phase[ctl] == m.phase_serial
	if cond.get("enemy_has_resources", false):
		return not m.players[m.opp(ctl)].resources.is_empty()
	if cond.get("captive_cheaper", false):
		return ctx.get("captive_cheaper", false)
	if cond.get("initiative_unclaimed", false):
		return not m.tokens_claimed.has("initiative")
	if cond.has("friendly_entries_min"):
		return m.units_entered_this_phase[ctl].size() >= int(cond["friendly_entries_min"])
	if cond.has("source_min_upgrades_trait"):
		var source := m.card(ctx.get("src", 0))
		return source != null and source.upgrades.filter(
			func(upgrade): return upgrade.has_trait(cond["source_min_upgrades_trait"][0])).size() >= int(cond["source_min_upgrades_trait"][1])
	if cond.has("context_true"):
		return cond["context_true"].all(func(key): return ctx.get(key, false))
	if cond.get("opponent_has_hand", false):
		return not m.players[m.opp(ctl)].hand.is_empty()
	if cond.get("enemy_last_action_attack", false):
		var enemy_actions: int = m.actions_taken_this_phase[m.opp(ctl)]
		return enemy_actions > 0 and int(m.base_attacked_on_enemy_action[ctl]) == enemy_actions
	if cond.has("disclosed_aspect"):
		return cond["disclosed_aspect"] in ctx.get("disclosed_card_aspects", [])
	if cond.has("friendly_defeated_aspect"):
		return m.defeated_cards_this_phase[ctl].any(func(unit): return cond["friendly_defeated_aspect"] in unit.aspects())
	if cond.has("played_aspect"):
		return int(m.played_aspect_counts[ctl].get(cond["played_aspect"], 0)) > 0
	if cond.get("selected_enemy_unit", false) or cond.get("selected_in_play", false):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and (selected.controller != ctl if cond.get("selected_enemy_unit", false) else selected.in_play())
	if cond.get("source_in_play", false):
		var source := m.card(ctx.get("src", 0))
		return source != null and source.in_play()
	if cond.has("host_max_nonleader_cost"):
		var source := m.card(ctx.get("src", 0))
		var host := source.attached_to if source else null
		return host != null and host.in_play() and not host.is_leader_unit() and host.cost() <= int(cond["host_max_nonleader_cost"])
	if cond.has("remembered_trait"):
		var remembered := m.card(ctx.get(cond["remembered_trait"][0], 0))
		return remembered != null and remembered.has_trait(cond["remembered_trait"][1])
	if cond.get("selected_zero_nonleader", false):
		var unit := m.card(ctx.get("it", 0))
		return unit != null and unit.power() == 0 and not unit.is_leader_unit()
	if cond.get("base_healed", false):
		return m.players.any(func(player): return player.base.flags.get("last_healed_phase", -1) == m.phase_serial)
	if cond.has("friendly_keywords_min"):
		var keywords := {}
		for unit in m.players[ctl].units:
			for keyword in unit.keyword_list():
				keywords[keyword["k"]] = true
		return keywords.size() >= int(cond["friendly_keywords_min"])
	if cond.get("selected_keywords_exceed_experience", false):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and selected.keyword_list().size() > selected.upgrades.filter(
			func(upgrade): return upgrade.is_token and upgrade.name() == "Experience").size()
	if cond.get("selected_player_more_hand", false):
		return m.players[ctx.get("selected_player", ctl)].hand.size() > m.players[ctl].hand.size()
	if cond.get("selected_player_more_units", false):
		var unit := m.card(ctx.get("it", 0))
		return unit != null and m.players[unit.controller].units.size() > m.players[ctl].units.size()
	if cond.get("friendly_attacker_defeated", false):
		return m.friendly_attacker_defeat_phase[ctl] == m.phase_serial
	if cond.get("friendly_leader_left", false):
		return m.friendly_leader_departure_phase[ctl] == m.phase_serial
	if cond.get("opponent_paid_less", false):
		var played := m.card(ctx.get("subject", 0))
		return played != null and int(ctx.get("resources_paid", played.cost())) < played.cost()
	if cond.has("enemy_defeated_min"):
		return m.defeated_this_phase[m.opp(ctl)] >= int(cond["enemy_defeated_min"])
	if cond.get("indirect_damage_this_phase", false):
		return m.indirect_damage_phase[ctl] == m.phase_serial
	if cond.get("defeated_enemy_this_phase", false):
		return m.defeated_enemy_phase[ctl] == m.phase_serial
	if cond.get("source_discarded_this_phase", false):
		var source := m.card(ctx.get("src", 0))
		return source and source.flags.get("discarded_phase", -1) == m.phase_serial
	if cond.has("discard_has_aspect"):
		return m.players[ctl].discard.any(func(card): return cond["discard_has_aspect"] in card.aspects())
	if cond.has("selected_aspect"):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and cond["selected_aspect"] in selected.aspects()
	if cond.get("defeated_unit_had_upgrades", false):
		return int(ctx.get("defeated_upgrade_count", 0)) > 0
	if cond.get("defender_no_ready_resources", false):
		return m.players[_effect_player(m, "defending_player", ctx)].ready_resources() == 0
	if cond.has("selected_max_cost"):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and selected.cost() <= int(cond["selected_max_cost"])
	if cond.get("selected_leader", false):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and selected.is_leader()
	if cond.get("selected_unique", false):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and selected.unique()
	if cond.get("selected_defeated", false):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and m.defeated_cards_this_phase.any(func(cards): return selected in cards)
	if cond.get("selected_name_controlled", false):
		var selected := m.card(ctx.get("it", 0))
		return selected != null and m.players[ctl].units.any(func(unit): return unit.name() == selected.name())
	if cond.get("source_nonunique", false):
		var src := m.card(ctx.get("src", 0))
		return src != null and not src.unique()
	if cond.has("friendly_unit_any_aspect"):
		return m.players[ctl].units.any(func(unit):
			return unit.aspects().any(func(aspect): return aspect in cond["friendly_unit_any_aspect"]))
	if cond.has("friendly_unit_distinct_aspects_min"):
		return _effect_count(m, {"count_from": "friendly_unit_aspects"}, ctx, null, []) >= int(cond["friendly_unit_distinct_aspects_min"])
	if cond.has("control"):
		return candidates(m, cond["control"], ctx).size() >= int(cond.get("min", 1))
	if cond.get("enemy_defeated_this_phase", false):
		return m.defeated_this_phase[m.opp(ctl)] > 0
	if cond.get("leader_defeated_this_phase", false):
		return m.defeated_cards_this_phase.any(func(cards): return cards.any(func(card): return card.is_leader()))
	if cond.get("has_initiative", false):
		return m.initiative == ctl
	if cond.has("resource_count"):
		return m.players[ctl].resources.size() >= int(cond["resource_count"])
	if cond.get("indirect_base_hit", false):
		return ctx.get("indirect_base_hit", false)
	if cond.get("fewer_resources", false):
		return m.players[ctl].resources.size() < m.players[m.opp(ctl)].resources.size()
	if cond.get("fewer_hand_cards", false):
		return m.players[ctl].hand.size() < m.players[m.opp(ctl)].hand.size()
	if cond.get("both_arenas", false):
		if m.lando_space_campaign and m.card(int(ctx.get("src", 0))) and m.card(int(ctx["src"])).id == "JTL_003":
			return not m.players[ctl].units_in("space").is_empty()
		return m.players[ctl].units.any(func(u): return u.zone == "ground") and m.players[ctl].units.any(func(u): return u.zone == "space")
	if cond.has("sole_arena_control"):
		var arena: String = cond["sole_arena_control"]
		return not m.players[ctl].units_in(arena).is_empty() and m.players[m.opp(ctl)].units_in(arena).is_empty()
	if cond.has("enemy_arena_empty"):
		return m.players[m.opp(ctl)].units_in(cond["enemy_arena_empty"]).is_empty()
	if cond.has("attacked_trait"):
		var tr: String = cond["attacked_trait"]
		for uid in m.attacked_with[ctl]:
			if cond.get("attack_other_than_source", false) and uid == ctx.get("src", 0):
				continue
			var a := m.card(uid)
			if a and (tr == "" or a.has_trait(tr)) and (not cond.get("attacked_non_token", false) or not a.is_token) \
					and (not cond.get("attacked_token", false) or a.is_token):
				return true
		return false
	if cond.has("played_trait"):
		var tr2: String = cond["played_trait"]
		for c in m.played_this_phase[ctl]:
			if cond.get("played_other_than_source", false) and c.uid == ctx.get("src", 0):
				continue
			if tr2 == "" or c.has_trait(tr2) or tr2 in c.aspects() or (tr2 == "non-unit force" and c.card_type() != "unit" and c.has_trait("force")):
				return true
		return false
	if cond.has("friendly_defeated_trait"):
		var tr3: String = cond["friendly_defeated_trait"]
		for c in m.defeated_cards_this_phase[ctl]:
			if tr3 == "" or c.has_trait(tr3) or tr3 in c.aspects():
				return true
		return false
	if cond.has("friendly_defeated_min"):
		return m.defeated_cards_this_phase[ctl].size() >= int(cond["friendly_defeated_min"])
	if cond.get("self_damaged", false):
		var src := m.card(ctx.get("src", 0))
		return src != null and src.damage > 0
	if cond.has("selected_trait") or cond.get("selected_damaged", false):
		var selected := m.card(ctx.get("it", 0))
		if not selected:
			return false
		if cond.has("selected_trait"):
			return selected.has_trait(cond["selected_trait"])
		return selected.damage > 0
	return true


static func upgrade_targets(m: Match, p: int, up: CardInst, piloting := false) -> Array:
	var out: Array = []
	if piloting:
		for unit in m.players[p].units:
			if not unit.has_trait("vehicle"):
				continue
			var pilots := 0
			var slots := 1 + int(up.data["pilot"].get("extra_slot", false))
			if unit.abilities_with("constant").any(func(a): return a.get("flag") == "extra_pilot"):
				slots += 1
			for attached in unit.upgrades:
				if attached.has_trait("pilot"):
					pilots += 1
					slots += int(attached.data.get("pilot", {}).get("extra_slot", false))
			if up.data["pilot"].has("flip_cost") and pilots > 0:
				continue
			if pilots < slots:
				out.append(unit)
		return out
	if up.has_kw("fortify"):
		return [m.players[p].base]
	var txt: String = up.data.get("text", "").to_lower()
	for u in m.all_units():
		var eligible := true
		for restriction in up.data.get("abilities", []):
			if restriction.get("trigger") == "attach_restriction" and not matches(m, u, restriction["target"], {"ctl": p, "src": up.uid}):
				eligible = false
		if not eligible:
			continue
		if txt.find("attach to a non-vehicle unit") >= 0 and u.has_trait("vehicle"):
			continue
		if txt.find("attach to a vehicle unit") >= 0 and not u.has_trait("vehicle"):
			continue
		if txt.find("attach to a friendly unit") >= 0 and u.controller != p:
			continue
		if txt.find("attach to a non-leader unit") >= 0 and u.is_leader_unit():
			continue
		if u.flags.get("untargetable", false) and u.controller != p:
			continue
		out.append(u)
	return out


static func _ask(m: Match, ctx: Dictionary, kind: String, prompt: String, options: Array, mn: int, mx: int, e := {}, who := -1) -> void:
	var op: String = e.get("op", "")
	var hostile := op in HOSTILE_OPS or (op == "buff" and (int(e.get("p", 0)) < 0 or int(e.get("h", 0)) < 0))
	m.pending = {
		"player": ctx.get("ctl", 0) if who < 0 else who, "kind": kind, "prompt": prompt,
		"options": options, "min": mn, "max": mx, "src": ctx.get("src", 0),
		"op": op, "hostile": hostile, "effect": e,
	}


static func _label(ctx: Dictionary, e: Dictionary) -> String:
	var txt: String = ctx.get("text", "")
	if txt != "":
		return ("%s — %s" % [ctx.get("name", ""), txt]) if ctx.has("name") else txt
	return str(e.get("op", "choose")).capitalize()


# ---------------------------------------------------------------- composite ops

static func covers_aspects(m: Match, cards: Array, aspects: Array) -> bool:
	var needed := aspects.duplicate()
	for uid in cards:
		var card := m.card(uid)
		if card == null or card.zone != "hand":
			continue
		for aspect in card.aspects():
			needed.erase(aspect)
	return needed.is_empty()


static func _disclose(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var ctl := _effect_player(m, e.get("who", "self"), ctx)
	if ctx.has("_choice"):
		var selected: Array = ctx["_choice"]
		ctx.erase("_choice")
		ctx["did"] = not selected.is_empty()
		ctx["disclosed_card_aspects"] = []
		if selected.is_empty():
			return DONE
		var names := PackedStringArray()
		for uid in selected:
			names.append(m.card(uid).title())
			ctx["disclosed_card_aspects"].append_array(m.card(uid).aspects())
		m._log("%s disclosed %s." % [m.players[ctl].display_name, ", ".join(names)])
		m.player_trigger(ctl, "hand_revealed_or_discarded", {"count": selected.size()})
		if not m.players[m.opp(ctl)].is_ai:
			m.push_frame([{"op": "_acknowledge_disclosure", "cards": selected}], {"ctl": m.opp(ctl)})
		return DONE
	var aspects: Array = e.get("aspects", [])
	var options: Array = []
	for card in m.players[ctl].hand:
		if (e.has("kind") and card.card_type() == e["kind"]) or card.aspects().any(func(aspect): return aspect in aspects):
			options.append(card.uid)
	if options.is_empty() or (not e.get("any_aspect", false) and not covers_aspects(m, options, aspects)):
		ctx["did"] = false
		return DONE
	var prompt := "Reveal %s among cards in your hand" % ", ".join(aspects.map(func(aspect): return aspect.capitalize()))
	if e.has("kind"):
		prompt = "Reveal an %s from your hand" % e["kind"]
	_ask(m, ctx, "disclose", prompt, options, 0 if e.get("optional", false) else 1,
		mini(options.size(), int(e.get("max_cards", maxi(1, aspects.size())))), e, ctl)
	return SUSPEND


static func _indirect_damage(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var ctl: int = ctx.get("ctl", 0)
	var src := m.card(ctx.get("src", 0))
	if not ctx.has("_indirect"):
		var recipient := m.opp(ctl)
		match e.get("player", "opponent"):
			"choose":
				if not ctx.has("_choice"):
					_ask(m, ctx, "option", "Choose who receives indirect damage", [0, 1], 1, 1, e)
					m.pending["labels"] = [m.players[recipient].display_name, m.players[ctl].display_name]
					return SUSPEND
				if int(ctx["_choice"][0]) == 1:
					recipient = ctl
				ctx.erase("_choice")
			"defender":
				var defender := m.card(m.attack.get("t", 0))
				if defender:
					recipient = defender.controller
			"selected_controller":
				recipient = _effect_player(m, "selected_controller", ctx)
				if recipient < 0:
					return DONE
		var amount := int(e.get("n", 0))
		if e.has("capital_ship_amount") and m.players[ctl].units.any(func(unit): return unit.has_trait("capital ship")):
			amount = int(e["capital_ship_amount"])
		if e.get("underworld_bonus", false) and src and src.has_trait("underworld"):
			amount += 1
		match e.get("amount", ""):
			"source_power":
				amount = src.power(m.attack.get("a", 0) == src.uid) if src else 0
			"selected_power":
				var selected := m.card(ctx.get("it", 0))
				amount = selected.power(m.attack.get("a", 0) == selected.uid) if selected else 0
			"friendly_vehicles":
				amount = m.players[ctl].units.filter(func(unit): return unit.has_trait("vehicle")).size()
		var chooser := recipient
		if src and src.abilities_with("constant").any(func(a): return a.get("flag") == "assign_unit_indirect"):
			chooser = ctl
		if recipient != ctl:
			for card in m.trigger_sources():
				if card.controller != ctl:
					continue
				for ability in card.abilities_with("constant"):
					match ability.get("flag", ""):
						"assign_indirect": chooser = ctl
						"increase_indirect": amount += 1
		ctx["_indirect"] = {"remaining": amount, "recipient": recipient, "chooser": chooser, "assigned": {}}
	var state: Dictionary = ctx["_indirect"]
	var assigned: Dictionary = state["assigned"]
	if ctx.has("_choice"):
		var uid: int = ctx["_choice"][0]
		assigned[uid] = int(assigned.get(uid, 0)) + 1
		state["remaining"] -= 1
		ctx.erase("_choice")
	var ps: PlayerState = m.players[state["recipient"]]
	if state["remaining"] > 0:
		var options := [ps.base.uid]
		for unit in ps.units:
			if unit != ps.base and unit.remaining_hp() > int(assigned.get(unit.uid, 0)):
				options.append(unit.uid)
		if options.size() > 1:
			var allocations := PackedStringArray()
			for uid in assigned:
				allocations.append("%s %d" % [m.card(uid).name(), assigned[uid]])
			var prompt := "Assign indirect damage · %d left" % state["remaining"]
			if not allocations.is_empty():
				prompt += "\n" + ", ".join(allocations)
			_ask(m, ctx, "damage_assignment", prompt, options, 1, 1, e, state["chooser"])
			m.pending["hostile"] = state["chooser"] != state["recipient"]
			m.pending["assigned"] = assigned.duplicate()
			return SUSPEND
		assigned[ps.base.uid] = int(assigned.get(ps.base.uid, 0)) + int(state["remaining"])
	ctx["indirect_base_hit"] = false
	ctx["indirect_units"] = []
	var packets: Array = []
	for uid in assigned:
		var target := m.card(uid)
		packets.append(damage_packet(target, assigned[uid], src, true))
	ctx["did"] = not assigned.is_empty()
	ctx.erase("_indirect")
	queue_damage(m, packets, {"indirect": true}, [], ctx)
	return DONE


static func _discard(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var ctl: int = ctx.get("ctl", 0)
	ctx.erase("discarded_cost")
	ctx.erase("discarded_kind")
	ctx.erase("discarded_uid")
	var who := _effect_player(m, e.get("who", "self"), ctx)
	if who < 0:
		ctx["did"] = false
		return DONE
	var ps: PlayerState = m.players[who]
	if e.get("random", false):
		ctx["did"] = not ps.hand.is_empty()
		for i in mini(int(e.get("n", 1)), ps.hand.size()):
			var card: CardInst = ps.hand.pop_at(m.rng.randi_range(0, ps.hand.size() - 1))
			ctx["discarded_kind"] = card.card_type()
			ctx["discarded_uid"] = card.uid
			m.discard_from_hand_or_deck(who, card)
		if ctx["did"]:
			m.player_trigger(who, "hand_revealed_or_discarded")
		return DONE
	if ctx.has("_choice"):
		var selected: Array = ctx["_choice"]
		ctx["hand_discard_count"] = selected.size()
		for uid in selected:
			var c := m.card(uid)
			ctx["discarded_cost"] = c.cost()
			ctx["discarded_kind"] = c.card_type()
			ctx["discarded_uid"] = c.uid
			m.discard_from_hand_or_deck(who, c)
		ctx.erase("_choice")
		ctx["did"] = not selected.is_empty()
		if ctx["did"]:
			m.player_trigger(who, "hand_revealed_or_discarded")
		return DONE
	if ps.hand.is_empty():
		ctx["did"] = false
		return DONE
	var uids: Array = []
	var kind: String = e.get("kind", "card")
	for c in ps.hand:
		if e.get("named_card_only", false) and c.name().to_lower() != ctx.get("named_card", ""):
			continue
		if e.has("name") and c.name().to_lower() != e["name"]:
			continue
		if e.get("exclude_source", false) and c.uid == ctx.get("src", 0):
			continue
		if e.has("aspect") and not e["aspect"] in c.aspects():
			continue
		if kind == "non-unit" and c.card_type() == "unit":
			continue
		if kind not in ["card", "non-unit"] and c.card_type() != kind:
			continue
		if e.has("trait") and not c.has_trait(e["trait"]):
			continue
		if e.get("shares_aspect_with_selected", false):
			var selected := m.card(ctx.get("it", 0))
			if selected == null or not c.aspects().any(func(aspect): return aspect in selected.aspects()):
				continue
		if c.cost() >= int(e.get("min_cost", 0)) and (not e.get("unit_only", false) or c.card_type() == "unit"):
			uids.append(c.uid)
	var look: bool = e.get("look_at_hand", false)
	if e.get("reveal_hand", false):
		m.player_trigger(who, "hand_revealed_or_discarded")
	if (uids.is_empty() and not look) or (e.get("require_full_count", false) and uids.size() < int(e.get("n", 1))):
		ctx["did"] = false
		return DONE
	var n := mini(int(e.get("n", 1)), uids.size())
	if e.get("any_number", false):
		n = uids.size()
	if e.has("keep"):
		n = maxi(0, uids.size() - int(e["keep"]))
		if n == 0:
			ctx["did"] = false
			return DONE
		if int(e["keep"]) == 0:
			ctx["_choice"] = uids
			return _discard(m, e, ctx)
	var chooser := _effect_player(m, e["chooser"], ctx) if e.has("chooser") else who
	var prompt := "Discard %d card(s)" % n
	if look:
		prompt = "Choose a card to discard from the opponent’s hand" if n > 0 else "Look at the opponent’s hand"
	_ask(m, ctx, "hand", prompt,  uids, 0 if e.get("allow_decline", false) or e.get("any_number", false) or (e.get("chooser") == "self" and e.get("optional", false)) else n, n, e, chooser)
	if look:
		m.pending["reveal"] = ps.hand.map(func(card): return card.uid)
	return SUSPEND


static func _effect_player(m: Match, who: String, ctx: Dictionary) -> int:
	var ctl: int = ctx.get("ctl", 0)
	match who:
		"opponent": return m.opp(ctl)
		"defending_player":
			var defender := m.card(m.attack.get("t", 0))
			return defender.controller if defender else m.opp(ctl)
		"selected_player": return int(ctx.get("selected_player", -1))
		"subject_player": return int(ctx.get("subject_player", -1))
		"selected_controller":
			var selected := m.card(ctx.get("it", 0))
			return selected.controller if selected else -1
		"selected_owner":
			var selected := m.card(ctx.get("it", 0))
			return selected.owner if selected else -1
	return ctl


static func _choose_captive(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	if ctx.has("_choice"):
		var picked: Array = ctx["_choice"]
		ctx.erase("_choice")
		ctx["did"] = false
		if not picked.is_empty():
			var unit := m.card(picked[0])
			if e.get("discard", false):
				if m.unlink_captive(unit):
					unit.controller = unit.owner
					m.discard_from_hand_or_deck(unit.owner, unit)
					ctx["did"] = true
			else:
				ctx["did"] = m.rescue_captive(unit)
		return DONE
	var options: Array = []
	if e.get("selected_guard", false) or e.get("source_guard", false):
		var guard := m.card(ctx.get("src" if e.get("source_guard", false) else "it", 0))
		if guard and guard.in_play():
			options.append_array(guard.flags.get("captives", []))
	elif e.get("friendly_guard", false):
		for guard in m.players[ctx["ctl"]].units:
			options.append_array(guard.flags.get("captives", []))
	elif e.get("any_guard", false):
		for guard in m.all_units():
			options.append_array(guard.flags.get("captives", []))
		for player in m.players:
			if not player.base.in_play():
				options.append_array(player.base.flags.get("captives", []))
	var chooser := _effect_player(m, e.get("chooser", "self"), ctx)
	if e.get("owned_only", false):
		options = options.filter(func(uid): return m.card(uid).owner == chooser)
	if options.is_empty():
		ctx["did"] = false
		return DONE
	_ask(m, ctx, "search", "Choose a captured card to discard" if e.get("discard", false) else "Choose a captured card to rescue",
		options, 0 if e.get("optional", false) else 1, 1, e, chooser)
	m.pending["hidden_cards"] = not e.get("owned_only", false)
	return SUSPEND


static func _choose_host_upgrades(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var all_non_unique: bool = e.get("all_non_unique", false)
	var eligible := func(unit: CardInst) -> Array:
		return unit.upgrades.filter(func(upgrade): return not all_non_unique or not upgrade.unique())
	if not ctx.has("_choice"):
		var hosts := m.all_units().filter(func(unit): return not eligible.call(unit).is_empty())
		if hosts.is_empty():
			ctx["did"] = false
			return DONE
		_ask(m, ctx, "target", "Choose a unit with upgrades", hosts.map(func(unit): return unit.uid),
			0 if e.get("optional", false) else 1, 1, e)
		return SUSPEND
	var choice: Array = ctx["_choice"]
	ctx.erase("_choice")
	if ctx.erase("_choosing_host_upgrades"):
		for uid in choice:
			m.defeat(m.card(uid))
		ctx["did"] = not choice.is_empty()
		return DONE
	if choice.is_empty():
		ctx["did"] = false
		return DONE
	var upgrades: Array = eligible.call(m.card(choice[0]))
	if all_non_unique:
		for upgrade in upgrades:
			m.defeat(upgrade)
		ctx["did"] = not upgrades.is_empty()
		return DONE
	ctx["_choosing_host_upgrades"] = true
	_ask(m, ctx, "target", "Choose any number of upgrades to defeat", upgrades.map(func(upgrade): return upgrade.uid),
		0, upgrades.size(), e)
	return SUSPEND


static func _choose_resources(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var ctl: int = ctx["ctl"]
	var exhaust: bool = e.get("exhaust", false)
	var toggle: bool = e.get("toggle", false)
	if ctx.has("_choice"):
		var chosen: Array = ctx["_choice"]
		for uid in chosen:
			var resource := m.card(uid)
			m.exhaust(resource, not resource.exhausted if toggle else exhaust)
		ctx["did"] = not chosen.is_empty()
		ctx.erase("_choice")
		return DONE
	var options: Array = []
	for player in m.players:
		if (e["side"] == "friendly" and player.index != ctl) or (e["side"] == "enemy" and player.index == ctl):
			continue
		for resource in player.resources:
			if toggle or resource.exhausted != exhaust:
				options.append(resource.uid)
	if options.is_empty():
		ctx["did"] = false
		return DONE
	var multiplier := _effect_count(m, e, ctx, m.card(ctx.get("src", 0)), []) if e.has("count_from") or e.has("count_targets") else 1
	var requested := int(e.get("n", 1)) * multiplier
	var maximum := mini(requested, options.size())
	if maximum == 0:
		ctx["did"] = false
		return DONE
	var minimum := 0 if e.get("optional", false) else maximum
	var prompt := "Choose a resource to exhaust or ready" if toggle else ("Choose resources to exhaust" if exhaust else "Choose resources to ready")
	_ask(m, ctx, "resource", prompt, options, minimum, maximum, e)
	m.pending["hidden_cards"] = true
	return SUSPEND


static func _inspect_enemy_resources(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var enemy: PlayerState = m.players[m.opp(ctx["ctl"])]
	if ctx.has("_choice") and ctx.has("inspected_resource_ids"):
		var picked: Array = ctx["_choice"]
		ctx.erase("_choice")
		ctx.erase("inspected_resource_ids")
		if not picked.is_empty():
			m.defeat_resource(m.card(picked[0]), enemy.index)
			if not enemy.deck.is_empty():
				m.move_to_resources(enemy.index, enemy.deck[0], false)
		return DONE
	if ctx.has("_choice"):
		var revealed: Array = ctx["_choice"]
		ctx.erase("_choice")
		ctx["inspected_resource_ids"] = revealed
		_ask(m, ctx, "search", "Defeat one of these resources?", revealed, 0, 1, e)
		m.pending["reveal"] = revealed
		return SUSPEND
	var options := enemy.resources.map(func(resource): return resource.uid)
	if options.is_empty():
		return DONE
	var count := mini(int(e["n"]), options.size())
	_ask(m, ctx, "resource", "Choose enemy resources to inspect", options, count, count, e)
	m.pending["hidden_cards"] = true
	return SUSPEND


static func _assign_unit_damage(m: Match, ctx: Dictionary) -> int:
	var player: int = ctx["ctl"]
	var enemies: Array = m.players[m.opp(player)].units.map(func(unit): return unit.uid)
	var friendly: Array = m.players[player].units.map(func(unit): return unit.uid)
	if enemies.is_empty() or friendly.is_empty():
		return DONE
	if not ctx.has("damage_dealers"):
		if friendly.size() > enemies.size() and not ctx.has("_choice"):
			_ask(m, ctx, "target", "Choose which friendly units deal damage", friendly, enemies.size(), enemies.size(), {"op": "select"})
			return SUSPEND
		ctx["damage_dealers"] = ctx.get("_choice", friendly)
		ctx.erase("_choice")
		ctx["damage_recipients"] = []
	var recipients: Array = ctx["damage_recipients"]
	var dealers: Array = ctx["damage_dealers"]
	if ctx.has("_choice"):
		recipients.append(ctx["_choice"][0])
		ctx.erase("_choice")
	if recipients.size() < dealers.size():
		var next := m.card(dealers[recipients.size()])
		var options := enemies.filter(func(uid): return uid not in recipients)
		_ask(m, ctx, "target", "Choose a different enemy for %s to damage" % next.name(), options, 1, 1, {"op": "damage"})
		return SUSPEND
	var packets: Array = []
	for index in recipients.size():
		packets.append(damage_packet(m.card(recipients[index]), 1, m.card(dealers[index])))
	queue_damage(m, packets, {}, [], ctx)
	return DONE


static func _offer_revealed_play(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var revealed := m.card(ctx.get("revealed", 0))
	if not revealed or revealed.zone != "deck":
		return DONE
	if not ctx.has("revealed_player"):
		if not ctx.has("_choice"):
			_ask(m, ctx, "option", "Choose who may play %s" % revealed.name(), [0, 1], 1, 1, e)
			m.pending["labels"] = m.players.map(func(player): return player.display_name)
			return SUSPEND
		ctx["revealed_player"] = ctx["_choice"][0]
		ctx.erase("_choice")
	var p: int = ctx["revealed_player"]
	var options := {"free": true}
	var modes := _hand_play_modes(m, p, revealed, {"kind": "card"}, options)
	if modes.is_empty():
		return DONE
	if not ctx.has("_choice"):
		var choices := [0] # decline
		var labels := ["Leave on top"]
		for piloting in modes:
			choices.append(2 if piloting else 1)
			labels.append("Play as Pilot" if piloting else "Play for free")
		_ask(m, ctx, "option", "Play %s for free?" % revealed.name(), choices, 1, 1, e, p)
		m.pending["labels"] = labels
		m.pending["reveal"] = [revealed.uid]
		return SUSPEND
	var chosen: int = ctx["_choice"][0]
	ctx.erase("_choice")
	if chosen != 0:
		m.players[revealed.owner].deck.erase(revealed)
		revealed.zone = "limbo"
		m.push_frame([{"op": "token", "name": "credit", "n": revealed.cost()}], {"ctl": m.opp(p), "src": ctx.get("src", 0)})
		m._play_card(p, revealed, false, options.merged({"piloting": chosen == 2}, true))
	return DONE


static func _choose_friendly_abilities(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	if ctx.has("_choice"):
		var selection: Array = ctx["_choice"]
		var options: Array = ctx["friendly_ability_options"]
		selection.reverse()
		ctx.erase("_choice")
		ctx.erase("friendly_ability_options")
		for index in selection:
			m.push_ability(options[index][0], options[index][1])
		return DONE
	var possibilities: Array = []
	var labels: Array = []
	for unit in m.players[ctx["ctl"]].units:
		if not unit.has_trait(e["trait"]):
			continue
		for ability in unit.abilities_with(e["trigger"]):
			if m._ability_available(unit, ability):
				possibilities.append([unit, ability])
				labels.append("%s · %s" % [unit.name(), ability["text"]])
	if possibilities.is_empty():
		return DONE
	ctx["friendly_ability_options"] = possibilities
	_ask(m, ctx, "option", "Choose abilities in the order to resolve them", range(labels.size()), 0, labels.size(), e)
	m.pending["labels"] = labels
	return SUSPEND


static func _scry(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var ps: PlayerState = m.players[_effect_player(m, e.get("who", "self"), ctx)]
	if ctx.has("_choice"):
		for uid in ctx["_choice"]:
			var c := m.card(uid)
			if e.get("discard", false):
				m.discard_from_hand_or_deck(ps.index, c)
			else:
				ps.deck.erase(c)
				ps.deck.append(c)
		ctx.erase("_choice")
		ctx["did"] = true
		return DONE
	if ps.deck.is_empty():
		return DONE
	var top: Array = []
	for i in mini(int(e.get("n", 1)), ps.deck.size()):
		top.append(ps.deck[i].uid)
	if e.get("discard", false):
		_ask(m, ctx, "scry", "Pick a card to discard", top, 1, 1, e)
	else:
		_ask(m, ctx, "scry", "Choose cards to put on the bottom of your deck", top, 0, top.size(), e)
	m.pending["reveal"] = top
	return SUSPEND


static func _search(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var ps: PlayerState = m.players[_effect_player(m, e.get("who", "self"), ctx)]
	var limit := int(e.get("n", 5))
	if e.get("search_count_from_allocated", false):
		limit *= int(ctx.get("allocated_amount", 0))
	if e.get("search_count_from_defeats", false):
		limit = int(m.defeated_this_phase[0]) + int(m.defeated_this_phase[1])
	var source := m.card(ctx.get("src", 0))
	if e.has("n_if_unique") and source and source.unique():
		limit = int(e["n_if_unique"])
	for unit in ps.units:
		for ability in unit.abilities_with("constant"):
			if ability.get("flag") == "double_deck_search":
				limit = mini(limit * 2, ps.deck.size())
	var n := ps.deck.size() if e.get("whole_deck", false) else mini(limit, ps.deck.size())
	if n == 0:
		ctx["did"] = false
		return DONE
	var top: Array = ps.deck.slice(0, n)
	var play := e.has("play")
	var play_options: Dictionary = e.get("play", {})
	if e.has("host_from"):
		var host := m.card(ctx.get(e["host_from"], 0))
		if not host or not host.in_play():
			ctx["did"] = false
			return DONE
		play_options = play_options.merged({"target": host}, true)
	var destination: String = e.get("destination", "hand")
	if destination == "discard":
		ctx["searched_discard_ids"] = []
	if ctx.has("_choice"):
		var plays: Array = []
		var to_top: Array = []
		var drawn := 0
		ctx["it"] = ctx["_choice"][0] if not ctx["_choice"].is_empty() else 0
		for uid in ctx["_choice"]:
			var c := m.card(uid)
			ps.deck.erase(c)
			if play:
				c.zone = "limbo"
				plays.append({"op": "_play_searched_card", "uid": uid, "options": play_options})
			elif destination == "deck_top":
				c.zone = "limbo"
				to_top.append(c)
				m.events.append({"t": "reveal_top", "uid": uid})
			elif destination == "resource":
				m.move_to_resources(ps.index, c, true)
			elif destination == "discard":
				m.discard_from_hand_or_deck(ps.index, c)
				ctx["searched_discard_ids"].append(uid)
			else:
				c.zone = "hand"
				ps.hand.append(c)
				m.events.append({"t": "draw", "p": ps.index, "uid": uid, "reveal": e.get("reveal_selected", true)})
				m.on_card_drawn(c)
				drawn += 1
		if e.get("whole_deck", false):
			m._shuffle(ps.deck)
		else:
			var remaining := top.filter(func(c): return c.zone == "deck")
			if e.get("discard_rest", false):
				for c in remaining:
					m.discard_from_hand_or_deck(ps.index, c)
			else:
				for c in remaining:
					ps.deck.erase(c)
				m._shuffle(remaining)
				ps.deck.append_array(remaining)
		to_top.reverse()
		for card in to_top:
			card.zone = "deck"
			ps.deck.push_front(card)
		ctx.erase("_choice")
		if drawn > 0:
			m.on_cards_drawn(ps.index, drawn)
		if not plays.is_empty():
			if e.has("damage_played"):
				plays.append({"op": "_damage_searched_units", "n": e["damage_played"]})
			m.push_frame(plays, {"ctl": ps.index, "src": ctx.get("src", 0), "played_entries": {}})
		ctx["did"] = true
		return DONE
	var f: Dictionary = e.get("filter", {})
	if e.get("share_selected_trait", false):
		var selected := m.card(ctx.get("it", 0))
		f = f.duplicate()
		f["traits_any"] = selected.traits() if selected else []
	if e.get("max_from_source_power", false):
		f = f.duplicate()
		f["max_cost"] = source.power() if source else 0
	var ok: Array = []
	for card in top:
		if not _search_matches(card, f, ps.units):
			continue
		if play:
			if m.card_play_prohibited(ps.index, card):
				continue
			if card.card_type() == "unit" and not m.arena_for(card) in m.rules.arenas:
				continue
			if card.card_type() == "upgrade" and upgrade_targets(m, ps.index, card).is_empty():
				continue
			if e.has("host_from") and play_options["target"] not in upgrade_targets(m, ps.index, card):
				continue
			if m.minimum_play_cost(ps.index, card, false, play_options) > ps.available():
				continue
		if card.cost() <= int(e.get("combined_cost", 9999)):
			ok.append(card.uid)
	var reveal: Array = []
	for c in top:
		reveal.append(c.uid)
	var maximum := mini(int(e.get("count", 1)), ok.size())
	var minimum := maximum if e.get("required", false) else 0
	if e.get("reveal_all", false):
		for uid in reveal:
			m.events.append({"t": "reveal_top", "uid": uid, "p": ps.index})
		if maximum == 0:
			ctx["_choice"] = []
			return _search(m, e, ctx)
	var prompt := "Choose up to %d card(s) to draw" % maximum
	if minimum == 1:
		prompt = "Choose a unit to draw"
	if play:
		prompt = "Choose up to %d card(s) to play" % maximum
	elif destination == "deck_top":
		prompt = "Choose up to %d cards for the top of your deck, in order" % maximum
	elif destination == "resource":
		prompt = "Choose a card to resource"
	_ask(m, ctx, "search", prompt, ok, minimum, maximum, e, ps.index)
	m.pending["reveal"] = reveal
	return SUSPEND


static func _search_matches(card: CardInst, filter: Dictionary, units: Array) -> bool:
	if filter.has("any_of"):
		return filter["any_of"].any(func(option): return _search_matches(card, option, units))
	var kind: String = filter.get("kind", "card")
	if kind == "non-unit" and card.card_type() == "unit":
		return false
	if kind not in ["card", "non-unit"] and card.card_type() != kind:
		return false
	if filter.has("keyword") and not card.has_kw(filter["keyword"]):
		return false
	if filter.has("trait") and not card.has_trait(filter["trait"]):
		return false
	if filter.has("traits_any") and not filter["traits_any"].any(card.has_trait):
		return false
	var aspects := card.aspects()
	if filter.has("aspect") and not filter["aspect"] in aspects:
		return false
	if filter.has("aspects_any") and not filter["aspects_any"].any(func(aspect): return aspect in aspects):
		return false
	if filter.has("shared_aspect") and not units.any(func(unit): return unit.aspects().any(func(aspect): return aspect in aspects)):
		return false
	if filter.has("shared_trait") and not units.any(func(unit): return unit.traits().any(card.has_trait)):
		return false
	if filter.has("arena") and card.arena() != filter["arena"]:
		return false
	return card.cost() <= int(filter.get("max_cost", 9999)) and card.cost() >= int(filter.get("min_cost", 0))


static func selection_cost(m: Match, ids: Array) -> int:
	var total := 0
	for id in ids:
		total += m.card(id).cost()
	return total


static func selection_hp(m: Match, ids: Array) -> int:
	var total := 0
	for id in ids:
		total += maxi(0, m.card(id).remaining_hp())
	return total


static func selection_allowed(m: Match, ids: Array, effect: Dictionary) -> bool:
	if effect.has("combined_power") and selection_power(m, ids) > int(effect["combined_power"]):
		return false
	if effect.get("require_full_count", false) and not ids.is_empty() and ids.size() != int(effect["n"]):
		return false
	if effect.has("combined_cost") and selection_cost(m, ids) > int(effect["combined_cost"]):
		return false
	if effect.has("combined_hp") and selection_hp(m, ids) > int(effect["combined_hp"]):
		return false
	if effect.get("same_selection_arena", false) and ids.size() > 1:
		var arena := m.card(ids[0]).zone
		if not ids.all(func(id): return m.card(id).zone == arena):
			return false
	if effect.get("shared_selection_trait", false) and ids.size() > 1:
		return m.card(ids[0]).traits().any(func(trait_name):
			return ids.all(func(id): return m.card(id).has_trait(trait_name)))
	if effect.get("different_selection_names", false):
		var names := {}
		for uid in ids:
			var name := m.card(uid).name().to_lower()
			if names.has(name):
				return false
			names[name] = true
	return true


static func selection_power(m: Match, ids: Array) -> int:
	var total := 0
	for uid in ids:
		var unit := m.card(uid)
		if unit:
			total += unit.power()
	return total


static func _attack_with(m: Match, e: Dictionary, ctx: Dictionary, attackers: Array) -> int:
	var selector: Dictionary = e.get("t", {})
	var modifiers: Array = selector.get("attack_modifiers", [])
	# Step 2: pick the target for the chosen attacker.
	if ctx.has("_attacker"):
		var a := m.card(ctx["_attacker"])
		if ctx.has("_choice"):
			var tgt := m.card(ctx["_choice"][0])
			ctx.erase("_choice")
			ctx.erase("_attacker")
			ctx["it"] = a.uid
			ctx["attack_defender"] = tgt.uid
			a.mods.append_array(modifiers)
			var bonus := 0
			var defending: PlayerState = m.players[tgt.controller]
			match e.get("power_scale", ""):
				"hand": bonus = m.players[a.controller].hand.size()
				"defenders": bonus = defending.units.size()
				"defenders_in_arena": bonus = defending.units_in(a.zone).size()
			if bonus > 0:
				a.mods.append({"p": bonus, "dur": "attack"})
			if e.get("prevent_attack_damage", false):
				a.mods.append({"prevent_all_damage": true, "dur": "attack"})
			if e.get("prevent_attack_combat", false):
				a.mods.append({"prevent_combat_damage": true, "dur": "attack"})
			if e.has("grant_attack_ability"):
				a.grant_modifier({"abilities": [e["grant_attack_ability"]], "dur": "attack"})
			if e.get("redirect_excess", false):
				a.mods.append({"redirect_excess": true, "dur": "attack"})
			if e.get("copy_searched_unit", false):
				var searched: Array = ctx.get("searched_discard_ids", [])
				if not searched.is_empty():
					var copied := m.card(searched[0])
					a.grant_modifier({"abilities": copied.abilities().duplicate(true), "dur": "attack"})
					for keyword in copied.keyword_list():
						a.grant_modifier({"kw": keyword["k"], "v": keyword["v"], "dur": "attack"})
			if e.get("swap_raid_restore", false):
				a.mods.append({"swap_raid_restore": true, "dur": "attack"})
			for pre in e.get("pre", []):
				if not condition(m, pre.get("if", {}), ctx):
					continue
				if pre.get("op") == "buff":
					var recipient := tgt if pre.get("t", {}).get("s") == "defender" else a
					recipient.mods.append({"p": int(pre.get("p", 0)), "h": int(pre.get("h", 0)), "dur": "attack"})
				elif pre.get("op") == "gain_kw":
					a.grant_modifier({"kw": pre["kw"], "v": int(pre.get("v", 1)), "dur": "attack"})
			if e.get("first_strike", false):
				a.grant_modifier({"abilities": [{"trigger": "constant", "flag": "first_strike"}], "dur": "attack"})
			if e.get("defender_damage_bonus", false) and tgt.in_play():
				a.mods.append({"p": tgt.damage, "dur": "attack"})
			if e.get("blank_defender", false) and tgt.in_play():
				tgt.mods.append({"blank_abilities": true, "dur": "attack"})
			if e.get("swoop_bonus", false) and tgt.zone == "ground":
				a.mods.append({"p": 2, "dur": "attack"})
				tgt.mods.append({"p": -2, "dur": "attack"})
			if e.get("attack_with_hp", false):
				a.grant_modifier({"abilities": [{"trigger": "constant", "flag": "attack_with_hp"}], "dur": "attack"})
			if e.get("different_odd_power", false):
				var revealed := m.card(ctx.get("revealed", 0))
				if revealed and revealed.cost() % 2 == 1 and a.cost() % 2 == 1 and revealed.cost() != a.cost():
					a.mods.append({"p": 1, "dur": "attack"})
			if e.get("falcon_first_strike", false) and a.name() == "Millennium Falcon":
				a.grant_modifier({"abilities": [{"trigger": "constant", "flag": "first_strike"}], "dur": "attack"})
			m.begin_attack(a, tgt, false, selector.get("units_only", false))
			ctx["did"] = true
			return DONE
	if attackers.is_empty():
		ctx["did"] = false
		return DONE
	var a: CardInst = attackers[0]
	var tg := m.attack_targets(a, selector.get("allow_exhausted", false), selector.get("units_only", false), modifiers)
	if tg.is_empty():
		ctx["did"] = false
		return DONE
	ctx["_attacker"] = a.uid
	_ask(m, ctx, "attack_target", "Choose a target for %s" % a.name(), tg, 1, 1, {"op": "damage"})
	return SUSPEND


# ---------------------------------------------------------------- system ops

static func _system(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	if e["op"] == "_acknowledge_disclosure":
		if ctx.has("_choice"):
			ctx.erase("_choice")
			return DONE
		_ask(m, ctx, "disclosure_reveal", "Cards revealed by your opponent", [], 0, 0)
		m.pending["reveal"] = e["cards"]
		return SUSPEND
	var op: String = e["op"]
	match op:
		"_play_without_cost":
			m._play_card(ctx["ctl"], m.card(ctx["src"]), false, {"free": true, "direct_action": true})
		"_damage_packets":
			if not ctx.has("_damage_batch"):
				if e.get("track_applied", false):
					ctx["damage_dealt"] = 0
				ctx["_damage_batch"] = {"packets": e["packets"].duplicate(true), "index": 0, "trigger_frames": [], "clone_players": []}
			return _resolve_damage_batch(m, e, ctx)
		"_resume_play":
			m._play_card(ctx["ctl"], m.card(ctx["src"]), e["smuggle"], e["opts"])
		"_repeat_when_played":
			if not ctx.has("_choice"):
				_ask(m, ctx, "yesno", "Use this When Played ability again?", [1, 0], 1, 1, e)
				return SUSPEND
			var repeat: bool = ctx["_choice"] == [1]
			ctx.erase("_choice")
			if int(e["count"]) > 1:
				var next := e.duplicate()
				next["count"] -= 1
				m.push_frame([next], ctx)
			if repeat:
				m.push_frame(e["effects"], e["original_context"].duplicate())
			return DONE
		"_ordered_triggers":
			return _resolve_ordered_triggers(m, e, ctx)
		"_saboteur_shields":
			var defender := m.card(e["uid"])
			if defender and defender.in_play():
				defender.command_shields = 0
				for upgrade in defender.upgrades.duplicate():
					if upgrade.is_token and upgrade.name() == "Shield":
						m.defeat(upgrade)
		"_play_searched_card":
			var selected := m.card(e["uid"])
			if selected.zone == "limbo":
				ctx["played_entries"][selected.uid] = selected.entry_serial + 1
				m._play_card(ctx["ctl"], selected, false, e["options"])
		"_play_revealed_resource":
			var resource := m.card(e["uid"])
			if resource and resource.zone == "resource" and resource.controller == ctx["ctl"] and m.arena_for(resource) in m.rules.arenas:
				m._play_card(ctx["ctl"], resource, false, {"free": true, "from_resource": true})
		"_prepare_entry_abilities":
			return _prepare_entry_abilities(m, e, ctx)
		"_copy_entry_form":
			var card := m.card(ctx["src"])
			var choices := m.all_units().filter(func(unit):
				return not unit.is_leader_unit() and not unit.has_trait("vehicle") and m.arena_for(unit) in m.rules.arenas)
			if not choices.is_empty() and not ctx.has("_choice"):
				_ask(m, ctx, "target", "Enter play as a copy of another unit?", choices.map(func(unit): return unit.uid), 0, 1, e)
				return SUSPEND
			var picked: Array = ctx.get("_choice", [])
			ctx.erase("_choice")
			var play_options: Dictionary = e["opts"].merged({"entry_copy": picked[0] if not picked.is_empty() else 0}, true)
			m._play_card(ctx["ctl"], card, e["smuggle"], play_options)
		"_free_copy_play":
			var card := m.card(ctx["src"])
			var player: int = ctx["ctl"]
			var play_options: Dictionary = e["opts"].merged({"free_copy_decided": true}, true)
			var can_pay: bool = m.play_cost(player, card, e["smuggle"], play_options) <= m.players[player].available()
			if can_pay and not ctx.has("_choice"):
				_ask(m, ctx, "yesno", "Play this copy for free?", [1, 0], 1, 1, e)
				return SUSPEND
			play_options["free"] = not can_pay or ctx.get("_choice", [0])[0] == 1
			ctx.erase("_choice")
			m._play_card(player, card, e["smuggle"], play_options)
		"_choose_smuggle_rule":
			var card := m.card(ctx["src"])
			var player: int = ctx["ctl"]
			var options: Array = e["options"]
			if not ctx.has("_choice"):
				_ask(m, ctx, "option", "Choose a Smuggle cost", range(options.size()), 1, 1, e)
				m.pending["labels"] = options.map(func(rule):
					var amount := m.play_cost(player, card, true, e["opts"].merged({"smuggle_rule": rule}, true))
					return "Smuggle (%d)%s" % [amount, " · deal %d damage to a friendly unit" % rule["extra_damage"] if rule.has("extra_damage") else ""])
				return SUSPEND
			var rule: Dictionary = options[ctx["_choice"][0]]
			ctx.erase("_choice")
			m._play_card(player, card, true, e["opts"].merged({"smuggle_rule": rule}, true))
		"_pay_smuggle_damage":
			var card := m.card(ctx["src"])
			var player: PlayerState = m.players[ctx["ctl"]]
			if not ctx.has("_choice"):
				if player.units.is_empty():
					return DONE
				_ask(m, ctx, "target", "Deal %d damage to a friendly unit to Smuggle" % e["n"],
					player.units.map(func(unit): return unit.uid), 1, 1, e)
				return SUSPEND
			var packet := damage_packet(m.card(ctx["_choice"][0]), e["n"], card)
			ctx.erase("_choice")
			queue_damage(m, [packet], {"resolve_defeat": true}, [
				{"op": "_resume_play", "smuggle": true, "opts": e["opts"].merged({"smuggle_damage_paid": true}, true)}], ctx)
		"_damage_searched_units":
			var recorded: Dictionary = ctx["played_entries"]
			var source := m.card(ctx.get("src", 0))
			var packets: Array = []
			for uid in recorded:
				var unit := m.card(uid)
				if unit and unit.in_play() and unit.entry_serial == recorded[uid]:
					packets.append(damage_packet(unit, int(e["n"]), source))
			queue_damage(m, packets)
		"_bottom_opening_hand":
			var ps: PlayerState = m.players[ctx["ctl"]]
			if m.round_num != 1:
				return DONE
			if ctx.has("_choice"):
				for uid in ctx["_choice"]:
					var c := m.card(uid)
					ps.hand.erase(c)
					c.zone = "deck"
					ps.deck.append(c)
				ctx.erase("_choice")
				return DONE
			var amount := mini(ps.hand.size(), int(e["n"]))
			if amount == 0:
				return DONE
			_ask(m, ctx, "hand", "Choose %d cards for the bottom of your deck, in order" % amount, ps.hand.map(func(c): return c.uid), amount, amount)
			return SUSPEND
		"_pay_credit_cost":
			var player: PlayerState = m.players[ctx["ctl"]]
			player.credits -= 1
			m.events.append({"t": "credits", "p": player.index, "n": -1})
		"_protect_base_upgrade":
			var upgrade := m.card(ctx["src"])
			if not ctx.has("_choice"):
				var protectors := m.base_upgrade_protectors(upgrade)
				if protectors.is_empty():
					m.defeat(upgrade, false, true)
					return DONE
				_ask(m, ctx, "target", "Defeat a friendly unit instead of the base upgrade?", protectors.map(func(unit): return unit.uid),
					0, 1, {"op": "defeat"})
				return SUSPEND
			var picks: Array = ctx["_choice"]
			ctx.erase("_choice")
			if picks.is_empty():
				m.defeat(upgrade, false, true)
			else:
				m.defeat(m.card(picks[0]))
		"_clear_base_protection":
			var upgrade := m.card(ctx["src"])
			if upgrade:
				upgrade.flags.erase("base_protection_pending")
		"_recycle_resource", "_choose_defeat_resource", "_sundari_resource", "_defeat_friendly_token", "_resource_hand", "_return_resource":
			var ps: PlayerState = m.players[ctx["ctl"]]
			if ctx.has("_choice"):
				var selected: Array = ctx["_choice"]
				ctx.erase("_choice")
				ctx["did"] = not selected.is_empty()
				if selected.is_empty():
					return DONE
				var c := m.card(int(selected[0]))
				match op:
					"_recycle_resource":
						m.return_to_hand(c)
						if not ps.deck.is_empty():
							m.move_to_resources(ps.index, ps.deck[0], true)
					"_choose_defeat_resource":
						m.defeat_resource(c, ps.index)
					"_sundari_resource":
						m.move_to_resources(ps.index, c, false)
						ps.base.flags["sundari_resources"] = int(ps.base.flags.get("sundari_resources", 0)) + 1
					"_resource_hand":
						m.move_to_resources(ps.index, c, not e.get("ready", false))
					"_return_resource":
						m.return_to_hand(c)
					"_defeat_friendly_token":
						if selected[0] == 0:
							ps.credits -= 1
							m.events.append({"t": "credits", "p": ps.index, "n": -1})
						else:
							m.defeat(c)
				return DONE
			var options: Array
			var prompt := "Choose a resource"
			var kind := "resource"
			if op in ["_sundari_resource", "_resource_hand"]:
				options = ps.hand.map(func(c): return c.uid)
				kind = "hand"
				prompt = "Choose a card from your hand to resource"
			elif op == "_defeat_friendly_token":
				options = _friendly_tokens(m, ps.index)
				kind = "option"
				prompt = "Choose a friendly token to defeat"
			else:
				options = ps.resources.map(func(c): return c.uid)
				if op == "_return_resource":
					prompt = "Choose a resource to return to its owner's hand"
				elif op == "_choose_defeat_resource":
					prompt = "Choose a resource to defeat"
			if options.is_empty():
				ctx["did"] = false
				return DONE
			_ask(m, ctx, kind, prompt, options, 0 if op == "_sundari_resource" or e.get("optional", false) else 1, 1, e)
			if op == "_defeat_friendly_token":
				m.pending["labels"] = options.map(func(uid): return "Credit" if uid == 0 else m.card(uid).name())
			return SUSPEND
		"_search_named", "_mill_recover_top":
			var ps: PlayerState = m.players[ctx["ctl"]]
			if ctx.has("_choice"):
				var selected: Array = ctx["_choice"]
				ctx.erase("_choice")
				if op == "_search_named":
					if not selected.is_empty():
						var c := m.card(int(selected[0]))
						ps.deck.erase(c)
						c.zone = "hand"
						ps.hand.append(c)
						m.events.append({"t": "draw", "uid": c.uid, "p": ps.index, "reveal": true})
						m.on_card_drawn(c)
						m.on_cards_drawn(ps.index)
					m._shuffle(ps.deck)
				elif not selected.is_empty():
					var c := m.card(int(selected[0]))
					ps.discard.erase(c)
					c.zone = "deck"
					ps.deck.push_front(c)
				return DONE
			var options: Array = []
			if op == "_search_named":
				for c in ps.deck:
					if c.name() == e["name"]:
						options.append(c.uid)
				if options.is_empty():
					m._shuffle(ps.deck)
					return DONE
			else:
				for i in mini(ps.deck.size(), int(e["n"])):
					var c: CardInst = ps.deck.pop_front()
					m.discard_from_hand_or_deck(ps.index, c)
					options.append(c.uid)
			if options.is_empty():
				return DONE
			_ask(m, ctx, "search", "Choose a card to draw" if op == "_search_named" else "You may return a discarded card to the top of your deck", options, 0, 1)
			m.pending["reveal"] = options
			return SUSPEND
		"_per_leader", "_sundari":
			var seq: Array = []
			for unit in m.players[ctx["ctl"]].units:
				if unit.is_leader_unit():
					seq.append_array(e.get("effects", [{"op": "_sundari_resource"}]))
			m.push_frame(seq, ctx.duplicate())
		"_unit_into_pilot", "_pilot_into_unit":
			return _pilot_transition(m, e, ctx)
		"_pilot_boba_damage":
			var pilot := m.card(ctx["src"])
			var host := pilot.attached_to
			if not host:
				return DONE
			if host.has_trait("transport") and not ctx.has("_pilot_boba_amount"):
				if not ctx.has("_choice"):
					_ask(m, ctx, "option", "Choose how much damage to deal", [1, 2], 0, 1)
					m.pending["labels"] = ["Deal 1 damage", "Deal 2 damage"]
					return SUSPEND
				var selected: Array = ctx["_choice"]
				ctx.erase("_choice")
				if selected.is_empty():
					return DONE
				ctx["_pilot_boba_amount"] = selected[0]
			return _exec(m, {"op": "damage", "n": ctx.get("_pilot_boba_amount", 1), "t": {"s": "choose", "kind": "unit", "opt": true}}, ctx)
		"_mill_return_odd", "_mill_defender_draw":
			var p: int = ctx["ctl"]
			var who := m.opp(p) if op == "_mill_defender_draw" else p
			var from: PlayerState = m.players[who]
			for i in mini(int(e.get("n", 1)), from.deck.size()):
				var c: CardInst = from.deck.pop_front()
				m.discard_from_hand_or_deck(who, c)
				if op == "_mill_return_odd" and c.cost() % 2 == 1:
					m.return_to_hand(c)
				elif op == "_mill_defender_draw" and c.cost() <= 3:
					m.draw(p, 1)
		"_vader_pilot_damage":
			var result: Variant = _targets(m, e, ctx)
			if result == null:
				return SUSPEND
			var targets: Array = result
			if not targets.is_empty():
				var unit: CardInst = targets[0]
				queue_damage(m, [damage_packet(unit, 1, m.card(ctx["src"]))], {"resolve_defeat": true}, [
					{"op": "_vader_pilot_followup", "target": unit.uid, "entry": unit.entry_serial}], ctx)
		"_vader_pilot_followup":
			var target := m.card(e["target"])
			if target and not target.in_play() and target.entry_serial == e["entry"]:
				m.push_frame([{"op": "damage", "n": 1, "t": {"s": "choose", "kind": "unit_or_base", "opt": true}}], ctx.duplicate())
		"_plot":
			var controller: int = ctx["ctl"]
			if ctx.has("_choice"):
				var choice: Array = ctx["_choice"]
				ctx.erase("_choice")
				if not choice.is_empty():
					var plotted := m.card(choice[0])
					m._play_card(controller, plotted, false, {"from_resource": true, "plot": true})
					var left: Array = e["ids"].duplicate()
					left.erase(plotted.uid)
					m.push_frame([{"op": "_plot", "ids": left}], {"ctl": controller})
				return DONE
			var options: Array = []
			for uid in e["ids"]:
				var candidate := m.card(uid)
				if candidate == null or candidate.zone != "resource" or m.card_play_prohibited(controller, candidate):
					continue
				if candidate.card_type() == "upgrade" and upgrade_targets(m, controller, candidate).is_empty():
					continue
				if candidate.card_type() == "unit" and not m.arena_for(candidate) in m.rules.arenas:
					continue
				if m.play_cost(controller, candidate, false, {"plot": true}) <= m.players[controller].available():
					options.append(uid)
			if options.is_empty():
				return DONE
			_ask(m, ctx, "hand", "Plot: play a card from resources after deploying your leader, or skip", options, 0, 1)
			return SUSPEND
		"_draw":
			var player := int(e["p"])
			var count := int(e["n"])
			if e.get("regroup", false):
				for source in m.trigger_sources():
					if source.controller == player:
						for ability in source.abilities_with("constant"):
							count += int(ability.get("regroup_extra_draw", 0))
			m.draw(player, count)
		"_mulligan":
			var p := int(e["p"])
			if ctx.has("_choice"):
				var yes: bool = ctx["_choice"][0] == 1
				ctx.erase("_choice")
				if yes:
					var ps: PlayerState = m.players[p]
					var n := ps.hand.size()
					for c in ps.hand:
						c.zone = "deck"
						ps.deck.append(c)
					ps.hand.clear()
					m._shuffle(ps.deck)
					m.draw(p, n)
					m._log("%s mulligans." % ps.display_name)
				return DONE
			_ask(m, {"ctl": p}, "mulligan", "Mulligan your opening hand?", [1, 0], 1, 1)
			return SUSPEND
		"_setup_resources", "_regroup_resource":
			var p := int(e["p"])
			var ps: PlayerState = m.players[p]
			if ctx.has("_choice"):
				for uid in ctx["_choice"]:
					m.move_to_resources(p, m.card(uid), false)
				ctx.erase("_choice")
				return DONE
			if ps.hand.is_empty():
				return DONE
			var uids: Array = []
			for c in ps.hand:
				if p != 1 or not c.flags.get("hunt_target", false):
					uids.append(c.uid)
			if uids.is_empty():
				return DONE
			if op == "_setup_resources":
				var n := mini(int(e.get("n", 2)), uids.size())
				if n <= 0:
					return DONE
				_ask(m, {"ctl": p}, "resource", "Choose %d card(s) to put into your resources" % n, uids, n, n)
			else:
				_ask(m, {"ctl": p}, "resource", "Resource up to 1 card", uids, 0, 1)
			return SUSPEND
		"_reset_ctx":
			ctx.erase("it")
			ctx.erase("did")
		"_mill":
			var mp := int(e.get("p", ctx.get("ctl", 0)))
			for _i in int(e.get("n", 1)):
				if not m.players[mp].deck.is_empty():
					var top: CardInst = m.players[mp].deck.pop_front()
					top.zone = "discard"
					m.players[mp].discard.append(top)
		"_defeat_resource":
			var rp: int = ctx.get("ctl", 0)
			var rs: Array = m.players[rp].resources
			if not rs.is_empty():
				var pick: CardInst = rs[0]
				for r in rs:
					if r.exhausted:
						pick = r
				m.defeat_resource(pick, rp)
		"_defeat_upgrade":
			var up_p: int = ctx.get("ctl", 0)
			if ctx.has("_choice"):
				var host := m.card(ctx["_choice"][0])
				ctx.erase("_choice")
				for up in host.upgrades:
					if up.controller == up_p or host.controller == up_p:
						m._record_roster_loss(up)
						host.upgrades.erase(up)
						if not up.is_token:
							up.zone = "discard"
							m.players[up.owner].discard.append(up)
						m.events.append({"t": "token", "kind": "upgrade", "on": host.uid})
						break
				return DONE
			var hosts: Array = []
			for u in m.all_units():
				if u.controller == up_p and not u.upgrades.is_empty():
					hosts.append(u.uid)
			if hosts.is_empty():
				return DONE
			_ask(m, ctx, "target", "Cost: defeat a friendly upgrade (choose the unit)", hosts, 1, 1, {"op": "defeat"})
			return SUSPEND
		"_discounted_play_payment":
			return _discounted_play_payment(m, e, ctx)
		"_deck_to_resources":
			var p := int(e["p"])
			for _i in int(e.get("n", 1)):
				if not m.players[p].deck.is_empty():
					m.move_to_resources(p, m.players[p].deck.pop_front(), false)
		"_start_action":
			m.phase = "action"
			m.start_action_phase()
		"_bounty_collected":
			m.player_trigger(ctx["ctl"], "bounty_collected", {"collected_bounty": e["original"]})
		"_rescue_from_guard":
			var captive := m.card(e["uid"])
			if captive and captive.flags.get("guard", 0) == e["guard"]:
				m.rescue_captive(captive)
		"_regroup_triggers":
			for p in [m.initiative, m.opp(m.initiative)]:
				var base: CardInst = m.players[p].base
				var owed := int(base.flags.get("sundari_resources", 0))
				if owed > 0:
					base.flags.erase("sundari_resources")
					var seq: Array = []
					for i in owed:
						seq.append({"op": "_choose_defeat_resource"})
					m.push_frame(seq, {"ctl": p, "src": base.uid})
			for u in m.trigger_sources():
				for ab in u.abilities_with("regroup_start"):
					m.push_ability(u, ab)
			for unit in m.all_units():
				if unit.flags.erase("return_control_at_regroup"):
					m.take_control(unit, unit.owner)
			m.queue_delayed_effects(m.next_regroup_effects)
		"_enter_regroup":
			m._enter_regroup()
		"_delayed_maintenance":
			m._state_based()
		"_ready_all":
			for ps in m.players:
				for u in ps.units:
					if not u.flags.erase("skip_regroup_ready") and not u.abilities_with("constant").any(func(ability):
						return ability.get("flag") == "regroup_ready_min_power" and u.power() < int(ability["power"])):
						m.exhaust(u, false, false)
				for r in ps.resources:
					r.exhausted = false
				for leader in ps.leaders():
					if leader.zone == "leader" and leader.can_ready():
						leader.exhausted = false
			m.events.append({"t": "ready_all"})
			var triggers: Array = []
			for source in m.trigger_sources():
				for ability in source.abilities_with("regroup_ready"):
					triggers.append(m._ability_frame(source, ability))
			m.queue_trigger_window(triggers, "regroup ready")
		"_redirect_attack_excess":
			var attacker := m.card(m.attack["a"])
			var units := m.all_units().filter(func(unit):
				return unit.zone == m.attack["attack_arena"] and unit != attacker and unit.uid != m.attack["t"] and not m._would_defeat_from_hp(unit))
			if not units.is_empty() and not ctx.has("_choice"):
				_ask(m, ctx, "target", "Deal excess damage to another unit?", units.map(func(unit): return unit.uid), 0, 1, {"op": "damage"})
				return SUSPEND
			var picked: Array = ctx.get("_choice", [])
			ctx.erase("_choice")
			if picked.is_empty():
				m._overwhelm(attacker, e["n"], e["event_index"], true)
			else:
				m.push_frame([{"op": "_combat_extra_damage", "packet": damage_packet(m.card(picked[0]), e["n"], attacker, false, true)}], ctx.duplicate())
		"_combat_extra_damage":
			var packet: Dictionary = e["packet"]
			var held: Array = ctx.get("extra_damage_triggers", [])
			ctx["extra_damage_triggers"] = held
			var applied = resolve_damage_packet(m, packet, ctx, held)
			if applied == null:
				return SUSPEND
			m.frames.append_array(held)
			if applied > 0 and e.get("base_overflow", false) and packet["target"] == e["base"]:
				m._notify_base_combat_damage(m.card(packet["source"]), m.card(packet["target"]), applied)
		"_new_round":
			m.end_round()
		"_combat":
			return m.resolve_combat(ctx)
		"_choose_second_defender":
			if not ctx.has("_choice"):
				_ask(m, ctx, "attack_target", "Attack one more defending unit?", e["other_units"], 0, 1, e)
				return SUSPEND
			var picked: Array = ctx["_choice"]
			ctx.erase("_choice")
			m.begin_attack(m.card(ctx["src"]), m.card(e["defender"]), e["ambush"], e["units_only"],
				picked[0] if not picked.is_empty() else 0)
		"_before_combat":
			m._state_based()
		"_choose_combat_order":
			var attacker := m.card(m.attack.get("a", 0))
			var defender := m.card(m.attack.get("t", 0))
			if not attacker or not defender or not attacker.in_play() or not defender.in_play() or m.attack.get("combat_cancelled", false):
				return DONE
			if not attacker.has_constant("may_defender_strike_first"):
				return DONE
			if ctx.has("_choice"):
				m.attack["defender_strikes_first"] = ctx["_choice"][0] == 1
				ctx.erase("_choice")
				return DONE
			_ask(m, ctx, "yesno", "Let the defending unit deal combat damage first?", [1, 0], 1, 1, e)
			return SUSPEND
		"_attack_end":
			m.end_attack()
		"_deploy_pilot", "_reattach_pilot":
			var leader := m.card(int(ctx["src"]))
			var p: int = ctx["ctl"]
			if ctx.has("_choice"):
				var host := m.card(int(ctx["_choice"][0]))
				ctx.erase("_choice")
				if op == "_deploy_pilot":
					m._deploy_pilot(p, host, leader)
				else:
					var old := leader.attached_to
					old.upgrades.erase(leader)
					leader.attached_to = host
					host.upgrades.append(leader)
					m.events.append({"t": "upgrade", "uid": leader.uid, "on": host.uid})
				return DONE
			var opts: Array = upgrade_targets(m, p, leader, true).map(func(u): return u.uid)
			if opts.is_empty():
				return DONE
			_ask(m, ctx, "target", "Choose a Vehicle for %s" % leader.name(), opts, 1, 1, {"op": "attach"})
			return SUSPEND
		"_choose_upgrade_host":
			var upgrade := m.card(ctx.get("src", 0))
			var player: int = ctx["ctl"]
			var options: Dictionary = e["opts"]
			if ctx.has("_choice"):
				var selection := m.card(ctx["_choice"][0])
				ctx.erase("_choice")
				m._play_card(player, upgrade, e["smuggle"], options.merged({"target": selection}, true))
				return DONE
			var available: int = m.players[player].available()
			var hosts := m.upgrade_hosts(player, upgrade, options).filter(func(host):
				return m.minimum_play_cost(player, upgrade, e["smuggle"], options.merged({"target": host}, true)) <= available)
			if hosts.is_empty():
				return DONE
			_ask(m, ctx, "target", "Attach %s" % upgrade.name(), hosts.map(func(host): return host.uid), 1, 1, {"op": "attach"})
			m.pending["hostile"] = int(upgrade.data.get("power", 0)) < 0
			return SUSPEND
		"_attach":
			var up := m.card(int(e["uid"]))
			var p: int = ctx.get("ctl", 0)
			if ctx.has("_choice"):
				var tgt := m.card(ctx["_choice"][0])
				ctx.erase("_choice")
				if tgt.in_play() and ctx.has("play_record"):
					ctx["play_record"].merge({"host": tgt.uid, "host_entry": tgt.entry_serial, "host_controller": tgt.controller})
				m.attach_upgrade(up, tgt, ctx)
				return DONE
			var opts: Array = []
			var host_filter: Dictionary = ctx.get("attachment_filter", {})
			for u in upgrade_targets(m, p, up, ctx.get("piloting", false)):
				if host_filter.is_empty() or matches(m, u, host_filter, {"ctl": p, "src": up.uid}):
					opts.append(u.uid)
			if opts.is_empty():
				up.zone = "discard"
				m.players[up.owner].discard.append(up)
				return DONE
			_ask(m, {"ctl": p, "src": up.uid}, "target", "Attach %s" % up.name(), opts, 1, 1, {"op": "attach"})
			m.pending["hostile"] = int(up.data.get("power", 0)) < 0
			return SUSPEND
		"_ambush":
			var u := m.card(int(e["uid"]))
			if u == null or not u.in_play():
				return DONE
			if ctx.has("_choice"):
				var sel: Array = ctx["_choice"]
				ctx.erase("_choice")
				if sel.is_empty():
					return DONE
				m.exhaust(u, false)
				m.begin_attack(u, m.card(sel[0]), true)
				return DONE
			var opts: Array = []
			var was := u.exhausted
			u.exhausted = false
			var can_attack_base := m.continuous_bonus(u, "ambush_base", "") > 0
			opts = m.attack_targets(u, false, not can_attack_base)
			u.exhausted = was
			if opts.is_empty():
				return DONE
			var target_description := "a unit or base" if can_attack_base else "an enemy unit"
			_ask(m, {"ctl": u.controller, "src": u.uid}, "target", "Ambush: %s may attack %s" % [u.name(), target_description], opts, 0, 1, {"op": "damage"})
			return SUSPEND
		"_bottom_from_hand":
			var p: int = ctx.get("ctl", 0)
			var ps: PlayerState = m.players[p]
			var top: bool = e.get("top", false)
			if ctx.has("_choice"):
				var picked: Array = ctx["_choice"]
				if top:
					picked.reverse()
				for uid in picked:
					var c := m.card(uid)
					ps.hand.erase(c)
					c.zone = "deck"
					if top:
						ps.deck.push_front(c)
					else:
						ps.deck.append(c)
				ctx.erase("_choice")
				return DONE
			if ps.hand.is_empty():
				return DONE
			var uids: Array = []
			for c in ps.hand:
				uids.append(c.uid)
			var amount := mini(uids.size(), int(e.get("n", 1)))
			var destination := "top" if top else "bottom"
			_ask(m, ctx, "hand", "Place %d card(s) on the %s of your deck" % [amount, destination], uids, amount, amount, e)
			return SUSPEND
		_:
			push_warning("Effects: unknown system op %s" % op)
	return DONE


## "Choose one:" / "Either A or B" / "An opponent chooses one:" — the right
## player picks an option; its effects then resolve for the card's controller.
static func _resolve_ordered_triggers(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var triggers: Array = ctx["triggers"]
	if triggers.is_empty():
		return DONE
	if not ctx.has("trigger_player"):
		var sides: Array = []
		for trigger in triggers:
			var controller: int = trigger["ctx"]["ctl"]
			if controller not in sides:
				sides.append(controller)
		if sides.size() == 1:
			ctx["trigger_player"] = sides[0]
		elif ctx.has("_choice"):
			ctx["trigger_player"] = ctx["_choice"][0]
			ctx.erase("_choice")
		else:
			_ask(m, ctx, "option", "Choose who resolves their %s abilities first" % ctx["window_name"], sides, 1, 1, e, ctx["ctl"])
			m.pending["labels"] = sides.map(func(side): return m.players[side].display_name)
			return SUSPEND
	var controller: int = ctx["trigger_player"]
	var options: Array = []
	for i in triggers.size():
		if triggers[i]["ctx"]["ctl"] == controller:
			options.append(i)
	var chosen: int = options[0]
	if ctx.has("_choice"):
		chosen = ctx["_choice"][0]
		ctx.erase("_choice")
	elif options.size() > 1:
		_ask(m, ctx, "option", "Choose the next %s ability to resolve" % ctx["window_name"], options, 1, 1, e, controller)
		m.pending["labels"] = options.map(func(index):
			var context: Dictionary = triggers[index]["ctx"]
			return "%s · %s" % [context["name"], context["text"]])
		return SUSPEND
	var trigger: Dictionary = triggers.pop_at(chosen)
	if options.size() == 1:
		ctx.erase("trigger_player")
	m.push_frame([{"op": "_before_combat"}, e], ctx)
	m.push_ability_frame(trigger)
	return DONE


static func _choose_one(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var opts: Array = e.get("options", [])
	if opts.is_empty():
		return DONE
	var selected: Array = ctx.get("_selected_modes", [])
	var count := int(ctx.get("hand_discard_count", 0)) if e.get("count_from_discard", false) else int(e.get("count", 1))
	if count <= 0:
		return DONE
	if ctx.has("_choice"):
		var sel: Array = ctx["_choice"]
		ctx.erase("_choice")
		if sel.is_empty():
			ctx.erase("_selected_modes")
			ctx["did"] = false
			return DONE
		if e.get("repeat_modes", false):
			if count > 1:
				m.push_frame([e.merged({"count": count - 1}, true)], ctx.duplicate())
			m.push_frame(opts[int(sel[0])]["effects"], ctx.duplicate())
			ctx["did"] = true
			return DONE
		selected.append(int(sel[0]))
		if selected.size() == count:
			ctx.erase("_selected_modes")
			# Frames resolve last-in first-out. Each option keeps its own targets.
			for i in range(selected.size() - 1, -1, -1):
				var pick: Dictionary = opts[selected[i]]
				var effects: Array = pick.get("effects", [])
				if e.get("bounty_offer", false):
					var original := {"effects": effects, "context": ctx.duplicate()}
					effects = effects + [{"op": "_bounty_collected", "original": original}]
				m.push_frame(effects, ctx.duplicate())
			for index in selected:
				m._log("Chose: %s" % opts[index].get("label", ""))
			ctx["did"] = true
			return DONE
		ctx["_selected_modes"] = selected
	var idx: Array = []
	var labels: Array = []
	for i in opts.size():
		if i in selected or (opts[i].has("arena") and not opts[i]["arena"] in m.rules.arenas):
			continue
		if not condition(m, opts[i].get("if", {}), ctx):
			continue
		idx.append(i)
		labels.append(opts[i].get("label", "Option %d" % (i + 1)))
	if idx.is_empty():
		ctx.erase("_selected_modes")
		ctx["did"] = false
		return DONE
	var who := _effect_player(m, e.get("who", "self"), ctx)
	if who < 0:
		ctx["did"] = false
		return DONE
	var mn := 0 if e.get("optional", false) and selected.is_empty() else 1
	var prompt := _label(ctx, e)
	if count > 1:
		prompt = "Choose option %d of %d. Effects resolve in the order you choose." % [selected.size() + 1, count]
	_ask(m, ctx, "option", prompt, idx, mn, 1, e, who)
	m.pending["labels"] = labels
	return SUSPEND


static func _discounted_play_payment(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var card := m.card(ctx["src"])
	var player: PlayerState = m.players[ctx["ctl"]]
	var payment: Dictionary = e["payment"]
	var play_options: Dictionary = e["opts"].duplicate()
	var selected: Array = ctx.get("_choice", [])
	if not ctx.has("_choice"):
		var full := m.play_cost(player.index, card, e["smuggle"], play_options.merged({"quote_raw_cost": true}, true))
		var need := 0
		while need <= int(payment["max"]) and m.price_with_optional_payment(player.index, full, payment, need) > player.available():
			need += 1
		var prompts := {"resource": "Defeat ready resources to reduce the cost by 3 each",
			"damage": "Deal 1 damage to friendly units to reduce the cost by 1 each",
			"exploit": "Exploit friendly units to reduce the cost by 2 each"}
		var options: Array = payment["cards"].map(func(candidate): return candidate.uid)
		if need > int(payment["max"]):
			return DONE
		_ask(m, ctx, "resource" if payment["kind"] == "resource" else "target", prompts[payment["kind"]],
			options, need, payment["max"], {"op": "optional_play_cost"})
		return SUSPEND
	var paid := selected.map(func(uid): return m.card(uid))
	match payment["kind"]:
		"resource":
			for resource in paid:
				m.defeat_resource(resource, player.index)
		"damage":
			pass
		"exploit":
			play_options["exploited_powers"] = paid.map(func(unit): return unit.power())
			m.defeat_units_together(paid)
	ctx.erase("_choice")
	play_options["optional_payment_resolved"] = true
	play_options["discount"] = int(play_options.get("discount", 0)) + int(payment["discount"]) * paid.size()
	if payment["kind"] == "damage" and not paid.is_empty():
		queue_damage(m, paid.map(func(unit): return damage_packet(unit, 1, card)), {"resolve_defeat": true},
			[{"op": "_resume_play", "smuggle": e["smuggle"], "opts": play_options}], ctx)
		return DONE
	m._play_card(player.index, card, e["smuggle"], play_options)
	return DONE


static func _prepare_entry_abilities(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var card := m.card(ctx["src"])
	var player: PlayerState = m.players[ctx["ctl"]]
	var from_discard: bool = e["from_discard"]
	var options: Array
	if from_discard:
		options = player.discard.filter(func(candidate): return candidate.card_type() == "unit" and candidate.cost() <= 5)
	else:
		options = m.all_units().filter(func(candidate): return not candidate.abilities_with("when_played").is_empty())
	if not options.is_empty() and not ctx.has("_choice"):
		_ask(m, ctx, "search" if from_discard else "target",
			"Choose up to two units to put on the bottom of your deck" if from_discard else "Enter play with another unit's When Played abilities?",
			options.map(func(candidate): return candidate.uid), 0, mini(2 if from_discard else 1, options.size()), e)
		return SUSPEND
	var gained: Array = []
	for uid in ctx.get("_choice", []):
		var selected := m.card(uid)
		gained.append_array(selected.abilities_with("when_played"))
		if from_discard:
			m.put_unit_on_bottom(selected)
	ctx.erase("_choice")
	var options_for_play: Dictionary = e["opts"].merged({"entry_abilities": gained}, true)
	m._play_card(player.index, card, e["smuggle"], options_for_play)
	return DONE


## "Play a [trait] unit/event/card from your hand [It costs N less / enters ready /
## ignoring aspect penalties / give it Ambush]". The player picks an affordable
## card (or skips); it is played immediately as part of this ability.
static func _hand_play_options(e: Dictionary) -> Dictionary:
	var opts := {"discount": int(e.get("discount", 0)), "ignore_aspects": e.get("ignore_aspects", false),
		"free": e.get("free", false),
		"ignore_one_basic_aspect": e.get("ignore_one_basic_aspect", false),
		"ready": e.get("ready", false)}
	if e.has("gain_kw"):
		opts["gain_kw"] = e["gain_kw"]
	if e.has("grant_exploit"):
		opts["grant_exploit"] = e["grant_exploit"]
	if e.has("damage_guard"):
		opts["damage_guard"] = e["damage_guard"]
	if e.get("ambush_if_credit", false):
		opts["ambush_if_credit"] = true
	if e.get("defeat_at_regroup", false):
		opts["defeat_at_regroup"] = true
	if e.has("give_experience"):
		opts["give_experience"] = e["give_experience"]
	if e.has("attachment_filter"):
		opts["attachment_filter"] = e["attachment_filter"]
	if e.has("ignore_aspect"):
		opts["ignore_aspect"] = e["ignore_aspect"]
	if e.get("source_zone") == "resource":
		opts["from_resource"] = true
		if e.get("resource_on_play", false):
			opts["resource_on_play"] = true
	return opts


static func _effect_play_pool(m: Match, p: int, effect: Dictionary) -> Array:
	var ps: PlayerState = m.players[p]
	match effect.get("source_zone", "hand"):
		"discard": return ps.discard
		"hand_or_discard": return ps.hand + ps.discard + m.players[m.opp(p)].discard
		"own_hand_or_discard": return ps.hand + ps.discard
		"enemy_resources": return m.players[m.opp(p)].resources
		"friendly_captives":
			var captives: Array = []
			for host in ps.units:
				for uid in host.flags.get("captives", []):
					var captive := m.card(uid)
					if captive and captive.zone == "captured":
						captives.append(captive)
			return captives
		"hand_or_resource": return ps.hand + ps.resources
		"resource": return ps.resources
		"deck_top": return [ps.deck[0]] if not ps.deck.is_empty() else []
	return ps.hand


static func has_hand_play(m: Match, p: int, effect: Dictionary, reserved_resources := 0, share_with: CardInst = null) -> bool:
	var opts := _hand_play_options(effect)
	opts["reserved_resources"] = reserved_resources
	if effect.get("discount_by_leaders", false):
		opts["discount"] = m.players[p].units.filter(func(u): return u.is_leader_unit()).size()
	var pool := _effect_play_pool(m, p, effect)
	return pool.any(func(c):
		return (not share_with or c.shares_keyword(share_with)) and not _hand_play_modes(m, p, c, effect, opts).is_empty())


static func _play_from_hand(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var p := _effect_player(m, e.get("who", "self"), ctx)
	if p < 0:
		ctx["did"] = false
		return DONE
	if e.get("cheaper_than_returned", false):
		var returned := m.card(ctx.get("it", 0))
		if not returned or returned.zone != "hand":
			return DONE
		e = e.duplicate()
		e["max_cost"] = returned.cost() - 1
	if e.has("cost_above_selected_by"):
		var selected := m.card(ctx.get("it", 0))
		if not selected:
			return DONE
		e = e.merged({"max_cost": selected.cost() + int(e["cost_above_selected_by"])}, true)
	if e.get("cap_at_group_power", false):
		e = e.merged({"max_cost": selection_power(m, ctx.get("selected_group", []))}, true)
	var opts := _hand_play_options(e)
	if e.get("attach_to_source", false):
		opts["attachment_filter"] = {"uid": ctx.get("src", 0)}
	if e.has("discount_friendly_icons"):
		for unit in m.players[p].units:
			opts["discount"] += unit.aspects().count(e["discount_friendly_icons"])
	if e.has("discount_per_majority_arena"):
		for arena in m.rules.arenas:
			if m.players[p].units_in(arena).size() > m.players[m.opp(p)].units_in(arena).size():
				opts["discount"] += int(e["discount_per_majority_arena"])
	if e.get("discount_by_leaders", false):
		opts["discount"] = m.players[p].units.filter(func(u): return u.is_leader_unit()).size()
	var selected: CardInst
	if ctx.has("_play_mode_card"):
		selected = m.card(ctx["_play_mode_card"])
		ctx.erase("_play_mode_card")
		opts["piloting"] = ctx["_choice"][0] == 1
		ctx.erase("_choice")
	if ctx.has("_choice"):
		var sel: Array = ctx["_choice"]
		ctx.erase("_choice")
		if sel.is_empty():
			ctx["did"] = false
			return DONE
		selected = m.card(sel[0])
		var modes := _hand_play_modes(m, p, selected, e, opts)
		if modes.size() == 2:
			ctx["_play_mode_card"] = selected.uid
			_ask(m, ctx, "option", "Choose how to play %s" % selected.name(), [0, 1], 1, 1, e, p)
			var pilot_opts := opts.duplicate()
			pilot_opts["piloting"] = true
			m.pending["labels"] = ["Play as unit (%d)" % m.play_cost(p, selected, false, opts),
				"Play as Pilot (%d)" % m.play_cost(p, selected, false, pilot_opts)]
			return SUSPEND
		opts["piloting"] = true in modes
	if selected:
		if e.get("captor_is_it", false):
			opts["captor"] = ctx.get("it", 0)
		if selected.zone == "resource":
			opts["from_resource"] = true
		if selected.zone == "captured":
			m.unlink_captive(selected)
		if e.has("force_discount") and selected.has_trait("force"):
			opts["discount"] = int(e["force_discount"])
		ctx["did"] = true
		ctx["it"] = selected.uid
		if e.has("deal_damage_on_play"):
			opts["deal_damage_on_play"] = e["deal_damage_on_play"]
			opts["effect_source"] = ctx.get("src", 0)
		if e.has("attachment_damage"):
			opts["attachment_damage"] = e["attachment_damage"]
			opts["effect_source"] = ctx.get("src", 0)
		var left := int(e.get("count", 1)) - 1
		if left > 0 or e.get("repeat_optional", false):
			var next := e.duplicate()
			next["count"] = left
			m.push_frame([next], ctx.duplicate())
		m._play_card(p, selected, e.get("smuggle", false), opts)
		return DONE
	var cands: Array = []
	var share_with := m.card(ctx.get("it", 0)) if e.get("shares_selected_keyword", false) else null
	for c in _effect_play_pool(m, p, e):
		if e.get("only_revealed", false) and c.uid != ctx.get("revealed", 0):
			continue
		if e.get("only_selected", false) and c.uid != ctx.get("it", 0):
			continue
		if e.get("shares_selected_keyword", false) and (not share_with or not c.shares_keyword(share_with)):
			continue
		if not _hand_play_modes(m, p, c, e, opts).is_empty():
			cands.append(c.uid)
	if cands.is_empty():
		if e.get("source_zone") == "enemy_resources" and not ctx.has("_looked_at_resources"):
			var resources: Array = m.players[m.opp(p)].resources
			if not resources.is_empty():
				ctx["_looked_at_resources"] = true
				_ask(m, ctx, "search", "Inspect enemy resources", [], 0, 0, e, p)
				m.pending["reveal"] = resources.map(func(resource): return resource.uid)
				return SUSPEND
		if e.get("source_zone") == "deck_top" and not ctx.has("_looked_at_deck"):
			var deck: Array = m.players[p].deck
			if not deck.is_empty():
				ctx["_looked_at_deck"] = true
				_ask(m, ctx, "search", "Look at the top card of your deck", [deck[0].uid], 0, 0, e)
				return SUSPEND
		ctx["did"] = false
		return DONE
	var prompt: String = {
		"discard": "Choose a card from your discard pile to play",
		"hand_or_discard": "Choose an upgrade from your hand or a discard pile",
		"hand_or_resource": "Choose a card from your hand or resources",
		"resource": "Choose a card from your resources to play",
		"deck_top": "Look at the top card of your deck. You may play it for free.",
	}.get(e.get("source_zone", "hand"), "Choose a card to play")
	_ask(m, ctx, "hand", _label(ctx, e) + "\n" + prompt, cands, 0 if e.get("optional", false) else 1, 1, e, p)
	if e.get("source_zone") == "enemy_resources":
		m.pending["reveal"] = m.players[m.opp(p)].resources.map(func(resource): return resource.uid)
	return SUSPEND


static func _name_enemy_trait(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var traits := {}
	for card in m.lib.cards.values():
		for trait_name in card.get("traits", []):
			traits[trait_name] = true
	var choices := traits.keys()
	choices.sort()
	if choices.is_empty():
		return DONE
	if ctx.has("_choice"):
		var chosen: String = choices[int(ctx["_choice"][0])]
		ctx.erase("_choice")
		m.removed_enemy_traits[m.opp(ctx["ctl"])][chosen] = m.phase_serial
		m._log("Enemy cards lose the %s trait for this phase." % chosen.capitalize())
		return DONE
	_ask(m, ctx, "option", "Name a trait", range(choices.size()), 1, 1, e)
	m.pending["labels"] = choices.map(func(name): return name.capitalize())
	return SUSPEND


static func _take_enemy_resource(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var controller: int = ctx["ctl"]
	var source := m.card(ctx.get("src", 0))
	if ctx.has("_choice"):
		var resource := m.card(ctx["_choice"][0])
		ctx.erase("_choice")
		ctx["did"] = m.change_resource_controller(resource, controller)
		if ctx["did"] and e.get("until_source_leaves", false) and source:
			m.link_control_to_source(resource, source)
		return DONE
	var options: Array = m.players[m.opp(controller)].resources.map(func(resource): return resource.uid)
	if options.is_empty():
		ctx["did"] = false
		return DONE
	_ask(m, ctx, "resource", "Choose an enemy resource to take", options, 1, 1, e)
	m.pending["hidden_cards"] = true
	return SUSPEND


static func _transfer_upgrade(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var controller: int = ctx["ctl"]
	var source := m.card(ctx.get("src", 0))
	var selected := m.card(ctx.get("_upgrade_to_transfer", 0))
	if selected and ctx.has("_choice"):
		var choice: Array = ctx["_choice"]
		ctx.erase("_choice")
		ctx.erase("_upgrade_to_transfer")
		var destination := m.card(choice[0]) if not choice.is_empty() else null
		if not destination:
			ctx["did"] = false
			return DONE
		m.pay(controller, int(e.get("payment", 0)))
		if selected.in_play():
			var was_leader := selected.is_leader_unit()
			m._defeat_attached_upgrades(selected)
			m._rescue_captives(selected)
			selected.damage = 0
			selected.mods.clear()
			m._note_unit_departure(selected.controller, was_leader)
			m.release_linked_control(selected)
		elif selected.attached_to:
			m.detach_upgrade(selected)
		m.attach_upgrade(selected, destination, {"ctl": controller if e.get("take_control", false) else selected.controller, "moved": true})
		if e.get("take_host_control", false) and m.take_control(destination, controller):
			m.link_control_to_source(destination, selected)
		ctx["did"] = true
		return DONE
	if ctx.has("_choice"):
		var choices: Array = ctx["_choice"]
		ctx.erase("_choice")
		if choices.is_empty():
			ctx["did"] = false
			return DONE
		selected = m.card(choices[0])
	if e.get("move_source", false):
		selected = source
		if not selected or not selected.in_play() or m.players[controller].available() < m.payment_cost(controller, int(e.get("payment", 0))):
			ctx["did"] = false
			return DONE
	if selected:
		var hosts := _transfer_upgrade_hosts(m, selected, source, controller, e)
		if hosts.is_empty():
			ctx["did"] = false
			return DONE
		ctx["_upgrade_to_transfer"] = selected.uid
		_ask(m, ctx, "target", "Choose a new host for %s" % selected.name(), hosts.map(func(host): return host.uid),
			0 if e.get("move_source", false) and e.get("optional", false) else 1, 1, e)
		return SUSPEND
	var options: Array = []
	for upgrade in m.by_uid.values():
		var host: CardInst = upgrade.attached_to
		if (not host or not host.in_play()) and not (e.get("allow_unit", false) and upgrade.in_play()):
			continue
		if e.get("source_host", false) and host != source:
			continue
		if e.get("friendly_host", false) and (not host or host.controller != controller):
			continue
		if e.get("friendly_upgrade", false) and upgrade.controller != controller:
			continue
		if e.get("exclude_pilot", false) and upgrade.is_pilot_upgrade():
			continue
		if e.get("pilot", false) and not upgrade.data.has("pilot"):
			continue
		if e.get("token", false) and not upgrade.is_token:
			continue
		if upgrade.cost() > int(e.get("max_cost", 9999)):
			continue
		if not _transfer_upgrade_hosts(m, upgrade, source, controller, e).is_empty():
			options.append(upgrade.uid)
	if options.is_empty():
		ctx["did"] = false
		return DONE
	_ask(m, ctx, "target", "Choose a card to attach", options, 0 if e.get("optional", false) else 1, 1, e)
	return SUSPEND


static func _transfer_upgrade_hosts(m: Match, up: CardInst, source: CardInst, controller: int, effect: Dictionary) -> Array:
	var host := up.attached_to
	var recipient: int = controller if effect.get("take_control", false) else up.controller
	var piloting: bool = up.is_pilot_upgrade() or effect.get("pilot", false)
	if effect.get("enemy_pilot_destination", false) or effect.get("either_pilot_destination", false):
		return m.all_units().filter(func(candidate):
			return (candidate != up and candidate.has_trait("vehicle")
				and (effect.get("either_pilot_destination", false) or candidate.controller != controller)
				and not candidate.upgrades.any(func(existing): return existing.has_trait("pilot"))
				and (not effect.has("destination_traits") or effect["destination_traits"].any(func(trait_name): return candidate.has_trait(trait_name)))))
	return upgrade_targets(m, recipient, up, piloting).filter(func(candidate):
		return (candidate != up
			and (not effect.get("different", false) or candidate != host)
			and (not effect.get("source_destination", false) or candidate == source)
			and (not effect.get("target_vehicle", false) or candidate.has_trait("vehicle"))
			and (not effect.get("friendly_destination", false) or candidate.controller == controller)
			and (not effect.get("same_host_controller", false) or candidate.controller == host.controller)
			and candidate.name().to_lower() == effect.get("destination_name", candidate.name().to_lower())))


static func _transfer_attacked_upgrade(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var upgrade := m.card(ctx.get("grant_source", 0))
	var attacker := m.card(ctx.get("it", 0))
	if not upgrade or not upgrade.attached_to or not attacker:
		return DONE
	var controller := attacker.controller
	if ctx.has("_choice"):
		var host := m.card(ctx["_choice"][0])
		ctx.erase("_choice")
		upgrade.attached_to.upgrades.erase(upgrade)
		m.attach_upgrade(upgrade, host, {"ctl": controller})
		return DONE
	var options := upgrade_targets(m, controller, upgrade).filter(func(unit): return unit.controller == controller)
	if options.is_empty():
		return DONE
	_ask(m, ctx, "target", "Attach the captured upgrade to one of your units", options.map(func(unit): return unit.uid),
		1, 1, e, controller)
	return SUSPEND


static func _return_resources(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var defeat: bool = e["op"] == "defeat_owned_resource"
	var player := _effect_player(m, e.get("who", "self"), ctx)
	if ctx.has("_choice"):
		var count := 0
		for uid in ctx["_choice"]:
			var card := m.card(uid)
			if defeat:
				m.defeat_resource(card, player)
			else:
				m.return_to_hand(card)
				count += 1
		ctx.erase("_choice")
		ctx["returned_resources"] = count
		ctx["did"] = count > 0
		return DONE
	var resources: Array = m.players[player].resources
	if defeat:
		resources = resources.filter(func(card): return card.owner == player)
	if resources.is_empty():
		ctx["did"] = false
		return DONE
	var maximum := resources.size() if e.get("all", false) else mini(2, resources.size())
	_ask(m, ctx, "resource", "Choose a resource to defeat" if defeat else "Choose resources to return to hand",
		resources.map(func(card): return card.uid), 1 if defeat else 0, 1 if defeat else maximum, e, player)
	return SUSPEND


static func _defeat_friendly_credits(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var player: int = ctx["ctl"]
	var ps: PlayerState = m.players[player]
	if ctx.has("_choice"):
		var count := int(ctx["_choice"][0])
		ctx.erase("_choice")
		ps.credits -= count
		ctx["did"] = count > 0
		ctx["defeated_credits"] = count
		if count > 0:
			m.events.append({"t": "credits", "p": player, "n": -count})
		return DONE
	if ps.credits <= 0:
		ctx["did"] = false
		return DONE
	var amounts := range(mini(ps.credits, 1) if not e.get("any", false) else ps.credits, -1, -1)
	_ask(m, ctx, "option", "How many Credits to defeat?", amounts, 1, 1, e)
	m.pending["labels"] = amounts.map(func(count): return "Defeat %d" % count if count > 0 else "Skip")
	return SUSPEND


static func _hunter_resource(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var player: int = ctx["ctl"]
	var side: PlayerState = m.players[player]
	if not ctx.has("_choice"):
		if side.resources.is_empty():
			return DONE
		_ask(m, ctx, "resource", "Choose a resource to reveal", side.resources.map(func(card): return card.uid),
			0 if e.get("optional_reveal", false) else 1, 1, e)
		return SUSPEND
	var picked: Array = ctx["_choice"]
	ctx.erase("_choice")
	if picked.is_empty():
		return DONE
	var revealed := m.card(picked[0])
	m.events.append({"t": "reveal_top", "uid": revealed.uid, "p": player})
	if side.units.any(func(unit): return "cunning" in unit.aspects() and unit.name() == revealed.name()):
		m.return_to_hand(revealed)
		if not side.deck.is_empty():
			m.move_to_resources(player, side.deck[0], true)
	return DONE


static func _campaign_zone_reveal(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var player: int = ctx["ctl"]
	var scanner: bool = e["op"] == "scan_resources"
	var disaster: bool = e["op"] == "reveal_disaster"
	var zone: Array = m.players[m.opp(player)].resources if scanner else m.players[player].hand
	if ctx.has("_choice"):
		var picked: Array = ctx["_choice"]
		ctx.erase("_choice")
		var src := m.card(ctx["src"])
		for uid in picked:
			var card := m.card(uid)
			m.events.append({"t": "reveal_top", "uid": uid, "p": card.controller})
			if not scanner and not disaster:
				if src and src.in_play():
					m.attach_token(src, "experience")
			elif scanner and card.has_kw("smuggle"):
				var state: PlayerState = m.players[card.controller]
				m.defeat_resource(card, state.index)
				if not state.deck.is_empty():
					m.move_to_resources(state.index, state.deck[0], true)
		if disaster and (not picked.is_empty() or m.players[player].discard.any(func(card): return card.has_trait("disaster"))):
			m.draw(player, 1)
		return DONE
	var options: Array = zone.filter(func(card):
		return scanner or (card.has_trait("disaster") if disaster else "vigilance" in card.aspects())
	).map(func(card): return card.uid)
	var count := mini(options.size(), 1 if disaster else (3 if scanner else 4))
	if count == 0:
		if disaster and m.players[player].discard.any(func(card): return card.has_trait("disaster")):
			m.draw(player, 1)
		return DONE
	var prompt := "Reveal a Disaster card" if disaster else ("Choose enemy resources to reveal" if scanner else "Reveal up to four Vigilance cards")
	_ask(m, ctx, "search" if not scanner else "resource", prompt,
		options, count if scanner else 0, count, e)
	if scanner:
		m.pending["hidden_cards"] = true
	return SUSPEND


static func _cocky_reveal(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var deck: Array = m.players[ctx["ctl"]].deck
	var seen: Array = ctx.get("cocky_cards", [])
	var total := int(ctx.get("cocky_cost", 0))
	var finished := false
	if ctx.has("_choice"):
		finished = ctx["_choice"][0] == 0
		ctx.erase("_choice")
	if not finished and seen.size() < mini(7, deck.size()):
		var revealed: CardInst = deck[seen.size()]
		seen.append(revealed)
		total += revealed.cost()
		ctx["cocky_cards"] = seen
		ctx["cocky_cost"] = total
		m.events.append({"t": "reveal_top", "uid": revealed.uid, "p": ctx["ctl"]})
		if seen.size() < mini(7, deck.size()):
			_ask(m, ctx, "option", "Total cost %d · Keep revealing?" % total, [0, 1], 1, 1, e)
			m.pending["labels"] = ["Stop", "Reveal the next card"]
			return SUSPEND
	var unit := m.card(ctx.get("it", 0))
	if unit and unit.in_play() and total <= 7:
		queue_damage(m, [damage_packet(unit, total, m.card(ctx["src"]))], {}, [], ctx)
	for revealed in seen:
		deck.erase(revealed)
	m._shuffle(seen)
	deck.append_array(seen)
	ctx.erase("cocky_cards")
	ctx.erase("cocky_cost")
	return DONE


static func _guess_top_cost(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var player: int = ctx["ctl"]
	var deck: Array = m.players[player].deck
	if deck.is_empty():
		return DONE
	if not ctx.has("guessed_cost"):
		if not ctx.has("_choice"):
			var values := range(0, 16)
			_ask(m, ctx, "option", "Name the top card’s cost", values, 1, 1, e)
			m.pending["labels"] = values.map(func(value): return str(value))
			return SUSPEND
		ctx["guessed_cost"] = int(ctx["_choice"][0])
		ctx.erase("_choice")
	var top: CardInst = deck[0]
	if top.cost() != int(ctx["guessed_cost"]):
		if not ctx.has("_choice"):
			_ask(m, ctx, "search", "The cost did not match · Continue", [top.uid], 0, 0, e)
			m.pending["reveal"] = [top.uid]
			return SUSPEND
	elif not ctx.has("_choice"):
		_ask(m, ctx, "search", "The cost matched · Reveal and draw?", [top.uid], 0, 1, e)
		m.pending["reveal"] = [top.uid]
		return SUSPEND
	elif not ctx["_choice"].is_empty():
		m.events.append({"t": "reveal_top", "uid": top.uid, "p": player})
		m.draw(player, 1)
	ctx.erase("guessed_cost")
	ctx.erase("_choice")
	return DONE


static func _hand_play_modes(m: Match, p: int, card: CardInst, e: Dictionary, opts: Dictionary) -> Array:
	var modes: Array = []
	var smuggle: bool = e.get("smuggle", false)
	if card == null or card.has_constant("first_action_only") or m.card_play_prohibited(p, card):
		return modes
	if e.get("share_only_friendly_unit_trait", false):
		var units: Array = m.players[p].units
		if units.size() != 1 or not units[0].traits().any(card.has_trait):
			return modes
	if e.has("name") and card.name().to_lower() != e["name"]:
		return modes
	if e.has("trait") and not card.has_trait(e["trait"]):
		return modes
	if e.has("not_trait") and card.has_trait(e["not_trait"]):
		return modes
	if e.has("keyword") and not card.has_kw(e["keyword"]):
		return modes
	if e.get("defeated_this_phase", false) and not m.defeated_cards_this_phase.any(func(cards): return card in cards):
		return modes
	if e.has("traits_any") and not e["traits_any"].any(func(tag): return card.has_trait(tag)):
		return modes
	for piloting in [false, true]:
		if not piloting and e.get("pilot_only", false):
			continue
		if piloting and (smuggle or not card.data.has("pilot")):
			continue
		var t := "upgrade" if piloting else card.card_type()
		var kind: String = e.get("kind", "card")
		if kind != "card" and kind != t and not (kind == "non-unit" and t != "unit"):
			continue
		if t == "unit" and not (m.arena_for(card) in m.rules.arenas):
			continue
		if t == "upgrade":
			var host_filter: Dictionary = opts.get("attachment_filter", {})
			var hosts := upgrade_targets(m, p, card, piloting)
			if not host_filter.is_empty():
				hosts = hosts.filter(func(host): return matches(m, host, host_filter, {"ctl": p, "src": card.uid}))
			if hosts.is_empty():
				continue
		var pilot: Dictionary = card.data.get("pilot", {})
		var aspects: Array = pilot["aspects"] if piloting else card.aspects()
		var cost := int(pilot["cost"]) if piloting else card.cost()
		if e.has("aspect") and e["aspect"] not in aspects:
			continue
		if e.has("exclude_aspect") and e["exclude_aspect"] in aspects:
			continue
		if cost > int(e.get("max_cost", 999)):
			continue
		if e.has("max_power") and (t != "unit" or card.printed_power() > int(e["max_power"])):
			continue
		var play_opts := opts.duplicate()
		play_opts["piloting"] = piloting
		if e.has("force_discount") and card.has_trait("force"):
			play_opts["discount"] = int(e["force_discount"])
		if m.minimum_play_cost(p, card, smuggle, play_opts) + int(opts.get("reserved_resources", 0)) <= m.players[p].available():
			modes.append(piloting)
	return modes



## Extra Action costs ("Action [Exhaust, defeat a friendly unit]: ..."):
## returns {"ok": can it be paid now, "ops": effects that pay it}.
static func extra_cost(m: Match, p: int, src: CardInst, other: String, source_exhausts := false) -> Dictionary:
	var o := other.to_lower().strip_edges()
	var ps: PlayerState = m.players[p]
	var friendly := {"s": "choose", "kind": "unit", "side": "friendly"}
	var ctx := {"ctl": p, "src": src.uid}
	if o.begins_with("use the force"):
		return {"ok": ps.force_token, "ops": [{"op": "use_force"}]}
	if o == "exhaust a friendly unit":
		var t := friendly.duplicate()
		t["ready"] = true
		t["other"] = source_exhausts
		return {"ok": not candidates(m, t, ctx).is_empty(), "ops": [{"op": "exhaust", "t": t}]}
	if o == "ready an exhausted enemy unit":
		var target := {"s": "choose", "kind": "unit", "side": "enemy", "exhausted": true}
		return {"ok": not candidates(m, target, ctx).is_empty(), "ops": [{"op": "ready", "t": target}]}
	if o == "defeat a friendly unit":
		var t2 := friendly.duplicate()
		t2["nonleader"] = true
		return {"ok": not candidates(m, t2, ctx).is_empty(), "ops": [{"op": "defeat", "t": t2}]}
	if o == "defeat a friendly token":
		return {"ok": not _friendly_tokens(m, p).is_empty(), "ops": [{"op": "_defeat_friendly_token"}]}
	if o == "defeat a friendly credit token":
		return {"ok": ps.credits > 0, "ops": [{"op": "_pay_credit_cost"}]}
	if o == "defeat a friendly upgrade":
		var t := {"s": "choose", "kind": "upgrade", "side": "friendly"}
		return {"ok": not candidates(m, t, ctx).is_empty(), "ops": [{"op": "defeat", "t": t}]}
	if o == "discard a unit from your hand":
		return {"ok": ps.hand.any(func(c): return c.card_type() == "unit"),
			"ops": [{"op": "discard", "n": 1, "unit_only": true}]}
	if o == "discard 2 cards from your hand":
		return {"ok": ps.hand.size() >= 2, "ops": [{"op": "discard", "n": 2}]}
	if o == "defeat a friendly resource":
		return {"ok": not ps.resources.is_empty(), "ops": [{"op": "_choose_defeat_resource"}]}
	if o == "discard a card from your hand":
		return {"ok": not ps.hand.is_empty(), "ops": [{"op": "discard", "n": 1, "who": "self"}]}
	if o == "defeat this upgrade":
		return {"ok": src.zone == "upgrade", "ops": [{"op": "defeat", "t": {"s": "self"}}]}
	if o == "defeat this unit":
		return {"ok": src.in_play() and src.card_type() == "unit", "ops": [{"op": "defeat", "t": {"s": "self"}}]}
	if o == "defeat a heroic resolve on this unit":
		var target := {"s": "choose", "kind": "upgrade", "name": "heroic resolve", "attached_to_source": true}
		return {"ok": not candidates(m, target, ctx).is_empty(), "ops": [{"op": "defeat", "t": target}]}
	var mc := RegEx.create_from_string("^discard a card that costs (\\d+) or more from your hand$").search(o)
	if mc:
		var need := int(mc.get_string(1))
		for c in ps.hand:
			if c.cost() >= need:
				return {"ok": true, "ops": [{"op": "discard", "n": 1, "who": "self", "min_cost": need}]}
		return {"ok": false}
	if o == "discard a card from your deck":
		return {"ok": not ps.deck.is_empty(), "ops": [{"op": "_mill", "n": 1, "p": p}]}
	if o in ["return this unit to its owner's hand", "return this unit to his owner's hand"]:
		return {"ok": src.in_play() and not src.is_leader() and not src.is_token,
			"ops": [{"op": "bounce", "t": {"s": "self"}}]}
	var md := RegEx.create_from_string("^deal (\\d+) damage to a friendly unit$").search(o)
	if md:
		return {"ok": not candidates(m, friendly, ctx).is_empty(), "ops": [{"op": "damage", "n": int(md.get_string(1)), "t": friendly.duplicate()}]}
	var mb := RegEx.create_from_string("^deal (\\d+) damage to your base$").search(o)
	if mb:
		return {"ok": true, "ops": [{"op": "damage", "n": int(mb.get_string(1)), "t": {"s": "own_base"}}]}
	var mr := RegEx.create_from_string("^return a friendly (\\w+) unit to its owner's hand$").search(o)
	if mr:
		var t4 := friendly.duplicate()
		t4["trait"] = mr.get_string(1)
		t4["nonleader"] = true
		return {"ok": not candidates(m, t4, ctx).is_empty(), "ops": [{"op": "bounce", "t": t4}]}
	return {"ok": false}

static func _friendly_tokens(m: Match, p: int) -> Array:
	var options := m.trigger_sources().filter(func(c): return c.controller == p and c.is_token).map(func(c): return c.uid)
	if m.players[p].credits > 0:
		options.append(0)
	return options


static func _split_unit_damage(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var assigned: Dictionary = ctx.get("_split_damage", {})
	var finished := false
	if ctx.has("_choice"):
		var selected: Array = ctx["_choice"]
		ctx.erase("_choice")
		finished = selected.is_empty()
		if not finished:
			var uid := int(selected[0])
			assigned[uid] = int(assigned.get(uid, 0)) + 1
	var heals: bool = e.get("heal", false)
	var token: String = e.get("token", "")
	var dealer := m.card(ctx.get("it", 0) if e.get("dealer_is_it", false) else ctx.get("src", 0))
	var options := candidates(m, e.get("target", {"kind": "unit"}), ctx).filter(func(c):
		return not heals or c.damage > int(assigned.get(c.uid, 0))).map(func(c): return c.uid)
	var remaining := dealer.power() if e.get("dealer_is_it", false) and dealer else int(e.get("n", 0))
	if e.get("amount_from_power", false):
		remaining = int(ctx.get("lki_power", dealer.power() if dealer else 0))
	if e.get("amount_from_discard", false):
		remaining = int(ctx.get("discarded_cost", 0))
	if e.has("n_if") and condition(m, e["n_if"], ctx):
		remaining = int(e["alternate_n"])
	for uid in assigned:
		remaining -= int(assigned[uid])
	if finished or remaining <= 0 or options.is_empty():
		ctx["allocated_amount"] = 0
		if heals:
			ctx["healed_amount"] = 0
		var packets: Array = []
		for uid in assigned:
			ctx["allocated_amount"] += int(assigned[uid])
			if heals:
				ctx["healed_amount"] += m.heal(m.card(uid), assigned[uid])
			elif not token.is_empty():
				for _index in int(assigned[uid]):
					m.attach_token(m.card(uid), token, false, ctx["ctl"])
				m.notify_upgrades_attached(m.card(uid))
			else:
				packets.append(damage_packet(m.card(uid), assigned[uid], dealer))
		ctx.erase("_split_damage")
		queue_damage(m, packets, {}, [], ctx)
		return DONE
	ctx["_split_damage"] = assigned
	var require_selection: bool = e.get("required", false) or (e.get("all_if_started", false) and not assigned.is_empty())
	var prompt := "Choose damage to heal" if heals else "Assign damage to units"
	if not token.is_empty():
		prompt = "Assign %s tokens" % token.capitalize()
	_ask(m, ctx, "damage_assignment", "%s · %d left" % [prompt, remaining], options,
		1 if require_selection else 0, 1, {"op": token if not token.is_empty() else ("heal" if heals else "damage")})
	m.pending["assigned"] = assigned.duplicate()
	return SUSPEND

static func _enemy_effect_immune(c: CardInst, ctl: int, op: String) -> bool:
	if op == "bounce" and c.flags.get("objective_target", false):
		return true
	if c.controller == ctl:
		return false
	if op in ["defeat", "bounce"] and c.zone == "upgrade" and c.attached_to:
		var host := c.attached_to
		if c.controller == host.controller and host.has_constant("protect_sole_friendly_upgrade"):
			if host.upgrades.filter(func(upgrade): return upgrade.controller == host.controller).size() == 1:
				return true
	if op == "exhaust":
		return c.has_constant("enemy_exhaust_immune") or c._continuous("enemy_exhaust_immunity") > 0
	if op == "bounce" and c._continuous("enemy_bounce_immunity") > 0:
		return true
	if op == "capture":
		return c.has_constant("enemy_removal_immune") or c.has_constant("enemy_capture_immune")
	return c.has_constant("enemy_removal_immune") or c.has_constant("enemy_defeat_bounce_immune") \
		or (op == "defeat" and c.has_constant("enemy_defeat_immune"))


static func _pilot_transition(m: Match, e: Dictionary, ctx: Dictionary) -> int:
	var source := m.card(int(ctx["src"]))
	if not source:
		return DONE
	var p := source.controller
	var into_unit: bool = e["op"] == "_pilot_into_unit"
	var options: Array = []
	if into_unit:
		if "ground" in m.rules.arenas:
			options = [1, 0]
	elif source.in_play():
		options = upgrade_targets(m, p, source, true).filter(func(host):
			return host != source and not host.upgrades.any(func(up): return up.has_trait("pilot"))).map(func(host): return host.uid)
	if not ctx.has("_choice") and not options.is_empty():
		if into_unit:
			_ask(m, ctx, "yesno", "Move %s to ground exhausted instead of defeating the upgrade?" % source.name(), options, 1, 1)
		else:
			_ask(m, ctx, "target", "You may attach %s as a Pilot" % source.name(), options, 0, 1)
		return SUSPEND
	var selected: Array = ctx.get("_choice", [])
	ctx.erase("_choice")
	source.flags.erase("pilot_replacement_pending")
	if not selected.is_empty() and selected[0] in options and selected[0] != 0:
		if into_unit:
			source.attached_to.upgrades.erase(source)
			source.attached_to = null
			m._put_in_play(source, "ground", true)
		else:
			var host := m.card(selected[0])
			m._defeat_attached_upgrades(source)
			m._rescue_captives(source)
			source.damage = 0
			source.mods.clear()
			if m.attack.get("t", 0) == source.uid and m.attack.get("a", 0) != 0:
				m.attack["defender_defeated"] = true
			m.attach_upgrade(source, host)
	elif e.get("replace", false):
		m.defeat(source, e.get("departing_host", false), true)
	return DONE
