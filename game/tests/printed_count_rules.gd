extends RefCounted

const RULES := {
	"SOR_191": {},
	"LAW_147": {},
	"SEC_089": {"overwhelm": 1},
	"ASH_178": {"hidden": 1},
	"SEC_102": {"overwhelm": 1},
	"ASH_138": {},
	"TWI_149": {"overwhelm": 1},
	"TWI_050": {},
	"SEC_225": {"hidden": 1},
	"SEC_196": {},
	"LAW_167": {},
	"TWI_203": {},
}


static func run(suite, verify_keywords: Callable) -> void:
	for id in RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			for count in [0, 1, 2]:
				_verify(suite, id, count)
			if not RULES[id].is_empty():
				verify_keywords.call(suite, id, RULES[id]), ids)


static func _fixture(suite, m: Match, player: int, arena := "ground", tags := [], aspects := []) -> CardInst:
	var unit: CardInst = suite.add_unit(m, player, "SOR_095" if arena == "ground" else "SOR_237")
	unit.data = unit.data.merged({"traits": tags, "aspects": aspects, "power": 4, "hp": 16}, true)
	return unit


static func _verify(suite, id: String, count: int) -> void:
	var m: Match = suite.funded_match()
	var attacks := id in ["SEC_225", "TWI_203"]
	var source: CardInst = suite.add_unit(m, 0, id) if attacks else suite.put_in_hand(m, id)
	var tags := ["official"] if id in ["SEC_102", "SEC_196"] else (["republic"] if id == "TWI_149" else [])
	var allies: Array[CardInst] = []
	var rivals: Array[CardInst] = []
	var base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	base.damage = 10
	enemy_base.damage = 10
	var different_aspects: Array = Array(source.aspects()) if id == "LAW_147" else []
	match id:
		"SOR_191":
			var rival_play := m._new_inst("SOR_172", 1)
			rival_play.data = rival_play.data.merged({"cost": 0, "abilities": []}, true)
			rival_play.zone = "hand"
			m.players[1].hand.append(rival_play)
			m.active = 1
			suite.check(m.do_action({"a": "play", "uid": rival_play.uid}), "Vanguard Ace has an opposing play to ignore")
			for i in count:
				var played: CardInst = suite.put_in_hand(m, "SOR_095")
				m.active = 0
				suite.check(m.do_action({"a": "play", "uid": played.uid}), "Vanguard Ace counts an earlier friendly play")
		"LAW_147", "LAW_167":
			_fixture(suite, m, 1, "ground", [], ["heroism", "command"])
			for i in count:
				var fixture_aspects: Array = ["vigilance"] if i == 0 else ["vigilance", "cunning"]
				allies.append(_fixture(suite, m, 0, "ground", [], fixture_aspects))
				for aspect in fixture_aspects:
					if aspect not in different_aspects:
						different_aspects.append(aspect)
		"ASH_178":
			_fixture(suite, m, 0)
			for i in count:
				rivals.append(_fixture(suite, m, 1, "ground" if i == 0 else "space"))
		"SEC_225":
			_fixture(suite, m, 1)
			for i in count:
				allies.append(_fixture(suite, m, 0))
			for resource in m.players[0].resources:
				resource.exhausted = true
		"TWI_203":
			var other_card: CardInst = suite.put_in_hand(m, "TWI_229")
			suite.check(m.do_action({"a": "play", "uid": other_card.uid}), "Another unit can create a Battle Droid through its own ability")
			var original: Array = m.players[0].units.filter(func(c): return c.is_token)
			suite.check(original.size() == 1 and original[0].name() == "Battle Droid" and not original[0].exhausted
				and other_card.exhausted, "Palpatine readies created tokens while leaving other units exhausted")
			if count > 0:
				m.return_to_hand(_fixture(suite, m, count - 1))
				m.pump()
		_:
			for i in count:
				allies.append(_fixture(suite, m, 0, "ground", tags))
			for i in 3:
				rivals.append(_fixture(suite, m, 1, "ground" if i == 0 else "space", tags))
			if id in ["SEC_089", "SEC_196", "SEC_102", "TWI_149"]:
				_fixture(suite, m, 0, "space")
	m.active = 0
	if attacks:
		suite.check(m.do_action({"a": "attack", "uid": source.uid, "target": enemy_base.uid}), "%s attacks to trigger its published rule" % id)
	else:
		suite.check(m.do_action({"a": "play", "uid": source.uid}), "%s plays at the requested qualifying count" % id)
	match id:
		"SOR_191", "LAW_147", "SEC_089", "ASH_178":
			var tokens := different_aspects.size() if id == "LAW_147" else count
			var kind := "Advantage" if id == "ASH_178" else "Experience"
			suite.check(source.upgrades.size() == tokens and source.upgrades.all(func(c): return c.name() == kind),
				"%s counts precisely the printed qualifying cards and gives itself those tokens" % id)
		"SEC_102":
			suite.check(base.damage == 10 - 2 * (count + 1) and enemy_base.damage == 10,
				"Renowned Dignitaries heals two per friendly Official, including itself")
		"ASH_138", "TWI_149":
			var expected := count + int(id == "TWI_149")
			var victim: CardInst = rivals[0]
			if expected > 0:
				suite.check(victim.uid in m.pending.get("options", []) and
					(id != "TWI_149" or m.pending.get("options", []).size() == rivals.size()) and m.submit_choice([victim.uid]),
					"%s can choose only the printed target type" % id)
			elif not m.pending.is_empty():
				suite.check(m.submit_choice([victim.uid]), "Turning the Tide can resolve harmlessly with no friendly units")
			suite.check(victim.damage == expected and rivals[1].damage == 0, "%s deals exactly its board-scaled damage" % id)
		"TWI_050":
			suite.check(m.pending.get("options", []).size() == 2 and m.submit_choice([enemy_base.uid])
				and enemy_base.damage == 10 - count - 1 and base.damage == 10 and source.has_kw("grit") == (count == 2),
				"Luminara heals the selected base for each friendly unit and gains Grit at Coordinate")
		"SEC_225":
			for i in count + 1:
				if not m.pending.is_empty():
					suite.check(m.pending.get("player") == 0 and m.submit_choice([m.pending["options"][0]]),
						"Synara can choose a friendly resource")
			suite.check(m.players[0].ready_resources() == count + 1,
				"Synara readies one resource for every friendly unit including herself")
		"SEC_196":
			if count > 0:
				suite.check(m.pending.get("options", []).size() == 3 and m.pending.get("max") == count
					and m.submit_choice(rivals.slice(0, count).map(func(c): return c.uid)),
					"No One Ever Knew selects only opposing units up to the number of friendly Officials")
			for i in rivals.size():
				suite.check(rivals[i].exhausted == (i < count), "Only the chosen enemy units are exhausted")
		"LAW_167":
			var target := m.players[0].units[0] as CardInst if count > 0 else m.players[1].units[0] as CardInst
			if not m.pending.is_empty():
				suite.check(m.submit_choice([target.uid]), "Common Cause can apply its bonus to any unit")
			suite.check(target.power() == target.printed_power() + different_aspects.size()
				and target.max_hp() == target.printed_hp() + different_aspects.size(),
				"Common Cause counts each different friendly aspect once")
			m._expire("phase")
			suite.check(target.power() == target.printed_power() and target.max_hp() == target.printed_hp(),
				"The Common Cause buff expires after the phase")
		"TWI_203":
			var clones: Array = m.players[0].units.filter(func(c): return c.is_token and c.name() == "Clone Trooper")
			suite.check(clones.size() == int(count > 0) and clones.all(func(c): return not c.exhausted),
				"Palpatine's attack only creates a ready Clone Trooper after any unit leaves play")
	suite.check(m.pending.is_empty() and m.frames.is_empty(), "%s resolves the printed count without stalls" % id)
