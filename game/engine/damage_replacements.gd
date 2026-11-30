extends RefCounted


static func options(match_state: Match, packet: Dictionary) -> Array:
	var target := match_state.card(packet["target"])
	var source := match_state.card(packet["source"])
	var amount: int = packet["amount"]
	var combat: bool = packet.get("combat", false)
	var unpreventable: bool = packet.get("unpreventable", false) or match_state.damage_is_unpreventable(source)
	var available: Array = []
	for owner in match_state.all_units():
		for rule in owner.abilities_with("damage_replacement"):
			var mode: String = rule["mode"]
			var applicable := false
			match rule.get("scope", "self"):
				"self":
					applicable = owner == target
				"other_friendly":
					applicable = owner.controller == target.controller and owner != target and target.in_play()
				"friendly_creature_to_friendly":
					applicable = source != null and source.controller == owner.controller and target.controller == owner.controller \
						and source.has_trait("creature") and target.in_play()
				"friendly_ability":
					applicable = source != null and source.controller == owner.controller and not combat
			if not applicable or (unpreventable and mode not in ["increase", "multiply", "redirect"]):
				continue
			if rule.get("enemy_ability", false) and (combat or source == null or source.controller == target.controller):
				continue
			if rule.get("other_source", false) and (source == null or source == target):
				continue
			if rule.has("host_name") and owner.name().to_lower() != rule["host_name"]:
				continue
			if rule.get("once_per_phase", false) and owner.flags.get("damage_replacement_phase") == match_state.phase_serial:
				continue
			var proposal: Dictionary = rule.merged({"card": owner, "key": "%d/%s/%d" % [owner.uid, rule["text"], rule.get("grant_source", 0)]})
			if mode == "spend_shield":
				var shields: Array = owner.upgrades.filter(func(upgrade): return upgrade.is_token and upgrade.name() == "Shield")
				if shields.is_empty():
					continue
				proposal["shield"] = shields[0]
			if mode == "sacrifice":
				var traits: Array = owner.traits()
				proposal["eligible"] = match_state.players[owner.controller].units.filter(func(unit):
					return unit != owner and not unit.is_base() and unit.traits().any(func(trait_name): return trait_name in traits))
				if proposal["eligible"].is_empty():
					continue
			available.append(proposal)
	for modifier in target.mods:
		if modifier.has("redirect_damage_to"):
			available.append({"card": target, "mode": "redirect", "destination": modifier["redirect_damage_to"],
				"entry": modifier["redirect_entry"], "key": "%d/redirect" % target.uid, "text": "Redirect damage"})
		if unpreventable:
			continue
		if modifier.has("incoming_damage_reduction"):
			available.append({"card": target, "mode": "reduce", "n": modifier["incoming_damage_reduction"],
				"key": "%d/modifier/%d" % [target.uid, target.mods.find(modifier)], "modifier": modifier,
				"once": modifier.get("once", false), "text": modifier.get("text", "Prevent damage")})
		if modifier.get("prevent_all_damage", false) or (combat and modifier.get("prevent_combat_damage", false)):
			available.append({"card": target, "mode": "prevent", "key": "%d/prevent_all" % target.uid, "text": "Prevent damage"})
	if not unpreventable:
		if not combat and source and source.controller != target.controller and target.has_constant("enemy_damage_immune"):
			available.append({"card": target, "mode": "prevent", "key": "%d/immune" % target.uid, "text": "Prevent enemy ability damage"})
		if target.command_shields > 0:
			available.append({"card": target, "mode": "command_shield", "key": "%d/command_shield" % target.uid, "text": "Use a Shield"})
		for upgrade in target.upgrades:
			if upgrade.is_token and upgrade.name() == "Shield" or upgrade.has_constant("shield_token"):
				available.append({"card": target, "mode": "use_shield", "shield": upgrade, "key": str(upgrade.uid), "text": "Use a Shield"})
			if target.is_base() and amount >= 5 and upgrade.has_constant("base_damage_shield"):
				available.append({"card": target, "mode": "base_shield", "shield": upgrade, "key": str(upgrade.uid), "text": upgrade.name()})
		if target.is_base() and amount >= 5 and match_state.players[target.controller].units.any(func(unit):
			return unit.has_constant("limit_base_damage")):
			available.append({"card": target, "mode": "limit", "n": 4, "key": "%d/limit" % target.uid, "text": "Limit base damage to four"})
	return available.filter(func(rule): return rule["key"] not in packet.get("used", []))


static func apply(match_state: Match, packet: Dictionary, choice: Dictionary, sacrifice: CardInst = null) -> void:
	var amount: int = packet["amount"]
	var card: CardInst = choice["card"]
	if choice.get("once_per_phase", false):
		card.flags["damage_replacement_phase"] = match_state.phase_serial
	if choice.get("once", false):
		card.mods.erase(choice["modifier"])
	match choice["mode"]:
		"limit":
			packet["amount"] = mini(amount, int(choice["n"]))
		"increase":
			packet["amount"] = amount + int(choice["n"])
		"multiply":
			packet["amount"] = amount * int(choice["n"])
		"reduce":
			var reduction: int = choice["n"]
			packet["amount"] = maxi(0, amount - reduction) if reduction >= 0 else 0
		"prevent":
			packet["amount"] = 0
		"spend_shield", "use_shield":
			match_state.defeat(choice["shield"])
			packet["amount"] = 0
		"command_shield":
			card.command_shields -= 1
			match_state.events.append({"t": "shield_break", "uid": card.uid, "remaining": card.shield_count()})
			packet["amount"] = 0
		"base_shield":
			var upgrade: CardInst = choice["shield"]
			match_state.defeat(upgrade)
			match_state.draw(upgrade.controller, 1)
			match_state.events.append({"t": "shield_break", "uid": card.uid, "remaining": 0})
			packet["amount"] = 0
		"sacrifice":
			if sacrifice:
				match_state.defeat(sacrifice)
				packet["amount"] = 0
		"redirect":
			var recipient := match_state.card(choice["destination"])
			if recipient and recipient.in_play() and recipient.entry_serial == choice["entry"]:
				packet["target"] = recipient.uid
			else:
				packet["amount"] = 0
