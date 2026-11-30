extends RefCounted

const UNITS := ["trooper", "jedi", "scout", "enemy", "fighter", "leader"]
const CASES := {
	"IC27_166": [["bounce", "enemy", ["trooper", "jedi", "scout", "enemy", "fighter"]],
		["shield", "trooper", ["trooper", "jedi", "scout"]]],
	"SOR_218": [["exhaust", "enemy", ["enemy", "fighter", "leader"]],
		["shield", "trooper", ["trooper", "scout"]]],
	"SOR_076": [["buff", "enemy", UNITS, [-2, -2]], ["own_base", -2]],
	"TWI_200": [["exhaust", "enemy", ["trooper", "jedi", "enemy", "fighter"]],
		["create", "Clone Trooper", 1]],
	"TWI_076": [["defeat", "enemy", ["trooper", "scout", "enemy"]], ["create", "Battle Droid", 2]],
	"TWI_073": [["damage", "trooper", UNITS, -3], ["create", "Battle Droid", 1]],
	"TWI_250": [["grant", "trooper", "raid", 1], ["grant", "jedi", "sentinel", 1]],
	"SEC_246": [["damage", "enemy", ["trooper", "jedi", "scout", "enemy", "leader"], 2],
		["create", "Spy", 1]],
	"SEC_258": [["damage", "enemy", UNITS, 3], ["own_base", -3]],
	"SEC_075": [["buff", "enemy", UNITS, [-2, -2]], ["draw", 1]],
	"TS26_072": [["ready", "trooper", UNITS], ["damage", "enemy", UNITS, 3]],
	"TS26_081": [["shield", "trooper", UNITS], ["buff", "enemy", UNITS, [-3, 0]]],
	"TS26_064": [["own_base", 2], ["draw", 2]],
	"ASH_092": [["defeat", "enemy", ["enemy"], null, true], ["create", "Mandalorian", 1]],
	"ASH_258": [["damage", "enemy", UNITS, 3], ["own_base", -3]],
	"HMW_272": [["create", "Beast", 1], ["own_base", -3], ["draw", 1]],
}


static func run(suite) -> void:
	for id in CASES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id)
			if id == "ASH_092":
				_verify(suite, id, true), ids)


static func _verify(suite, id: String, decline := false) -> void:
	var m: Match = suite.funded_match()
	var units := {
		"trooper": _fixture(m, 0, "ground", 3, false, ["trooper"]),
		"jedi": _fixture(m, 0, "ground", 4, false, ["jedi"]),
		"scout": _fixture(m, 0, "ground", 2, true),
		"enemy": _fixture(m, 1, "ground", 2, false, ["trooper"]),
		"fighter": _fixture(m, 1, "space", 4, false, ["vehicle"]),
		"leader": _fixture(m, 1, "ground", 6, true, [], true),
	}
	var owned_base: CardInst = m.players[0].base
	var opponent_base: CardInst = m.players[1].base
	owned_base.damage = 6
	opponent_base.damage = 6
	units["trooper"].exhausted = id == "TS26_072"
	if id == "ASH_092":
		units["enemy"].damage = units["enemy"].max_hp() - 2
	var expected := {}
	for key in units:
		var unit: CardInst = units[key]
		expected[key] = {"zone": unit.zone, "exhausted": unit.exhausted, "damage": unit.damage,
			"power": unit.power(), "hp": unit.max_hp(), "shields": 0, "raid": 0, "sentinel": 0}
	var expected_base := owned_base.damage
	var draw_count := 0
	var token_count := 0
	var token_title := ""
	var deck_top: Array = m.players[0].deck.slice(0, 2)
	var play: CardInst = suite.put_in_hand(m, id)
	suite.check(m.do_action({"a": "play", "uid": play.uid}), "%s plays all printed clauses through the game" % id)
	for effect in CASES[id]:
		match effect[0]:
			"own_base":
				expected_base += effect[1]
			"create":
				token_title = effect[1]
				token_count = effect[2]
			"draw":
				draw_count += effect[1]
			"grant":
				expected[effect[1]][effect[2]] += effect[3]
			_:
				var optional: bool = effect.size() > 4 and effect[4]
				var offered: Array = m.pending.get("options", []).duplicate()
				var expected_options: Array = effect[2].filter(func(key): return expected[key]["zone"] in ["space", "ground"])
				expected_options = expected_options.map(func(key): return units[key].uid)
				offered.sort()
				expected_options.sort()
				suite.check(m.pending.get("kind") == "target" and offered == expected_options
					and m.pending.get("min") == int(not optional) and m.pending.get("max") == 1,
					"%s offers the printed targets for %s" % [id, effect[0]])
				var accept := not (optional and decline)
				suite.check(m.submit_choice([units[effect[1]].uid] if accept else []),
					"%s resolves its %s selection" % [id, effect[0]])
				if accept:
					_predict(expected[effect[1]], effect)
	suite.check(m.pending.is_empty() and m.frames.is_empty(), "%s finishes every clause" % id)
	suite.check(owned_base.damage == expected_base and opponent_base.damage == 6, "%s damages and heals only the printed base" % id)
	for i in deck_top.size():
		suite.check(deck_top[i].zone == ("hand" if i < draw_count else "deck"), "%s only draws the printed deck cards" % id)
	var tokens: Array = m.players[0].units.filter(func(unit): return unit.is_token)
	suite.check(tokens.size() == token_count and tokens.all(func(unit): return unit.name() == token_title and unit.exhausted),
		"%s creates the printed number and type of exhausted tokens" % id)
	for key in units:
		var unit: CardInst = units[key]
		var outcome: Dictionary = expected[key]
		suite.check(unit.zone == outcome["zone"], "%s moves only the chosen cards" % id)
		if not unit.in_play():
			continue
		suite.check(unit.exhausted == outcome["exhausted"] and unit.damage == outcome["damage"]
			and unit.power() == outcome["power"] and unit.max_hp() == outcome["hp"]
			and unit.shield_count() == outcome["shields"] and unit.kw("raid") == outcome["raid"]
			and unit.kw("sentinel") == outcome["sentinel"], "%s gives each unit its expected board state" % id)
	m._expire("phase")
	for key in units:
		var unit: CardInst = units[key]
		if unit.in_play():
			suite.check(unit.power() == unit.printed_power() and unit.max_hp() == unit.printed_hp()
				and not unit.has_kw("raid") and not unit.has_kw("sentinel"),
				"%s removes phase-long modifiers at the end of the phase" % id)


static func _predict(outcome: Dictionary, effect: Array) -> void:
	match effect[0]:
		"bounce": outcome["zone"] = "hand"
		"defeat": outcome["zone"] = "discard"
		"exhaust": outcome["exhausted"] = true
		"ready": outcome["exhausted"] = false
		"shield": outcome["shields"] += 1
		"damage": outcome["damage"] = maxi(0, outcome["damage"] + effect[3])
		"buff":
			outcome["power"] = maxi(0, outcome["power"] + effect[3][0])
			outcome["hp"] += effect[3][1]


static func _fixture(m: Match, owner: int, arena: String, cost: int, unique: bool, tags := [], leader := false) -> CardInst:
	var unit := m._new_inst("SOR_095", owner)
	unit.data = unit.data.merged({"arena": arena, "cost": cost, "power": 5, "hp": 12, "unique": unique,
		"traits": tags, "keywords": [], "abilities": []}, true)
	if leader:
		unit.data["type"] = "leader"
		unit.data["leader_unit"] = {"power": 5, "hp": 12, "abilities": [], "keywords": []}
		unit.deployed = true
	m._put_in_play(unit, arena, false)
	unit.damage = 4
	return unit
