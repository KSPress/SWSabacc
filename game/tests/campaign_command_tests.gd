extends SceneTree

var lib := CardLibrary.new()
var failures := 0
var checks := 0


func _init() -> void:
	lib.load_file("res://ip/data/cards.json")
	lib.load_file("res://data/custom_cards.json", true)
	var chapter := _chapter(4, 0)
	var run := CampaignRun.start(chapter, "SEC_015", 41)
	run["base_damage"] = 5
	run["base_hp_bonus"] = 3
	var battle := _match(chapter, "tusken_raid", run)
	var hero: PlayerState = battle.players[0]
	var enemy: PlayerState = battle.players[1]
	_check(hero.base == hero.leader and hero.leader.in_play() and not hero.leader.deployed and hero.base.damage == 5
		and hero.base.max_hp() == CampaignRun.max_base_hp(run, chapter), "Campaign commander keeps run damage and health upgrades")
	_check(enemy.leader == null and enemy.base.zone == "base" and enemy.base.max_hp() > 0,
		"A leaderless encounter retains its actual base")
	_check(battle.objective.check(battle) < 0, "The protected campaign unit is still present")
	battle.deal_damage(hero.base, hero.base.remaining_hp(), enemy.units[0])
	battle.pump()
	_check(battle.winner == 1, "Defeating the player's commander ends the battle")

	chapter = _chapter(5, 1)
	run = CampaignRun.start(chapter, chapter["leader_options"][0], 41)
	battle = _match(chapter, "boss", run)
	_check(battle.players[1].base == battle.players[1].leader and battle.players[1].leader.id == "JTL_009"
		and battle.players[1].leader.in_play() and not battle.players[1].leader.deployed, "The Boba Fett boss starts in the command slot on the leader side")

	chapter = _chapter(1, 2)
	run = CampaignRun.start(chapter, "LOF_016", 41)
	battle = _match(chapter, "boss", run)
	var qui_gon: CardInst = battle.players[0].leader
	qui_gon.damage = 3
	battle.round_num = 2
	battle.objective.on_action_start(battle)
	battle.pump()
	var successor: CardInst = battle.players[0].leader
	_check(successor.id == "LOF_008" and successor == battle.players[0].base and successor.in_play() and not successor.deployed
		and successor.damage == 3 and not qui_gon.in_play() and battle.winner < 0,
		"Obi-Wan takes over without ending the Naboo finale or clearing campaign damage")

	chapter = _chapter(4, 1)
	run = CampaignRun.start(chapter, "SOR_003", 41)
	battle = _match(chapter, "tractor_beam", run)
	var chewbacca: CardInst = battle.players[0].leader
	battle.deal_damage(chewbacca, 12, null)
	var hp := chewbacca.remaining_hp()
	var epic := {"a": "deploy"}
	var action := {"a": "ability", "uid": chewbacca.uid, "idx": 0}
	var player: PlayerState = battle.players[0]
	var recruit := battle._new_inst("SOR_095", 0)
	recruit.zone = "hand"
	player.hand.append(recruit)
	while player.ready_resources() < recruit.cost():
		battle.move_to_resources(0, battle._new_inst("SOR_095", 0))
	_check(chewbacca.power() == 1 and not chewbacca.has_kw("grit") and not chewbacca.has_kw("sentinel")
		and epic not in battle.legal_actions(0) and action in battle.legal_actions(0),
		"Chewbacca can use his leader action while damage has no Grit bonus before deployment")
	_check(battle.trigger_sources().count(chewbacca) == 1 and not battle.events.any(func(e): return e["t"] == "deploy"),
		"Commanders are registered once and do not fire opening deployment events")
	while player.resources.size() < 6:
		battle.move_to_resources(0, battle._new_inst("SOR_095", 0))
	_check(epic not in battle.legal_actions(0), "Chewbacca's Epic Action stays locked at six resources")
	battle.move_to_resources(0, battle._new_inst("SOR_095", 0))
	_check(epic in battle.legal_actions(0) and battle.do_action(epic)
		and chewbacca.deployed and chewbacca.epic_used and chewbacca.has_kw("sentinel")
		and chewbacca.has_kw("grit") and chewbacca.power() == 14 and chewbacca.remaining_hp() == hp + 9
		and battle.players[0].base == chewbacca,
		"At seven resources Chewbacca gains his unit-side keywords, power and nine battle HP in the command slot")
	_check(battle.events.filter(func(e): return e["t"] == "deploy" and e["uid"] == chewbacca.uid).size() == 1
		and battle.command_boost_cost(chewbacca) == -1 and chewbacca.carryover_damage(hp + 12, 0) == 3,
		"Chewbacca deploys once and his extra HP expires when campaign damage carries forward")
	_check(battle.tokens.any(func(token): return token["id"] == "intel"), "The Tractor Beam Controls encounter offers Intel")
	var intel: Dictionary = Tokens.resolve(["intel"])[0]
	_check(intel["effects"] == Tokens.PLAN["effects"], "Campaign Intel draws and bottoms one card")
	print("CAMPAIGN COMMAND: %d checks, %d failed" % [checks, failures])
	quit(1 if failures else 0)


func _chapter(episode: int, index: int) -> Dictionary:
	var path := "res://data/campaign/ep%d.json" % episode
	return JSON.parse_string(FileAccess.get_file_as_string(path))["chapters"][index]


func _match(chapter: Dictionary, node_id: String, run: Dictionary) -> Match:
	var config := CampaignRun.match_config(run, chapter, CampaignRun.node_by_id(chapter, node_id), {})
	config["first"] = 0
	config["rules"].allow_mulligan = false
	config["rules"].starting_resources = 0
	var battle := Match.new()
	battle.setup(lib, config)
	return battle


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
