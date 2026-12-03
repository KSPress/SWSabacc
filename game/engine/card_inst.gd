class_name CardInst
extends RefCounted
## One physical card (or token) in a match. All runtime state lives here;
## the printed card stays in `data` (shared, never mutated).

var uid := 0
var id := ""
var _printed_data: Dictionary = {}
var _copied_form: Dictionary = {}
var _copied_entry := -1
var _entering_copied_form := false
var data: Dictionary:
	get:
		if _entering_copied_form or (in_play() and entry_serial == _copied_entry):
			return _copied_form
		return _printed_data
	set(value):
		_printed_data = value
var owner := 0
var controller := 0
var zone := "deck"          # deck hand discard resource ground space base leader upgrade removed
var exhausted := false
var damage := 0
var command_aspect := ""
var command_hp := 0         # Command health before in-battle modifiers.
var command_power_bonus := 0
var command_shields := 0
var upgrades: Array = []    # CardInst attached to this unit
# The unit owns its upgrades. A strong reference back to the unit forms a
# RefCounted cycle and leaks the whole attachment group after every match.
var _attached_to: WeakRef
var attached_to: CardInst:
	get:
		return _attached_to.get_ref() if _attached_to != null else null
	set(value):
		_attached_to = weakref(value) if value != null else null
var deployed := false       # leader is on its unit side
var leader_face := 0
var epic_used := false
var entered_phase := -1     # phase serial when it entered play (Hidden)
var entry_serial := 0
var mods: Array = []        # lasting effects: {p, h, kw, v, lose_kw, dur, serial}
var flags: Dictionary = {}  # campaign/scenario flags: protected, cannot_attack, ...
var ability_uses: Dictionary = {}
var is_token := false
var battle: WeakRef
var _calculating_auras := {}
var _querying_traits := false


func _init(p_uid := 0, p_id := "", p_data := {}, p_owner := 0) -> void:
	uid = p_uid
	id = p_id
	data = p_data
	owner = p_owner
	controller = p_owner
	var t: String = data.get("type", "")
	is_token = t.begins_with("token")


func card_type() -> String:
	if zone == "upgrade":
		return "upgrade"
	if deployed:
		return "unit"
	var t: String = data.get("type", "")
	if t == "token_unit":
		return "unit"
	if t == "token_upgrade":
		return "upgrade"
	return t


func is_pilot_upgrade() -> bool:
	return zone == "upgrade" and data.has("pilot")


func upgrade_abilities() -> Array:
	var match_state: Match = battle.get_ref() if battle else null
	if match_state and match_state.card_name_blanked(self):
		return []
	return data["pilot"]["abilities"] if is_pilot_upgrade() else data.get("abilities", [])


func name() -> String:
	if data.has("leader_faces"):
		return data["leader_faces"][leader_face]["name"]
	return data.get("name", id)


func title() -> String:
	var sub: String = data.get("subtitle", "")
	return name() + (", " + sub if sub != "" else "")


func is_leader() -> bool:
	return data.get("type", "") == "leader"


func is_commander() -> bool:
	return command_hp > 0 and (is_leader() or flags.get("scenario_commander", false))


func is_base() -> bool:
	return zone == "base" or is_commander()


func is_leader_unit() -> bool:
	if not in_play():
		return false
	return is_leader() or upgrades.any(func(up):
		return (up.is_leader() and up.data.get("pilot", {}).get("makes_leader", false)) or up.upgrade_abilities().any(
			func(ability): return ability.get("makes_leader", false)))


func in_play() -> bool:
	return zone == "ground" or zone == "space"


func prepare_copy(source: CardInst) -> void:
	_copied_form = source.data.duplicate(true)
	_copied_form["type"] = "unit"
	_copied_form["unique"] = false
	var copied_traits: Array = _copied_form.get("traits", [])
	if not "clone" in copied_traits:
		copied_traits.append("clone")
	_copied_form["traits"] = copied_traits
	_copied_entry = entry_serial + 1
	_entering_copied_form = true


func finish_copy_entry() -> void:
	_entering_copied_form = false


func arena() -> String:
	if in_play():
		return zone
	if zone == "upgrade" and attached_to:
		return attached_to.arena()
	return printed_arena()


func printed_arena() -> String:
	if deployed or is_leader():
		return data.get("leader_unit", {}).get("arena", "ground")
	var a = data.get("arena")
	return a if a != null else "ground"


func unique() -> bool:
	return data.get("unique", false)


func traits() -> Array:
	var printed: Array = data.get("traits", [])
	if data.has("leader_faces"):
		printed = data["leader_faces"][leader_face]["traits"]
	if _querying_traits:
		return printed
	_querying_traits = true
	var match_game: Match = battle.get_ref() if battle else null
	var removed: Array = []
	if match_game:
		var suppressed: Dictionary = match_game.removed_enemy_traits[controller]
		for trait_name in suppressed:
			if suppressed[trait_name] == match_game.phase_serial:
				removed.append(trait_name)
	for modifier in mods:
		if modifier.has("lose_trait") and modifier_active(modifier):
			removed.append(modifier["lose_trait"])
	var leader_trait: bool = is_leader() and match_game != null and match_game.players[controller].units.any(
		func(unit): return unit != self and unit.has_constant("mandalorian_leaders"))
	var result := printed.duplicate()
	if leader_trait and not "mandalorian" in result:
		result.append("mandalorian")
	if match_game and data.get("abilities", []).any(func(ability): return ability.get("flag") == "borrow_leader_traits") and has_constant("borrow_leader_traits"):
		for leader in match_game.players[controller if in_play() else owner].leaders():
			if leader == self:
				continue
			for trait_name in leader.traits():
				if trait_name != "force" and trait_name not in result:
					result.append(trait_name)
	for upgrade in upgrades:
		for ability in upgrade.upgrade_abilities():
			if ability.get("trigger") not in ["attached_traits", "attached_blank"] or upgrades.size() < int(ability.get("host_requires", {}).get("upgrades_min", 0)):
				continue
			if ability.has("add_trait") and not ability["add_trait"] in result:
				result.append(ability["add_trait"])
			if ability.has("remove_trait"):
				removed.append(ability["remove_trait"])
	if match_game and "creature" in result and "underworld" not in result and card_type() == "unit":
		var participant := controller if in_play() else owner
		if match_game.players[participant].units.any(func(unit): return unit.has_constant("underworld_creatures")):
			result.append("underworld")
	_querying_traits = false
	return result.filter(func(name_of_trait): return not name_of_trait in removed) if not removed.is_empty() else result


func has_trait(t: String) -> bool:
	return t.to_lower() in traits()


func meets_host_requirement(requirement: Dictionary) -> bool:
	if requirement.has("any"):
		return requirement["any"].any(meets_host_requirement)
	if requirement.has("name") and name().to_lower() != requirement["name"]:
		return false
	if requirement.has("trait") and not has_trait(requirement["trait"]):
		return false
	if requirement.has("aspect") and not requirement["aspect"] in aspects():
		return false
	if requirement.get("exclude_aspects", []).any(func(aspect): return aspect in aspects()):
		return false
	return (not requirement.get("exhausted", false) or exhausted) and upgrades.size() >= int(requirement.get("upgrades_min", 0))


func _meets_attachment_conditions(ability: Dictionary) -> bool:
	if ability.has("host_trait") and not has_trait(ability["host_trait"]):
		return false
	if ability.has("host_name") and name().to_lower() != ability["host_name"]:
		return false
	return not ability.has("host_requires") or meets_host_requirement(ability["host_requires"])


func has_constant(flag: String) -> bool:
	return abilities_with("constant").any(func(rule): return rule.get("flag") == flag or flag in rule.get("flags", []))


func can_ready() -> bool:
	return not flags.get("cannot_ready", false) and not has_constant("cannot_ready") \
		and not mods.any(func(modifier): return modifier.get("cannot_ready", false) and modifier_active(modifier))


func aspects() -> Array:
	if data.has("leader_faces"):
		return data["leader_faces"][leader_face]["aspects"]
	return data["pilot"]["aspects"] if is_pilot_upgrade() else data.get("aspects", [])


func printed_power() -> int:
	if _printed_stats_are_seven():
		return 7
	for upgrade in upgrades:
		for ability in upgrade.upgrade_abilities():
			if ability.get("trigger") == "printed_stats" and ability.has("power"):
				return int(ability["power"])
	if is_pilot_upgrade():
		return int(data["pilot"]["power"])
	if zone == "upgrade" and data.has("upgrade_form"):
		return int(data["upgrade_form"]["power"])
	if deployed:
		return int(data.get("leader_unit", {}).get("power", 2 if is_commander() else 0))
	return int(data.get("power", 0))


func printed_hp() -> int:
	if _printed_stats_are_seven():
		return 7
	for modifier in mods:
		if modifier.has("printed_hp") and modifier_active(modifier):
			return int(modifier["printed_hp"])
	for upgrade in upgrades:
		for ability in upgrade.upgrade_abilities():
			if ability.get("trigger") == "printed_stats" and ability.has("hp"):
				return int(ability["hp"])
	if is_pilot_upgrade():
		return int(data["pilot"]["hp"])
	if zone == "upgrade" and data.has("upgrade_form"):
		return int(data["upgrade_form"]["hp"])
	if deployed:
		return int(data.get("leader_unit", {}).get("hp", 0))
	return int(data.get("hp", 0))


func _printed_stats_are_seven() -> bool:
	if not in_play() or not battle:
		return false
	var match_game: Match = battle.get_ref()
	if not match_game:
		return false
	var friendly: Array = match_game.players[controller].units
	return friendly.size() >= 7 and friendly.any(func(unit): return unit.has_constant("printed_seven"))


## Own abilities plus those granted by attached upgrades.
func abilities() -> Array:
	var out: Array = []
	if abilities_blanked():
		return out
	var src: Array = data.get("leader_unit", {}).get("abilities", []) if deployed or leader_face == 1 else data.get("abilities", [])
	if is_pilot_upgrade():
		src = upgrade_abilities()
	if leader_abilities_suppressed():
		return src.filter(func(ability): return ability.get("epic", false))
	var attackers_override := replacement_attack_abilities()
	if not attackers_override.is_empty():
		return attackers_override
	for a in src:
		if not a.get("granted", false):
			out.append(a)
	if is_commander() and deployed and not data.get("leader_unit", {}).get("replace_command_action", false):
		for a in data.get("abilities", []):
			if a.get("trigger") == "action" and not a.get("granted", false) and not a in out:
				out.append(a)
	for modifier in mods:
		out.append_array(modifier.get("abilities", []))
	for u in upgrades:
		for a in u.upgrade_abilities():
			if a.get("granted", false):
				if not _meets_attachment_conditions(a):
					continue
				var granted: Dictionary = a.duplicate()
				granted["grant_source"] = u.uid
				out.append(granted)
	return out


func abilities_with(trigger: String) -> Array:
	var out: Array = []
	for a in abilities():
		if a.get("trigger", "") == trigger and (not a.get("requires_exhausted", false) or exhausted):
			if a.has("requires_arena") and zone != a["requires_arena"]:
				continue
			if a.get("requires_initiative", false):
				var match_game: Match = battle.get_ref() if battle else null
				if not match_game or match_game.initiative != controller:
					continue
			out.append(a)
	if trigger == "when_defeated" and in_play() and not abilities_blanked():
		var match_state: Match = battle.get_ref() if battle else null
		if match_state:
			out.append_array(match_state.granted_defeat_abilities(self))
	if trigger == "action" and in_play() and not abilities_blanked():
		var match_state: Match = battle.get_ref() if battle else null
		if match_state:
			out.append_array(match_state.granted_unit_actions())
	return out


func _printed_keywords() -> Array:
	if is_pilot_upgrade():
		return []
	if deployed:
		return data.get("leader_unit", {}).get("keywords", [])
	return data.get("keywords", [])


## Sum of keyword values (Raid 2 + Raid 1 = 3). Returns 0 when absent, 1 for valueless keywords.
func kw(k: String) -> int:
	if leader_abilities_suppressed() or not replacement_attack_abilities().is_empty():
		return 0
	if k == "overwhelm" and battle:
		var game: Match = battle.get_ref()
		if game and game.attack.get("a") == uid:
			var defender := game.card(game.attack.get("power_defender", game.attack.get("t", 0)))
			if defender and defender.has_constant("remove_attacker_overwhelm"):
				return 0
	var raid := k == "raid"
	if abilities_blanked(k):
		return 0
	if k in ["raid", "restore"] and mods.any(func(modifier): return modifier.get("swap_raid_restore", false)):
		k = "restore" if k == "raid" else "raid"
	var match_game: Match = battle.get_ref() if battle else null
	if match_game and in_play() and match_game.keyword_suppressed(self, k):
		return 0
	for m in mods:
		if m.get("lose_kw", "") == k or m.get("suppress_keywords", false):
			return 0
	var total := 0
	var found := false
	var aura := _continuous("kw", k)
	if aura > 0:
		found = true
		total += aura
	for e in _printed_keywords():
		if e.get("k", "") == k:
			found = true
			total += int(e.get("v", 1))
	for u in upgrades:
		for a in u.upgrade_abilities():
			if a.get("trigger", "") != "attached_kw" or a.get("kw", "") != k:
				continue
			if not _meets_attachment_conditions(a):
				continue
			found = true
			total += maxi(1, int(a.get("v", 1)))
	for m in mods:
		if m.get("kw", "") == k and modifier_active(m):
			found = true
			total += int(m.get("v", 1))
	if found and total <= 0:
		total = 1
	if raid and total > 0:
		total *= 1 << _continuous("raid_doubles")
	return total


func abilities_blanked(keyword := "") -> bool:
	var match_state: Match = battle.get_ref() if battle else null
	if match_state and match_state.card_name_blanked(self):
		return true
	if match_state and is_token and name() == "Advantage" and attached_to:
		if match_state.players[attached_to.controller].units.any(func(unit): return unit.has_constant("suppress_friendly_advantage")):
			return true
	if mods.any(func(modifier): return modifier.get("blank_abilities", false)):
		return true
	for upgrade in upgrades:
		for ability in upgrade.upgrade_abilities():
			if ability.get("trigger") == "attached_blank" and (keyword.is_empty() or keyword != ability.get("except_keyword", "")):
				return true
	return false


func leader_abilities_suppressed() -> bool:
	if not is_leader() or not battle:
		return false
	var game: Match = battle.get_ref()
	return game != null and game.all_units().any(func(unit):
		return not unit.is_leader() and unit.has_constant("suppress_leader_abilities"))


func replacement_attack_abilities() -> Array:
	var result: Array = []
	if not battle or upgrades.is_empty():
		return result
	var game: Match = battle.get_ref()
	if game == null or game.attack.get("a") != uid:
		return result
	for upgrade in upgrades:
		for rule in upgrade.upgrade_abilities():
			if rule.get("replaces_attacker_abilities", false):
				result.append(rule.merged({"grant_source": upgrade.uid}))
	return result


func grant_modifier(modifier: Dictionary) -> void:
	if not leader_abilities_suppressed():
		mods.append(modifier)


func has_kw(k: String) -> bool:
	if k == "smuggle" and zone == "resource" and battle:
		var game: Match = battle.get_ref()
		if game and game.grants_smuggle(controller):
			return true
	return kw(k) > 0


func keyword_list() -> Array:
	var out: Array = []
	for k in ["sentinel", "shielded", "grit", "saboteur", "ambush", "overwhelm", "raid", "restore",
			"hidden", "smuggle", "exploit", "coordinate", "piloting", "bounty", "support", "plot", "fortify"]:
		var v := kw(k)
		if v > 0:
			out.append({"k": k, "v": v})
	return out


func shares_keyword(other: CardInst) -> bool:
	return other.keyword_list().any(func(entry): return has_kw(entry["k"]))


func shield_count() -> int:
	var n := command_shields
	for u in upgrades:
		if u.data.get("name", "") == "Shield":
			n += 1
	return n


func power(attacking := false) -> int:
	var p := (1 if is_commander() and is_leader() and not deployed else printed_power()) + command_power_bonus
	if abilities_with("constant").any(func(a): return a.get("flag") == "power_per_pilot"):
		p += upgrades.filter(func(up): return up.is_pilot_upgrade()).size()
	p += _continuous("p")
	for u in upgrades:
		if u.data.get("name", "") != "Shield":
			p += u.printed_power()
	for m in mods:
		if modifier_active(m):
			p += int(m.get("p", 0))
	if has_kw("grit"):
		p += damage
	if attacking:
		p += kw("raid")
		var game: Match = battle.get_ref() if battle else null
		if game and game.attack.get("a") == uid:
			var defender := game.card(game.attack.get("power_defender", game.attack.get("t", 0)))
			if defender:
				p += _attack_power_modifier(defender, game.attack.get("base_attack", defender.zone == "base"))
	return maxi(p, 0)


func _attack_power_modifier(defender: CardInst, base_attack: bool) -> int:
	var total := 0
	for rule in defender.abilities_with("constant"):
		if rule.get("flag") == "enemy_attack_power":
			total += int(rule["p"])
	for rule in abilities_with("constant"):
		match rule.get("flag"):
			"attack_base_bonus":
				if base_attack:
					total += int(rule["p"])
			"attack_force_bonus":
				if defender.has_trait("force"):
					total += int(rule["p"])
	return total


func max_hp() -> int:
	var h := command_hp if command_hp > 0 else printed_hp()
	h += _continuous("h")
	for u in upgrades:
		if u.data.get("name", "") != "Shield":
			h += u.printed_hp()
	for m in mods:
		if modifier_active(m):
			h += int(m.get("h", 0))
	return h


func modifier_active(modifier: Dictionary) -> bool:
	if not modifier.has("while_source"):
		return true
	var m: Match = battle.get_ref() if battle else null
	var source := m.card(modifier["while_source"]) if m else null
	return source != null and source.in_play() and source.entry_serial == modifier["source_entry"]


func _continuous(field: String, keyword := "") -> int:
	var key := keyword if field == "kw" else field
	if battle == null or _calculating_auras.has(key):
		return 0
	var m: Match = battle.get_ref()
	if m == null or not in_play():
		return 0
	_calculating_auras[key] = true
	var result := m.continuous_bonus(self, field, keyword)
	_calculating_auras.erase(key)
	return result


## In-battle HP bonuses absorb new damage. Existing run wounds can only
## be repaired on the campaign map.
func carryover_damage(persistent_max: int, starting_damage: int, keep_starting_wounds := false) -> int:
	var temporary_hp := maxi(0, max_hp() - persistent_max)
	var absorbed := mini(temporary_hp, maxi(0, damage - starting_damage))
	var minimum := starting_damage if keep_starting_wounds else 0
	return clampi(maxi(minimum, damage - absorbed), 0, maxi(0, persistent_max - 1))


func remaining_hp() -> int:
	return max_hp() - damage


func cost() -> int:
	if is_pilot_upgrade():
		return int(data["pilot"].get("cost", 0))
	return int(data.get("cost", 0))


func describe() -> String:
	return "%s [%d/%d]" % [title(), power(), remaining_hp()]
