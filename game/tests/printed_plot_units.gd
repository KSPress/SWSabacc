extends RefCounted

const RULES := ["SEC_088", "SEC_099", "SEC_140", "SEC_152", "SEC_172", "SEC_203"]


static func run(suite) -> void:
	for id in RULES:
		var ids: Array[String] = [id]
		suite.run_card_case(func():
			_verify(suite, id, false)
			_verify(suite, id, true), ids)


static func _verify(suite, id: String, plot: bool) -> void:
	var m: Match = suite.funded_match()
	var actor: CardInst = suite.put_in_hand(m, id)
	var arena := actor.arena()
	var ally: CardInst = suite.add_unit(m, 0, "SOR_237" if arena == "space" else "SOR_095")
	var enemy: CardInst = suite.add_unit(m, 1, "SOR_237" if arena == "space" else "SOR_095")
	var decoy: CardInst = suite.add_unit(m, 1, "SOR_095")
	enemy.data = enemy.data.merged({"power": 0, "hp": 2 if id == "SEC_088" else 10}, true)
	decoy.exhausted = true
	var top: CardInst = m.players[0].deck[0]
	var after_top: CardInst = m.players[0].deck[1]
	var leader: CardInst = m.players[0].leader
	var enemy_leader: CardInst = m.players[1].leader
	enemy_leader.deployed = true
	m._put_in_play(enemy_leader, "ground", false)
	var ready: int
	if plot:
		m.move_to_resources(0, actor)
		ready = m.players[0].ready_resources()
		suite.check(m.do_action({"a": "deploy"}) and m.pending.get("options") == [actor.uid]
			and m.submit_choice([actor.uid]) and top.zone == "resource" and top.exhausted,
			"%s pays for Plot from resources and replaces itself when the friendly leader deploys" % id)
	else:
		if id == "SEC_099":
			suite.check(m.do_action({"a": "deploy"}), "The leader can deploy before playing the Royal Starship")
			m.active = 0
		ready = m.players[0].ready_resources()
		suite.check(m.do_action({"a": "play", "uid": actor.uid}) and top.zone == "deck", "%s also plays naturally from hand" % id)
	suite.check(actor.in_play() and m.players[0].ready_resources() == ready - actor.cost(),
		"%s enters its arena at the printed cost by either route" % id)
	var base: CardInst = m.players[1].base
	match id:
		"SEC_088":
			suite.check(m.pending.get("min") == 0 and m.submit_choice([enemy.uid])
				and enemy.zone == "discard" and actor.exhausted, "First Light's Ambush can defeat an enemy in the same arena")
			var next := after_top if plot else top
			suite.check(m.pending.get("kind") == "yesno" and m.submit_choice([int(plot)])
				and next.zone == ("hand" if plot else "deck"), "The defeating attack offers the optional draw")
		"SEC_099":
			suite.check(leader.in_play() and leader.kw("raid") == 2 and leader.has_kw("overwhelm")
				and not ally.has_kw("raid") and not ally.has_kw("overwhelm")
				and not enemy_leader.has_kw("overwhelm"), "The Royal Starship grants Raid 2 and Overwhelm only to friendly leader units")
			m.defeat(actor)
			m.pump()
			suite.check(leader.kw("raid") == 0 and not leader.has_kw("overwhelm"), "The Royal Starship's grants end when it leaves")
		"SEC_140":
			suite.check(ally.kw("raid") == 1 and actor.kw("raid") == 0 and enemy.kw("raid") == 0,
				"Hondo grants Raid 1 only to his other allies")
			m.defeat(actor)
			m.pump()
			suite.check(ally.kw("raid") == 0, "Hondo's Raid grant ends after defeat")
		"SEC_152":
			suite.check(m.pending.get("min") == 0 and decoy.uid not in m.pending.get("options", [])
				and m.submit_choice([enemy.uid] if plot else []), "Strike Force X-Wing may choose a ready target only")
			suite.check(enemy.damage == 2 * int(plot), "Strike Force X-Wing deals two only after acceptance")
		"SEC_172":
			suite.check(m.pending.get("min") == 0 and ally.uid in m.pending.get("options", [])
				and actor.uid not in m.pending.get("options", [])
				and m.submit_choice([ally.uid] if plot else []), "Cinta's optional attack may use a ready unit")
			if plot:
				suite.check(m.submit_choice([base.uid]), "The selected ally can attack the opposing base")
			suite.check(base.damage == ally.power() * int(plot) and ally.exhausted == plot,
				"Only the accepted attack deals combat damage")
		"SEC_203":
			suite.check(ally.has_kw("hidden") and not actor.has_kw("hidden") and not enemy.has_kw("hidden")
				and ally.uid not in m.attack_targets(enemy), "Tala hides only other friendly units in their entry phase")
			m.defeat(actor)
			m.pump()
			suite.check(not ally.has_kw("hidden") and ally.uid in m.attack_targets(enemy), "Defeating Tala exposes the ally again")
	suite.check(m.pending.is_empty(), "%s resolves both Plot and the printed effect" % id)
