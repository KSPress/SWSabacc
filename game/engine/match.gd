class_name Match
extends RefCounted
## The SWU rules engine for one game. Pure logic (no Nodes): the board UI, the
## headless simulator and the tests all drive it through the same API:
##
##   setup(cfg)                 build players, shuffle, queue setup steps
##   pending                    non-empty => someone must answer a choice
##   submit_choice(selection)   answer it (Array of uids / indices)
##   legal_actions(p)           what player p may do now (action phase)
##   do_action(action)          perform one action
##   take_events()              drain animation events for the view
##
## Everything that happens (setup, regroup, abilities, attacks) is an op in a
## stack of frames (see Effects). A frame that needs input suspends and sets
## `pending`, which keeps the whole flow resumable and replayable.

const SIDES := ["player", "enemy"]

var lib: CardLibrary
var rules: RuleSet
var players: Array = []
var linked_duel_cards: Array = []
var ground_duel := false
var lando_space_campaign := false
var removed_enemy_traits := [{}, {}]
var rng := RandomNumberGenerator.new()
var seed_value := 0
var round_num := 1
var regroup_count_this_round := 0
var phase := "setup"            # setup | action | regroup | over
var phase_serial := 0           # bumps every phase, for "this phase" durations
var named_card_rules: Array[Dictionary] = []
var active := 0
var initiative := 0
var consecutive_passes := 0
var outcome_reason := ""
var winner := -1                # 0/1, 2 = draw
var events: Array = []
var log_lines: Array = []
var pending: Dictionary = {}
var frames: Array = []
var next_regroup_effects: Array[Dictionary] = []
var next_action_effects: Array[Dictionary] = []
var next_initiative_effects: Array[Dictionary] = []
var action_end_effects: Array[Dictionary] = []
var by_uid: Dictionary = {}
var tokens: Array = []          # claimable token definitions in this match
var tokens_claimed: Dictionary = {}
var objective: Objective
var attack: Dictionary = {}
var defeated_this_phase := [0, 0]
var attacked_with := [[], []]
var friendly_attacker_defeat_phase := [-1, -1]
var friendly_leader_departure_phase := [-1, -1]
var indirect_damage_phase := [-1, -1]
var defeated_enemy_phase := [-1, -1]
var friendly_upgrade_defeated_phase := [-1, -1]
var gave_token_upgrade_phase := [-1, -1]
var event_play_banned_phase := [-1, -1]
var actions_taken_this_phase := [0, 0]
var cards_drawn_this_phase := [0, 0]
var enemy_base_damage_dealt := [0, 0]
var training_equipment := [{}, {}]
var base_attacked_this_phase := [false, false]
var base_attacked_on_enemy_action := [-1, -1]
var forced_attacks := [{}, {}]
var played_aspect_counts := [{}, {}]
var played_this_phase := [[], []]         # CardInst played this phase, per player
var defeated_cards_this_phase := [[], []]  # CardInst (controller's side) defeated this phase
var units_left_this_phase := [0, 0]
var units_entered_this_phase := [[], []]
var discarded_from_hand_or_deck_this_phase := [false, false]
var discarded_hand_this_phase := [0, 0]
var token_created_this_phase := [false, false]
var history: Array = []         # [{"a":..}, {"choice":[..]}] for deterministic replays
var _next_uid := 1
var _need_advance := false
var _last_actor := 0
var _extra_action := false
var roster_losses := [[], []]
var roster_reserve_losses := [[], []]
var roster_leader_lost := [false, false]
var _tracked_roster := {}


# ---------------------------------------------------------------- setup

## cfg = {
##   seed, rules: RuleSet,
##   players: [{name, leader, base, deck:[ids], ai, profile, base_hp_bonus, preplaced:[{id, arena, flags}]}],
##   tokens: [token defs], objective: {type, params}
## }
func setup(p_lib: CardLibrary, cfg: Dictionary) -> void:
	lib = p_lib
	rules = cfg.get("rules", RuleSet.premier())
	linked_duel_cards = cfg.get("linked_duel_cards", [])
	ground_duel = cfg.get("ground_duel", false)
	lando_space_campaign = cfg.get("lando_space_campaign", false)
	seed_value = int(cfg.get("seed", randi()))
	rng.seed = seed_value
	players.clear()
	roster_losses = [[], []]
	roster_reserve_losses = [[], []]
	roster_leader_lost = [false, false]
	_tracked_roster.clear()
	var track_roster: bool = cfg.get("track_roster_losses", false)
	var goal: Dictionary = cfg.get("objective", {})
	var hunt_id: String = goal.get("params", {}).get("target", "") if goal.get("type") == "hunt" else ""
	for i in 2:
		var pc: Dictionary = cfg["players"][i]
		var ps := PlayerState.new()
		ps.index = i
		ps.display_name = pc.get("name", "Player %d" % (i + 1))
		ps.is_ai = pc.get("ai", i == 1)
		ps.ai_profile = pc.get("profile", "tempo")
		ps.ai_level = int(pc.get("ai_level", -1))
		ps.command_aspect = pc.get("command_aspect", "")
		ps.hero_skin = pc.get("hero_skin", "")
		players.append(ps)
		if pc.get("leader", "") != "":
			ps.leader = _new_inst(pc["leader"], i)
			ps.leader.zone = "leader"
			if track_roster:
				_tracked_roster[ps.leader.uid] = true
		if pc.get("support_leader", "") != "":
			ps.support_leader = _new_inst(pc["support_leader"], i)
			ps.support_leader.zone = "leader"
		for leader in ps.leaders():
			_apply_leader_mods(leader, pc.get("leader_mods", {}).get(leader.id, []))
		if int(pc.get("command_hp", 0)) > 0:
			if ps.leader:
				ps.base = ps.leader
			else:
				var command_id := "CONQUEST_COMMAND_%d" % i
				ps.base = _register_inst(command_id, {"name": pc.get("command_name", "Local command"), "type": "base",
					"hp": int(pc["command_hp"]), "conquest_command": true, "command_world": pc.get("command_world", ""),
					"art": pc.get("command_art", "")}, i)
			ps.base.command_aspect = ps.command_aspect
			ps.base.command_hp = int(pc["command_hp"])
			ps.base.command_shields = int(pc.get("command_shields", 0))
			if ps.leader:
				ps.leader.command_power_bonus = int(pc.get("command_power_bonus", 0))
				var arena := arena_for(ps.leader)
				_put_in_play(ps.leader, arena if arena in rules.arenas else str(rules.arenas[0]), false, false)
				if pc.get("opening_leader_shield", false):
					attach_token(ps.leader, "shield")
			else:
				ps.base.zone = "base"
		else:
			ps.base = _new_inst(pc.get("base", ""), i)
			ps.base.zone = "base"
			var hp_target := rules.base_hp_override if rules.base_hp_override > 0 else ps.base.printed_hp()
			if int(pc.get("base_hp", 0)) > 0:
				hp_target = int(pc["base_hp"])
			hp_target += int(pc.get("base_hp_bonus", 0))
			if hp_target != ps.base.printed_hp():
				ps.base.mods.append({"h": hp_target - ps.base.printed_hp(), "dur": "permanent"})
		var oil_bath_card: String = pc.get("oil_bath_card", "")
		var primary_deck: Array = pc.get("deck", [])
		var starting_deck: Array = primary_deck + pc.get("reserve_cards", [])
		var preplaced: Array = pc.get("preplaced", [])
		var moved_target := {}
		if i == 1 and not hunt_id.is_empty():
			for entry in preplaced:
				if entry["id"] == hunt_id:
					moved_target = entry
					starting_deck.append(hunt_id)
		for deck_index in starting_deck.size():
			var cid: String = starting_deck[deck_index]
			if not lib.has(cid):
				push_warning("Match: unknown card id %s skipped" % cid)
				continue
			var c := _new_inst(cid, i)
			c.zone = "deck"
			if not moved_target.is_empty() and cid == hunt_id:
				c.data = c.data.merged({"hp": int(moved_target.get("hp", c.printed_hp()))}, true)
			if track_roster:
				_tracked_roster[c.uid] = "reserve" if deck_index >= primary_deck.size() else true
			if cid == oil_bath_card:
				c.flags["campaign_oil_bath"] = true
				oil_bath_card = ""
			ps.deck.append(c)
		_shuffle(ps.deck)
		ps.base.damage = int(pc.get("base_damage", 0))
		ps.first_unit_experience = int(pc.get("first_unit_experience", 0))
		ps.first_unit_shield = int(pc.get("first_unit_shield", 0))
		ps.card_upgrades = pc.get("card_upgrades", {})
		training_equipment[i] = pc.get("training_equipment", {})
		ps.force_token = int(pc.get("start_force", 0)) > 0
		for pre in preplaced:
			if (i == 1 and pre["id"] == hunt_id) or not lib.has(pre["id"]):
				continue
			var u := _new_inst(pre["id"], i)
			if track_roster and pre.get("roster", false):
				_tracked_roster[u.uid] = true
			_put_in_play(u, pre.get("arena", u.arena()), not pre.get("ready", true), false)
			u.flags.merge(pre.get("flags", {}), true)
			if pre.has("hp"):
				u.mods.append({"h": int(pre["hp"]) - u.printed_hp(), "dur": "permanent"})
			if pre.has("power"):
				u.mods.append({"p": int(pre["power"]) - u.printed_power(), "dur": "permanent"})
			_apply_card_upgrades(u)
			if pre.get("shield", false):
				attach_token(u, "shield")
		for cid in pc.get("bonus_hand", []):
			if lib.has(cid):
				var hc := _new_inst(cid, i)
				hc.zone = "hand"
				ps.hand.append(hc)
	tokens = Tokens.resolve(cfg.get("tokens", ["initiative"]))
	objective = Objective.create(cfg.get("objective", {"type": "standard"}))
	objective.setup(self)
	for p in 2:
		if cfg["players"][p].get("deploy_leader_at_start", false) and players[p].leader and not players[p].leader.is_commander():
			var leader: CardInst = players[p].leader
			leader.deployed = true
			leader.epic_used = true
			_put_in_play(leader, "space", false, false)
			var opening_hp := int(cfg["players"][p].get("opening_leader_hp", 0))
			if opening_hp > leader.printed_hp():
				leader.mods.append({"h": opening_hp - leader.printed_hp(), "dur": "permanent"})
			if cfg["players"][p].get("opening_leader_shield", false):
				attach_token(leader, "shield")
	var random_first := rng.randi_range(0, 1)
	var first := int(cfg.get("first", -1))
	initiative = first if first in [0, 1] else random_first
	_log("%s has the initiative." % players[initiative].display_name)
	var seq: Array = []
	var pcs: Array = cfg["players"]
	for p in [initiative, 1 - initiative]:
		seq.append({"op": "_draw", "p": p, "n": maxi(0, rules.starting_hand + int(players[p].base.data.get("opening_hand_delta", 0)) + int(pcs[p].get("extra_hand", 0)))})
	if rules.allow_mulligan:
		for p in [initiative, 1 - initiative]:
			if not players[p].base.data.get("no_mulligan", false):
				seq.append({"op": "_mulligan", "p": p})
	for p in [initiative, 1 - initiative]:
		seq.append({"op": "_setup_resources", "p": p, "n": rules.starting_resources})
		if int(pcs[p].get("extra_resources", 0)) > 0:
			seq.append({"op": "_deck_to_resources", "p": p, "n": int(pcs[p]["extra_resources"])})
	seq.append({"op": "_start_action"})
	push_frame(seq, {"ctl": initiative})
	pump()


func _new_inst(cid: String, owner_idx: int) -> CardInst:
	var data := lib.get_card(cid)
	if data.is_empty():
		data = {"id": cid, "name": cid, "type": "unit", "power": 1, "hp": 1, "cost": 1, "text": "MISSING CARD DATA", "implemented": "manual"}
	return _register_inst(cid, data, owner_idx)


func succeed_commander(outgoing: CardInst, id: String) -> void:
	var player: PlayerState = players[outgoing.controller]
	var successor := _new_inst(id, player.index)
	successor.command_hp = outgoing.command_hp
	var damage := mini(outgoing.damage, successor.command_hp - 1)
	successor.command_power_bonus = outgoing.command_power_bonus
	player.base = successor
	player.leader = successor
	var arena := outgoing.zone
	outgoing.command_hp = 0
	defeat(outgoing)
	_put_in_play(successor, arena, false, false)
	successor.damage = damage


func _register_inst(cid: String, data: Dictionary, owner_idx: int) -> CardInst:
	var c := CardInst.new(_next_uid, cid, data, owner_idx)
	c.battle = weakref(self)
	_next_uid += 1
	by_uid[c.uid] = c
	return c


func _apply_leader_mods(leader: CardInst, modifications: Array) -> void:
	if modifications.is_empty():
		return
	leader.data = leader.data.duplicate(true)
	if "early_deploy" in modifications and leader.data.has("epic_cost"):
		leader.data["epic_cost"] = maxi(0, int(leader.data["epic_cost"]) - 1)
	for key in ["leader_unit", "pilot"]:
		if not leader.data.has(key):
			continue
		var deployed: Dictionary = leader.data[key]
		if "leader_armor" in modifications:
			deployed["hp"] = int(deployed.get("hp", 0)) + 2
		if "leader_weapon" in modifications:
			deployed["power"] = int(deployed.get("power", 0)) + 1


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


# ---------------------------------------------------------------- queries

func opp(p: int) -> int:
	return 1 - p


func card(uid: int) -> CardInst:
	return by_uid.get(uid)


func all_units() -> Array:
	var units: Array = []
	for ps in players:
		units.append_array(ps.units)
	return units


func trigger_sources() -> Array:
	var result := all_units()
	for player in players:
		if not player.base.is_commander():
			result.append(player.base)
		for leader in player.leaders():
			if not leader.deployed and not leader.is_commander():
				result.append(leader)
	for instance in by_uid.values():
		if instance.zone == "upgrade":
			result.append(instance)
	return result


func is_over() -> bool:
	return winner >= 0


func can_act(p: int) -> bool:
	return phase == "action" and winner < 0 and pending.is_empty() and frames.is_empty() and active == p


## Cost to play `c` for player p, including aspect penalties (+2 per missing icon).
func play_cost(p: int, c: CardInst, smuggle := false, opts := {}) -> int:
	if _has_free_copy(p, c, opts):
		return 0
	if opts.get("free", false):
		return 0
	var upgrade_play: bool = c.card_type() == "upgrade" or opts.get("piloting", false)
	if upgrade_play and not opts.get("target"):
		var hosts := upgrade_hosts(p, c, opts)
		if not hosts.is_empty():
			var lowest := 99999
			for host in hosts:
				lowest = mini(lowest, play_cost(p, c, smuggle, opts.merged({"target": host}, true)))
			return lowest
	var cost := c.cost()
	var needed: Array = c.aspects()
	if smuggle:
		var sm: Dictionary = opts.get("smuggle_rule", {})
		if sm.is_empty():
			var options := smuggle_options(p, c)
			if not options.is_empty():
				var lowest := 99999
				for option in options:
					lowest = mini(lowest, play_cost(p, c, true, opts.merged({"smuggle_rule": option}, true)))
				return lowest
		cost = int(sm.get("v", cost))
		needed = sm.get("aspects", needed)
	elif opts.get("piloting", false):
		cost = int(c.data["pilot"]["cost"])
		needed = c.data["pilot"]["aspects"]
	var leader: CardInst = players[p].leader
	var ignore_fortify := c.has_kw("fortify") and leader != null and leader.abilities_with("constant").any(func(a): return a.get("flag") == "ignore_fortify_aspects")
	var skip_penalty: bool = not rules.aspect_penalties or opts.get("ignore_aspects", false) or ignore_fortify
	if upgrade_play and opts.get("target"):
		var host: CardInst = opts["target"]
		skip_penalty = skip_penalty or c.abilities_with("host_ignore_aspects").any(func(rule):
			return Effects.matches(self, host, rule["filter"], {"ctl": p, "src": c.uid, "static_filter": true}))
		skip_penalty = skip_penalty or (host.controller == p and host.abilities_with("ignore_host_upgrade_aspects").any(
			func(rule): return c.has_trait(rule["trait"])))
	if not skip_penalty and not _ignores_aspects(p, c, needed, opts):
		var pool: Array = players[p].aspect_pool().duplicate()
		var ignore_one: bool = opts.get("ignore_one_basic_aspect", false)
		for a in needed:
			var i := pool.find(a)
			if i >= 0:
				pool.remove_at(i)
			elif ignore_one and a in ["vigilance", "command", "aggression", "cunning"]:
				ignore_one = false
			elif opts.get("ignore_aspect", "") == a:
				continue
			elif c.abilities_with("ignore_own_aspect").any(func(rule):
				return a == rule["aspect"] and Effects.condition(self, rule["condition"], {"ctl": p, "src": c.uid})):
				continue
			else:
				cost += 2
	var discount := int(opts.get("discount", 0)) + _play_discount(p, c, needed, opts)
	if upgrade_play and opts.get("target"):
		discount += _target_upgrade_discount(p, c, opts["target"])
	for rule in named_card_rules:
		if rule["effect"] == "surcharge" and rule["player"] != p and _named_rule_applies(rule, c):
			cost += 3
	var raw_cost := maxi(0, cost - discount)
	return raw_cost if opts.get("quote_raw_cost", false) else payment_cost(p, raw_cost)


func _has_free_copy(p: int, c: CardInst, opts: Dictionary) -> bool:
	return c.card_type() == "unit" and not opts.get("piloting", false) and not opts.get("free_copy_decided", false) \
		and players[p].free_copies.get(c.title(), -1) == phase_serial


func card_play_prohibited(p: int, c: CardInst) -> bool:
	if (c.card_type() == "event" and event_play_banned_phase[p] == phase_serial) or (c.zone == "hand" and c.has_constant("cannot_play_from_hand")):
		return true
	return named_card_rules.any(func(rule):
		return (rule["effect"] == "phase_ban" or (rule["effect"] == "opponent_ban" and rule["player"] != p)) and _named_rule_applies(rule, c))


func card_name_blanked(c: CardInst) -> bool:
	return not c.is_leader() and named_card_rules.any(func(rule):
		return rule["effect"] == "blank" and rule["player"] != c.owner and _named_rule_applies(rule, c))


func _named_rule_applies(rule: Dictionary, c: CardInst) -> bool:
	if c.name().to_lower() != rule["name"]:
		return false
	if rule.has("phase"):
		return phase_serial == rule["phase"]
	var source := card(rule["source"])
	return source != null and source.in_play() and source.entry_serial == rule["entry"]


func upgrade_hosts(p: int, upgrade: CardInst, opts: Dictionary) -> Array:
	var hosts := Effects.upgrade_targets(self, p, upgrade, opts.get("piloting", false))
	if not opts.has("attachment_filter"):
		return hosts
	var context := {"ctl": p, "src": upgrade.uid}
	return hosts.filter(func(host): return Effects.matches(self, host, opts["attachment_filter"], context))


func discard_play_options(p: int, c: CardInst) -> Dictionary:
	if c.zone != "discard":
		return {}
	var permission: Dictionary = c.flags.get("discard_play_permissions", {}).get(p, {})
	return permission.get("options", {}) if permission.get("phase", -1) == phase_serial else {}


func _target_upgrade_discount(p: int, upgrade: CardInst, host: CardInst) -> int:
	if not host.in_play():
		return 0
	var discount := 0
	for ability in upgrade.abilities_with("host_price"):
		if Effects.matches(self, host, ability["filter"], {"ctl": p, "src": upgrade.uid, "static_filter": true}):
			discount += int(ability["n"])
	for source in players[p].units:
		for ability in source.abilities_with("host_first_discount"):
			if not _matches_host_discount(p, source, ability["host"], host.uid, host.entry_serial, host.controller):
				continue
			var used: bool = players[p].played_for_cost.any(func(previous):
				return (ability["period"] == "round" or previous["phase"] == phase_serial) and _matches_host_discount(
					p, source, ability["host"], previous.get("host", 0), previous.get("host_entry", -1), previous.get("host_controller", -1)))
			if not used:
				discount += int(ability["n"])
	return discount


static func _matches_host_discount(p: int, source: CardInst, mode: String, host: int, host_entry: int, host_controller: int) -> bool:
	if host == 0:
		return false
	var same := source.uid == host and source.entry_serial == host_entry
	return same if mode == "self" else host_controller == p and not same


func _ignores_aspects(p: int, played: CardInst, aspects: Array, opts: Dictionary) -> bool:
	var record := {"kind": "upgrade" if opts.get("piloting", false) else played.card_type(), "aspects": aspects, "traits": played.traits()}
	for source in trigger_sources():
		if source.controller != p:
			continue
		for rule in source.abilities_with("ignore_play_aspects"):
			var period: String = rule.get("first", "")
			if not period.is_empty() and players[p].played_for_cost.any(func(previous):
				return (period == "round" or previous["phase"] == phase_serial) and _matches_play(previous, rule["filter"])):
				continue
			if _matches_play(record, rule["filter"]) and Effects.condition(self, rule["condition"], {"ctl": p, "src": source.uid, "static_filter": true}):
				return true
	return false


func _play_discount(p: int, c: CardInst, aspects: Array, opts: Dictionary) -> int:
	var ps: PlayerState = players[p]
	var kind: String = "upgrade" if opts.get("piloting", false) else c.card_type()
	var record := {"kind": kind, "aspects": aspects, "traits": c.traits(),
		"when_defeated": not c.abilities_with("when_defeated").is_empty()}
	var total := 0
	var ctx := {"ctl": p, "src": c.uid}
	if not opts.get("piloting", false):
		for rule in c.abilities_with("own_discount"):
			if not Effects.condition(self, rule.get("condition", {}), ctx):
				continue
			var count := 1
			if rule.has("targets"):
				count = Effects.candidates(self, rule["targets"], ctx).size()
			elif rule.has("target_groups"):
				count = 0
				for group in rule["target_groups"]:
					count += Effects.candidates(self, group, ctx).size()
			elif rule.get("played", false):
				count = played_this_phase[p].size()
			elif rule.get("discarded_hand", false):
				count = discarded_hand_this_phase[p]
			elif rule.has("base_damage_divisor"):
				count = floori(float(ps.base.damage) / float(rule["base_damage_divisor"]))
			total += int(rule["n"]) * count
	var sources: Array = ps.units.duplicate()
	if not ps.base.is_commander():
		sources.append(ps.base)
	for leader in ps.leaders():
		if not leader.deployed and not leader.is_commander():
			sources.append(leader)
	for source in sources:
		for rule in source.abilities_with("play_discount"):
			if not _matches_play(record, rule["filter"]) or not Effects.condition(self, rule.get("condition", {}), {"ctl": p, "src": source.uid}):
				continue
			if rule.has("progressive"):
				var ordinal := 1 + ps.played_for_cost.filter(func(play): return _matches_play(play, rule["filter"])).size()
				if ordinal <= int(rule["progressive"]):
					total += ordinal * int(rule["n"])
				continue
			var first: String = rule.get("first", "")
			if first != "" and ps.played_for_cost.any(func(play):
				return (first == "round" or play["phase"] == phase_serial) and _matches_play(play, rule["filter"])):
				continue
			total += int(rule["n"])
	for rule in ps.next_play_discounts:
		if rule["phase"] == phase_serial and (not rule.get("plot_only", false) or opts.get("plot", false)) and _matches_play(record, rule["filter"]):
			if rule.get("shared_unit_keyword", false) and not ps.units.any(func(unit): return c != unit and c.shares_keyword(unit)):
				continue
			total += int(rule["n"])
	for source in trigger_sources():
		if source.controller == p:
			continue
		for rule in source.abilities_with("opponent_cost_increase"):
			if _matches_play(record, rule["filter"]):
				total -= int(rule["n"])
	return total


static func _matches_play(record: Dictionary, filter: Dictionary) -> bool:
	return ((filter["kind"] in ["card", record["kind"]] or (filter["kind"] == "non-unit" and record["kind"] != "unit"))
		and (not filter.get("when_defeated", false) or record.get("when_defeated", false))
		and (not filter.has("trait") or filter["trait"] in record["traits"])
		and (not filter.has("aspect") or filter["aspect"] in record["aspects"])
		and not filter.get("exclude_aspects", []).any(func(aspect): return aspect in record["aspects"]))


func grants_smuggle(p: int) -> bool:
	return players[p].units.any(func(unit): return unit.has_constant("grant_resource_smuggle"))


func smuggle_options(p: int, card: CardInst) -> Array:
	var options: Array = []
	var printed := _kw_entry(card, "smuggle")
	if not printed.is_empty() and (not printed.has("extra_damage") or not players[p].units.is_empty()):
		options.append(printed)
	if card.zone == "resource" and card.controller == p and grants_smuggle(p):
		options.append({"k": "smuggle", "v": card.cost() + 2, "aspects": card.aspects(), "granted": true})
	return options


func optional_play_payment(p: int, c: CardInst, opts: Dictionary) -> Dictionary:
	var player: PlayerState = players[p]
	if opts.get("optional_payment_resolved", false):
		return {}
	if c.has_constant("discount_defeat_ready_resource"):
		var ready := player.resources.filter(func(resource): return resource != c and not resource.exhausted)
		return {"kind": "resource", "cards": ready, "max": ready.size(), "discount": 3}
	if c.has_constant("discount_damage_friendly_unit"):
		var friendly := player.units.duplicate()
		return {"kind": "damage", "cards": friendly, "max": friendly.size(), "discount": 1}
	var exploit := c.kw("exploit") + int(opts.get("grant_exploit", 0))
	for modifier in player.next_exploit:
		if modifier["phase"] == phase_serial and c.has_trait(modifier["trait"]):
			exploit += int(modifier["n"])
	if exploit <= 0:
		return {}
	var fodder := player.units.filter(func(unit): return not unit.is_base() and not unit.flags.get("objective_target", false))
	return {"kind": "exploit", "cards": fodder, "max": mini(exploit, fodder.size()), "discount": 2}


func minimum_play_cost(p: int, c: CardInst, smuggle := false, opts := {}) -> int:
	var payment := optional_play_payment(p, c, opts)
	var cost := play_cost(p, c, smuggle, opts.merged({"quote_raw_cost": true}, true))
	var cheapest := payment_cost(p, cost)
	for count in range(1, int(payment.get("max", 0)) + 1):
		cheapest = mini(cheapest, price_with_optional_payment(p, cost, payment, count))
	return cheapest


func price_with_optional_payment(p: int, cost: int, payment: Dictionary, count: int) -> int:
	var offered := count if payment["kind"] == "resource" else 0
	return offered + payment_cost(p, maxi(0, cost - int(payment["discount"]) * count))


func _kw_entry(c: CardInst, k: String) -> Dictionary:
	for e in c.data.get("keywords", []):
		if e.get("k", "") == k:
			return e
	return {}


func attack_targets(u: CardInst, allow_exhausted := false, units_only := false, attack_modifiers: Array = []) -> Array:
	if attack_modifiers.is_empty():
		return _attack_targets(u, allow_exhausted, units_only)
	var previous_count := u.mods.size()
	u.mods.append_array(attack_modifiers)
	var targets := _attack_targets(u, allow_exhausted, units_only)
	u.mods.resize(previous_count)
	return targets


func _attack_targets(u: CardInst, allow_exhausted: bool, units_only: bool) -> Array:
	var out: Array = []
	if not u.in_play() or (u.exhausted and not allow_exhausted) or u.flags.get("cannot_attack", false):
		return out
	var allowed_arenas: Array = [u.zone]
	var no_base := u.mods.any(func(modifier): return modifier.get("no_base_attack", false) and u.modifier_active(modifier))
	for ability in u.abilities_with("constant"):
		match ability.get("flag", ""):
			"cannot_attack":
				if Effects.condition(self, ability.get("condition", {}), {"src": u.uid, "ctl": u.controller}):
					return out
			"no_base_attack":
				no_base = true
			"attack_other_arena":
				allowed_arenas.append_array(ability["arenas"])
	var p := u.controller
	var enemies: Array = players[opp(p)].units
	if u.mods.any(func(modifier): return modifier.get("cannot_attack_controller", -1) == opp(p) and u.modifier_active(modifier)):
		return out
	var screened := not u.has_kw("saboteur") and enemies.any(func(e): return e.zone == u.zone and e.has_kw("sentinel"))
	for e in enemies:
		if not e.zone in allowed_arenas or e.flags.get("untargetable", false) or e.flags.get("story_duelist", false):
			continue
		if e.is_commander() and not units_only:
			continue
		if not e.has_kw("sentinel"):
			if screened:
				continue
			if e.has_kw("hidden") and e.entered_phase == phase_serial:
				continue
			if continuous_bonus(e, "cannot_be_attacked", "") > 0:
				continue
			if e.mods.any(func(modifier): return modifier.get("cannot_be_attacked", false)):
				continue
		out.append(e.uid)
	var base: CardInst = players[opp(p)].base
	var commander_sentinel := base.is_commander() and base.zone == u.zone and base.has_kw("sentinel")
	if (not screened or commander_sentinel) and not no_base and not units_only and (p == 1 or objective.enemy_base_damage_allowed()):
		if not base.is_commander() or (not base.flags.get("untargetable", false)
			and not (base.has_kw("hidden") and base.entered_phase == phase_serial)
			and continuous_bonus(base, "cannot_be_attacked", "") <= 0
			and not base.mods.any(func(modifier): return modifier.get("cannot_be_attacked", false))):
			out.append(base.uid)
	return out


func _has_upgrade_target(p: int, c: CardInst) -> bool:
	return Effects.upgrade_targets(self, p, c).size() > 0


func legal_actions(p: int) -> Array:
	var out: Array = []
	if not can_act(p):
		return out
	var ps: PlayerState = players[p]
	var res := ps.available()
	for c in ps.hand:
		if card_play_prohibited(p, c):
			continue
		if c.has_constant("first_action_only") and actions_taken_this_phase[p] != 0:
			continue
		if c.data.has("pilot") and play_cost(p, c, false, {"piloting": true}) <= res and not Effects.upgrade_targets(self, p, c, true).is_empty():
			out.append({"a": "pilot", "uid": c.uid})
		var t: String = c.card_type()
		if t == "unit" and not (arena_for(c) in rules.arenas):
			continue
		if t == "upgrade" and not _has_upgrade_target(p, c):
			continue
		if minimum_play_cost(p, c) <= res:
			out.append({"a": "play", "uid": c.uid})
		if c.has_constant("discard_cunning_instead_of_cost") and ps.hand.any(func(other): return other != c and "cunning" in other.aspects()):
			out.append({"a": "play_alt", "uid": c.uid})
	for r in ps.resources:
		if not card_play_prohibited(p, r) and not smuggle_options(p, r).is_empty() and minimum_play_cost(p, r, true) <= res:
			if r.card_type() == "unit" and not (arena_for(r) in rules.arenas):
				continue
			if r.card_type() == "upgrade" and not _has_upgrade_target(p, r):
				continue
			out.append({"a": "smuggle", "uid": r.uid})
	for discarded in ps.discard:
		if card_play_prohibited(p, discarded):
			continue
		var discard_actions: Array = discarded.abilities_with("action")
		for index in discard_actions.size():
			var ability: Dictionary = discard_actions[index]
			if (ability.get("discard_action", false)
				and Effects.condition(self, ability["effects"][0]["if"], {"ctl": p, "src": discarded.uid})
				and (discarded.card_type() != "unit" or arena_for(discarded) in rules.arenas)
				and play_cost(p, discarded) <= res and (discarded.card_type() != "upgrade" or _has_upgrade_target(p, discarded))):
				out.append({"a": "ability", "uid": discarded.uid, "idx": index})
		if not discarded.has_constant("play_if_discarded_this_phase") or discarded.flags.get("discarded_phase", -1) != phase_serial:
			continue
		if play_cost(p, discarded) <= res and _has_upgrade_target(p, discarded):
			out.append({"a": "play", "uid": discarded.uid})
	for player in players:
		for discarded in player.discard:
			var permission := discard_play_options(p, discarded)
			if permission.is_empty() or card_play_prohibited(p, discarded):
				continue
			if discarded.has_constant("first_action_only") and actions_taken_this_phase[p] != 0:
				continue
			if discarded.card_type() == "unit" and not arena_for(discarded) in rules.arenas:
				continue
			if discarded.card_type() == "upgrade" and not _has_upgrade_target(p, discarded):
				continue
			var action := {"a": "play", "uid": discarded.uid}
			if play_cost(p, discarded, false, permission) <= res and action not in out:
				out.append(action)
	for u in all_units():
		if u.controller == p:
			for t in attack_targets(u):
				out.append({"a": "attack", "uid": u.uid, "target": t})
		var acts: Array = u.abilities_with("action")
		for i in acts.size():
			if _can_pay_action(p, u, acts[i]):
				out.append({"a": "ability", "uid": u.uid, "idx": i})
	for source in trigger_sources():
		if source.controller != p or source.zone not in ["base", "upgrade"]:
			continue
		var actions: Array = source.abilities_with("action")
		for i in actions.size():
			if _can_pay_action(p, source, actions[i]):
				out.append({"a": "ability", "uid": source.uid, "idx": i})
	for leader in ps.leaders():
		if leader.is_commander():
			var boost_cost := command_boost_cost(leader)
			if boost_cost >= 0 and ps.resources.size() >= boost_cost:
				out.append({"a": "deploy"} if leader == ps.leader else {"a": "deploy", "uid": leader.uid})
			continue
		if leader.deployed or leader.flags.get("campaign_retired", false):
			continue
		var acts := leader.abilities_with("action")
		for i in acts.size():
			if _can_pay_action(p, leader, acts[i]):
				out.append({"a": "ability", "uid": leader.uid, "idx": i})
		# double-sided leaders with no unit side (e.g. Chancellor Palpatine // Darth Sidious) never deploy
		var has_unit_side := int(leader.data.get("leader_unit", {}).get("hp", 0)) > 0
		var space_campaign := rules.name in ["campaign", "conquest"] and rules.arenas == ["space"]
		if (space_campaign or (rules.name == "quick_space" and leader.data.has("pilot"))) and leader.arena() != "space":
			has_unit_side = false
		if has_unit_side and not leader.epic_used and ps.resources.size() >= int(leader.data.get("epic_cost", 99)):
			out.append({"a": "deploy"} if leader == ps.leader else {"a": "deploy", "uid": leader.uid})
		var pilot: Dictionary = leader.data.get("pilot", {})
		if not pilot.is_empty():
			var can_pilot := not leader.epic_used and ps.resources.size() >= int(leader.data.get("epic_cost", 99))
			if pilot.has("flip_cost"):
				can_pilot = res >= payment_cost(p, int(pilot["flip_cost"])) and not leader.exhausted
			if can_pilot and not Effects.upgrade_targets(self, p, leader, true).is_empty():
				out.append({"a": "deploy_pilot", "uid": leader.uid})
	for tk in tokens:
		if _token_claimable(p, tk):
			out.append({"a": "claim", "token": tk["id"]})
	out.append({"a": "pass"})
	var mandate: Dictionary = forced_attacks[p]
	if mandate.get("phase", -1) == phase_serial:
		var attacker := card(mandate["uid"])
		if attacker and attacker.controller == p and attacker.entry_serial == mandate["entry"]:
			var attacks := out.filter(func(action): return action["a"] == "attack" and action["uid"] == attacker.uid)
			if not attacks.is_empty():
				var targets := attacks.filter(func(action): return not card(action["target"]).is_base())
				return targets if not targets.is_empty() else attacks
	return out


func _can_pay_action(p: int, c: CardInst, ab: Dictionary) -> bool:
	if ab.get("discard_action", false) and c.zone != "discard":
		return false
	match ab.get("action_users", "controller"):
		"controller":
			if c.controller != p:
				return false
		"opponent":
			if c.controller == p:
				return false
	if not _ability_available(c, ab) or (ab.get("epic", false) and c.epic_used):
		return false
	var cost: Dictionary = ab.get("cost", {})
	if cost.get("exhaust", false) and c.exhausted:
		return false
	if cost.has("other"):
		# Only costs the engine can actually pay are offered; others would make the action free.
		var extra := Effects.extra_cost(self, p, c, str(cost["other"]), cost.get("exhaust", false))
		if not extra.get("ok", false):
			return false
	var resources := payment_cost(p, int(cost.get("resources", 0)))
	var effects: Array = ab.get("effects", [])
	if players[p].available() < resources or effects.is_empty():
		return false
	if effects[0].get("op") == "_reattach_pilot" and Effects.upgrade_targets(self, p, c, true).is_empty():
		return false
	if effects[0].get("op") == "_recycle_resource" and players[p].resources.is_empty():
		return false
	var required: Dictionary = effects[0]
	if required.get("op") == "transfer_upgrade" and required.get("move_source", false):
		return c.in_play() and not Effects._transfer_upgrade_hosts(self, c, c, p, required).is_empty()
	if required.get("op") == "attack_with" and required.get("t", {}).get("can_attack", false) and not required.has("if"):
		var selector: Dictionary = required["t"]
		if selector.get("s") == "self":
			selector = selector.merged({"uid": c.uid}, true)
		var attackers := Effects.candidates(self, selector, {"ctl": p, "src": c.uid})
		if str(cost.get("other", "")).to_lower() == "defeat this unit":
			attackers.erase(c)
		return not attackers.is_empty()
	if required.get("t", {}).has("attacked_keyword_discount"):
		return not Effects.candidates(self, required["t"], {"ctl": p, "src": c.uid}).is_empty()
	if required.get("op") == "play_from_hand" and not required.get("optional", false) and not required.has("if"):
		return Effects.has_hand_play(self, p, required, resources)
	return true


func _token_claimable(p: int, tk: Dictionary) -> bool:
	if players[p].out_of_round or tokens_claimed.has(tk["id"]):
		return false
	var side: String = tk.get("side_claimable", "both")
	if side != "both" and side != SIDES[p]:
		return false
	if tk.get("target_required", false):
		for effect in tk.get("effects", []):
			if effect.has("t") and Effects.candidates(self, effect["t"], {"ctl": p}).is_empty():
				return false
	return true


# ---------------------------------------------------------------- actions

func do_action(a: Dictionary) -> bool:
	var p := active
	if not can_act(p):
		return false
	var legal := false
	for l in legal_actions(p):
		if _same_action(l, a):
			legal = true
			break
	if not legal:
		push_warning("illegal action %s" % [a])
		return false
	var target: CardInst = null
	if a.has("target") and a["a"] != "attack":
		var source := card(int(a.get("uid", 0)))
		target = card(int(a["target"]))
		var as_pilot: bool = a["a"] in ["pilot", "deploy_pilot"]
		if not source or not target or (not as_pilot and (a["a"] != "play" or not source.has_kw("fortify"))):
			return false
		if not target in Effects.upgrade_targets(self, p, source, as_pilot):
			return false
	var payer: PlayerState = players[p]
	if a.has("payment_choices"):
		payer.credit_payment_priority = int(a["payment_choices"].get("credits", 0))
		payer.preferred_droid_payments = a["payment_choices"].get("droids", []).duplicate()
	var recorded_action := a.duplicate()
	if payer.credit_payment_priority > 0 or not payer.preferred_droid_payments.is_empty():
		recorded_action["payment_choices"] = {"credits": payer.credit_payment_priority,
			"droids": payer.preferred_droid_payments.duplicate()}
	history.append({"p": p, "a": recorded_action})
	forced_attacks[p] = {}
	actions_taken_this_phase[p] += 1
	_last_actor = p
	var ps: PlayerState = players[p]
	match a["a"]:
		"pass":
			consecutive_passes += 1
			_log("%s passes." % ps.display_name)
			events.append({"t": "pass", "p": p})
			if rules.turn_mode == RuleSet.TurnMode.BURST:
				ps.turn_done = true
		"play":
			consecutive_passes = 0
			var pc := card(a["uid"])
			var permission := discard_play_options(p, pc)
			if not permission.is_empty():
				_play_card(p, pc, false, permission.merged({"target": target, "direct_action": true}))
			else:
				_play_card(p, pc, false, {"target": target, "direct_action": true})
		"play_alt":
			consecutive_passes = 0
			var pc := card(a["uid"])
			push_frame([{"op": "discard", "aspect": "cunning", "exclude_source": true}, {"op": "_play_without_cost", "if_did": true}],
				{"ctl": p, "src": pc.uid, "name": pc.name()})
		"smuggle":
			consecutive_passes = 0
			_play_card(p, card(a["uid"]), true)
		"pilot":
			consecutive_passes = 0
			_play_card(p, card(a["uid"]), false, {"piloting": true, "target": target})
		"deploy_pilot":
			consecutive_passes = 0
			if target:
				_deploy_pilot(p, target, card(a["uid"]))
			else:
				push_frame([{"op": "_deploy_pilot"}], {"ctl": p, "src": a["uid"]})
		"attack":
			consecutive_passes = 0
			begin_attack(card(a["uid"]), card(a["target"]))
		"ability":
			consecutive_passes = 0
			_use_action_ability(p, card(a["uid"]), int(a["idx"]))
		"deploy":
			consecutive_passes = 0
			_deploy_leader(p, card(int(a.get("uid", 0))))
		"claim":
			consecutive_passes = 0
			_claim_token(p, a["token"])
	_need_advance = true
	pump()
	return true


func _same_action(l: Dictionary, a: Dictionary) -> bool:
	if l["a"] == "deploy" and l.get("uid", 0) != a.get("uid", 0):
		return false
	for k in l:
		if not a.has(k) or str(a[k]) != str(l[k]):
			return false
	return true


func submit_choice(sel: Array) -> bool:
	if pending.is_empty():
		return false
	var opts: Array = pending.get("options", [])
	if sel.size() < int(pending.get("min", 0)) or sel.size() > int(pending.get("max", 1)):
		return false
	var seen := {}
	for s in sel:
		if s in seen or not (s in opts):
			return false
		seen[s] = true
	if pending["kind"] == "disclose" and not pending["effect"].get("any_aspect", false) and not sel.is_empty() and not Effects.covers_aspects(self, sel, pending["effect"].get("aspects", [])):
		return false
	if not Effects.selection_allowed(self, sel, pending.get("effect", {})):
		return false
	history.append({"choice": sel.duplicate()})
	var frame: Dictionary = frames.back()
	frame["ctx"]["_choice"] = sel.duplicate()
	pending = {}
	pump()
	return true


func take_events() -> Array:
	var e := events
	events = []
	return e


# ---------------------------------------------------------------- frames

func push_frame(effects: Array, ctx: Dictionary) -> void:
	frames.append({"effects": effects, "i": 0, "ctx": ctx})


func push_ability(src: CardInst, ab: Dictionary, extra := {}) -> void:
	var frame := _ability_frame(src, ab, extra)
	if not frame.is_empty():
		push_ability_frame(frame)


func _ability_frame(src: CardInst, ab: Dictionary, extra := {}) -> Dictionary:
	if ab.get("effects", []).is_empty() or not _ability_available(src, ab):
		return {}
	if ab.get("other_subject", false) and int(extra.get("subject", 0)) == src.uid:
		return {}
	if ab.has("host_requires") and not ab.get("granted", false):
		if not src.attached_to or not src.attached_to.meets_host_requirement(ab["host_requires"]):
			return {}
	var ctx := {"src": src.uid, "ctl": src.controller, "text": ab.get("text", ""), "name": src.name()}
	if ab.has("grant_source"):
		ctx["grant_source"] = ab["grant_source"]
	ctx.merge(extra, true)
	return {"effects": ab["effects"], "i": 0, "ctx": ctx, "rule": ab, "source": src}


func push_ability_frame(frame: Dictionary) -> void:
	var ab: Dictionary = frame["rule"]
	var src: CardInst = frame["source"]
	if not _ability_limit_available(src, ab):
		return
	var ps: PlayerState = players[frame["ctx"]["ctl"]]
	if ab.get("trigger") == "when_played" and ps.repeat_when_played_phase == phase_serial and ps.repeat_when_played_count > 0:
		var original: Array = frame["effects"]
		var replay := {"op": "_repeat_when_played", "effects": original, "original_context": frame["ctx"].duplicate()}
		frame["effects"] = original + [replay]
		replay["count"] = ps.repeat_when_played_count
		ps.repeat_when_played_count = 0
	frames.append(frame)
	if ab.get("trigger") in ["when_defeated", "on_attack"] and not frame["ctx"].get("replayed_ability", false):
		frame["replay_context"] = frame["ctx"].duplicate()
	if ab.get("optional_limit", false):
		frame["optional_rule"] = ab
		frame["optional_source"] = src
	else:
		_record_ability_use(src, ab)


func _ability_available(source: CardInst, ability: Dictionary) -> bool:
	if ability.get("requires_coordinate", false) and players[source.controller].units.size() < 3:
		return false
	return _ability_limit_available(source, ability)


func _ability_limit_available(source: CardInst, ability: Dictionary) -> bool:
	if not ability.has("limit"):
		return true
	var key := _ability_limit_key(ability)
	var use: Dictionary = source.ability_uses.get(key, {})
	return use.get("period", -1) != _ability_limit_period(ability) or use["count"] < int(ability["limit"])


func _ability_limit_period(ability: Dictionary) -> int:
	match ability["limit_period"]:
		"phase": return phase_serial
		"round": return round_num
	return 0


func _ability_limit_key(ability: Dictionary) -> String:
	return "%s/%s/%s" % [ability["limit_period"], ability.get("grant_source", 0), ability["text"]]


func _record_ability_use(source: CardInst, ability: Dictionary) -> void:
	if not ability.has("limit"):
		return
	var key := _ability_limit_key(ability)
	var period := _ability_limit_period(ability)
	var previous: Dictionary = source.ability_uses.get(key, {})
	var count := int(previous.get("count", 0)) if previous.get("period") == period else 0
	source.ability_uses[key] = {"period": period, "count": count + 1}


func player_trigger(p: int, trigger: String, extra := {}) -> void:
	for source in trigger_sources():
		if source.controller == p:
			for ability in source.abilities_with(trigger):
				push_ability(source, ability, extra)


## Runs queued work until a choice is needed or nothing is left.
func pump() -> void:
	var guard := 0
	while winner < 0 and pending.is_empty():
		guard += 1
		if guard > 5000:
			push_error("Match.pump: runaway loop")
			return
		if not frames.is_empty():
			var fr: Dictionary = frames.back()
			if fr["i"] >= fr["effects"].size():
				frames.pop_back()
				if fr.has("replay_context") and fr.get("ability_did_resolve", false):
					var trigger: String = "own_when_defeated_resolved" if fr["rule"]["trigger"] == "when_defeated" else "own_on_attack_resolved"
					player_trigger(fr["replay_context"]["ctl"], trigger, {"resolved_ability": {
						"effects": fr["rule"]["effects"], "context": fr["replay_context"]}})
				continue
			if fr.has("optional_rule") and not _ability_limit_available(fr["optional_source"], fr["optional_rule"]):
				frames.pop_back()
				continue
			var eff: Dictionary = fr["effects"][fr["i"]]
			var r := Effects.exec(self, eff, fr["ctx"])
			if r == Effects.SUSPEND:
				return
			if fr.has("replay_context") and fr["ctx"].get("did", false):
				fr["ability_did_resolve"] = true
			if fr.has("optional_rule"):
				if fr["ctx"].get("did", false):
					_record_ability_use(fr["optional_source"], fr["optional_rule"])
				fr.erase("optional_rule")
				fr.erase("optional_source")
			fr["i"] += 1
			continue
		if _state_based():
			continue
		if _need_advance:
			_need_advance = false
			_advance()
			continue
		return


# ---------------------------------------------------------------- flow

func _advance() -> void:
	if phase != "action":
		return
	if rules.turn_mode == RuleSet.TurnMode.BURST:
		var p := _last_actor
		if players[p].out_of_round:
			players[p].turn_done = true
		if players[0].turn_done and players[1].turn_done:
			_end_action_phase()
		elif players[p].turn_done:
			active = opp(p)
		return
	if _extra_action:
		_extra_action = false
		if not players[_last_actor].out_of_round:
			active = _last_actor
			return
	var nxt := opp(_last_actor)
	for _i in 4:
		if consecutive_passes >= 2:
			_end_action_phase()
			return
		if players[nxt].out_of_round:
			consecutive_passes += 1
			events.append({"t": "pass", "p": nxt, "auto": true})
			nxt = opp(nxt)
			continue
		active = nxt
		events.append({"t": "turn", "p": active})
		return
	_end_action_phase()


func start_action_phase() -> void:
	phase = "action"
	phase_serial += 1
	active = initiative
	consecutive_passes = 0
	defeated_this_phase = [0, 0]
	attacked_with = [[], []]
	actions_taken_this_phase = [0, 0]
	cards_drawn_this_phase = [0, 0]
	enemy_base_damage_dealt = [0, 0]
	base_attacked_this_phase = [false, false]
	base_attacked_on_enemy_action = [-1, -1]
	played_this_phase = [[], []]
	defeated_cards_this_phase = [[], []]
	units_left_this_phase = [0, 0]
	units_entered_this_phase = [[], []]
	discarded_from_hand_or_deck_this_phase = [false, false]
	discarded_hand_this_phase = [0, 0]
	token_created_this_phase = [false, false]
	for ps in players:
		ps.out_of_round = false
		ps.turn_done = false
	tokens_claimed.clear()
	next_initiative_effects.clear()
	events.append({"t": "phase", "phase": "action", "round": round_num})
	_log("— Round %d: action phase —" % round_num)
	objective.on_action_start(self)
	for u in trigger_sources():
		for ab in u.abilities_with("action_start"):
			push_ability(u, ab)
	queue_delayed_effects(next_action_effects)
	events.append({"t": "turn", "p": active})


func _end_action_phase() -> void:
	_expire("phase")
	if not action_end_effects.is_empty():
		push_frame([{"op": "_enter_regroup"}], {"ctl": initiative})
		queue_delayed_effects(action_end_effects)
		push_frame([{"op": "_delayed_maintenance"}], {"ctl": initiative})
		return
	_enter_regroup()


func queue_delayed_effects(delayed: Array[Dictionary]) -> void:
	# Resolve each controller's pending effects in the order they were created.
	for p in [opp(initiative), initiative]:
		for i in range(delayed.size() - 1, -1, -1):
			var batch: Dictionary = delayed[i]
			if batch["context"]["ctl"] == p:
				push_frame(batch["effects"] + [{"op": "_delayed_maintenance"}], batch["context"])
	delayed.clear()


func _enter_regroup() -> void:
	phase = "regroup"
	regroup_count_this_round += 1
	phase_serial += 1
	events.append({"t": "phase", "phase": "regroup", "round": round_num})
	_log("— Regroup phase —")
	var seq: Array = []
	seq.append({"op": "_regroup_triggers"})
	for p in [initiative, opp(initiative)]:
		seq.append({"op": "_draw", "p": p, "n": rules.regroup_draw, "regroup": true})
	for p in [initiative, opp(initiative)]:
		for _i in rules.regroup_resource:
			seq.append({"op": "_regroup_resource", "p": p})
	seq.append({"op": "_ready_all"})
	seq.append({"op": "_new_round"})
	push_frame(seq, {"ctl": initiative})


func end_round() -> void:
	_expire("regroup")
	_expire("phase")
	if regroup_count_this_round == 1 and all_units().any(func(unit): return unit.has_constant("additional_regroup")):
		_enter_regroup()
		return
	_expire("round")
	objective.on_round_end(self)
	if winner >= 0:
		return
	round_num += 1
	regroup_count_this_round = 0
	for ps in players:
		ps.played_for_cost.clear()
	start_action_phase()


func _expire(dur: String) -> void:
	var on_board := all_units()
	for ps in players:
		if not ps.base.is_commander():
			on_board.append(ps.base)
	for u in on_board:
		var keep: Array = []
		for m in u.mods:
			if m.get("dur", "") != dur:
				keep.append(m)
		u.mods = keep


func _state_based() -> bool:
	var defeated := all_units().filter(func(unit): return unit.in_play() and _would_defeat_from_hp(unit))
	if not defeated.is_empty():
		defeat_units_together(defeated)
	var dead := [players[0].base_remaining() <= 0, players[1].base_remaining() <= 0]
	if dead[0] or dead[1]:
		if rules.name == "conquest":
			for p in 2:
				if dead[p] and players[p].leader:
					_record_roster_loss(players[p].leader)
		var command: bool = (dead[0] and players[0].base.is_commander()) or (dead[1] and players[1].base.is_commander())
		set_winner(2 if dead[0] and dead[1] else (1 if dead[0] else 0), "command defeated" if command or rules.name == "conquest" else "base destroyed")
		return true
	var w := objective.check(self)
	if w >= 0:
		set_winner(w, objective.describe())
		return true
	return not defeated.is_empty()


func _would_defeat_from_hp(unit: CardInst) -> bool:
	return (unit.remaining_hp() <= 0 and not unit.has_constant("survive_zero_hp")
		and not (phase == "action" and unit.has_constant("survive_zero_hp_action")))


func granted_defeat_abilities(unit: CardInst) -> Array:
	var result: Array = []
	for source in trigger_sources():
		if source.controller != unit.controller:
			continue
		for grant in source.abilities_with("grant_defeat_ability"):
			if Effects.matches(self, unit, grant["target"], {"src": source.uid, "ctl": source.controller, "static_filter": true}):
				result.append(grant["ability"].merged({"grant_source": source.uid}))
	return result


func granted_unit_actions() -> Array:
	var result: Array = []
	for source in all_units():
		for grant in source.abilities_with("grant_unit_action"):
			result.append(grant["ability"].merged({"grant_source": source.uid}))
	return result


func defeat_units_together(units: Array) -> void:
	var snapshots := {}
	var watchers := _non_token_defeat_watchers()
	for unit in units:
		snapshots[unit.uid] = {"abilities": unit.abilities_with("when_defeated"), "watchers": watchers}
	for unit in units:
		defeat(unit, false, false, snapshots[unit.uid])


func _non_token_defeat_watchers() -> Array:
	var watchers: Array = []
	for source in trigger_sources():
		for ability in source.abilities_with("non_token_unit_defeated"):
			watchers.append([source, ability, source.controller])
	return watchers


func set_winner(w: int, why := "") -> void:
	if winner >= 0:
		return
	winner = w
	outcome_reason = why
	phase = "over"
	pending = {}
	frames.clear()
	events.append({"t": "win", "p": w, "why": why})
	_log("Game over: %s (%s)" % ["draw" if w == 2 else (players[w].display_name + (" win" if players[w].display_name == "You" else " wins")), why])


# ---------------------------------------------------------------- zones

func draw(p: int, n: int) -> void:
	var ps: PlayerState = players[p]
	var drawn := 0
	var deck_out_hits: Array = []
	for _i in n:
		if ps.deck.is_empty():
			if rules.deck_out_damage > 0:
				_log("%s cannot draw and takes %d damage." % [ps.display_name, rules.deck_out_damage])
				deck_out_hits.append(Effects.damage_packet(ps.base, rules.deck_out_damage, null))
			continue
		var c: CardInst = ps.deck.pop_front()
		c.zone = "hand"
		ps.hand.append(c)
		events.append({"t": "draw", "p": p, "uid": c.uid})
		on_card_drawn(c)
		drawn += 1
	if drawn > 0:
		on_cards_drawn(p, drawn)
	Effects.queue_damage(self, deck_out_hits, {}, [], {"ctl": p})


func on_card_drawn(drawn: CardInst) -> void:
	if phase == "action":
		for ability in drawn.abilities_with("drawn_during_action"):
			push_ability(drawn, ability)


func on_cards_drawn(p: int, count := 1) -> void:
	cards_drawn_this_phase[p] += count
	player_trigger(p, "cards_drawn")
	if phase == "action":
		player_trigger(p, "action_cards_drawn")
		player_trigger(opp(p), "enemy_action_cards_drawn", {"subject_player": p})
		for player in players:
			player_trigger(player.index, "any_action_cards_drawn")


func move_to_resources(p: int, c: CardInst, exhausted := false) -> void:
	if c.in_play() and c.flags.get("objective_target", false):
		return
	var was_unit := c.in_play()
	var was_leader := c.is_leader_unit()
	var prev_controller := c.controller
	_remove_from_zones(c)
	if c.zone != "resource":
		c.entry_serial += 1
	c.zone = "resource"
	c.exhausted = exhausted
	c.controller = p
	players[p].resources.append(c)
	events.append({"t": "resource", "p": p, "uid": c.uid})
	if was_unit:
		_note_unit_departure(prev_controller, was_leader)
		release_linked_control(c)


func _remove_from_zones(c: CardInst) -> void:
	c.flags.erase("discard_play_permissions")
	for ps in players:
		for arr in [ps.hand, ps.deck, ps.discard, ps.resources, ps.units]:
			arr.erase(c)


func payment_cost(p: int, amount: int) -> int:
	if amount > 1 and players[p].units.any(func(unit): return unit.has_constant("half_resource_costs")):
		return (amount + 1) >> 1
	return amount


func payment_droids(p: int) -> Array:
	var player: PlayerState = players[p]
	if not player.units.any(func(unit): return unit.has_constant("droids_pay_resources")):
		return []
	return player.units.filter(func(unit): return unit.has_trait("droid") and not unit.exhausted)


func _spend_credits(player: PlayerState, amount: int) -> int:
	var spent := mini(maxi(0, amount), player.spendable_credits())
	if spent > 0:
		player.credits -= spent
		events.append({"t": "credits", "p": player.index, "n": -spent})
	return spent


func pay(p: int, amount: int, already_quoted := false) -> int:
	if amount <= 0:
		return 0
	if not already_quoted:
		amount = payment_cost(p, amount)
	var player: PlayerState = players[p]
	var credits_used := _spend_credits(player, mini(amount, player.credit_payment_priority))
	var left := amount - credits_used
	var droids := payment_droids(p)
	for uid in player.preferred_droid_payments:
		var selected := card(uid)
		if left > 0 and selected in droids:
			exhaust(selected, true)
			droids.erase(selected)
			left -= 1
	# Spend smuggle-able resources last so they stay available.
	var order: Array = player.resources.duplicate()
	order.sort_custom(func(a, b): return int(a.has_kw("smuggle")) < int(b.has_kw("smuggle")))
	for r in order:
		if left <= 0:
			break
		if not r.exhausted:
			r.exhausted = true
			left -= 1
	for droid in droids:
		if left <= 0:
			break
		exhaust(droid, true)
		left -= 1
	if left > 0:
		var fallback := _spend_credits(player, left)
		credits_used += fallback
		left -= fallback
	if amount > 0:
		events.append({"t": "pay", "p": p, "n": amount})
	return amount - credits_used - left


func can_use_credits(p: int) -> bool:
	return not players[opp(p)].units.any(func(unit): return unit.has_constant("disable_enemy_credits"))


## Where a card's unit enters play under this ruleset. In One Lane every unit
## (ground or space) fights in the single shared lane.
func arena_for(c: CardInst, printed := "") -> String:
	var a := printed if printed != "" or c == null else c.arena()
	if not linked_duel_cards.is_empty() and c != null:
		return "space" if c.is_leader() or c.id in linked_duel_cards else "ground"
	if rules.single_lane:
		return str(rules.arenas[0])
	return a


func move_unit_arena(unit: CardInst, arena: String) -> bool:
	if not unit.in_play() or unit.zone == arena or arena not in rules.arenas or rules.single_lane:
		return false
	unit.zone = arena
	if unit.uid in [attack.get("a", 0), attack.get("t", 0)]:
		attack["combat_cancelled"] = true
	events.append({"t": "move_arena", "uid": unit.uid})
	return true


func _put_in_play(u: CardInst, arena: String, exhausted := true, apply_entry_rules := true, defer_entry := false) -> Array:
	arena = arena_for(u, arena)
	_remove_from_zones(u)
	u.flags.erase("return_control_at_regroup")
	u.flags.erase("skip_regroup_ready")
	u.flags.erase("last_healed_phase")
	u.flags.erase("last_damaged_phase")
	u.flags.erase("lethal_source")
	u.flags.erase("lethal_combat")
	u.flags.erase("last_base_damage_phase")
	u.flags.erase("base_attack_phases")
	u.entry_serial += 1
	u.zone = arena
	if ground_duel and arena == "space":
		u.flags["ground_duel"] = true
	u.finish_copy_entry()
	u.exhausted = exhausted
	u.entered_phase = phase_serial
	units_entered_this_phase[u.controller].append([u.uid, u.entry_serial])
	u.damage = 0 if not u.deployed else u.damage
	players[u.controller].units.append(u)
	if apply_entry_rules and u.exhausted and (u.abilities_with("constant").any(func(ability): return ability.get("flag") == "enters_ready")
		or continuous_bonus(u, "enter_ready", "") > 0):
		u.exhausted = false
	events.append({"t": "enter", "uid": u.uid, "p": u.controller})
	var entry_triggers: Array = []
	if phase != "setup":
		entry_triggers = _friendly_entry_triggers(u, "friendly_enters")
		if u.has_kw("ambush"):
			entry_triggers.append_array(_friendly_entry_triggers(u, "friendly_ambush_enters"))
		if not defer_entry:
			queue_trigger_window(entry_triggers, "unit enters play")
	if phase != "setup" and u.arena() == "ground" and not u.is_leader():
		for source in trigger_sources():
			for ability in source.abilities_with("nonleader_ground_enters"):
				push_ability(source, ability, {"subject": u.uid})
	return entry_triggers


## opts (from abilities like "Play a unit from your hand. It costs 1 less."):
##   discount, ignore_aspects, ready, gain_kw
func _play_card(p: int, c: CardInst, smuggle: bool, opts := {}) -> void:
	if card_play_prohibited(p, c):
		return
	if c.has_constant("first_action_only") and (not opts.get("direct_action", false) or actions_taken_this_phase[p] != 1):
		return
	var ps: PlayerState = players[p]
	if smuggle and not opts.has("smuggle_rule"):
		var options := smuggle_options(p, c).filter(func(rule):
			return minimum_play_cost(p, c, true, opts.merged({"smuggle_rule": rule}, true)) <= ps.available())
		if options.is_empty():
			return
		if options.size() > 1:
			push_frame([{"op": "_choose_smuggle_rule", "options": options, "opts": opts}], {"ctl": p, "src": c.uid, "name": c.name()})
			return
		opts = opts.merged({"smuggle_rule": options[0]}, true)
	if not opts.get("free", false) and _has_free_copy(p, c, opts):
		push_frame([{"op": "_free_copy_play", "smuggle": smuggle, "opts": opts}], {"ctl": p, "src": c.uid, "name": c.name()})
		return
	var piloting: bool = opts.get("piloting", false)
	var is_upgrade := piloting or c.card_type() == "upgrade"
	var host: CardInst = opts.get("target") if is_upgrade else null
	if not is_upgrade and c.card_type() == "unit" and not opts.has("entry_abilities"):
		var from_discard := c.has_constant("entry_abilities_from_discard")
		if from_discard or c.has_constant("copy_entry_abilities"):
			push_frame([{"op": "_prepare_entry_abilities", "smuggle": smuggle, "opts": opts, "from_discard": from_discard}],
				{"ctl": p, "src": c.uid, "name": c.name()})
			return
	if not is_upgrade and c.has_constant("copy_entry_form") and not opts.has("entry_copy"):
		push_frame([{"op": "_copy_entry_form", "smuggle": smuggle, "opts": opts}], {"ctl": p, "src": c.uid, "name": c.name()})
		return
	if is_upgrade and not host and (not c.abilities_with("host_price").is_empty() or ps.units.any(func(unit):
		return not unit.abilities_with("host_first_discount").is_empty())):
		push_frame([{"op": "_choose_upgrade_host", "opts": opts, "smuggle": smuggle}], {"src": c.uid, "ctl": p})
		return
	var payment := optional_play_payment(p, c, opts)
	if int(payment.get("max", 0)) > 0:
		push_frame([{"op": "_discounted_play_payment", "payment": payment, "smuggle": smuggle, "opts": opts}],
			{"ctl": p, "src": c.uid, "name": c.name()})
		return
	if c.card_type() == "event" and not opts.get("event_base_damage_paid", false):
		var tax_sources: Array = players[opp(p)].units.filter(func(unit): return unit.has_constant("opponent_event_base_damage"))
		if not tax_sources.is_empty():
			var packets := tax_sources.map(func(_unit): return Effects.damage_packet(ps.base, 2, c))
			Effects.queue_damage(self, packets, {"resolve_defeat": true}, [
				{"op": "_resume_play", "smuggle": smuggle, "opts": opts.merged({"event_base_damage_paid": true}, true)}],
				{"ctl": p, "src": c.uid})
			return
	var smuggle_rule: Dictionary = opts.get("smuggle_rule", {})
	if smuggle_rule.has("extra_damage") and not opts.get("smuggle_damage_paid", false):
		push_frame([{"op": "_pay_smuggle_damage", "n": smuggle_rule["extra_damage"], "opts": opts}],
			{"ctl": p, "src": c.uid, "name": c.name()})
		return
	var cost := play_cost(p, c, smuggle, opts)
	ps.next_exploit = ps.next_exploit.filter(func(modifier): return modifier["phase"] == phase_serial and not c.has_trait(modifier["trait"]))
	if c.card_type() == "unit" and not piloting:
		ps.free_copies.erase(c.title())
	var record := {"kind": "upgrade" if piloting else c.card_type(), "traits": c.traits(),
		"aspects": c.data["pilot"]["aspects"] if piloting else smuggle_rule.get("aspects", c.aspects()),
		"phase": phase_serial, "when_defeated": not c.abilities_with("when_defeated").is_empty()}
	if host and host.in_play():
		record.merge({"host": host.uid, "host_entry": host.entry_serial, "host_controller": host.controller})
	var blanking_source: CardInst
	if record["kind"] == "event" and not ps.played_for_cost.any(func(play):
		return play["phase"] == phase_serial and play["kind"] == "event"):
		for enemy in players[opp(p)].units:
			if enemy.has_constant("blank_first_opponent_event"):
				blanking_source = enemy
				break
	for aspect in record["aspects"]:
		var counts: Dictionary = played_aspect_counts[p]
		counts[aspect] = int(counts.get(aspect, 0)) + 1
	ps.played_for_cost.append(record)
	for rule in ps.next_play_discounts:
		if not rule.get("unlimited", false) and rule["phase"] == phase_serial and (not rule.get("plot_only", false) or opts.get("plot", false)) and _matches_play(record, rule["filter"]):
			rule["uses"] -= 1
	ps.next_play_discounts = ps.next_play_discounts.filter(func(rule):
		return rule["phase"] == phase_serial and rule["uses"] > 0)
	played_this_phase[p].append(c)
	var from_resource: bool = smuggle or opts.get("from_resource", false)
	var from_hand := c.zone == "hand" and not from_resource
	var credits_before := ps.credits
	var resources_paid := 0
	# A ready resource being played may pay for itself before leaving the zone.
	if from_resource and c.controller == p and not c.exhausted and cost > 0 \
		and ps.credit_payment_priority == 0 and ps.preferred_droid_payments.is_empty():
		c.exhausted = true
		resources_paid = 1 + pay(p, cost - 1, true)
	else:
		resources_paid = pay(p, cost, true)
	var spent_credit := ps.credits < credits_before
	c.flags["last_resources_paid"] = resources_paid
	if from_resource:
		players[c.controller].resources.erase(c)
		if (smuggle or opts.get("plot", false) or opts.get("resource_on_play", false)) and not ps.deck.is_empty():
			move_to_resources(p, ps.deck.pop_front(), true)
	else:
		ps.hand.erase(c)
		if c.zone == "deck":
			ps.deck.erase(c)
		players[c.owner].discard.erase(c)
		c.flags.erase("discard_play_permissions")
	c.controller = p
	events.append({"t": "play", "p": p, "uid": c.uid})
	_log("%s plays %s." % [ps.display_name, c.title()])
	if opts.get("piloting", false) or c.card_type() == "upgrade":
		c.zone = "limbo"
		var attach_ctx := {"src": c.uid, "ctl": p, "played": true, "play_record": record,
			"smuggle": smuggle, "from_resource": from_resource, "piloting": piloting,
			"defeat_at_regroup": opts.get("defeat_at_regroup", false), "return_at_phase_end": opts.get("return_at_phase_end", false)}
		if opts.has("attachment_filter"):
			attach_ctx["attachment_filter"] = opts["attachment_filter"]
		if opts.has("attachment_damage"):
			attach_ctx["attachment_damage"] = opts["attachment_damage"]
			attach_ctx["effect_source"] = opts.get("effect_source", 0)
		if opts.get("target"):
			attach_ctx["_choice"] = [opts["target"].uid]
		push_frame([{"op": "_attach", "uid": c.uid}], attach_ctx)
		return
	match c.card_type():
		"unit":
			var enters_ready: bool = opts.get("ready", false)
			var kept_modifiers: Array[Dictionary] = []
			var granted := PackedStringArray()
			for modifier in ps.next_unit_modifiers:
				if modifier["phase"] != phase_serial:
					continue
				if c.printed_power() > int(modifier.get("max_power", 9999)):
					kept_modifiers.append(modifier)
					continue
				enters_ready = enters_ready or modifier.get("ready", false)
				if modifier.has("keyword"):
					granted.append(modifier["keyword"])
			ps.next_unit_modifiers = kept_modifiers
			if opts.get("entry_copy", 0) != 0:
				var copied := card(opts["entry_copy"])
				if copied and copied.in_play():
					c.prepare_copy(copied)
			_enforce_unique(p, c)
			if not opts.get("entry_abilities", []).is_empty():
				c.grant_modifier({"abilities": opts["entry_abilities"], "dur": "phase"})
			var entry_triggers := _put_in_play(c, c.arena(), not enters_ready, true, true)
			for _token in int(opts.get("give_experience", 0)):
				attach_token(c, "experience")
			for _token in int(opts.get("give_weakness", 0)):
				attach_token(c, "weakness")
			if opts.get("defeat_at_regroup", false):
				_schedule_regroup_defeat(c, p)
			if opts.get("bottom_at_regroup", false):
				_schedule_entry_effect(next_regroup_effects, c, p, "bottom_unit")
			if opts.get("return_at_phase_end", false):
				_schedule_entry_effect(action_end_effects, c, p, "bounce")
			for keyword in granted:
				c.grant_modifier({"kw": keyword, "v": 1, "dur": "phase"})
			if opts.has("gain_kw"):
				c.grant_modifier({"kw": opts["gain_kw"], "v": 1, "dur": "phase"})
			if opts.get("ambush_if_credit", false) and spent_credit:
				c.grant_modifier({"kw": "ambush", "v": 1, "dur": "phase"})
			if opts.has("damage_guard"):
				c.mods.append({"dur": "phase", "incoming_damage_reduction": opts["damage_guard"], "once": true, "text": "Shien Flurry"})
			if int(opts.get("grant_exploit", 0)) > 0:
				c.grant_modifier({"kw": "exploit", "v": opts["grant_exploit"], "dur": "phase"})
			if from_hand and c.has_constant("ambush_from_hand"):
				c.grant_modifier({"kw": "ambush", "dur": "phase"})
			_on_card_played(p, c, smuggle, from_resource)
			_on_unit_enters(c, "when_played", entry_triggers, {"played_from_hand": from_hand, "resources_paid": resources_paid,
				"exploited_powers": opts.get("exploited_powers", [])})
			if opts.has("captor"):
				capture(card(opts["captor"]), c, p, false, true)
			if opts.has("deal_damage_on_play"):
				var hit := Effects.damage_packet(c, int(opts["deal_damage_on_play"]), card(opts.get("effect_source", 0)))
				Effects.queue_damage(self, [hit], {"resolve_defeat": true}, [], {"ctl": p})
		"event":
			c.zone = "discard"
			ps.discard.append(c)
			_on_card_played(p, c, smuggle, from_resource, blanking_source == null)
			if blanking_source:
				_log("%s's abilities are suppressed by %s." % [c.title(), blanking_source.title()])
				return
			var abilities := c.abilities()
			abilities.reverse()  # Frames run from the end of the stack. Resolve the top printed line first.
			for ab in abilities:
				if ab.get("trigger", "") in ["event", "when_played"]:
					push_ability(c, ab)
		_:
			c.zone = "discard"
			ps.discard.append(c)


func _on_card_played(p: int, played: CardInst, smuggle: bool, from_resource: bool, printed_abilities := true) -> void:
	var ctx := {"subject": played.uid, "it": played.uid, "resources_paid": played.flags.get("last_resources_paid", played.cost())}
	player_trigger(opp(p), "opponent_card_played", ctx)
	if played_this_phase[p].size() == 2:
		player_trigger(opp(p), "opponent_second_card", ctx)
	if played.zone == "upgrade" and played.attached_to and played.attached_to.in_play():
		player_trigger(p, "played_upgrade_on_unit", {"subject": played.attached_to.uid, "it": played.attached_to.uid})
	if played.card_type() == "event":
		player_trigger(opp(p), "opponent_event", {"subject_player": p, "subject": played.uid})
	for source in trigger_sources():
		if source.controller != p:
			continue
		for ability in source.abilities_with("friendly_card_played"):
			var filter: Dictionary = ability["filter"]
			var kind: String = filter["kind"]
			if kind != "card" and kind != played.card_type() and not (kind == "non-unit" and played.card_type() != "unit"):
				continue
			if filter.get("other", false) and played == source:
				continue
			if (filter.get("smuggle", false) and not smuggle) or (filter.get("from_resource", false) and not from_resource):
				continue
			if not Effects.matches(self, played, filter, {"ctl": p, "src": source.uid}):
				continue
			push_ability(source, ability, ctx)
	if smuggle and printed_abilities:
		for ability in played.abilities_with("when_smuggled"):
			push_ability(played, ability, {"ctl": p})


func _enforce_unique(p: int, c: CardInst) -> void:
	if not c.unique():
		return
	for u in trigger_sources():
		if u.controller != p or (not u.in_play() and u.zone != "upgrade"):
			continue
		if u.flags.get("protected", false) or u.flags.get("story_duelist", false):
			continue  # scenario units (e.g. unconscious Luke) are outside the unique rule
		if u.id == c.id or (u.unique() and u.title() == c.title()):
			_log("Unique rule: %s is defeated." % u.title())
			defeat(u)


func _on_unit_enters(u: CardInst, trigger: String, triggers: Array = [], context: Dictionary = {}) -> void:
	if trigger == "when_played":
		triggers.append_array(_friendly_entry_triggers(u, "friendly_played_or_created"))
	for ab in u.abilities_with(trigger):
		triggers.append(_ability_frame(u, ab, context))
	if u.has_kw("shielded"):
		triggers.append(_ability_frame(u, {"text": "Shielded", "effects": [{"op": "shield", "t": {"s": "self"}}]}))
	var ps: PlayerState = players[u.controller]
	if ps.first_unit_experience > 0 and trigger == "when_played":
		ps.first_unit_experience -= 1
		attach_token(u, "experience")
	if ps.first_unit_shield > 0 and trigger == "when_played":
		ps.first_unit_shield -= 1
		attach_token(u, "shield")
	_apply_card_upgrades(u)
	if u.has_kw("support"):
		var modifiers: Array = [{"abilities": u.abilities().duplicate(true), "dur": "attack"}]
		for keyword in u.keyword_list():
			if keyword["k"] != "support":
				modifiers.append({"kw": keyword["k"], "v": keyword.get("v", 1), "dur": "attack"})
		var selector := {"s": "choose", "kind": "unit", "side": "friendly", "other": true, "ready": true,
			"can_attack": true, "opt": true, "attack_modifiers": modifiers}
		triggers.append(_ability_frame(u, {"text": "Support", "effects": [{"op": "support", "t": selector}]}))
	if u.has_kw("ambush") and trigger == "when_played":
		triggers.append(_ability_frame(u, {"text": "Ambush", "effects": [{"op": "_ambush", "uid": u.uid}]}))
	for other in players[u.controller].units:
		if other != u:
			for ab in other.abilities_with("friendly_unit_played"):
				triggers.append(_ability_frame(other, ab, {"it": u.uid}))
	queue_trigger_window(triggers, "unit entry")


func _friendly_entry_triggers(unit: CardInst, trigger: String) -> Array:
	var frames: Array = []
	for source in trigger_sources():
		if source.controller == unit.controller:
			for ability in source.abilities_with(trigger):
				frames.append(_ability_frame(source, ability, {"subject": unit.uid, "it": unit.uid}))
	return frames


func attach_upgrade(up: CardInst, target: CardInst, play_ctx := {}) -> void:
	if play_ctx.get("played", false):
		_enforce_unique(play_ctx.get("ctl", up.controller), up)
	_remove_from_zones(up)
	if up.zone != "upgrade":
		up.entry_serial += 1
	up.zone = "upgrade"
	up.attached_to = target
	up.controller = play_ctx.get("ctl", up.controller)
	target.upgrades.append(up)
	if play_ctx.get("defeat_at_regroup", false):
		_schedule_regroup_defeat(up, up.controller)
	if play_ctx.get("return_at_phase_end", false):
		_schedule_entry_effect(action_end_effects, up, up.controller, "bounce")
	events.append({"t": "upgrade", "uid": up.uid, "on": target.uid})
	if not play_ctx.get("pre_equipped", false):
		notify_upgrades_attached(target)
	if play_ctx.get("played", false):
		_on_card_played(play_ctx["ctl"], up, play_ctx["smuggle"], play_ctx["from_resource"])
		if target.controller == play_ctx["ctl"]:
			for ability in target.abilities_with("upgrade_played_here"):
				push_ability(target, ability, {"subject": up.uid})
	if up.has_trait("pilot"):
		for ability in target.abilities_with("pilot_attached"):
			push_ability(target, ability, {"subject": up.uid, "it": up.uid})
	var ctx := {"ctl": play_ctx.get("ctl", up.controller), "subject": target.uid, "it": target.uid}
	for ab in up.abilities_with("when_attached"):
		push_ability(up, ab, ctx)
	if play_ctx.get("pre_equipped", false) or play_ctx.get("moved", false):
		return
	var trigger := "when_played_upgrade" if up.is_pilot_upgrade() else "when_played"
	if play_ctx.get("deployed", false):
		trigger = "when_deployed_upgrade"
	elif up.is_pilot_upgrade() and not play_ctx.get("played", false):
		return
	for ab in up.abilities_with(trigger):
		push_ability(up, ab, ctx)
	if play_ctx.has("attachment_damage"):
		var hit := Effects.damage_packet(target, int(play_ctx["attachment_damage"]), card(play_ctx["effect_source"]))
		Effects.queue_damage(self, [hit], {"resolve_defeat": true}, [], {"ctl": up.controller})


func _schedule_regroup_defeat(card: CardInst, controller: int) -> void:
	_schedule_entry_effect(next_regroup_effects, card, controller, "defeat")


func _schedule_entry_effect(queue: Array[Dictionary], card: CardInst, controller: int, op: String) -> void:
	var target := {"s": "entry", "uid": card.uid, "serial": card.entry_serial}
	queue.append({"effects": [{"op": op, "t": target}], "context": {"ctl": controller}})


func attach_token(target: CardInst, key: String, announce := true, creator := -1) -> CardInst:
	if not target.in_play():
		return null
	if creator < 0:
		creator = target.controller
	token_created_this_phase[creator] = true
	gave_token_upgrade_phase[creator] = phase_serial
	var tid := lib.token_id(key)
	var t := _new_inst(tid, creator) if tid != "" else _new_inst("TOKEN_" + key, creator)
	if tid == "":
		t.data = {"name": key.capitalize(), "type": "token_upgrade", "power": 1 if key == "experience" else 0, "hp": 1 if key == "experience" else 0}
	t.is_token = true
	t.zone = "upgrade"
	t.attached_to = target
	target.upgrades.append(t)
	events.append({"t": "token", "kind": key, "on": target.uid})
	if announce:
		notify_upgrades_attached(target)
	return t


func notify_upgrades_attached(target: CardInst) -> void:
	for ability in target.abilities_with("upgrades_attached_here"):
		push_ability(target, ability)


func create_unit_token(p: int, key: String) -> CardInst:
	var tid := lib.token_id(key)
	if tid == "":
		return null
	var tok_arena = lib.get_card(tid).get("arena")
	var arena: String = tok_arena if tok_arena else "ground"
	if not (arena_for(null, arena) in rules.arenas):
		return null  # e.g. a TIE Fighter token in a ground-only Quick game
	var t := _new_inst(tid, p)
	t.is_token = true
	token_created_this_phase[p] = true
	var triggers := _put_in_play(t, arena, true, true, true)
	if t.has_kw("shielded"):
		attach_token(t, "shield")
	triggers.append_array(_friendly_entry_triggers(t, "friendly_played_or_created"))
	queue_trigger_window(triggers, "unit created")
	return t


func _apply_card_upgrades(u: CardInst) -> void:
	for kind in players[u.controller].card_upgrades.get(u.id, []):
		attach_token(u, kind)
	var equipment: String = training_equipment[u.controller].get(u.id, "")
	if lib.has(equipment):
		var attachment := _new_inst(equipment, u.controller)
		if u in Effects.upgrade_targets(self, u.controller, attachment):
			attach_upgrade(attachment, u, {"pre_equipped": true})
		else:
			by_uid.erase(attachment.uid)
	if u.flags.get("campaign_oil_bath", false):
		attach_token(u, "experience")
		attach_token(u, "experience")


func summon(p: int, cid: String, ready := false) -> CardInst:
	var u := _new_inst(cid, p)
	var triggers := _put_in_play(u, u.arena(), not ready, true, true)
	_on_unit_enters(u, "when_played", triggers)
	return u


func can_deal_damage(target: CardInst, source: CardInst, combat: bool) -> bool:
	if target == null or (not target.in_play() and target.zone != "base"):
		return false
	if combat and source and source.mods.any(func(modifier): return modifier.get("no_combat_damage", false)):
		return false
	if target.flags.get("story_duelist", false) and (source == null or not source.flags.get("story_duelist", false)):
		return false
	if target == players[1].base and not objective.enemy_base_damage_allowed():
		return false
	return true


func damage_is_unpreventable(source: CardInst) -> bool:
	return source != null and source.has_trait("underworld") and players[source.controller].units.any(
		func(unit): return unit.has_constant("unpreventable_underworld_damage"))


func deal_damage(target: CardInst, n: int, source: CardInst, unpreventable := false, combat := false, replacements_done := false) -> int:
	if n <= 0 or not can_deal_damage(target, source, combat):
		return 0
	unpreventable = unpreventable or replacements_done or damage_is_unpreventable(source)
	if not unpreventable and target.mods.any(func(modifier):
		return modifier.get("prevent_all_damage", false) or (combat and modifier.get("prevent_combat_damage", false))):
		return 0
	if not unpreventable and not combat and source and source.controller != target.controller and target.has_constant("enemy_damage_immune"):
		return 0
	if not unpreventable and target.command_shields > 0:
		target.command_shields -= 1
		events.append({"t": "shield_break", "uid": target.uid, "remaining": target.shield_count()})
		return 0
	if target.in_play():
		for up in target.upgrades:
			if not unpreventable and (up.is_token and up.name() == "Shield" or up.abilities_with("constant").any(func(a): return a.get("flag") == "shield_token")):
				defeat(up)
				return 0
	elif target.zone != "base":
		return 0
	if target.is_base() and not unpreventable and n >= 5:
		for up in target.upgrades:
			if up.abilities_with("constant").any(func(a): return a.get("flag") == "base_damage_shield"):
				defeat(up)
				draw(up.controller, 1)
				events.append({"t": "shield_break", "uid": target.uid, "remaining": 0})
				return 0
		if players[target.controller].units.any(func(unit): return unit.has_constant("limit_base_damage")):
			n = 4
	var was_alive := target.remaining_hp() > 0
	target.damage += n
	if target.in_play() and target.remaining_hp() <= 0:
		target.flags["lethal_source"] = source.uid if source and source.controller != target.controller else 0
		if was_alive:
			target.flags["lethal_combat"] = combat
	target.flags["last_damaged_phase"] = phase_serial
	if source and not combat:
		player_trigger(source.controller, "noncombat_damage", {"trigger_amount": n})
	events.append({"t": "damage", "uid": target.uid, "n": n, "src": source.uid if source else 0})
	if source and combat:
		for ability in source.abilities_with("combat_damage_dealt"):
			push_ability(source, ability, {"trigger_amount": n})
	var damage_context := {"trigger_amount": n, "subject": target.uid, "subject_player": target.controller}
	if source and n >= 4:
		player_trigger(source.controller, "damage_four_by_you", damage_context)
	if not combat:
		player_trigger(target.controller, "friendly_noncombat_damaged", damage_context)
	if target.in_play():
		if source and source.in_play() and source.controller != target.controller:
			player_trigger(source.controller, "friendly_unit_damaged_enemy", damage_context)
		for ability in target.abilities_with("received_damage"):
			push_ability(target, ability, damage_context)
		if combat:
			for ability in target.abilities_with("received_combat_damage"):
				push_ability(target, ability, damage_context)
		if target.cost() <= 3:
			for other in trigger_sources():
				if other != target and other.controller == target.controller:
					for ability in other.abilities_with("other_cheap_friendly_unit_damaged"):
						push_ability(other, ability, damage_context)
	if target.is_base():
		if source:
			if attack.get("a", 0) == source.uid:
				attack["attacker_damaged_base"] = true
			for ability in source.abilities_with("any_base_damage_dealt"):
				push_ability(source, ability, {"trigger_amount": n})
			source.flags["last_base_damage_phase"] = phase_serial
			if source.controller != target.controller:
				enemy_base_damage_dealt[source.controller] += n
				source.flags["last_enemy_base_damage_phase"] = phase_serial
				player_trigger(source.controller, "enemy_base_damaged_by_you", damage_context)
		player_trigger(target.controller, "own_base_damaged")
	if target.in_play() and target.remaining_hp() > 0:
		player_trigger(target.controller, "friendly_unit_survived_damage", damage_context)
		if combat and target.has_trait("wookiee"):
			player_trigger(target.controller, "wookiee_survived_combat_damage", damage_context)
		for ability in target.abilities_with("survived_damage"):
			push_ability(target, ability, {"trigger_amount": n})
	return n


func heal(target: CardInst, n: int) -> int:
	if target.is_base() and (target.mods.any(func(modifier): return modifier.get("cannot_heal", false)) \
		or all_units().any(func(unit): return unit.has_constant("prevent_base_heal"))):
		return 0
	var h := mini(n, target.damage)
	if h > 0:
		target.damage -= h
		if target.remaining_hp() > 0:
			target.flags.erase("lethal_source")
			target.flags.erase("lethal_combat")
		target.flags["last_healed_phase"] = phase_serial
		events.append({"t": "heal", "uid": target.uid, "n": h})
		if target.in_play():
			for ability in target.abilities_with("unit_healed"):
				push_ability(target, ability, {"trigger_amount": h})
	return h


func discard_from_hand_or_deck(player: int, c: CardInst) -> void:
	var previous_zone := c.zone
	if c.zone in ["hand", "deck"]:
		discarded_from_hand_or_deck_this_phase[player] = true
	if c.zone == "hand":
		discarded_hand_this_phase[player] += 1
	var ps: PlayerState = players[player]
	ps.hand.erase(c)
	ps.deck.erase(c)
	if previous_zone in ["deck", "hand"]:
		c.flags["discarded_phase"] = phase_serial
	c.zone = "discard"
	ps.discard.append(c)
	events.append({"t": "discard", "uid": c.uid, "p": player})
	if previous_zone in ["deck", "hand"]:
		for ability in c.abilities_with("discarded_event"):
			push_ability(c, ability, {"ctl": player})
	if previous_zone == "deck":
		player_trigger(player, "own_deck_discard", {"subject": c.uid})
	elif previous_zone == "hand":
		for participant in players:
			player_trigger(participant.index, "any_hand_discard", {"subject": c.uid})


func base_upgrade_protectors(upgrade: CardInst) -> Array:
	if not upgrade or upgrade.zone != "upgrade" or not upgrade.attached_to or not upgrade.attached_to.is_base():
		return []
	return players[upgrade.attached_to.controller].units.filter(func(unit): return unit.has_constant("protect_base_upgrade"))


func defeat(u: CardInst, departing_host := false, skip_replacement := false, snapshot := {}) -> void:
	if not skip_replacement:
		if not departing_host and not base_upgrade_protectors(u).is_empty():
			if not u.flags.has("base_protection_pending"):
				u.flags["base_protection_pending"] = true
				push_frame([{"op": "_protect_base_upgrade"}, {"op": "_clear_base_protection"}],
					{"ctl": u.attached_to.controller, "src": u.uid})
			return
		if u.flags.get("pilot_replacement_pending", false):
			return
		for ability in u.abilities_with("constant"):
			var replacement: String = ability.get("flag", "")
			if replacement in ["defeat_into_pilot", "defeat_into_unit"]:
				u.flags["pilot_replacement_pending"] = true
				push_frame([{"op": "_pilot_into_unit" if replacement == "defeat_into_unit" else "_unit_into_pilot",
					"replace": true, "departing_host": departing_host}], {"ctl": u.controller, "src": u.uid})
				return
	if u.zone == "upgrade":
		_record_roster_loss(u)
		var host := u.attached_to
		var defeated_abilities := u.abilities_with("when_defeated")
		var was_on_friendly_night := host != null and host.controller == u.controller and host.has_trait("night")
		if host:
			host.upgrades.erase(u)
			if not departing_host:
				if u.data.get("name", "") == "Shield":
					events.append({"t": "shield_break", "uid": host.uid, "remaining": host.shield_count()})
				events.append({"t": "buff", "uid": host.uid})
		u.attached_to = null
		release_linked_control(u)
		u.zone = "removed" if u.is_token else "discard"
		if u.is_leader():
			u.zone = "leader"
			u.deployed = false
			u.exhausted = true
			u.mods.clear()
		elif u.is_token:
			by_uid.erase(u.uid)
		else:
			players[u.owner].discard.append(u)
		for ability in defeated_abilities:
			push_ability(u, ability, {"was_on_friendly_night_unit": was_on_friendly_night})
		friendly_upgrade_defeated_phase[u.controller] = phase_serial
		player_trigger(u.controller, "friendly_upgrade_defeated")
		return
	if not u.in_play():
		return
	_record_roster_loss(u)
	var bounties := u.abilities_with("bounty")
	var abil: Array = snapshot["abilities"] if snapshot.has("abilities") else u.abilities_with("when_defeated")
	var watchers: Array = [] if u.is_token else (snapshot["watchers"] if snapshot.has("watchers") else _non_token_defeat_watchers())
	var last_known := {"lki_arena": u.arena(), "lki_damage": u.damage, "lki_ready": not u.exhausted,
		"lki_upgrades": u.upgrades.map(func(upgrade): return upgrade.uid)}
	var was_upgraded := not u.upgrades.is_empty()
	var was_leader := u.is_leader_unit()
	var had_weakness := u.upgrades.any(func(upgrade): return upgrade.is_token and upgrade.name() == "Weakness")
	last_known["defeated_by_combat"] = u.flags.get("lethal_combat", false)
	if not abil.is_empty():
		last_known["lki_power"] = u.power(attack.get("a", 0) == u.uid)
	_defeat_attached_upgrades(u)
	_rescue_captives(u)
	var p := u.controller
	var ps: PlayerState = players[p]
	var highest_cost := not ps.units.any(func(unit): return unit.cost() > u.cost())
	var was_vehicle := u.has_trait("vehicle")
	var defeating_card := card(u.flags.get("lethal_source", 0))
	if defeating_card and defeating_card.controller != p:
		defeated_enemy_phase[defeating_card.controller] = phase_serial
	if attack.get("t", 0) == u.uid:
		attack["defender_defeated"] = true
	if u.uid in attack.get("defenders", []):
		attack["defeated_defenders"].append(u.uid)
	ps.units.erase(u)
	_note_unit_departure(p, was_leader)
	release_linked_control(u)
	defeated_this_phase[p] += 1
	defeated_cards_this_phase[p].append(u)
	var was_attacking: bool = attack.get("a", 0) == u.uid
	if was_attacking:
		friendly_attacker_defeat_phase[p] = phase_serial
	events.append({"t": "defeat", "uid": u.uid, "p": p, "src": u.flags.get("lethal_source", 0)})
	u.flags.erase("lethal_source")
	u.flags.erase("lethal_combat")
	_log("%s is defeated." % u.title())
	u.mods.clear()
	if u.is_leader():
		u.zone = "leader"
		u.exhausted = true
		if u.is_commander():
			u.damage = maxi(u.damage, u.max_hp())
		else:
			u.deployed = false
			u.damage = 0
	elif u.is_token:
		u.zone = "removed"
	else:
		u.zone = "discard"
		u.damage = maxi(u.damage, u.max_hp()) if u.is_commander() else 0
		players[u.owner].discard.append(u)
	if u.flags.get("protected", false) or u.flags.get("objective_target", false):
		objective.on_protected_lost(self, u)
	for source in trigger_sources():
		if source != u and u.unique():
			for ability in source.abilities_with("other_unique_defeated"):
				push_ability(source, ability, {"subject": u.uid})
		if source.controller == opp(p):
			for ability in source.abilities_with("enemy_unit_defeated"):
				push_ability(source, ability, {"subject_player": p})
			if highest_cost:
				for ability in source.abilities_with("costliest_enemy_defeated"):
					push_ability(source, ability, {"subject": u.uid})
			if was_upgraded:
				for ability in source.abilities_with("upgraded_enemy_defeated"):
					push_ability(source, ability, {"subject": u.uid})
			if had_weakness:
				for ability in source.abilities_with("weak_enemy_defeated"):
					push_ability(source, ability, {"subject": u.uid})
		else:
			for ability in source.abilities_with("friendly_unit_defeated"):
				push_ability(source, ability, {"subject": u.uid, "subject_defeat_abilities": abil, "subject_last_known": last_known})
			if source != u and not was_vehicle and u.zone == "discard":
				for ability in source.abilities_with("other_friendly_non_vehicle_defeated"):
					push_ability(source, ability, {"subject": u.uid})
			if was_attacking:
				for ability in source.abilities_with("friendly_attacker_defeated"):
					push_ability(source, ability, {"subject": u.uid})
	for ab in abil:
		push_ability(u, ab, last_known)
	for watcher in watchers:
		push_ability(watcher[0], watcher[1], {"ctl": watcher[2], "subject": u.uid})
	for bounty in bounties:
		push_ability(u, bounty, {"ctl": opp(p)})


func _record_roster_loss(unit: CardInst) -> void:
	var source: Variant = _tracked_roster.get(unit.uid)
	if not _tracked_roster.erase(unit.uid):
		return
	if unit.is_leader():
		roster_leader_lost[unit.owner] = true
	else:
		roster_losses[unit.owner].append(unit.id)
		if source is String and source == "reserve":
			roster_reserve_losses[unit.owner].append(unit.id)


func defeat_resource(resource: CardInst, controller: int) -> void:
	_record_roster_loss(resource)
	players[controller].resources.erase(resource)
	resource.zone = "discard"
	players[resource.owner].discard.append(resource)
	events.append({"t": "resource", "p": controller, "uid": resource.uid})


func _defeat_attached_upgrades(host: CardInst) -> void:
	for upgrade in host.upgrades.duplicate():
		defeat(upgrade, true)


func _can_change_control(unit: CardInst) -> bool:
	return (unit != null and unit.in_play() and not unit.is_leader_unit()
		and not unit.flags.get("objective_target", false) and not unit.has_constant("cannot_take_control"))


func take_control(unit: CardInst, player: int) -> bool:
	if not _can_change_control(unit) or unit.controller == player:
		return false
	players[unit.controller].units.erase(unit)
	_assign_control(unit, player)
	return true


func exchange_control(first: CardInst, second: CardInst) -> bool:
	if not _can_change_control(first) or not _can_change_control(second) or first.controller == second.controller:
		return false
	var first_controller := first.controller
	var second_controller := second.controller
	players[first_controller].units.erase(first)
	players[second_controller].units.erase(second)
	_assign_control(first, second_controller)
	_assign_control(second, first_controller)
	return true


func change_resource_controller(resource: CardInst, player: int) -> bool:
	if resource == null or resource.zone != "resource" or resource.controller == player:
		return false
	players[resource.controller].resources.erase(resource)
	resource.controller = player
	players[player].resources.append(resource)
	events.append({"t": "resource", "uid": resource.uid, "p": player})
	return true


func link_control_to_source(target: CardInst, source: CardInst) -> void:
	var links: Array = source.flags.get("linked_control", [])
	links.append({"op": "return_linked_control", "uid": target.uid, "entry": target.entry_serial, "zone": target.zone})
	source.flags["linked_control"] = links


func release_linked_control(source: CardInst) -> void:
	if source.flags.has("linked_control"):
		var links: Array = source.flags["linked_control"]
		source.flags.erase("linked_control")
		push_frame(links, {"ctl": source.controller, "src": source.uid})


func detach_upgrade(upgrade: CardInst) -> void:
	if upgrade.attached_to:
		upgrade.attached_to.upgrades.erase(upgrade)
		upgrade.attached_to = null
		release_linked_control(upgrade)


func _assign_control(unit: CardInst, player: int) -> void:
	unit.controller = player
	_enforce_unique(player, unit)
	players[player].units.append(unit)
	if attack.get("a", 0) == unit.uid or attack.get("t", 0) == unit.uid:
		attack["combat_cancelled"] = true
	events.append({"t": "control", "uid": unit.uid, "p": player})


func return_to_hand(u: CardInst) -> void:
	if u.in_play() and u.flags.get("objective_target", false):
		return
	if u.is_leader() or u.is_leader_unit() or u.is_token:
		defeat(u)
		return
	_leave_for_owner_zone(u, "hand")
	players[u.owner].hand.append(u)
	events.append({"t": "bounce", "uid": u.uid})


func put_unit_on_bottom(u: CardInst, top := false) -> void:
	if u.in_play() and u.flags.get("objective_target", false):
		return
	if u.is_leader() or u.is_token:
		return
	_leave_for_owner_zone(u, "deck")
	if top:
		players[u.owner].deck.push_front(u)
	else:
		players[u.owner].deck.append(u)
	events.append({"t": "deck_bottom", "uid": u.uid})


func _leave_for_owner_zone(u: CardInst, zone: String) -> void:
	var was_unit := u.in_play()
	var was_leader := u.is_leader_unit()
	var prev_controller := u.controller
	_rescue_captives(u)
	if u.attached_to:
		detach_upgrade(u)
	_defeat_attached_upgrades(u)
	_remove_from_zones(u)
	u.mods.clear()
	u.damage = 0
	u.exhausted = false
	u.zone = zone
	u.controller = u.owner
	if was_unit:
		_note_unit_departure(prev_controller, was_leader)
		release_linked_control(u)


func capture(guard: CardInst, captive: CardInst, ability_controller := -1, same_arena := true, allow_friendly := false, allow_base := false) -> bool:
	if not guard or not captive or guard == captive or (not guard.in_play() and not (allow_base and guard.is_base())) or not captive.in_play() or captive.is_leader_unit() or (not allow_friendly and guard.controller == captive.controller) or (same_arena and guard.zone != captive.zone):
		return false
	if captive.flags.get("objective_target", false):
		return false
	var controller_at_resolution := guard.controller if ability_controller < 0 else ability_controller
	if captive.controller != controller_at_resolution and (captive.has_constant("enemy_removal_immune") or captive.has_constant("enemy_capture_immune")):
		return false
	var controller := captive.controller
	if captive.has_constant("defeat_instead_of_capture"):
		push_frame([{"op": "damage", "n": 3, "t": {"s": "each", "kind": "unit", "side": "enemy", "arena": "ground"}}],
			{"ctl": controller, "src": captive.uid})
		defeat(captive)
		return false
	var bounties := captive.abilities_with("bounty")
	_defeat_attached_upgrades(captive)
	_rescue_captives(captive)
	_remove_from_zones(captive)
	_note_unit_departure(controller)
	release_linked_control(captive)
	captive.mods.clear()
	captive.damage = 0
	if captive.is_token:
		captive.zone = "removed"
		by_uid.erase(captive.uid)
		events.append({"t": "bounce", "uid": captive.uid})
		for bounty in bounties:
			push_ability(captive, bounty, {"ctl": opp(controller)})
		return true
	hold_captive(guard, captive)
	for bounty in bounties:
		push_ability(captive, bounty, {"ctl": opp(controller)})
	return true


func hold_captive(guard: CardInst, captive: CardInst) -> void:
	captive.zone = "captured"
	captive.flags["guard"] = guard.uid
	var held: Array = guard.flags.get("captives", [])
	held.append(captive.uid)
	guard.flags["captives"] = held
	events.append({"t": "bounce", "uid": captive.uid})
	_log("%s captures %s." % [guard.name(), captive.name()])


func _rescue_captives(guard: CardInst) -> void:
	var held: Array = guard.flags.get("captives", []).duplicate()
	for uid in held:
		rescue_captive(card(uid))
	guard.flags.erase("captives")


func unlink_captive(captive: CardInst) -> bool:
	if not captive or captive.zone != "captured":
		return false
	var guard := card(captive.flags.get("guard", 0))
	if guard:
		var held: Array = guard.flags.get("captives", [])
		held.erase(captive.uid)
		if held.is_empty():
			guard.flags.erase("captives")
	captive.flags.erase("guard")
	return true


func rescue_captive(captive: CardInst) -> bool:
	if not unlink_captive(captive):
		return false
	captive.controller = captive.owner
	var enter_ready := trigger_sources().any(func(source): return source.controller == captive.controller and source.has_constant("rescue_ready"))
	_put_in_play(captive, captive.arena(), not enter_ready)
	_log("%s is rescued." % captive.name())
	return true


func _note_unit_departure(controller: int, was_leader := false) -> void:
	units_left_this_phase[controller] += 1
	if was_leader:
		friendly_leader_departure_phase[controller] = phase_serial
	player_trigger(opp(controller), "enemy_unit_leaves", {"subject_player": controller})


func exhaust(u: CardInst, v := true, animate := true) -> void:
	if not v and not u.can_ready():
		return
	if u.exhausted != v:
		u.exhausted = v
		if animate:
			events.append({"t": "exhaust" if v else "ready", "uid": u.uid})
		if not v and u.in_play():
			if phase == "action":
				player_trigger(opp(u.controller), "enemy_unit_readied_in_action", {"subject": u.uid})
			for ability in u.abilities_with("unit_readied"):
				push_ability(u, ability)
			for upgrade in u.upgrades:
				for ability in upgrade.abilities_with("host_readied"):
					push_ability(upgrade, ability)


# ---------------------------------------------------------------- combat

func begin_attack(a: CardInst, t: CardInst, using_ambush := false, units_only := false, second_uid := -1) -> void:
	var p := a.controller
	if second_uid < 0 and t.in_play() and not t.is_base() and a.has_constant("can_attack_two_units"):
		var other_units := attack_targets(a, using_ambush, true).filter(func(uid): return uid != t.uid and card(uid).in_play() and not card(uid).is_base())
		if not other_units.is_empty():
			push_frame([{"op": "_choose_second_defender", "defender": t.uid, "other_units": other_units,
				"ambush": using_ambush, "units_only": units_only}], {"src": a.uid, "ctl": p})
			return
	var defenders := [t]
	if second_uid > 0:
		defenders.append(card(second_uid))
	exhaust(a)
	attack = {"a": a.uid, "t": t.uid, "attacker_entry": a.entry_serial, "attack_arena": a.arena(), "ambush": using_ambush,
		"defenders": defenders.map(func(defender): return defender.uid), "defeated_defenders": [],
		"defender_cost": t.cost(), "defender_nonleader": t.in_play() and not t.is_leader_unit(),
		"defending_player": t.controller, "base_attack": t.is_base() and not units_only
			and (not using_ambush or continuous_bonus(a, "ambush_base", "") > 0)}
	attacked_with[p].append(a.uid)
	if attack["base_attack"] and t.controller != p:
		base_attacked_this_phase[t.controller] = true
		base_attacked_on_enemy_action[t.controller] = actions_taken_this_phase[p]
		var base_attack_phases: Dictionary = a.flags.get("base_attack_phases", {})
		base_attack_phases[t.controller] = phase_serial
		a.flags["base_attack_phases"] = base_attack_phases
	_log("%s attacks %s." % [a.title(), t.title() if t.zone != "base" else "the enemy base"])
	push_frame([{"op": "_before_combat"}, {"op": "_choose_combat_order"}, {"op": "_combat"}, {"op": "_attack_end"}], {"src": a.uid, "ctl": p})
	var triggers: Array = []
	for ab in a.abilities_with("on_attack"):
		triggers.append(_ability_frame(a, ab, {"attack": true}))
	for defender in defenders:
		for ability in defender.abilities_with("when_attacked"):
			triggers.append(_ability_frame(defender, ability, {"it": a.uid}))
	for source in trigger_sources():
		if source.controller == opp(p):
			for ability in source.abilities_with("enemy_unit_attacks"):
				triggers.append(_ability_frame(source, ability, {"subject": a.uid}))
	if attack["base_attack"] and t.controller != a.controller:
		for source in trigger_sources():
			if source.controller != t.controller:
				continue
			for ability in source.abilities_with("enemy_attacks_base"):
				triggers.append(_ability_frame(source, ability, {"it": a.uid}))
			if a.zone == "ground":
				for ability in source.abilities_with("enemy_ground_attacks_base"):
					triggers.append(_ability_frame(source, ability, {"it": a.uid}))
	# "When a friendly <Trait> unit attacks" on the attacker's base and other units
	var attack_sources: Array = players[p].units.duplicate()
	if not players[p].base.is_commander():
		attack_sources.push_front(players[p].base)
	for leader in players[p].leaders():
		if not leader.deployed and not leader.is_commander():
			attack_sources.append(leader)
	for src in attack_sources:
		if src != a and a.has_trait("official"):
			for ability in src.abilities_with("other_friendly_official_attacks"):
				triggers.append(_ability_frame(src, ability, {"it": a.uid}))
		for ab in src.abilities_with("friendly_attack"):
			if ab.get("higher_cost_target", false) and (not t.in_play() or t.cost() <= a.cost()):
				continue
			if not ab.has("trait") or a.has_trait(str(ab["trait"])):
				triggers.append(_ability_frame(src, ab, {"it": a.uid}))
	var restore := a.kw("restore")
	if restore > 0:
		triggers.append(_ability_frame(a, {"text": "Restore %d" % restore, "effects": [{"op": "heal", "n": restore, "t": {"s": "own_base"}}]}))
	if a.has_kw("saboteur") and t.in_play():
		var shield_breaks := defenders.map(func(defender): return {"op": "_saboteur_shields", "uid": defender.uid})
		triggers.append(_ability_frame(a, {"text": "Saboteur", "effects": shield_breaks}))
	queue_trigger_window(triggers, "attack")


func queue_trigger_window(triggers: Array, window_name: String) -> void:
	var available := triggers.filter(func(frame): return not frame.is_empty())
	if not available.is_empty():
		push_frame([{"op": "_ordered_triggers"}], {"ctl": active, "triggers": available, "window_name": window_name})


func resolve_combat(ctx := {}) -> int:
	if attack.is_empty() or attack.get("combat_cancelled", false):
		return Effects.DONE
	var a := card(attack["a"])
	var t := card(attack["t"])
	if a == null or not a.in_play() or a.entry_serial != attack.get("attacker_entry", a.entry_serial):
		return Effects.DONE
	if attack.get("defenders", []).size() > 1:
		return _resolve_double_combat(a, ctx)
	if not ctx.has("combat_flow"):
		attack["attacker_combat_eligible"] = true
		if t:
			events.append({"t": "attack", "a": a.uid, "target": t.uid})
		var attack_power := a.remaining_hp() if a.has_constant("attack_with_hp") else a.power(true)
		if attack.get("defender_defeated", false):
			_overwhelm(a, attack_power, events.size())
			return Effects.DONE
		if t == null or (not t.in_play() and t.zone != "base"):
			return Effects.DONE
		var base_attack: bool = attack.get("base_attack", t.zone == "base")
		var can_retaliate := not base_attack or t.is_commander()
		var defender_first: bool = attack.get("defender_strikes_first", false) and can_retaliate
		attack["combat_had_overwhelm"] = a.has_kw("overwhelm")
		var packet := Effects.damage_packet(a, t.power(), t, false, true) if defender_first else Effects.damage_packet(t, attack_power, a, false, true)
		ctx["combat_flow"] = {"step": "first_counter" if defender_first else "attack", "packet": packet,
			"defender_first": defender_first, "attacker_first": can_retaliate and not defender_first and _attacker_deals_first(a, t),
			"can_retaliate": can_retaliate, "retaliation": t.power(), "remaining": t.remaining_hp(),
			"base_attack": base_attack, "base_damage": 0, "trigger_frames": []}
	var flow: Dictionary = ctx["combat_flow"]
	while true:
		var dealt = Effects.resolve_damage_packet(self, flow["packet"], ctx, flow["trigger_frames"])
		if dealt == null:
			return Effects.SUSPEND
		match flow["step"]:
			"first_counter":
				if _would_defeat_from_hp(a):
					frames.append_array(flow["trigger_frames"])
					defeat(a)
					break
				var power := a.remaining_hp() if a.has_constant("attack_with_hp") else a.power(true)
				attack["combat_had_overwhelm"] = a.has_kw("overwhelm")
				flow["packet"] = Effects.damage_packet(t, power, a, false, true)
				flow["step"] = "attack"
				continue
			"attack":
				var original_target: bool = flow["packet"]["target"] == t.uid
				if dealt > 0 and original_target:
					if flow["base_attack"]:
						flow["base_damage"] = dealt
					else:
						attack["excess_damage"] = maxi(0, int(dealt) - int(flow["remaining"]))
						attack["combat_unit_uid"] = t.uid
						if not t.is_leader_unit():
							attack["nonleader_combat_uid"] = t.uid
				flow["follow_through"] = events.size()
				if flow["attacker_first"] and _would_defeat_from_hp(t):
					var depth := frames.size()
					defeat(t)
					Effects._hold_created_frames(self, depth, flow["trigger_frames"])
				elif flow["can_retaliate"] and not flow["defender_first"]:
					flow["packet"] = Effects.damage_packet(a, t.power() if flow["attacker_first"] else flow["retaliation"], t, false, true)
					flow["step"] = "retaliation"
					continue
		frames.append_array(flow["trigger_frames"])
		if flow["base_attack"]:
			if flow["base_damage"] > 0:
				_notify_base_combat_damage(a, t, flow["base_damage"])
		elif not t.is_commander():
			_overwhelm(a, int(attack.get("excess_damage", 0)), flow["follow_through"])
		break
	ctx.erase("combat_flow")
	return Effects.DONE


func _resolve_double_combat(attacker: CardInst, ctx: Dictionary) -> int:
	if not ctx.has("double_combat"):
		attack["attacker_combat_eligible"] = true
		var outgoing: Array = []
		var incoming: Array = []
		var excess := 0
		for uid in attack["defenders"]:
			var defender := card(uid)
			if not defender:
				continue
			attack["power_defender"] = uid
			var power := attacker.remaining_hp() if attacker.has_constant("attack_with_hp") else attacker.power(true)
			if uid in attack["defeated_defenders"]:
				excess += power
				continue
			if not defender.in_play() or defender.controller == attacker.controller:
				continue
			events.append({"t": "attack", "a": attacker.uid, "target": uid})
			outgoing.append(Effects.damage_packet(defender, power, attacker, false, true).merged(
				{"defender": uid, "hp": defender.remaining_hp()}))
			incoming.append(Effects.damage_packet(attacker, defender.power(), defender, false, true))
		attack.erase("power_defender")
		ctx["double_combat"] = {"packets": outgoing + incoming, "index": 0, "excess": excess, "trigger_frames": []}
	var state: Dictionary = ctx["double_combat"]
	while int(state["index"]) < state["packets"].size():
		var packet: Dictionary = state["packets"][state["index"]]
		var amount = Effects.resolve_damage_packet(self, packet, ctx, state["trigger_frames"])
		if amount == null:
			return Effects.SUSPEND
		if packet.has("defender") and packet["target"] == packet["defender"] and amount > 0:
			state["excess"] += maxi(0, int(amount) - int(packet["hp"]))
			var defender := card(packet["defender"])
			attack["combat_unit_uid"] = defender.uid
			if not defender.is_leader_unit():
				attack["nonleader_combat_uid"] = defender.uid
		state["index"] += 1
	frames.append_array(state["trigger_frames"])
	attack["excess_damage"] = state["excess"]
	_overwhelm(attacker, state["excess"], events.size())
	ctx.erase("double_combat")
	return Effects.DONE


func _attacker_deals_first(attacker: CardInst, defender: CardInst) -> bool:
	for ability in attacker.abilities_with("constant"):
		if ability.get("flag") != "first_strike":
			continue
		if ability.get("no_other_attacks", false) and attacked_with.any(func(ids): return ids.any(func(uid): return uid != attacker.uid)):
			continue
		if ability.get("exhausted_older_defender", false) and (not defender.exhausted or defender.entered_phase == phase_serial):
			continue
		return true
	return false


func _overwhelm(attacker: CardInst, excess: int, event_index: int, excess_choice_done := false) -> void:
	if excess <= 0 or attacker.mods.any(func(modifier): return modifier.get("no_combat_damage", false)):
		return
	if not excess_choice_done and attacker.mods.any(func(modifier): return modifier.get("redirect_excess", false)):
		push_frame([{"op": "_redirect_attack_excess", "n": excess, "event_index": event_index}],
			{"ctl": attacker.controller, "src": attacker.uid})
		return
	if not attack.get("combat_had_overwhelm", attacker.has_kw("overwhelm")):
		return
	var base: CardInst = players[opp(attacker.controller)].base
	# Animate the follow-through before the attacker's retaliation reaction.
	events.insert(event_index, {"t": "overwhelm", "a": attacker.uid, "target": base.uid})
	push_frame([{"op": "_combat_extra_damage", "packet": Effects.damage_packet(base, excess, attacker, false, true),
		"base_overflow": true, "base": base.uid}], {"ctl": attacker.controller, "src": attacker.uid})


func _notify_base_combat_damage(attacker: CardInst, base: CardInst, n: int) -> void:
	attack["base_combat_damage"] = n
	for ability in attacker.abilities_with("base_damage"):
		push_ability(attacker, ability, {"subject": base.uid, "subject_player": base.controller, "trigger_amount": n})
	player_trigger(base.controller, "enemy_combat_damage_to_base")
	if n >= 3:
		player_trigger(attacker.controller, "friendly_combat_damage_to_base", {"it": attacker.uid, "trigger_amount": n})


func end_attack() -> void:
	if attack.is_empty():
		return
	var a := card(attack["a"])
	var defender := card(attack["t"])
	var eligible: bool = attack.get("attacker_combat_eligible", false)
	var end_abilities: Array = []
	if eligible:
		for source in trigger_sources():
			if source.controller != a.controller:
				continue
			for ability in source.abilities_with("friendly_attack_end"):
				if ability.get("no_other_attacks", false) and attacked_with.any(func(ids): return ids.any(func(uid): return uid != a.uid)):
					continue
				if not ability.has("attacker_trait") or a.has_trait(ability["attacker_trait"]):
					end_abilities.append([source, ability])
		for ability in a.abilities_with("attack_end"):
			end_abilities.append([a, ability])
	var complete_abilities: Array = a.abilities_with("attack_complete") if eligible else []
	var pilot_end: Array = []
	if eligible:
		for upgrade in a.upgrades:
			pilot_end.append_array(upgrade.abilities_with("host_attack_end").map(func(ab): return [upgrade, ab]))
	# Combat's lethal damage must remove units before attack-end effects can affect their targets.
	_state_based()
	if winner >= 0:
		attack = {}
		return
	var survived: bool = eligible and a.in_play() and a.entry_serial == attack["attacker_entry"]
	var context := {"subject": attack["a"], "combat_defender": attack["t"], "combat": attack}
	attack["attacker_survived"] = survived
	attack["nonleader_defender_defeated"] = attack.get("defender_defeated", false) and attack["defender_nonleader"]
	attack["defender_defeated_with_excess"] = attack.get("defender_defeated", false) and attack.get("excess_damage", 0) > 0
	context["trigger_amount"] = attack.get("base_combat_damage", 0)
	attack = {}
	_expire("attack")
	for entry in end_abilities:
		if not entry[1].has("combat_result") or context["combat"].get(entry[1]["combat_result"], false):
			push_ability(entry[0], entry[1], context)
	if survived:
		for entry in pilot_end:
			push_ability(entry[0], entry[1], context)
		for ability in complete_abilities:
			push_ability(a, ability, context)
	for participant in [a, defender]:
		if participant and participant.in_play():
			for upgrade in participant.upgrades:
				for ability in upgrade.abilities_with("host_combat_end"):
					push_ability(upgrade, ability)


func keyword_suppressed(target: CardInst, keyword: String) -> bool:
	for ability in target.abilities_with("continuous"):
		if ability.get("target") == "self" and keyword in ability.get("suppress_keywords", []):
			var condition: Dictionary = ability.get("condition", {})
			if condition.get("upgraded", false) and target.upgrades.is_empty():
				continue
			if Effects.condition(self, condition, {"ctl": target.controller, "src": target.uid}):
				return true
	for source in all_units():
		for ability in source.abilities_with("constant"):
			if keyword in ability.get("suppress_keywords", []) and (
				ability.get("suppress_target") == "all" or source.controller != target.controller):
				return true
	return false


# ---------------------------------------------------------------- leaders, abilities, tokens

func _use_action_ability(p: int, c: CardInst, idx: int) -> void:
	var ab: Dictionary = c.abilities_with("action")[idx]
	var cost: Dictionary = ab.get("cost", {})
	if ab.get("epic", false):
		c.epic_used = true
	if cost.get("exhaust", false):
		exhaust(c)
	pay(p, int(cost.get("resources", 0)))
	var other := str(cost.get("other", ""))
	events.append({"t": "ability", "uid": c.uid})
	_log("%s uses %s's action." % [players[p].display_name, c.name()])
	if other != "":
		_record_ability_use(c, ab)
		var extra := Effects.extra_cost(self, p, c, other)
		var seq: Array = extra.get("ops", []).duplicate()
		seq.append({"op": "_reset_ctx"})
		seq.append_array(ab.get("effects", []))
		push_frame(seq, {"src": c.uid, "ctl": p, "text": ab.get("text", ""), "name": c.name()})
		return
	push_ability(c, ab, {"ctl": p})


func command_boost_cost(leader: CardInst) -> int:
	if not leader.is_commander() or not leader.in_play() or leader.deployed or leader.epic_used \
			or int(leader.data.get("leader_unit", {}).get("hp", 0)) <= 0:
		return -1
	return int(leader.data.get("epic_cost", -1))


func _deploy_leader(p: int, l: CardInst = null) -> void:
	if l == null:
		l = players[p].leader
	if l.is_commander():
		var cost := command_boost_cost(l)
		if cost < 0 or players[p].resources.size() < cost:
			return
		l.deployed = true
		l.epic_used = true
		# The new health lasts for this battle and raises both current and maximum HP.
		l.mods.append({"h": int(l.data["leader_unit"]["hp"]), "dur": "permanent"})
		_notify_leader_deployed(p, l, true)
		return
	if l.deployed:
		return
	l.deployed = true
	l.epic_used = true
	var was_exhausted := l.exhausted
	# Scenario formats may omit the leader's printed arena.
	var arena := l.arena() if l.arena() in rules.arenas else str(rules.arenas[0])
	var triggers := _put_in_play(l, arena, was_exhausted, true, true)
	_notify_leader_deployed(p, l, true, triggers)


func _deploy_pilot(p: int, host: CardInst, leader: CardInst = null) -> void:
	if leader == null:
		leader = players[p].leader
	var pilot: Dictionary = leader.data["pilot"]
	var flips := pilot.has("flip_cost")
	leader.deployed = true
	if flips:
		pay(p, int(pilot["flip_cost"]))
		leader.exhausted = true
	else:
		leader.epic_used = true
	attach_upgrade(leader, host, {"ctl": p, "deployed": not flips})
	if not flips:
		_notify_leader_deployed(p, leader, false)


func _notify_leader_deployed(p: int, l: CardInst, unit: bool, triggers: Array = []) -> void:
	events.append({"t": "deploy", "uid": l.uid, "p": p})
	_log("%s deploys %s!" % [players[p].display_name, l.title()])
	var deployed := l if unit else l.attached_to
	for source in trigger_sources():
		if source.controller == p:
			for ability in source.abilities_with("friendly_leader_deployed"):
				push_ability(source, ability, {"subject": deployed.uid, "it": deployed.uid})
		elif unit:
			for ability in source.abilities_with("enemy_leader_deployed"):
				push_ability(source, ability, {"subject": l.uid, "it": l.uid})
	if unit:
		_on_unit_enters(l, "when_deployed", triggers)
	var plots: Array = []
	for resource in players[p].resources:
		if resource.has_kw("plot"):
			plots.append(resource.uid)
	if not plots.is_empty():
		push_frame([{"op": "_plot", "ids": plots}], {"ctl": p})


func _claim_token(p: int, token_id: String) -> void:
	var tk: Dictionary = {}
	for t in tokens:
		if t["id"] == token_id:
			tk = t
	tokens_claimed[token_id] = p
	if tk.get("ends_round", true):
		players[p].out_of_round = true
	if token_id == "initiative":
		initiative = p
		var eligible: Array[Dictionary] = []
		for batch in next_initiative_effects:
			if batch["context"]["ctl"] == p:
				eligible.append(batch)
		next_initiative_effects.clear()
		queue_delayed_effects(eligible)
		for source in trigger_sources():
			if source.controller == p:
				for ability in source.abilities_with("when_claiming_initiative"):
					push_ability(source, ability)
	events.append({"t": "claim", "p": p, "token": token_id})
	_log("%s claims %s." % [players[p].display_name, tk.get("name", token_id)])
	if not tk.get("effects", []).is_empty():
		push_frame(tk["effects"], {"ctl": p, "text": tk.get("name", ""), "src": players[p].base.uid})


func _log(s: String) -> void:
	log_lines.append(s)
	events.append({"t": "log", "text": s})


func continuous_bonus(target: CardInst, field: String, keyword: String) -> int:
	var total := 0
	var sources := all_units()
	for player in players:
		for leader in player.leaders():
			if not leader.deployed and not leader.is_commander():
				sources.append(leader)
		if not player.base.is_commander():
			sources.append(player.base)
	for source in sources:
		for ability in source.abilities_with("continuous"):
			var amount := int(ability.get(field, 0))
			if field == "kw":
				amount = 1 if ability.get("copy_keywords", false) else (int(ability.get("v", 1)) if ability.get("kw") == keyword else int(ability.get("keywords", {}).get(keyword, 0)))
			if amount == 0:
				continue
			match ability.get("target", "self"):
				"self":
					if source != target:
						continue
				"friendly":
					if source.controller != target.controller:
						continue
				"enemy":
					if source.controller == target.controller:
						continue
				"attacker", "defender":
					if not _combat_bonus_applies(source, target, ability):
						continue
			if ability.get("other", false) and source == target:
				continue
			var context := {"ctl": source.controller, "src": source.uid, "static_filter": true}
			if ability.has("selector") and not Effects.matches(self, target, ability["selector"], context):
				continue
			if field == "kw" and ability.get("copy_keywords", false):
				amount = source.kw(keyword)
			var filter_trait: String = ability.get("trait", "")
			match filter_trait:
				"damaged":
					if target.damage <= 0:
						continue
				"unique":
					if not target.unique():
						continue
				"leader":
					if not target.is_leader_unit():
						continue
				"token":
					if not target.is_token:
						continue
				"upgraded":
					if target.upgrades.is_empty():
						continue
				"ground", "space":
					if target.arena() != filter_trait:
						continue
				_:
					if filter_trait != "" and not target.has_trait(filter_trait) and not filter_trait in target.aspects():
						continue
			var condition: Dictionary = ability.get("condition", {})
			if condition.get("initiative", false) and initiative != source.controller:
				continue
			if condition.get("upgraded", false) and source.upgrades.is_empty():
				continue
			if condition.get("damaged", false) and source.damage <= 0:
				continue
			if condition.get("undamaged", false) and source.damage > 0:
				continue
			if condition.get("ready", false) and source.exhausted:
				continue
			var ps: PlayerState = players[source.controller]
			if not Effects.condition(self, condition, context):
				continue
			if condition.has("friendly_unit") and Effects.candidates(self, condition["friendly_unit"], context).is_empty():
				continue
			if ps.base.damage < int(condition.get("base_damage_min", 0)):
				continue
			if condition.get("enemy_damaged", false) and not players[opp(source.controller)].units.any(func(u): return u.damage > 0):
				continue
			if ps.resources.size() < int(condition.get("resources_min", 0)):
				continue
			if ps.units.size() < int(condition.get("units_min", 0)):
				continue
			var multiplier := 1
			if ability.has("scale_target"):
				multiplier = Effects.candidates(self, ability["scale_target"], context).size()
			match ability.get("scale_by", ""):
				"base_upgrades": multiplier = ps.base.upgrades.size()
				"target_raid": multiplier = target.kw("raid")
				"jedi_and_lightsaber":
					multiplier = int(ps.units.any(func(unit): return unit != source and unit.has_trait("jedi"))) + int(
						trigger_sources().any(func(card): return card.zone == "upgrade" and card.controller == ps.index and card.has_trait("lightsaber")))
				"resources": multiplier = ps.resources.size()
				"base_damage": multiplier = ps.base.damage
				"hand": multiplier = ps.hand.size()
				"target_damage": multiplier = target.damage
				"target_upgrades": multiplier = target.upgrades.size()
				"exhausted_resources": multiplier = ps.resources.size() - ps.ready_resources()
				"captives": multiplier = source.flags.get("captives", []).size()
				"upgrades_on_other_units":
					multiplier = 0
					for unit in ps.units:
						if unit != source:
							multiplier += unit.upgrades.size()
				"discard":
					var filter: Dictionary = ability["scale_filter"]
					multiplier = ps.discard.filter(func(c): return c.has_trait(filter["trait"]) and (filter["kind"] == "card" or c.card_type() == filter["kind"])).size()
				"other_pilots":
					var grant_uid: int = ability.get("grant_source", source.uid)
					multiplier = trigger_sources().filter(func(c):
						return c.controller == source.controller and c.uid != grant_uid and (c.in_play() or c.zone == "upgrade") and c.has_trait("pilot")).size()
			total += amount * floori(float(multiplier) / int(ability.get("scale_divisor", 1)))
	return total


func _combat_bonus_applies(source: CardInst, target: CardInst, ability: Dictionary) -> bool:
	if attack.is_empty():
		return false
	var attacker := card(attack["a"])
	var defender := card(attack["t"])
	if target != (attacker if ability["target"] == "attacker" else defender):
		return false
	if ability.get("ambush", false) and not attack.get("ambush", false):
		return false
	match ability["combat_source"]:
		"attacker":
			if source != attacker:
				return false
		"defender":
			if source != defender:
				return false
		"friendly_attacker":
			if source.controller != attacker.controller or (ability.get("other_combatant", false) and source == attacker):
				return false
		"friendly_defender":
			if defender == null or not defender.in_play() or source.controller != defender.controller:
				return false
			if ability.get("other_combatant", false) and source == defender:
				return false
	var filter: Dictionary = ability.get("defender", {})
	return filter.is_empty() or (defender != null and defender.in_play()
		and Effects.matches(self, defender, filter, {"ctl": source.controller, "src": source.uid, "static_filter": true}))
