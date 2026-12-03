extends RefCounted

const KILL_RULES := ["LAW_034", "LOF_063", "SOR_146", "SEC_209", "LOF_086", "LAW_056", "SHD_059", "LAW_252"]
const OTHER_RULES := ["LAW_046", "LAW_033", "SEC_174", "HMW_104", "LOF_038", "HMW_067", "ASH_101"]
const KEYWORDS := {
	"LAW_034": {"overwhelm": 1}, "LOF_086": {"overwhelm": 1}, "LAW_046": {"saboteur": 1},
	"SEC_174": {"saboteur": 1}, "LOF_038": {"grit": 1}, "SEC_209": {"ambush": 1},
	"LAW_252": {"ambush": 1},
}


static func run(suite, verify_keywords: Callable) -> void:
	for id in KILL_RULES + OTHER_RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			for enabled in [false, true]:
				if id in KILL_RULES:
					_verify_kill(suite, id, enabled)
				else:
					_verify_attack(suite, id, enabled)
			if KEYWORDS.has(id):
				verify_keywords.call(suite, id, KEYWORDS[id]), ids)


static func _unit(suite, m: Match, owner: int, arena: String, hp: int, power := 0) -> CardInst:
	var unit: CardInst = suite.add_unit(m, owner, "SOR_237" if arena == "space" else "SOR_095")
	unit.data = unit.data.merged({"hp": hp, "power": power, "traits": [], "aspects": [], "abilities": []}, true)
	return unit


static func _verify_kill(suite, id: String, kill: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.add_unit(m, 0, id)
	var attacker := _unit(suite, m, 0, "ground", 10, 2) if id == "LAW_056" else source
	var foe := _unit(suite, m, 1, source.arena(), attacker.power() if kill else 18)
	var rival := _unit(suite, m, 1, "ground", 10)
	var ship := _unit(suite, m, 1, "space", 10)
	var friend := _unit(suite, m, 0, "ground", 9)
	var base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	friend.damage = 5
	if id == "LOF_063":
		suite.check(m.attack_targets(source).is_empty(), "Oggdo Bogdo cannot attack while undamaged")
		source.damage = 3
	if id == "LAW_034":
		source.damage = 3
	if id == "LOF_086":
		foe.data["cost"] = 4
	suite.check(m.do_action({"a": "attack", "uid": attacker.uid, "target": foe.uid})
		and foe.in_play() != kill, "%s starts combat and defeats the defender only in the lethal scenario" % id)
	match id:
		"LAW_034":
			suite.check(source.upgrades.size() == int(kill) and (not kill or source.upgrades[0].name() == "Experience")
				and source.damage == (0 if kill else 3), "Chewbacca gains one Experience and heals three only after defeating the defender")
		"LOF_063":
			suite.check(source.damage == (1 if kill else 3), "Oggdo Bogdo heals two only after a kill")
		"SOR_146":
			if kill:
				suite.check(m.pending.get("min") == 0 and ship.uid not in m.pending.get("options", [])
					and m.submit_choice([rival.uid]), "Zeb can choose a ground unit after killing the defender")
			suite.check(rival.damage == 4 * int(kill), "Zeb deals exactly four damage only after a kill")
		"SEC_209":
			if kill:
				suite.check(m.pending.get("min") == 0 and m.submit_choice([ship.uid]),
					"The Mandalorian can optionally capture an opposing non-leader from either arena")
			suite.check(ship.zone == ("captured" if kill else "space") and (not kill or ship.flags.get("guard") == source.uid),
				"Only a lethal attack allows the Mandalorian to capture the chosen enemy")
		"LOF_086":
			suite.check(source.upgrades.size() == (4 if kill else 0) and source.upgrades.all(func(card): return card.name() == "Experience"),
				"Drengir Spawn gains Experience equal to the defeated unit's cost")
		"LAW_056":
			if kill:
				suite.check(m.pending.get("options") == [base.uid, enemy_base.uid] and m.submit_choice([enemy_base.uid]),
					"Cassian can target either base after an allied attack kills the defender")
			suite.check(enemy_base.damage == 2 * int(kill), "Cassian deals two only after the allied kill")
		"SHD_059":
			if kill:
				suite.check(m.submit_choice([friend.uid]) and m.pending.get("options") == [2, 1, 0] and m.submit_choice([2]),
					"Embo can heal up to two from any chosen unit after a kill")
			suite.check(friend.damage == (3 if kill else 5), "Embo heals only after the defeated defender")
		"LAW_252":
			suite.check(m.players[0].credits == int(kill), "Fett's Firespray grants exactly one Credit after a kill")
	suite.check(m.pending.is_empty(), "%s completes its attack without leaving another choice" % id)


static func _verify_attack(suite, id: String, enabled: bool) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.add_unit(m, 0, id)
	var friend := _unit(suite, m, 0, source.arena(), 12, 3)
	var foe := _unit(suite, m, 1, source.arena(), 16)
	var enemy_base: CardInst = m.players[1].base
	var defender := enemy_base
	var power := source.power()
	match id:
		"LAW_046":
			friend.damage = 5
			defender = enemy_base if enabled else foe
		"LAW_033":
			friend.data["power"] = power - 1
			foe.data["power"] = power if enabled else source.max_hp()
			defender = foe
		"SEC_174":
			friend.data["aspects"] = ["aggression"] if enabled else []
		"HMW_104":
			foe.data["unique"] = enabled
			suite.check(source.has_kw("hidden") == enabled and (source.uid not in m.attack_targets(foe)) == enabled,
				"Garnac gains Hidden in its entry phase only against an opposing unique unit")
		"LOF_038":
			var injured := _unit(suite, m, 1, "space", 16, 9)
			injured.damage = 16 - power + int(enabled)
			foe = injured
		"HMW_067":
			m.attach_token(source, "weakness")
		"ASH_101":
			if not enabled:
				foe = m.players[1].leader
				foe.deployed = true
				foe.data = foe.data.merged({"leader_unit": {"power": 0, "hp": 16, "abilities": [], "keywords": []}}, true)
				m._put_in_play(foe, "ground", false)
			defender = foe
	suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": defender.uid}), "%s starts its own attack" % id)
	match id:
		"LAW_046":
			if enabled:
				suite.check(m.pending.get("min") == 0 and source.uid not in m.pending.get("options", [])
					and m.submit_choice([friend.uid]), "Chirrut offers healing for another unit after damaging a base")
			suite.check(friend.damage == (1 if enabled else 5), "Chirrut heals exactly four only after base combat damage")
		"LAW_033":
			if enabled:
				suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [friend.uid]
					and m.submit_choice([friend.uid]) and friend.zone == "discard",
					"The Hound's Tooth can defeat another unit with strictly lower power")
			suite.check(source.in_play() == enabled and (enabled or friend.in_play()), "The defeat ability requires the attacker to survive")
		"SEC_174", "HMW_104":
			var gets_attack := enabled or id == "HMW_104"
			if gets_attack:
				suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [friend.uid]
					and m.submit_choice([friend.uid]) and m.submit_choice([enemy_base.uid]),
					"%s offers the additional attack only to the printed friendly attacker" % id)
			suite.check(friend.exhausted == gets_attack and enemy_base.damage == power + 3 * int(gets_attack),
				"The chosen unit makes a separate attack after the first finishes")
		"LOF_038":
			if enabled:
				suite.check(m.pending.get("min") == 0 and m.pending.get("options") == [foe.uid] and m.submit_choice([foe.uid]),
					"Pong Krell compares remaining HP and can select a unit from the other arena")
			suite.check(foe.in_play() != enabled, "Only remaining HP strictly below the attacker's power qualifies")
		"HMW_067":
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(enabled)]), "The Great Progenitor may take another Weakness")
			var beasts: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "Beast")
			suite.check(beasts.size() == (2 if enabled else 0) and beasts.all(func(unit): return unit.exhausted)
				and source.upgrades.size() == 1 + int(enabled), "The Beast count includes both Weakness tokens when accepted")
		"ASH_101":
			suite.check(foe.in_play() != enabled and (enabled or foe.damage == power),
				"The Great Mothers defeat units they damage in combat, except leaders")
			if enabled:
				_verify_great_mothers_support(suite)
	suite.check(m.pending.is_empty(), "%s completes its printed ability after combat" % id)


static func _verify_great_mothers_support(suite) -> void:
	var m: Match = suite.funded_match()
	var source: CardInst = suite.put_in_hand(m, "ASH_101")
	var ally := _unit(suite, m, 0, "ground", 10, 2)
	var foe := _unit(suite, m, 1, "ground", 10)
	suite.check(m.do_action({"a": "play", "uid": source.uid}) and m.pending.get("options") == [ally.uid]
		and m.submit_choice([ally.uid]) and m.submit_choice([foe.uid]) and foe.zone == "discard"
		and ally.abilities_with("attack_end").is_empty() and source.exhausted,
		"Support lends the Great Mothers' combat ability to the chosen ready ally for one attack")
