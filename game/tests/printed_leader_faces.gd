extends RefCounted

const TOKENS := {
	"SOR_007": ["experience", 1, "imperial"],
	"LOF_008": ["experience", 0, "without experience"],
	"HMW_003": ["weakness", 1, "without weakness"],
	"SHD_004": ["experience", 1, "low power"],
	"TWI_015": ["sentinel", 0, "droid"],
}


static func run(suite) -> void:
	for id in TOKENS:
		var ids: Array[String] = [id]
		suite.run_card_case(func(): _verify_tokens(suite, id), ids)
	suite.run_card_case(func(): _verify_aurra(suite), _id_list("LAW_004"))
	suite.run_card_case(func(): _verify_iden(suite), _id_list("SOR_002"))
	suite.run_card_case(func(): _verify_nute(suite), _id_list("TWI_002"))
	for id in ["SOR_012", "SOR_018"]:
		suite.run_card_case(func(): _verify_attack_faces(suite, id), _id_list(id))
	suite.run_card_case(func(): _verify_kanan(suite), _id_list("LOF_004"))
	suite.run_card_case(func(): _verify_piett(suite), _id_list("JTL_005"))
	suite.run_card_case(func(): _verify_lando(suite), _id_list("JTL_003"))
	suite.run_card_case(func(): _verify_rio(suite), _id_list("JTL_015"))
	for id in ["ASH_011", "HMW_012", "SEC_011", "SEC_015", "TWI_003", "TWI_006", "LOF_009"]:
		suite.run_card_case(func():
			_verify_leader_targets(suite, id, false)
			_verify_leader_targets(suite, id, true), _id_list(id))
	for id in ["TWI_009", "TWI_011", "TWI_012", "LOF_014"]:
		suite.run_card_case(func(): _verify_leader_assault(suite, id), _id_list(id))
	for id in ["HMW_001", "HMW_006", "HMW_009", "SHD_007"]:
		suite.run_card_case(func():
			_verify_modifying_actions(suite, id, false)
			_verify_modifying_actions(suite, id, true), _id_list(id))
	for id in ["SHD_013", "HMW_002"]:
		suite.run_card_case(func():
			_verify_play_faces(suite, id, false)
			_verify_play_faces(suite, id, true), _id_list(id))
	for id in ["LAW_007", "ASH_005", "ASH_018", "LAW_012", "SHD_011", "LOF_011"]:
		suite.run_card_case(func():
			_verify_alternate_faces(suite, id, false)
			_verify_alternate_faces(suite, id, true), _id_list(id))


static func _id_list(id: String) -> Array[String]:
	return [id]


static func _leader(m: Match, id: String) -> CardInst:
	var leader := m._new_inst(id, 0)
	leader.zone = "leader"
	m.players[0].leader = leader
	return leader


static func _deploy(suite, m: Match, leader: CardInst) -> void:
	m.active = 0
	suite.check(m.do_action({"a": "deploy"}) and leader.deployed and leader.in_play(),
		"%s uses its Epic Action to deploy" % leader.id)


static func _fixture_unit(m: Match, owner: int, qualify: bool, criterion: String) -> CardInst:
	var unit := m._new_inst("SOR_095", owner)
	var tags := [criterion] if qualify and criterion in ["imperial", "droid"] else []
	var power := 2 if qualify and criterion == "low power" else 3
	unit.data = unit.data.merged({"traits": tags, "power": power, "hp": 8}, true)
	m._put_in_play(unit, "ground", false)
	if not qualify and criterion.begins_with("without"):
		m.attach_token(unit, criterion.trim_prefix("without "))
	return unit


static func _verify_tokens(suite, id: String) -> void:
	var rule: Array = TOKENS[id]
	for deployed in [false, true]:
		for accept in ([false, true] if deployed else [true]):
			var m: Match = suite.funded_match()
			var leader := _leader(m, id)
			var ally := _fixture_unit(m, 0, true, rule[2])
			var enemy := _fixture_unit(m, 1, true, rule[2])
			var excluded := _fixture_unit(m, 0, false, rule[2])
			m.players[0].base.damage = 5
			var ready: int = m.players[0].ready_resources()
			var enemy_power_before := enemy.power()
			var enemy_hp_before := enemy.max_hp()
			var allowed := [ally.uid, enemy.uid]
			if deployed:
				_deploy(suite, m, leader)
				m.active = 0
				suite.check(m.do_action({"a": "attack", "uid": leader.uid, "target": m.players[1].base.uid}),
					"%s triggers the deployed face during an attack" % id)
				if id == "HMW_003":
					allowed.append_array([excluded.uid, leader.uid])
				if id == "SHD_004":
					allowed.append(leader.uid)
					var labels: Array = m.pending.get("labels", [])
					var restore := labels.find_custom(func(label): return label.ends_with(" · Restore 3"))
					suite.check(restore >= 0 and m.submit_choice([m.pending["options"][restore]])
						and m.players[0].base.damage == 2, "Deployed Rey restores three damage from her own base")
			else:
				var action := {"a": "ability", "uid": leader.uid, "idx": 0}
				if id == "LOF_008":
					suite.check(action not in m.legal_actions(0), "Obi-Wan requires a Force token before paying for his action")
					m.players[0].force_token = true
				suite.check(m.do_action(action) and leader.exhausted and m.players[0].ready_resources() == ready - rule[1]
					and (id != "LOF_008" or not m.players[0].force_token), "%s pays the printed leader-side action cost" % id)
			var actual: Array = m.pending.get("options", []).duplicate()
			actual.sort()
			allowed.sort()
			suite.check(actual == allowed and m.pending.get("min") == int(not deployed),
				"%s offers precisely the printed targets and optionality on this face" % id)
			suite.check(m.submit_choice([enemy.uid] if accept else []) and m.pending.is_empty(),
				"%s accepts a legal selection" % id)
			match rule[0]:
				"sentinel":
					suite.check(enemy.has_kw("sentinel") == accept and not ally.has_kw("sentinel")
						and enemy.power() == enemy_power_before + int(deployed and accept),
						"Grievous grants phase-long Sentinel, with extra power only when deployed")
					m._expire("phase")
					suite.check(not enemy.has_kw("sentinel") and enemy.power() == enemy_power_before,
						"Grievous's bonuses expire at phase end")
				_:
					var change := (1 if rule[0] == "experience" else -1) if accept else 0
					suite.check(enemy.upgrades.size() == int(accept)
						and enemy.power() == enemy_power_before + change and enemy.max_hp() == enemy_hp_before + change
						and ally.upgrades.is_empty(), "%s applies exactly one printed token to the chosen unit" % id)


static func _verify_aurra(suite) -> void:
	for deployed in [false, true]:
		var m: Match = suite.funded_match()
		var leader := _leader(m, "LAW_004")
		var threshold := 5 if deployed else 1
		var eligible := _fixture_unit(m, 1, true, "")
		var excluded := _fixture_unit(m, 0, true, "")
		eligible.damage = 8 - threshold
		excluded.damage = 8 - threshold - 1
		var enemy_leader: CardInst = m.players[1].leader
		enemy_leader.deployed = true
		m._put_in_play(enemy_leader, "ground", false)
		enemy_leader.damage = enemy_leader.max_hp() - 1
		if deployed:
			_deploy(suite, m, leader)
		else:
			suite.check(m.do_action({"a": "ability", "uid": leader.uid, "idx": 0}) and leader.exhausted,
				"Aurra exhausts to use her leader-side action")
		suite.check(m.pending.get("options") == [eligible.uid] and m.pending.get("min") == int(not deployed)
			and not m.submit_choice([enemy_leader.uid]) and m.submit_choice([eligible.uid])
			and eligible.zone == "discard" and excluded.in_play() and enemy_leader.in_play(),
			"Aurra uses her printed remaining-HP threshold and cannot defeat a leader")


static func _verify_iden(suite) -> void:
	var m: Match = suite.funded_match()
	var iden := _leader(m, "SOR_002")
	var base: CardInst = m.players[0].base
	base.damage = 5
	var action := {"a": "ability", "uid": iden.uid, "idx": 0}
	m.defeat(_fixture_unit(m, 0, true, ""))
	m.pump()
	if action in m.legal_actions(0):
		m.do_action(action)
	suite.check(base.damage == 5, "Iden's leader ability requires an opposing defeat")
	m.active = 0
	iden.exhausted = false
	m.defeat(_fixture_unit(m, 1, true, ""))
	m.pump()
	suite.check(m.do_action(action) and base.damage == 4 and iden.exhausted,
		"Iden exhausts to heal exactly one after an enemy defeat")
	_deploy(suite, m, iden)
	suite.check(iden.shield_count() == 1, "Iden deploys with one Shield")
	m.defeat(_fixture_unit(m, 0, true, ""))
	m.pump()
	suite.check(base.damage == 4, "Deployed Iden does not heal for a friendly defeat")
	m.defeat(_fixture_unit(m, 1, true, ""))
	m.pump()
	suite.check(base.damage == 3 and iden.exhausted, "Deployed Iden heals one on opposing defeat while exhausted")


static func _verify_nute(suite) -> void:
	var m: Match = suite.funded_match()
	var nute := _leader(m, "TWI_002")
	var use := {"a": "ability", "uid": nute.uid, "idx": 0}
	for i in [0, 1, 2]:
		if i > 0:
			m.defeat(_fixture_unit(m, 0, true, ""))
			m.pump()
		m.active = 0
		nute.exhausted = false
		if use in m.legal_actions(0):
			m.do_action(use)
		suite.check(m.players[0].units.size() == int(i == 2), "Nute's action creates a token only after two friendly defeats")
	_deploy(suite, m, nute)
	m.active = 0
	nute.exhausted = false
	suite.check(m.do_action({"a": "attack", "uid": nute.uid, "target": m.players[1].base.uid}), "Deployed Nute can attack")
	var tokens: Array = m.players[0].units.filter(func(card): return card.is_token)
	suite.check(tokens.size() == 2 and tokens.all(func(card): return card.name() == "Battle Droid" and card.exhausted),
		"Both faces each create one exhausted Battle Droid")


static func _verify_attack_faces(suite, id: String) -> void:
	for advantage in [false, true]:
		var m: Match = suite.funded_match()
		var leader := _leader(m, id)
		var attacker := _fixture_unit(m, 0, false, "")
		var defender := _fixture_unit(m, 1, false, "")
		if advantage:
			_fixture_unit(m, 0, false, "")
		suite.check(m.do_action({"a": "ability", "uid": leader.uid, "idx": 0}) and leader.exhausted
			and m.submit_choice([attacker.uid]) and m.submit_choice([defender.uid]) and attacker.exhausted,
			"%s exhausts and grants an attack to the chosen unit" % id)
		var is_ig_88 := id == "SOR_012"
		suite.check(defender.damage == 3 + int(is_ig_88 and advantage)
			and attacker.damage == (3 if is_ig_88 else 2) and attacker.power() == 3 and defender.power() == 3,
			"%s applies its printed attacker or defender modifier only during the attack" % id)
	var m: Match = suite.funded_match()
	var leader := _leader(m, id)
	var ally := _fixture_unit(m, 0, false, "")
	var foe := _fixture_unit(m, 1, false, "")
	_deploy(suite, m, leader)
	m.active = 0
	suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": foe.uid}), "%s applies its deployed ability to an ally's attack" % id)
	if id == "SOR_012":
		suite.check(foe.damage == 4 and ally.kw("raid") == 1 and not leader.has_kw("raid") and not foe.has_kw("raid"),
			"Deployed IG-88 gives Raid 1 to other friendly attackers only")
	else:
		suite.check(ally.damage == 2 and foe.damage == 3 and foe.power() == 3,
			"Deployed Jyn lowers the defender's power by exactly one while her ally attacks")
		m.active = 1
		suite.check(m.do_action({"a": "attack", "uid": foe.uid, "target": ally.uid}) and foe.damage == 6 and ally.damage == 5,
			"Deployed Jyn does not modify combat while the enemy attacks")


static func _verify_kanan(suite) -> void:
	var m: Match = suite.funded_match()
	var kanan := _leader(m, "LOF_004")
	var creature := _fixture_unit(m, 0, false, "")
	creature.data["traits"] = ["creature"]
	var spectre := _fixture_unit(m, 1, false, "")
	spectre.data["traits"] = ["spectre"]
	var decoy := _fixture_unit(m, 0, false, "")
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "ability", "uid": kanan.uid, "idx": 0}) and kanan.exhausted
		and m.players[0].ready_resources() == ready - 1 and m.pending.get("options") == [creature.uid, spectre.uid]
		and m.submit_choice([spectre.uid]) and spectre.shield_count() == 1 and creature.shield_count() == 0 and decoy.shield_count() == 0,
		"Kanan pays one and exhausts for one Shield on either side's Creature or Spectre")
	_deploy(suite, m, kanan)
	suite.check(kanan.shield_count() == 1 and kanan.power() == kanan.printed_power() + 2 and kanan.max_hp() == kanan.printed_hp() + 2,
		"Kanan deploys Shielded and gains +2/+2 with another friendly Creature")
	m.defeat(creature)
	m.pump()
	suite.check(kanan.power() == kanan.printed_power() and kanan.max_hp() == kanan.printed_hp(),
		"Neither an opposing Spectre nor another friendly unit of the wrong trait grants the bonus")


static func _verify_piett(suite) -> void:
	var m: Match = suite.funded_match()
	var piett := _leader(m, "JTL_005")
	m.players[0].hand.clear()
	var ship: CardInst = suite.put_in_hand(m, "JTL_069")
	var fighter: CardInst = suite.put_in_hand(m, "SOR_237")
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "ability", "uid": piett.uid, "idx": 0}) and piett.exhausted
		and m.pending.get("options") == [ship.uid] and m.submit_choice([ship.uid]) and ship.in_play()
		and m.players[0].ready_resources() == ready - ship.cost() + 1 and fighter.zone == "hand",
		"Piett exhausts to play a Capital Ship for one less and excludes the fighter")
	_deploy(suite, m, piett)
	var second_ship: CardInst = suite.put_in_hand(m, "JTL_251")
	m.active = 0
	ready = m.players[0].ready_resources()
	suite.check(m.play_cost(0, fighter, false) == fighter.cost() and m.play_cost(0, second_ship, false) == second_ship.cost() - 2
		and m.do_action({"a": "play", "uid": second_ship.uid}) and second_ship.in_play()
		and m.players[0].ready_resources() == ready - second_ship.cost() + 2,
		"Deployed Piett discounts Capital Ship units by exactly two during ordinary card play")


static func _verify_lando(suite) -> void:
	for both_arenas in [false, true]:
		var m: Match = suite.funded_match()
		var lando := _leader(m, "JTL_003")
		var played: CardInst = suite.put_in_hand(m, "SOR_095")
		var ship: CardInst
		if both_arenas:
			ship = suite.add_unit(m, 0, "SOR_237")
		var ready: int = m.players[0].ready_resources()
		suite.check(m.do_action({"a": "ability", "uid": lando.uid, "idx": 0}) and lando.exhausted
			and m.submit_choice([played.uid]) and played.in_play()
			and m.players[0].ready_resources() == ready - played.cost() - 1,
			"Lando pays one and exhausts to play a card at its usual cost")
		if both_arenas:
			suite.check(m.submit_choice([ship.uid]) and ship.shield_count() == 1,
				"Lando counts the newly played ground unit and shields the chosen space unit")
		suite.check(played.shield_count() == 0 and m.pending.is_empty(),
			"Lando grants no Shield when all friendly units are in one arena")
		_deploy(suite, m, lando)
		suite.check(lando.has_kw("sentinel"), "Lando is a Sentinel when deployed on the ground")
	var m: Match = suite.funded_match()
	var lando := _leader(m, "JTL_003")
	var ally: CardInst = suite.add_unit(m, 0, "SOR_237")
	var other_space: CardInst = suite.add_unit(m, 1, "SOR_237")
	var other_ground := _fixture_unit(m, 1, false, "")
	var power := ally.power()
	var hp := ally.max_hp()
	suite.check(m.do_action({"a": "deploy_pilot", "uid": lando.uid, "target": ally.uid}) and lando.attached_to == ally
		and ally.is_leader_unit() and ally.has_kw("sentinel") and ally.power() == power + 5 and ally.max_hp() == hp + 5,
		"Lando can deploy as a +5/+5 pilot and gives the host Sentinel and leader status")
	suite.check(m.pending.get("options") == [other_ground.uid] and m.pending.get("min") == 0
		and m.submit_choice([other_ground.uid]) and other_ground.shield_count() == 1 and other_space.shield_count() == 0,
		"Pilot Lando gives a Shield only to a unit in another arena")


static func _verify_rio(suite) -> void:
	var m: Match = suite.funded_match()
	var rio := _leader(m, "JTL_015")
	var ally: CardInst = suite.add_unit(m, 0, "SOR_237")
	var guard: CardInst = suite.add_unit(m, 1, "SOR_237")
	var foe: CardInst = suite.add_unit(m, 1, "SOR_237")
	foe.data = foe.data.merged({"hp": 10}, true)
	guard.grant_modifier({"kw": "sentinel", "v": 1, "dur": "phase"})
	m.attach_token(foe, "shield")
	_fixture_unit(m, 0, false, "")
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "ability", "uid": rio.uid, "idx": 0}) and rio.exhausted
		and m.players[0].ready_resources() == ready - 1 and m.pending.get("options") == [ally.uid]
		and m.submit_choice([ally.uid]) and m.submit_choice([foe.uid]) and foe.shield_count() == 0
		and foe.damage == ally.printed_power() + 1 and ally.in_play() and not ally.has_kw("saboteur"),
		"Rio pays one and exhausts for a space attack that bypasses Sentinel and Shields with +1 power")
	_deploy(suite, m, rio)
	suite.check(rio.has_kw("saboteur"), "Ground-deployed Rio always has Saboteur")
	for transport in [false, true]:
		m = suite.funded_match()
		rio = _leader(m, "JTL_015")
		ally = suite.add_unit(m, 0, "SOR_237")
		if transport:
			ally.data = ally.data.merged({"traits": ["vehicle", "transport"]}, true)
		suite.check(m.do_action({"a": "deploy_pilot", "uid": rio.uid, "target": ally.uid})
			and rio.attached_to == ally and ally.is_leader_unit() and ally.has_kw("saboteur")
			and ally.power() == ally.printed_power() + 3 + int(transport) and ally.max_hp() == ally.printed_hp() + 5,
			"Pilot Rio gives +3/+5, Saboteur and leader status, with one extra power for a Transport")


static func _verify_leader_targets(suite, id: String, deployed: bool) -> void:
	var m: Match = suite.funded_match()
	var leader := _leader(m, id)
	var ally := _fixture_unit(m, 0, false, "")
	var foe := _fixture_unit(m, 1, false, "")
	var other := _fixture_unit(m, 1, false, "")
	var enemy_base: CardInst = m.players[1].base
	var credits := 0
	match id:
		"ASH_011":
			foe.damage = 6
			other.damage = 7
		"HMW_012":
			ally.data["traits"] = ["creature"]
			foe.data["traits"] = ["creature"]
			ally.exhausted = true
			credits = 1
		"SEC_011":
			ally = m.create_unit_token(0, "spy")
			foe = m.create_unit_token(1, "spy")
			ally.exhausted = not deployed
			foe.exhausted = not deployed
			credits = 1
		"SEC_015":
			ally.exhausted = true
			credits = 1
		"TWI_003":
			ally.damage = 3
		"TWI_006":
			m.defeat(_fixture_unit(m, 0, false, ""))
		"LOF_009":
			m.players[0].force_token = not deployed
	m.pump()
	var ready: int = m.players[0].ready_resources()
	if deployed:
		_deploy(suite, m, leader)
		m.active = 0
		if id == "HMW_012":
			var beasts: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "Beast")
			suite.check(beasts.size() == 1 and beasts[0].exhausted, "Poggle creates one exhausted Beast when deployed")
		var target := other if id == "ASH_011" else enemy_base
		suite.check(m.do_action({"a": "attack", "uid": leader.uid, "target": target.uid}),
			"%s triggers its deployed face while attacking" % id)
	else:
		suite.check(m.do_action({"a": "ability", "uid": leader.uid, "idx": 0}) and leader.exhausted
			and m.players[0].ready_resources() == ready - credits, "%s pays its printed leader-side cost" % id)
	match id:
		"ASH_011":
			suite.check(other.uid not in m.pending.get("options", []) and m.pending.get("min") == int(not deployed)
				and m.submit_choice([foe.uid]) and foe.damage == 7 and foe.in_play(), "Cad Bane deals one only to a target with two or more remaining HP")
			if deployed:
				suite.check(other.zone == "discard" and enemy_base.damage == leader.power() - 1,
					"Deployed Cad Bane's Overwhelm sends only his excess combat power to the base")
		"HMW_012":
			suite.check(foe.uid not in m.pending.get("options", []) and m.pending.get("min") == int(not deployed)
				and m.submit_choice([ally.uid]) and not ally.exhausted and ally.damage == 1,
				"Poggle deals one to the same friendly Creature that he readies")
		"SEC_011":
			if deployed:
				var spies: Array = m.players[0].units.filter(func(unit): return unit.is_token and unit.name() == "Spy")
				suite.check(spies.size() == 2 and leader.power() == leader.printed_power() + 1
					and enemy_base.damage == leader.printed_power() + 1, "Pryce creates a Spy and adds power for ready friendly tokens only")
				m.exhaust(ally)
				suite.check(leader.power() == leader.printed_power(), "Exhausting the friendly token removes its bonus")
			else:
				suite.check(m.pending.get("options") == [ally.uid, foe.uid] and m.submit_choice([foe.uid])
					and not foe.exhausted and ally.exhausted, "Pryce may ready either side's chosen token, never a non-token")
		"SEC_015":
			suite.check(m.pending.get("min") == int(not deployed) and m.submit_choice([foe.uid]) and foe.exhausted,
				"C-3PO can exhaust any unit when there is an eligible exhausted ally")
			m.active = 0
			m.exhaust(ally, false)
			m.exhaust(leader, false)
			var retry := {"a": "attack", "uid": leader.uid, "target": enemy_base.uid} if deployed else {"a": "ability", "uid": leader.uid, "idx": 0}
			if retry in m.legal_actions(0):
				m.do_action(retry)
			suite.check(m.pending.is_empty(), "C-3PO's own exhaustion does not satisfy the printed allied-unit requirement")
		"TWI_003":
			suite.check(m.submit_choice([ally.uid]) and ally.damage == 2, "Obi-Wan heals one damage from the chosen unit")
			if deployed:
				suite.check(leader.has_kw("sentinel") and m.attack_targets(other) == [leader.uid]
					and ally.uid not in m.pending.get("options", []) and m.submit_choice([foe.uid]) and foe.damage == 1,
					"Deployed Obi-Wan is a Sentinel and deals one damage to a different unit after healing")
		"TWI_006":
			suite.check((not deployed or leader.uid not in m.pending.get("options", []))
				and m.submit_choice([foe.uid]) and foe.power() == 5 and foe.max_hp() == 10,
				"Wat gives +2/+2 to an eligible target after a friendly defeat")
			m._expire("phase")
			m.defeated_cards_this_phase[0].clear()
			m.active = 0
			m.exhaust(leader, false)
			var retry := {"a": "attack", "uid": leader.uid, "target": enemy_base.uid} if deployed else {"a": "ability", "uid": leader.uid, "idx": 0}
			if retry in m.legal_actions(0):
				m.do_action(retry)
			suite.check(m.pending.is_empty() and foe.power() == 3 and foe.max_hp() == 8, "Without a friendly defeat the next use grants no effect")
		"LOF_009":
			suite.check(not m.players[0].force_token and m.submit_choice([ally.uid])
				and ally.uid not in m.pending.get("options", []) and m.submit_choice([foe.uid])
				and ally.damage == 1 and foe.damage == 1 and other.damage == 0,
				"Maul deals one to two different units, spending the Force only on the leader face")
	suite.check(m.pending.is_empty(), "%s finishes its printed face's effect" % id)


static func _verify_leader_assault(suite, id: String) -> void:
	var m: Match = suite.funded_match()
	var leader := _leader(m, id)
	var ally := _fixture_unit(m, 0, false, "")
	var foe := _fixture_unit(m, 1, false, "")
	var base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	var action := {"a": "ability", "uid": leader.uid, "idx": 0}
	if id == "TWI_009":
		foe.damage = 7
	if id == "TWI_011":
		_fixture_unit(m, 0, false, "")
		suite.check(action not in m.legal_actions(0), "Ahsoka's Coordinate action is unavailable with only two units")
		_fixture_unit(m, 0, false, "")
	if id == "LOF_014":
		suite.check(action not in m.legal_actions(0), "The Inquisitor cannot pay his cost without the Force")
		m.players[0].force_token = true
	suite.check(m.do_action(action) and leader.exhausted and m.submit_choice([ally.uid]) and m.submit_choice([foe.uid]),
		"%s exhausts its leader and gives the selected unit a normal attack" % id)
	match id:
		"TWI_009":
			suite.check(foe.zone == "discard" and enemy_base.damage == 2 and not ally.has_kw("overwhelm"),
				"Maul lends Overwhelm for the attack and excess combat damage goes to the enemy base")
		"TWI_011":
			suite.check(foe.damage == 4 and ally.power() == 3, "Coordinate lends one power only for the attack")
		"TWI_012":
			suite.check(base.damage == 2 and foe.damage == 5 and ally.power() == 3, "Anakin pays two friendly base damage to give +2 power against a unit")
		"LOF_014":
			suite.check(not m.players[0].force_token and ally.damage == 1 and foe.power() == 3,
				"The Inquisitor spends the Force and reduces the defender's retaliation by two")
	_deploy(suite, m, leader)
	match id:
		"TWI_009":
			suite.check(ally.has_kw("overwhelm") and leader.has_kw("overwhelm"), "Deployed Maul gives Overwhelm to the rest of his units")
			m.defeat(leader)
			m.pump()
			suite.check(not ally.has_kw("overwhelm"), "When Maul leaves play, the allied bonus ends")
		"TWI_011":
			suite.check(leader.power() == leader.printed_power() + 2, "Deployed Ahsoka gets two power when Coordinate is active")
			for unit in m.players[0].units.duplicate():
				if unit != leader and unit != ally:
					m.defeat(unit)
			m.pump()
			suite.check(leader.power() == leader.printed_power(), "Below three friendly units Ahsoka loses the bonus")
		"TWI_012":
			base.damage = 9
			suite.check(leader.power() == leader.printed_power() + 1, "Nine base damage grants one extra power")
			base.damage = 10
			suite.check(leader.power() == leader.printed_power() + 2 and leader.has_kw("overwhelm"),
				"At ten damage deployed Anakin has two extra power and his printed Overwhelm")
		"LOF_014":
			suite.check(leader.shield_count() == 1, "The Inquisitor deploys with a Shield")
			m.defeat(leader.upgrades[0])
			m.pump()
			m.exhaust(leader, false)
			m.active = 0
			suite.check(m.do_action({"a": "attack", "uid": leader.uid, "target": foe.uid})
				and leader.damage == 1 and foe.power() == 3, "The Inquisitor weakens his defender by two on the deployed face as well")


static func _verify_modifying_actions(suite, id: String, deployed: bool) -> void:
	var m: Match = suite.funded_match()
	var leader := _leader(m, id)
	var ally := _fixture_unit(m, 0, false, "")
	var decoy := _fixture_unit(m, 0, false, "")
	var foe := _fixture_unit(m, 1, false, "")
	var base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	base.damage = 5
	if deployed:
		_deploy(suite, m, leader)
		m.active = 0
	match id:
		"HMW_001":
			ally.grant_modifier({"kw": "raid", "v": 3, "dur": "phase"})
			ally.grant_modifier({"kw": "restore", "v": 1, "dur": "phase"})
		"HMW_006":
			ally.data["traits"] = ["heroic"]
			ally.damage = 2
			foe.data["traits"] = ["heroic"]
		"HMW_009":
			ally.exhausted = true
		"SHD_007":
			ally.data["cost"] = 3
			decoy.data["cost"] = 4
			foe.damage = 5 if deployed else 0
	if deployed and id in ["HMW_006", "SHD_007"]:
		suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": foe.uid}),
			"The ally can use the deployed leader's combat aura")
	else:
		var ready: int = m.players[0].ready_resources()
		suite.check(m.do_action({"a": "ability", "uid": leader.uid, "idx": 0}) and leader.exhausted == not deployed
			and m.players[0].ready_resources() == ready - (2 if id == "HMW_009" and not deployed else int(id == "HMW_006")),
			"%s pays the action cost printed on its current face" % id)
		if id in ["HMW_006", "SHD_007"]:
			suite.check(m.pending.get("options") == [ally.uid], "The printed restriction excludes the unqualified ally")
		var target := enemy_base if id == "HMW_001" else foe
		suite.check(m.submit_choice([ally.uid]) and (enemy_base.uid not in m.pending.get("options", [])) == (id == "HMW_009")
			and m.submit_choice([target.uid]), "%s can select the proper attacker and printed target" % id)
	match id:
		"HMW_001":
			suite.check(enemy_base.damage == 4 and base.damage == 2 and ally.kw("raid") == 3 and ally.kw("restore") == 1,
				"Ventress swaps Raid 3 and Restore 1 for exactly one attack")
			if deployed:
				m.active = 0
				suite.check(m.do_action({"a": "attack", "uid": leader.uid, "target": enemy_base.uid}) and base.damage == 0,
					"Deployed Ventress has her own Restore 2")
		"HMW_006":
			suite.check(foe.damage == 5 and ally.has_kw("grit") == deployed and ally.power() == (8 if deployed else 3)
				and not foe.has_kw("grit") and not decoy.has_kw("grit"), "Omega grants Grit only to the printed Heroic units and duration")
		"HMW_009":
			suite.check(foe.damage == 3 and ally.exhausted, "Chewbacca lets the exhausted ally attack a unit")
			if deployed:
				m.active = 0
				var repeat := {"a": "ability", "uid": leader.uid, "idx": 0}
				suite.check(repeat not in m.legal_actions(0), "Chewbacca's deployed action is limited to once per round")
				m.round_num += 1
				suite.check(repeat in m.legal_actions(0), "The action becomes legal in the following round")
		"SHD_007":
			suite.check((foe.zone == "discard" and enemy_base.damage == 1 if deployed else foe.damage == 4)
				and ally.power() == 3 and not ally.has_kw("overwhelm"), "Gideon adds one to eligible attacks on units and deployed Gideon grants combat Overwhelm")
			if deployed:
				suite.check(leader.has_kw("overwhelm"), "Gideon's deployed face has its own Overwhelm")
				m.active = 0
				suite.check(m.do_action({"a": "attack", "uid": decoy.uid, "target": enemy_base.uid})
					and enemy_base.damage == 4, "A four-cost ally deals only its ordinary power")
	suite.check(m.pending.is_empty(), "%s resolves its combat action" % id)


static func _verify_play_faces(suite, id: String, deployed: bool) -> void:
	var m: Match = suite.funded_match()
	var leader := _leader(m, id)
	m.players[0].hand.clear()
	var recruit: CardInst = suite.put_in_hand(m, "SOR_095")
	var extra: CardInst = suite.put_in_hand(m, "SOR_095")
	var event: CardInst = suite.put_in_hand(m, "SOR_126")
	var maz := id == "HMW_002"
	if maz:
		recruit.data = recruit.data.merged({"traits": ["fringe"]}, true)
		extra.data = extra.data.merged({"traits": ["underworld"]}, true)
		var decoy: CardInst = suite.put_in_hand(m, "SOR_095")
		decoy.data = decoy.data.merged({"traits": ["trooper"]}, true)
	if deployed:
		_deploy(suite, m, leader)
		m.active = 0
	var ready: int = m.players[0].ready_resources()
	suite.check(m.do_action({"a": "ability", "uid": leader.uid, "idx": 0}) and leader.exhausted == not deployed
		and m.pending.get("options") == [recruit.uid, extra.uid] and m.submit_choice([recruit.uid]),
		"%s offers only eligible units and pays its printed exhaust cost per face" % id)
	suite.check(recruit.in_play() and recruit.exhausted and event.zone == "hand"
		and m.players[0].ready_resources() == ready - recruit.cost() + 1, "The recruit enters play at a discount of one")
	if maz:
		suite.check(recruit.damage == 0 and recruit.upgrades.size() == 1 and recruit.upgrades[0].name() == "Weakness"
			and leader.has_kw("hidden") == deployed, "Maz grants one Weakness and her deployed face has Hidden")
	else:
		suite.check(recruit.damage == 2 and recruit.upgrades.is_empty(), "Han deals two damage to the unit he plays")


static func _verify_alternate_faces(suite, id: String, deployed: bool) -> void:
	var m: Match = suite.funded_match()
	var leader := _leader(m, id)
	var ally := _fixture_unit(m, 0, false, "")
	var foe := _fixture_unit(m, 1, false, "")
	var other := _fixture_unit(m, 0, false, "")
	var top: CardInst = m.players[0].deck[0]
	var base: CardInst = m.players[0].base
	var enemy_base: CardInst = m.players[1].base
	var ability := {"a": "ability", "uid": leader.uid, "idx": 0}
	if deployed:
		_deploy(suite, m, leader)
		m.active = 0
	match id:
		"LAW_007":
			ally.data["traits"] = ["bounty hunter"]
			foe.damage = 5
			suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": foe.uid}) and foe.zone == "discard",
				"A friendly Bounty Hunter defeats the defender")
			if not deployed:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]) and leader.exhausted,
					"Leader Boba may exhaust to claim his Credit")
			suite.check(m.players[0].credits == 1 and leader.kw("raid") == int(deployed)
				and leader.exhausted == not deployed, "Boba gains one Credit, automatically while deployed")
			m.active = 0
			suite.check(m.do_action({"a": "attack", "uid": other.uid, "target": enemy_base.uid})
				and m.players[0].credits == 1, "Another attacker does not satisfy Boba's printed kill requirement")
		"ASH_005":
			ally.damage = 4
			base.damage = 4
			suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": enemy_base.uid}),
				"Luke reacts after the friendly attack ends")
			if deployed:
				var targets: Array = m.pending.get("options", [])
				suite.check(targets.size() == 2 and base.uid in targets and ally.uid in targets
					and m.submit_choice([base.uid]) and base.damage == 2 and ally.damage == 4, "Deployed Luke can heal two from the attacker or friendly base")
			else:
				suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([1]) and leader.exhausted
					and ally.damage == 3 and base.damage == 4, "Leader Luke may exhaust to heal the attacker by one")
		"ASH_018":
			if deployed:
				suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": foe.uid}) and ally.damage == 2,
					"Grogu reduces the defending enemy by one while a friendly unit attacks")
				m.active = 1
				suite.check(m.do_action({"a": "attack", "uid": foe.uid, "target": other.uid})
					and foe.damage == 7, "Grogu increases a different friendly defender's power by one")
			else:
				suite.check(ability not in m.legal_actions(0) and m.do_action({"a": "attack", "uid": ally.uid, "target": foe.uid})
					and ally.damage == 3, "Undeployed Grogu has no action or combat aura")
		"LAW_012":
			if deployed:
				suite.check(m.do_action({"a": "attack", "uid": leader.uid, "target": enemy_base.uid}) and top.zone == "discard"
					and enemy_base.damage == leader.printed_power() + 1, "Deployed Sebulba mills one on attack and has Raid 1")
			else:
				suite.check(m.do_action(ability) and leader.exhausted and top.zone == "discard"
					and foe.uid not in m.pending.get("options", []) and m.submit_choice([ally.uid]) and ally.kw("raid") == 1,
					"Leader Sebulba mills the top card and gives only the chosen ally Raid 1")
				m._expire("phase")
				suite.check(not ally.has_kw("raid"), "Sebulba's ally Raid expires at phase end")
		"SHD_011":
			if deployed:
				var initial: int = m.players[0].hand.size()
				suite.check(leader.power() == maxi(0, leader.printed_power() - initial), "Deployed Kylo loses one power per card in hand")
				m.players[0].hand.clear()
				suite.check(leader.power() == leader.printed_power(), "An empty hand restores Kylo's full power")
			else:
				var discard: CardInst = m.players[0].hand[0]
				suite.check(m.do_action(ability) and leader.exhausted and m.submit_choice([discard.uid]) and discard.zone == "discard"
					and m.submit_choice([foe.uid]) and foe.power() == 5 and foe.max_hp() == 8,
					"Kylo exhausts and discards to give any selected unit +2/+0")
				m._expire("phase")
				suite.check(foe.power() == 3, "The +2 power lasts one phase")
		"LOF_011":
			ally.data["traits"] = ["jedi"]
			foe.data["traits"] = ["jedi"]
			if deployed:
				suite.check(leader.has_kw("saboteur") and leader.power() == leader.printed_power() + 1,
					"Kit Fisto has Saboteur and +1 power per other friendly Jedi")
				other.data["traits"] = ["jedi"]
				suite.check(leader.power() == leader.printed_power() + 2, "A second friendly Jedi adds another power")
			else:
				suite.check(m.do_action({"a": "attack", "uid": ally.uid, "target": enemy_base.uid}),
					"A friendly Jedi attacks before Kit's action")
				m.active = 0
				var ready: int = m.players[0].ready_resources()
				suite.check(m.do_action(ability) and leader.exhausted and m.submit_choice([foe.uid])
					and foe.damage == 2 and m.players[0].ready_resources() == ready - 1,
					"Kit pays one and exhausts to deal two after a friendly Jedi attack")
	suite.check(m.pending.is_empty(), "%s finishes its printed face" % id)
