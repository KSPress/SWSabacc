extends Node

signal changed

var run: ConquestRun
const SIMULATION_LIMIT := 500
var _simulations := {}
var _step_time := 0.0
var _save_time := 0.0
var _display_time := 0.0


func restore() -> void:
	var saved: Dictionary = Save.data.get("conquest", {})
	if run and is_same(saved, run.state):
		return
	_simulations.clear()
	run = null if saved.is_empty() else ConquestRun.new(CardDB.lib, saved)


func start(faction: int, size: int, leader := "", base_aspect := "") -> void:
	if leader not in starter_commanders(faction):
		leader = ConquestGalaxy.FACTIONS[faction]["leader"]
	run = ConquestRun.start(CardDB.lib, faction, size, int(randi()), leader, true, base_aspect)
	_simulations.clear()
	persist()


func starter_commanders(faction: int) -> Array:
	var fallback: String = ConquestGalaxy.FACTIONS[faction]["leader"]
	return ConquestGalaxy.leader_variants(CardDB.lib, faction, "", true).filter(
		func(id): return id == fallback or Progression.owns(id))


func save_slot(slot: int, title: String) -> bool:
	if not run or slot not in [1, 2, 3]:
		return false
	var path := "user://conquest_%d.json" % slot
	var saved := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not saved:
		return false
	saved.store_string(JSON.stringify({"title": title.strip_edges().left(50), "date": Time.get_datetime_string_from_system(), "state": run.state}))
	saved.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


func get_slot(slot: int) -> Dictionary:
	if slot not in [1, 2, 3]:
		return {}
	var path := "user://conquest_%d.json" % slot
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary and parsed.get("state") is Dictionary else {}


func load_slot(slot: int) -> bool:
	var saved := get_slot(slot)
	if saved.is_empty():
		return false
	Save.data["conquest"] = saved["state"]
	restore()
	persist()
	return true


func persist() -> void:
	Save.data["conquest"] = run.state
	Save.write()
	_save_time = 0.0
	changed.emit()


func play_battle(key: String) -> void:
	if not run or run.state["status"] != "active" or not run.state["battles"].has(key):
		return
	var battle: Dictionary = run.state["battles"][key]
	if battle.get("response") in ["pending", "holding"]:
		battle["response"] = "defend"
		persist()
	var world: String = battle["world"]
	Router.go("match", {"mode": "conquest", "battle": key, "title": "Battle for " + ConquestGalaxy.display_name(world),
		"battle_world": world,
		"cfg": run.battle_config(key, true)})


func finish_player_battle(key: String, match_game: Match) -> Dictionary:
	if not run:
		return {}
	var result := run.finish_battle(key, match_game, true)
	if not result.is_empty():
		persist()
	return result


func withdraw_player_battle(key: String, match_game: Match) -> Dictionary:
	if not run:
		return {}
	var result := run.withdraw_player(key, match_game)
	if not result.is_empty():
		persist()
	return result


func _process(delta: float) -> void:
	if not run or run.state["status"] != "active":
		return
	var screen := get_tree().current_scene
	if not screen or screen.name != "GalacticConquest" or Router.params.get("mode") == "conquest":
		_step_time = 0.0
		return
	if not run.incoming_attack().is_empty() or not get_tree().get_nodes_in_group("conquest_pause").is_empty():
		_step_time = 0.0
		return
	_step_time += minf(delta, 0.25)
	_save_time += delta
	_display_time += delta
	if _step_time < 0.12:
		return
	var dirty := run.tick(_step_time)
	_step_time = 0.0
	dirty = _step_bot_battles() or dirty
	if dirty or _save_time >= 3.0:
		persist()
		_display_time = 0.0
	elif _display_time >= 1.0:
		_display_time = 0.0
		changed.emit()


func _step_bot_battles() -> bool:
	var resolved := false
	for key in run.state["battles"].keys():
		var battle: Dictionary = run.state["battles"][key]
		if not battle.has("resolve_at"):
			continue
		if not _simulations.has(key):
			var game := Match.new()
			game.setup(CardDB.lib, run.battle_config(key, false))
			_simulations[key] = {"match": game, "steps": 0}
		var sim: Dictionary = _simulations[key]
		var match_game: Match = sim["match"]
		var remaining := float(battle["resolve_at"]) - float(run.state["time"])
		var fraction := clampf(1.0 - remaining / ConquestRun.BOT_BATTLE_TIME, 0.0, 1.0)
		var allowance := floori(fraction * SIMULATION_LIMIT)
		for i in mini(24, allowance - int(sim["steps"])):
			if match_game.winner >= 0:
				break
			sim["steps"] += 1
			if match_game.round_num >= 25:
				match_game.set_winner(2, "Battle timed out")
			elif not match_game.pending.is_empty():
				AiBot.choose(match_game)
			else:
				AiBot.act(match_game)
		match_game.events.clear()
		if remaining <= 0.0:
			if match_game.winner < 0 and int(sim["steps"]) >= SIMULATION_LIMIT:
				match_game.set_winner(2, "Battle timed out")
			if match_game.winner >= 0:
				run.finish_battle(key, match_game, false)
				_simulations.erase(key)
				resolved = true
	return resolved
