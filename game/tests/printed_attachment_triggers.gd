extends RefCounted

const RULES := {
	"ASH_054": ["", ""], "ASH_066": ["non-vehicle", "Luke Skywalker"],
	"ASH_085": ["", ""], "ASH_114": ["non-vehicle", "Sabine Wren"],
	"ASH_134": ["", ""], "ASH_180": ["non-vehicle", ""], "ASH_183": ["non-vehicle", "base"],
	"ASH_210": ["non-vehicle", "accept"], "HMW_038": ["", "creature"], "HMW_127": ["non-vehicle", "Chewbacca"],
	"HMW_191": ["", "creature"], "HMW_252": ["", "villainy"], "HMW_264": ["", "heroism"],
	"JTL_073": ["", "accept"], "JTL_120": ["vehicle", "attack"], "JTL_172": ["vehicle", ""],
	"LAW_126": ["non-vehicle", ""], "LOF_102": ["non-vehicle", "force token"],
	"LOF_201": ["friendly non-vehicle", "Qui-Gon Jinn"], "SEC_039": ["", "accept"], "SEC_069": ["friendly", "accept"],
	"SEC_156": ["non-vehicle", ""], "SEC_227": ["vehicle", "transport"], "SHD_074": ["non-vehicle", ""],
	"SHD_104": ["non-vehicle", ""], "SHD_143": ["", "kill"], "SHD_155": ["", ""],
	"TS26_037": ["", "accept"], "TS26_052": ["non-vehicle", ""],
	"TWI_051": ["", "republic"], "TWI_120": ["", ""], "TWI_248": ["non-vehicle", "Ahsoka Tano"],
	"TWI_256": ["non-vehicle", "accept"],
}
const NAMED_HOSTS := ["Luke Skywalker", "Sabine Wren", "Chewbacca", "Qui-Gon Jinn", "Ahsoka Tano"]


static func run(suite, _verify_keywords: Callable) -> void:
	for id in RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id, true)
			if not RULES[id][1].is_empty():
				_verify(suite, id, false), ids)
	for id in ["HMW_205", "HMW_206"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_fortification(suite, id, false)
			_verify_fortification(suite, id, true), ids)
	for id in ["SHD_174", "SHD_175"]:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify_smuggled(suite, id, false)
			_verify_smuggled(suite, id, true), ids)
	var transfer: Array[String] = ["JTL_260"]
	suite.run_card_case(func(): _verify_transfer(suite), transfer)
	var disclose: Array[String] = ["SEC_052"]
	suite.run_card_case(func():
		_verify_disclosed_defence(suite, false)
		_verify_disclosed_defence(suite, true), disclose)
	var bounty: Array[String] = ["SHD_222"]
	suite.run_card_case(func():
		_verify_search_bounty(suite, false)
		_verify_search_bounty(suite, true), bounty)
	var discount: Array[String] = ["TS26_035"]
	suite.run_card_case(func():
		_verify_shield_discount(suite, false)
		_verify_shield_discount(suite, true), discount)


static func _unit(suite, m: Match, owner: int, arena: String) -> CardInst:
	var actor: CardInst = suite.add_unit(m, owner, "SOR_237" if arena == "space" else "SOR_095")
	actor.data = actor.data.merged({"name": "Test unit", "traits": ["vehicle"] if arena == "space" else [],
		"power": 3, "hp": 12, "cost": 2, "aspects": [], "abilities": []}, true)
	return actor


static func _choose(suite, m: Match, expected: Array, chosen: Array, note: String) -> void:
	var actual: Array = m.pending.get("options", []).duplicate()
	actual.sort()
	expected.sort()
	suite.check(actual == expected and m.submit_choice(chosen), note)


static func _verify(suite, id: String, qualified: bool) -> void:
	var m: Match = suite.funded_match()
	var host_rule: String = RULES[id][0]
	var criterion: String = RULES[id][1]
	var arena := "space" if host_rule == "vehicle" else "ground"
	var alternate := "ground" if arena == "space" else "space"
	var host := _unit(suite, m, 0, arena)
	var ally := _unit(suite, m, 0, arena)
	var other := _unit(suite, m, 0, alternate)
	var foe := _unit(suite, m, 1, arena)
	var distant := _unit(suite, m, 1, alternate)
	if qualified and criterion in NAMED_HOSTS:
		host.data["name"] = criterion
	if qualified and criterion in ["creature", "transport"]:
		host.data["traits"].append(criterion)
	if qualified and criterion in ["heroism", "villainy"]:
		host.data["aspects"] = [criterion]
	if criterion == "force token":
		m.players[0].force_token = qualified
	match id:
		"ASH_114":
			if not qualified:
				host.data["traits"] = ["force"]
		"HMW_191":
			host.damage = 2
		"LAW_126":
			ally.damage = 1
		"LOF_201":
			foe.data["cost"] = 3
			ally.data["cost"] = 3
			distant.data["cost"] = 7
		"SEC_039":
			foe.damage = foe.max_hp() - 3
			ally.damage = ally.max_hp() - 4
		"SEC_156":
			ally.data["traits"].append("rebel")
			other.data["traits"].append("rebel")
			distant.data["traits"].append("rebel")
		"SHD_143":
			foe.data["hp"] = 1 if qualified else 12
		"SHD_155":
			foe.data["hp"] = 2
		"TS26_037":
			host.data["traits"] = ["jedi", "force"]
		"TWI_051":
			if qualified:
				for unit in [host, ally, other]:
					unit.data["traits"].append("republic")
	var base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	base.damage = 6
	enemy_base.damage = 6
	var top: CardInst = m.players[0].deck[0]
	var ready: int = m.players[0].ready_resources()
	var item: CardInst = suite.put_in_hand(m, id)
	var hp := host.max_hp()
	var power := host.power()
	suite.check(m.do_action({"a": "play", "uid": item.uid}), "%s plays from hand" % id)
	var hosts := [host, ally, other, foe, distant].filter(func(unit):
		if host_rule.begins_with("friendly") and unit.controller != 0:
			return false
		if host_rule.contains("non-vehicle"):
			return not unit.has_trait("vehicle")
		if host_rule == "vehicle":
			return unit.has_trait("vehicle")
		return true)
	_choose(suite, m, hosts.map(func(unit): return unit.uid), [host.uid], "%s offers the printed attachment targets" % id)
	var discount := 2 if id == "TWI_051" and qualified else 0
	suite.check(item.attached_to == host and host.max_hp() == hp + item.printed_hp()
		and host.power() == power + item.printed_power() + (2 if id == "HMW_191" and qualified else 0)
		and m.players[0].ready_resources() == ready - item.cost() + discount, "%s applies its printed stats and regular or discounted cost" % id)
	m.active = 0
	var attack := {"a": "attack", "uid": host.uid, "target": enemy_base.uid}
	var attack_power := host.power()
	match id:
		"ASH_054":
			suite.check(m.do_action(attack) and enemy_base.damage == 6 + maxi(0, attack_power - 3) and host.power() == attack_power,
				"Pointless to Resist reduces only base-attack combat power")
			m.exhaust(host, false)
			m.active = 0
			attack["target"] = foe.uid
			suite.check(m.do_action(attack) and foe.damage == attack_power, "Unit combat ignores the penalty")
		"ASH_066":
			suite.check(host.has_kw("sentinel") == qualified and (base.uid not in m.attack_targets(foe)) == qualified,
				"Luke's Jedi Lightsaber screens the base only when Luke holds it")
		"ASH_085":
			suite.check(m.do_action(attack) and enemy_base.damage == 6 + attack_power and host.damage == 4
				and item.zone == "discard" and item not in host.upgrades, "Grav Charge deals four and is defeated once its host finishes attacking")
		"ASH_114":
			suite.check(m.do_action(attack) and base.damage == 4, "Sabine's Lightsaber gives both Sabine and a Force unit Restore 2")
			host.data["traits"] = []
			host.data["name"] = "Test unit"
			suite.check(not host.has_kw("restore"), "An unrelated host does not gain Restore")
		"ASH_134", "JTL_073", "SEC_039", "SEC_156":
			if id == "SEC_156":
				suite.check(host.has_trait("rebel"), "Nemik's Manifesto makes its host a Rebel")
			m.defeat(host)
			m.pump()
			match id:
				"ASH_134":
					_check_token(suite, m, "Mandalorian", 1)
				"JTL_073":
					suite.check(m.pending.get("min") == 0, "Exhausting a unit is optional on host defeat")
					_choose(suite, m, [ally.uid, other.uid, foe.uid, distant.uid], [foe.uid] if qualified else [],
						"Grim Valor can choose a surviving unit on either side")
					suite.check(foe.exhausted == qualified, "Grim Valor exhausts only the selected unit")
				"SEC_039":
					suite.check(m.pending.get("min") == 0, "Creditor's Claim is optional on host defeat")
					_choose(suite, m, [foe.uid], [foe.uid] if qualified else [], "Creditor's Claim checks remaining HP at the three-HP cutoff")
					suite.check(foe.in_play() != qualified and ally.in_play(), "Only the chosen eligible unit is defeated")
				"SEC_156":
					suite.check(enemy_base.damage == 8 and base.damage == 6, "Nemik's Manifesto counts the two other friendly Rebels and excludes the enemy")
		"ASH_180":
			suite.check(m.do_action(attack) and enemy_base.damage == 6 + attack_power and host.power() == attack_power + 1
				and host.upgrades.size() == 2 and host.upgrades[-1].name() == "Advantage",
				"Bokken Saber gives the attacker exactly one Advantage after combat")
		"ASH_183", "SHD_143":
			if id == "SHD_143" or not qualified:
				attack["target"] = foe.uid
			suite.check(m.do_action(attack), "%s triggers after its host attacks" % id)
			if id == "ASH_183":
				suite.check(foe.damage == (2 if qualified else attack_power) and distant.damage == 0 and ally.damage == 0
					and enemy_base.damage == (6 + attack_power if qualified else 6),
					"Whistling Birds damages same-arena enemies only after the host hits the enemy base")
			else:
				suite.check(enemy_base.damage == 6 + 2 * int(qualified) and foe.in_play() != qualified,
					"Ruthlessness deals two to the defender's base only after a unit kill")
		"ASH_210":
			m.active = 1
			suite.check(m.do_action({"a": "attack", "uid": foe.uid, "target": host.uid}) and m.pending.get("min") == 0,
				"DDC Defender gives the host an optional response when attacked")
			_choose(suite, m, [host.uid, ally.uid, foe.uid], [ally.uid] if qualified else [], "The defense effect can only choose units in the host's arena")
			suite.check(ally.damage == int(qualified) and ally.exhausted == qualified, "The selected unit takes one and exhausts only if selected")
		"HMW_038":
			_check_token(suite, m, "Beast", int(qualified))
			if not qualified:
				host.data["traits"] = ["force"]
				m.active = 0
				var copy: CardInst = suite.put_in_hand(m, id)
				suite.check(m.do_action({"a": "play", "uid": copy.uid}) and m.submit_choice([host.uid]), "Bestial Bond can also attach to a Force unit")
				_check_token(suite, m, "Beast", 1)
		"HMW_127":
			suite.check(top.zone == ("resource" if qualified else "deck") and (not qualified or top.exhausted),
				"The Bowcaster resources the top card exhausted only when Chewbacca is the host")
		"HMW_191":
			suite.check(host.has_kw("grit") == qualified, "Hunter's Instinct gives Grit to a Creature host only")
		"HMW_252":
			if qualified:
				suite.check(m.pending.get("min") == 0 and m.submit_choice([foe.uid]), "Villainous Ambition offers optional damage")
			suite.check(foe.damage == 2 * int(qualified), "Villainous Ambition gives exactly two damage only with a Villainy host")
		"HMW_264":
			suite.check(host.shield_count() == int(qualified) and ally.shield_count() == 0, "Heroic Bravery shields only its Heroism host")
		"JTL_120":
			m.active = int(not qualified)
			var attacker := host if qualified else foe
			var defender := foe if qualified else host
			suite.check(m.do_action({"a": "attack", "uid": attacker.uid, "target": defender.uid})
				and foe.zone == ("discard" if qualified else arena) and host.in_play(),
				"Dorsal Turret defeats a unit damaged by the Vehicle only while the host is attacking")
		"JTL_172":
			suite.check(m.do_action(attack) and m.pending.get("min") == 0 and m.pending.get("max") == 2,
				"Twin Laser Turret can choose up to two units while attacking")
			_choose(suite, m, [host.uid, ally.uid, foe.uid], [ally.uid, foe.uid], "The turret targets only the host's arena, on either side")
			suite.check(ally.damage == 1 and foe.damage == 1 and other.damage == 0 and distant.damage == 0,
				"The turret deals one separate point to each chosen unit")
		"LAW_126":
			suite.check(m.do_action({"a": "ability", "uid": host.uid, "idx": 0}) and host.exhausted, "The host exhausts to use the rifle")
			_choose(suite, m, [host.uid, foe.uid], [foe.uid], "The rifle selects an undamaged non-leader ground unit")
			suite.check(foe.printed_hp() == 1, "The rifle reduces the selected unit's printed HP to one")
			m._expire("phase")
			suite.check(foe.printed_hp() == 12, "The rifle's effect expires at phase end")
		"LOF_102":
			if qualified:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1])
					and m.submit_choice([enemy_base.uid]), "Yoda's Lightsaber may spend the Force to heal either base")
			suite.check(not m.players[0].force_token and enemy_base.damage == (3 if qualified else 6) and base.damage == 6,
				"The selected base heals by exactly three after spending the Force")
		"LOF_201":
			if qualified:
				suite.check(m.pending.get("min") == 0 and not m.submit_choice([foe.uid, ally.uid, other.uid])
					and m.submit_choice([foe.uid, ally.uid]), "Qui-Gon can choose multiple units using their combined six-cost limit")
			suite.check(foe.exhausted == qualified and ally.exhausted == qualified and not other.exhausted and not distant.exhausted,
				"The lightsaber exhausts the selected units only with Qui-Gon as host")
		"SEC_069":
			suite.check(m.pending.get("min") == 0, "Nimble Prowess's exhaust is optional")
			_choose(suite, m, [host.uid, ally.uid, foe.uid], [foe.uid] if qualified else [], "Nimble Prowess targets the host's arena")
			suite.check(foe.exhausted == qualified and not distant.exhausted, "Only the chosen same-arena unit exhausts")
		"SEC_227":
			if qualified:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]), "A Transport host offers to create a Spy")
			_check_token(suite, m, "Spy", int(qualified))
		"SHD_074":
			attack["target"] = foe.uid
			suite.check(m.do_action(attack) and foe.exhausted and not distant.exhausted and foe.damage == attack_power,
				"The Grappleshot exhausts the defender during the host's attack")
		"SHD_104", "TS26_052":
			suite.check(m.do_action(attack), "%s triggers during its host's attack" % id)
			if id == "SHD_104":
				_choose(suite, m, [ally.uid, other.uid], [ally.uid], "Inspiring Mentor offers another friendly unit")
			suite.check((ally if id == "SHD_104" else host).upgrades[-1].name() == "Experience",
				"%s gives its printed one Experience on attack" % id)
			m.defeat(host)
			m.pump()
			_choose(suite, m, [ally.uid, other.uid], [other.uid], "The defeated host can grant Experience to a surviving friendly unit")
			suite.check(other.upgrades.size() == 1 and other.upgrades[0].name() == "Experience",
				"%s gives exactly one Experience on defeat" % id)
		"SHD_155":
			ready = m.players[0].ready_resources()
			suite.check(m.do_action({"a": "ability", "uid": host.uid, "idx": 0})
				and m.pending.get("options") == [item.uid] and m.submit_choice([item.uid]) and item.zone == "discard"
				and m.players[0].ready_resources() == ready - 2 and m.submit_choice([foe.uid]),
				"Heroic Resolve costs two and sacrifices itself before the host's attack")
			suite.check(foe.zone == "discard" and enemy_base.damage == 6 + power + 4 - 2
				and host.power() == power and not host.has_kw("overwhelm"),
				"The host gains four power and Overwhelm for that attack only")
		"TS26_037":
			suite.check(m.pending.get("min") == 0 and m.submit_choice([foe.uid] if qualified else [])
				and foe.zone == ("hand" if qualified else arena), "Abandoned the Order optionally returns a non-leader when played")
			m.active = 0
			suite.check(not host.has_trait("jedi") and host.has_trait("force") and host.kw("restore") == 1
				and m.do_action(attack) and base.damage == 5, "The host loses Jedi, retains Force and gains Restore 1")
		"TWI_051":
			suite.check(host.has_kw("restore"), "The attached unit gains Coordinate Restore while three units are controlled")
			m.defeat(other)
			m.pump()
			suite.check(not host.has_kw("restore"), "The attached unit loses Coordinate Restore below three friendly units")
			_unit(suite, m, 0, alternate)
			suite.check(m.do_action(attack) and base.damage == 4, "Three friendly units enable exactly two Restore")
		"TWI_120":
			m.players[0].hand.clear()
			var recruit: CardInst = suite.put_in_hand(m, "SOR_095")
			suite.put_in_hand(m, "SOR_126")
			ready = m.players[0].ready_resources()
			suite.check(m.do_action({"a": "ability", "uid": host.uid, "idx": 0}) and host.exhausted,
				"The unit exhausts to use Strategic Acumen")
			_choose(suite, m, [recruit.uid], [recruit.uid], "Strategic Acumen can only play a unit from hand")
			suite.check(recruit.in_play() and recruit.exhausted and m.players[0].ready_resources() == ready - recruit.cost() + 1,
				"The recruit enters exhausted at a discount of exactly one")
		"TWI_248":
			if qualified:
				suite.check(m.pending.get("min") == 0 and m.submit_choice([ally.uid]) and m.submit_choice([foe.uid]),
					"Ahsoka's Lightsaber allows a chosen unit to attack when Ahsoka holds it")
			suite.check(foe.damage == 3 * int(qualified) and ally.exhausted == qualified and not host.exhausted,
				"The chosen unit attacks only with Ahsoka as the host")
		"TWI_256":
			suite.check(m.pending.get("min") == 0, "The Hold-Out Blaster's damage is optional")
			_choose(suite, m, [host.uid, ally.uid, foe.uid], [foe.uid] if qualified else [], "The Blaster targets only ground units")
			suite.check(foe.damage == int(qualified), "The Blaster deals exactly one damage")
			if qualified:
				var credited := m.events.any(func(event):
					return event.get("t") == "damage" and event.get("uid") == foe.uid and event.get("src") == host.uid)
				suite.check(credited, "The host is credited with the damage")
	suite.check(m.pending.is_empty(), "%s finishes its attachment rules" % id)


static func _check_token(suite, m: Match, name: String, count: int) -> void:
	var tokens: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == name)
	suite.check(tokens.size() == count and tokens.all(func(unit): return unit.exhausted),
		"Creates exactly %d exhausted %s token(s)" % [count, name])


static func _attach(suite, m: Match, id: String, host: CardInst) -> CardInst:
	var upgrade: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": upgrade.uid}) and m.submit_choice([host.uid])
		and upgrade.attached_to == host, "%s attaches to the selected host through ordinary play" % id)
	return upgrade


static func _verify_fortification(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var base: CardInst = m.players[0].base
	var ally := _unit(suite, m, 0, "ground")
	var foe := _unit(suite, m, 1, "ground")
	var second_foe := _unit(suite, m, 1, "space")
	if enabled and id == "HMW_206":
		ally.data["name"] = "Grand Moff Tarkin"
	var hand: Array = m.players[1].hand.duplicate()
	var top: CardInst = m.players[1].deck[0]
	var fortification: CardInst = suite.put_in_hand(m, id)
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "play", "uid": fortification.uid})
		and m.pending.get("options") == [base.uid] and m.submit_choice([base.uid])
		and fortification.attached_to == base and m.players[0].ready_resources() == ready - fortification.cost(),
		"%s pays its printed cost and Fortify restricts it to the friendly base" % id)
	if id == "HMW_205":
		suite.check(base.has_constant("peek_own_deck") and m.pending.get("player") == 0 and m.pending.get("min") == 0,
			"Intelligence Agency grants the base access to the top card and lets the player inspect the opposing hand")
		_choose(suite, m, hand.map(func(card): return card.uid), [hand[0].uid] if enabled else [],
			"The player may discard any shown card from the opponent's hand")
		suite.check(top.zone == ("hand" if enabled else "deck") and hand[0].zone == ("discard" if enabled else "hand")
			and m.players[1].hand.size() == hand.size(), "The opponent draws exactly one replacement only after the discard")
	else:
		if enabled:
			suite.check(m.submit_choice([foe.uid]) and foe.power() == 0, "Grand Moff Tarkin enables the -3/-0 when played")
		suite.check(m.pending.is_empty() and not foe.exhausted and foe.power() == (0 if enabled else 3),
			"The Doctrine is a Law, so the Doctrine's own play does not trigger the Fortification exhaust")
		m._expire("phase")
		suite.check(foe.power() == 3 and second_foe.power() == 3, "The Tarkin Doctrine's power penalty only lasts the phase")
		m.active = 0
		_attach(suite, m, "HMW_081", base)
		suite.check(m.submit_choice([second_foe.uid]) and second_foe.exhausted, "Another Fortification play triggers the base again")
	suite.check(m.pending.is_empty(), "%s completes its Fortify effects" % id)


static func _verify_smuggled(suite, id: String, smuggle: bool) -> void:
	var m: Match = suite.funded_match()
	var upgrade: CardInst = suite.put_in_hand(m, id)
	var host := _unit(suite, m, 0, "ground")
	var ally := _unit(suite, m, 0, "ground")
	var foe := _unit(suite, m, 1, "ground")
	var base: CardInst = m.players[1].base
	var top: CardInst = m.players[0].deck[0]
	if smuggle:
		m.move_to_resources(0, upgrade)
	var ready: int = m.players[0].ready_resources()
	var price := (3 if id == "SHD_174" else 4) if smuggle else upgrade.cost()
	suite.check(m.do_action({"a": "smuggle" if smuggle else "play", "uid": upgrade.uid})
		and m.submit_choice([host.uid]) and upgrade.attached_to == host
		and m.players[0].ready_resources() == ready - price
		and top.zone == ("resource" if smuggle else "deck") and (not smuggle or top.exhausted),
		"%s uses its printed cost and replaces the resource with the top card only when smuggled" % id)
	if id == "SHD_174":
		if smuggle:
			suite.check(m.submit_choice([foe.uid]), "The blaster lets its host attack an enemy when smuggled")
		suite.check(foe.damage == (host.power() if smuggle else 0) and host.exhausted == smuggle,
			"Only the Smuggle play causes an immediate host attack")
	else:
		m.active = 0
		suite.check(m.do_action({"a": "attack", "uid": host.uid, "target": base.uid}), "Armed to the Teeth grants its host an attack ability")
		_choose(suite, m, [ally.uid], [ally.uid], "The granted ability chooses another friendly unit")
		suite.check(ally.power() == 5 and foe.power() == 3, "The target has exactly two additional power")
		m._expire("phase")
		suite.check(ally.power() == 3, "The upgrade's bonus expires at phase end")
	suite.check(m.pending.is_empty(), "%s completes its play and attack rules" % id)


static func _verify_transfer(suite) -> void:
	var m: Match = suite.funded_match()
	var first_host := _unit(suite, m, 0, "ground")
	var enemy := _unit(suite, m, 1, "ground")
	var recipient := _unit(suite, m, 1, "space")
	var plans := _attach(suite, m, "JTL_260", first_host)
	var own: CardInst = suite.put_in_hand(m, "SOR_095")
	var hostile := m._new_inst("SOR_095", 1)
	hostile.zone = "hand"
	m.players[1].hand.append(hostile)
	suite.check(m.play_cost(0, own) == 0 and m.play_cost(1, hostile) == hostile.cost(), "Death Star Plans discounts only its host's first unit")
	m.active = 1
	suite.check(m.do_action({"a": "attack", "uid": enemy.uid, "target": first_host.uid}) and m.pending.get("player") == 1,
		"The attacker controls the choice for stealing Death Star Plans")
	_choose(suite, m, [enemy.uid, recipient.uid], [recipient.uid], "The attacker can attach the stolen upgrade to any of their units")
	suite.check(plans.attached_to == recipient and plans.controller == 1 and first_host.upgrades.is_empty()
		and m.play_cost(0, own) == own.cost() and m.play_cost(1, hostile) == 0, "The two-resource discount follows the stolen upgrade")
	m.active = 1
	suite.check(m.do_action({"a": "play", "uid": hostile.uid}) and hostile.in_play(), "The new controller can use the stolen discount")
	var reserve := m._new_inst("SOR_095", 1)
	suite.check(m.play_cost(1, reserve) == reserve.cost(), "The discount cannot apply to the second unit in the round")
	m.players[1].played_for_cost.clear()
	suite.check(m.play_cost(1, reserve) == 0, "The first-unit discount becomes available again in the next round")


static func _verify_disclosed_defence(suite, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var host := _unit(suite, m, 0, "ground")
	var attacker := _unit(suite, m, 1, "ground")
	m.players[0].hand.clear()
	for i in 2:
		var proof: CardInst = suite.put_in_hand(m, "SOR_095")
		proof.data = proof.data.merged({"aspects": ["vigilance", "heroism"]}, true)
	_attach(suite, m, "SEC_052", host)
	m.active = 1
	suite.check(m.do_action({"a": "attack", "uid": attacker.uid, "target": host.uid})
		and m.pending.get("kind") == "disclose" and m.pending.get("player") == 0 and m.pending.get("min") == 0,
		"Diplomatic Immunity asks the defender for an optional disclosure")
	var options: Array = m.pending.get("options", [])
	suite.check(options.size() == 2 and not m.submit_choice([options[0]])
		and m.submit_choice(options if accept else []), "The disclosure needs two Vigilance and two Heroism icons")
	if accept:
		suite.check(m.pending.get("player") == 1 and m.submit_choice([]), "The attacker can review the revealed proof")
	suite.check(host.damage == (1 if accept else 3) and attacker.power() == 3 and m.pending.is_empty(),
		"Only a valid disclosure reduces the attacker's combat power by two and only for that attack")


static func _verify_search_bounty(suite, unique_host: bool) -> void:
	var m: Match = suite.funded_match()
	var host := _unit(suite, m, 1, "ground")
	host.data["unique"] = unique_host
	_attach(suite, m, "SHD_222", host)
	var picked: Array[CardInst] = [m._new_inst("SOR_126", 0), m._new_inst("SOR_069", 0)]
	var excluded := m._new_inst("SOR_126", 0)
	var top_ten: Array = [picked[0]]
	for i in 8:
		top_ten.append(m._new_inst("SOR_095", 0))
	top_ten.append(picked[1])
	m.players[0].deck.assign(top_ten + [excluded])
	for card in m.players[0].deck:
		card.zone = "deck"
	var initial_hand: int = m.players[0].hand.size()
	var discarded: CardInst = m.players[0].hand[0]
	m.defeat(host)
	m.pump()
	suite.check(m.pending.get("player") == 0 and m.submit_choice([0]), "Only the opposing player may collect the bounty")
	_choose(suite, m, [picked[0].uid, picked[1].uid], [picked[0].uid, picked[1].uid],
		"Enticing Reward provides two non-unit cards from the first ten only")
	if m.pending.get("effect", {}).get("op") == "_acknowledge_disclosure":
		suite.check(m.submit_choice([]), "The other player can see the selected cards")
	if not unique_host:
		suite.check(m.pending.get("player") == 0 and m.submit_choice([discarded.uid]) and discarded.zone == "discard",
			"A non-unique bounty target makes the collector discard one card")
	suite.check(picked.all(func(card): return card.zone == "hand") and m.players[0].deck[0] == excluded
		and m.players[0].hand.size() == initial_hand + 2 - int(not unique_host) and m.pending.is_empty(),
		"The bounty draws both cards and requires a discard only for a non-unique target")


static func _verify_shield_discount(suite, accept: bool) -> void:
	var m: Match = suite.funded_match()
	var host := _unit(suite, m, 0, "ground")
	var foe := _unit(suite, m, 1, "ground")
	var recruit: CardInst = suite.put_in_hand(m, "SOR_095")
	var event: CardInst = suite.put_in_hand(m, "SOR_126")
	var alternate: CardInst = suite.put_in_hand(m, "SOR_126")
	_attach(suite, m, "TS26_035", host)
	for timing in ["attack", "defeat"]:
		if timing == "attack":
			m.active = 0
			suite.check(m.do_action({"a": "attack", "uid": host.uid, "target": m.players[1].base.uid}),
				"The attached unit starts an ordinary attack")
		else:
			m.defeat(host)
			m.pump()
		suite.check(m.pending.get("min") == 0, "The printed Shield is optional")
		_choose(suite, m, [foe.uid], [foe.uid] if accept else [], "Ahsoka's Lightsabers can shield only an enemy")
		suite.check(foe.shield_count() == (1 if accept else 0) and m.play_cost(0, recruit) == recruit.cost()
			and m.play_cost(0, event) == event.cost() - 2 * int(accept), "The Shield buys a two-resource discount for the next event only")
		if accept:
			m.defeat(foe.upgrades[0])
			m.pump()
		if timing == "attack":
			m.active = 0
			suite.check(m.do_action({"a": "play", "uid": event.uid}) and m.play_cost(0, alternate) == alternate.cost(),
				"Playing one event consumes the one-use discount")
			event = alternate
