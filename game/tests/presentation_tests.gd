extends "res://tests/touch_scroll_tests.gd"
var heard: Array = []


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	Save.data = Save.default_data()
	Sabacc.settings["music_volume"] = 0.5
	Sabacc.settings["sfx_volume"] = 0.7
	Progression.ensure_account()
	Sfx.cue_played.connect(func(path): heard.append(path))
	if only == "hangar-duel":
		await _test_hangar_duel_audio()
		print("HANGAR DUEL AUDIO: %d checks, %d failed" % [checks, failures])
		if failures:
			get_tree().quit(1)
			await get_tree().process_frame
		return
	check(Sfx.catalog.get("unused", []).is_empty(), "every supplied sound assigned")
	check(Sfx.catalog["music"].size() == 6, "six music tracks")
	var paths: Array = Sfx.catalog["music"].duplicate()
	for actor in Sfx.catalog["characters"].values():
		for clips in actor.values():
			paths.append_array(clips)
	for clips in Sfx.catalog["effects"].values():
		paths.append_array(clips)
	check(paths.filter(func(path): return "/custom/new/" in path).size() == 63, "all 63 new cues loaded")
	for path in paths:
		var stream = load(path)
		check(stream is AudioStream and stream.get_length() > 0, "decodable audio " + path.get_file())
	var luke := {"name": "Luke Skywalker", "type": "unit", "arena": "ground", "traits": ["force", "jedi"], "aspects": ["heroism"]}
	var villain := {"name": "Darth Vader", "type": "leader", "arena": "ground", "traits": ["force"], "aspects": ["villainy"]}
	check(Sfx.defeat_paths(luke, 0.049) == Sfx.catalog["effects"]["wilhelm"], "ground non-creature Wilhelm below 5 percent")
	check(Sfx.defeat_paths(luke, 0.05) == Sfx.character_paths(luke, "lose"), "5 percent boundary and LOSE on death")
	check(Sfx.character_paths(luke, "DIE") == Sfx.character_paths(luke, "LOSE"), "DIE and LOSE interchangeable")
	for traits in [["creature"], ["vehicle"]]:
		var unit := luke.duplicate(true)
		unit["traits"] = traits
		check(Sfx.defeat_paths(unit, 0.0) != Sfx.catalog["effects"]["wilhelm"], "no Wilhelm for " + str(traits))
		if "vehicle" in traits:
			check(Sfx.defeat_paths(unit, 0.049) == Sfx.catalog["effects"]["vehicle_easter_egg"], "vehicle Minecraft/Creeper 5 percent")
			check(Sfx.defeat_paths(unit, 0.05) != Sfx.catalog["effects"]["vehicle_easter_egg"], "vehicle rare explosion boundary")
	var space := luke.duplicate(true)
	space["arena"] = "space"
	check(Sfx.defeat_paths(space, 0.0) != Sfx.catalog["effects"]["wilhelm"], "space units excluded from Wilhelm")
	check(not Sfx.character_paths(villain, "action").is_empty(), "unlabeled character action clips")
	check(Sfx.character_paths({"name": "Ben Kenobi"}, "played").size() >= 3, "Ben has new and existing Obi-Wan entries")
	var obi := {"name": "Obi-Wan Kenobi"}
	var lines := {}
	for round_number in range(1, 9):
		var path := Sfx.duel_voice_path(obi, round_number)
		lines[path] = true
		check(not path.is_empty() and path != Sfx.duel_voice_path(obi, round_number + 1)
			and Sfx.duel_voice_path(villain, round_number) != Sfx.duel_voice_path(villain, round_number + 1),
			"The duel rotates both actors' clips at round %d" % round_number)
	check(lines.size() >= 4 and lines.has("res://ip/audio/custom/new/ben_kenobi_played_2.mp3"),
		"The duel includes uploaded Ben clips alongside Obi-Wan cues")
	var yoda := {"name": "Yoda", "type": "unit"}
	check(Sfx.entry_paths(yoda, 0.049) == Sfx.character_paths(yoda, "played_rare")
		and Sfx.entry_paths(yoda, 0.05) == Sfx.character_paths(yoda, "played"), "Yoda rare clip uses the five percent boundary")
	var trooper := {"name": "Death Star Stormtrooper", "type": "unit", "traits": ["imperial", "trooper"]}
	check(Sfx.defeat_paths(trooper, 0.049) == Sfx.catalog["effects"]["wilhelm"]
		and not Sfx.defeat_paths(trooper, 0.05).is_empty() and Sfx.defeat_paths(trooper, 0.10).is_empty(),
		"Stormtrooper and Wilhelm cues each get a separate five percent chance")
	var vader_kills := Sfx.character_paths(villain, "kill")
	Sfx.unit_kill(villain)
	check(not vader_kills.is_empty() and heard.back() in vader_kills, "kill event uses the character's kill pool")
	var windu := {"name": "Mace Windu", "type": "leader", "traits": ["force", "jedi"]}
	Sfx.entered(windu)
	check(not Sfx.character_paths(windu, "played").is_empty() and heard.back() in Sfx.character_paths(windu, "played"),
		"Mace Windu leader deployment uses the same PLAYED clip as his unit cards")
	check(not Sfx.character_paths(windu, "lose").is_empty() and Sfx.character_paths(windu, "die") == Sfx.character_paths(windu, "lose"),
		"Mace Windu shares the LOSE clip for defeat and a leader loss")
	check(Sfx.shield_cue(false, 0.0499) == "shield_rare" and Sfx.shield_cue(false, 0.05) == "shield_gain",
		"Fortnite replaces Halo only below five percent")
	check(Sfx.shield_cue(true, 0.0) == "shield_break" and Sfx.shield_cue(true, 1.0) == "shield_break",
		"Shield breaks always use the Break cue")
	Sfx.shield_sound(true)
	check(heard.back() in Sfx.catalog["effects"]["shield_break"], "Shield break audio is playable")
	Sfx.entered(luke)
	check(heard.back() in Sfx.character_paths(luke, "played"), "PLAYED on entry")
	Sfx.entered({"name": "TIE Fighter"})
	check(heard.back() in Sfx.catalog["effects"]["tie_enter"], "TIE token entry")
	check(Sfx.attack_sound({"name": "TIE/ln Fighter"}, "ship") == "tie_shoot", "TIE shooting")
	Sfx.acted(villain)
	check(heard.back() in Sfx.character_paths(villain, "action"), "unlabeled on action")
	var winner := CardInst.new(1, "", villain)
	var loser := CardInst.new(2, "", luke)
	heard.clear()
	Sfx.result_cues(winner, loser, true)
	check(heard[0] in Sfx.catalog["effects"]["villain_win"] and heard[1] in Sfx.character_paths(luke, "lose"), "villain win and losing leader")
	heard.clear()
	Sfx.result_cues(loser, winner, true, ["heroism", "villainy"])
	check(heard[0] in Sfx.catalog["effects"]["hero_win"], "hero victory Cantina")
	check(Sfx.catalog["effects"]["villain_win"] == ["res://ip/audio/custom/imperial_march.mp3"],
		"Villainy victories use the supplied Imperial March")
	check(Sfx.character_paths(villain, "lose").all(func(path): return not path.contains("liar")),
		"Vader never uses the Anakin line")
	for winning_leader in [winner, loser]:
		var losing_leader := loser if winning_leader == winner else winner
		heard.clear()
		Sfx.result_cues(winning_leader, losing_leader, false)
		check(heard.size() == 1 and heard[0] in Sfx.character_paths(losing_leader.data, "lose"), "player defeat has only the losing leader cue")
	Sabacc.set_setting("music_enabled", true)
	var tracks: Array = [Music.current_path]
	for i in 5:
		Music._next_track()
		tracks.append(Music.current_path)
	var unique := {}
	for path in tracks:
		unique[path] = true
	check(unique.size() == 6, "shuffle plays every track before repeating")
	var last := Music.current_path
	Music._next_track()
	check(Music.current_path != last, "no repeat at shuffle boundary")
	check(Music.player.playing and Music.player.volume_db < -24, "music plays softly")
	Sabacc.set_setting("music_enabled", false)
	check(not Music.player.playing, "music toggle stops playback")
	Sabacc.set_setting("music_volume", 0.0)
	Sabacc.set_setting("music_enabled", true)
	check(not Music.player.playing, "zero volume stays silent")
	Sabacc.set_setting("music_enabled", false)
	await _size(540, 960)
	await _go("settings")
	var settings := get_tree().current_scene
	var slider: HSlider = settings._gm
	check(slider.custom_minimum_size.y >= 76, "large GM slider")
	var earned: Array = Cosmetics.state()["earned"].duplicate()
	var at := slider.get_global_rect().position + Vector2(28, slider.size.y / 2)
	await _drag(at, Vector2(slider.size.x - 56, 0))
	check(Cosmetics.state()["gm"], "finger drag right enables GM")
	if only == "visuals":
		await _shot("settings_gm")
	check(Cosmetics.state()["earned"] == earned, "GM preserves earned collection")
	at = slider.get_global_rect().end - Vector2(28, slider.size.y / 2)
	await _drag(at, Vector2(-slider.size.x + 56, 0))
	check(not Cosmetics.state()["gm"], "finger drag left restores progression")
	await _go("customization")
	var gallery := get_tree().current_scene
	var locked := 0
	for tile in gallery._grid.get_children():
		var button: Button = tile.get_child(tile.get_child_count() - 1)
		if button.disabled:
			locked += 1
			check(tile.get_child(0).material != null, "locked preview greyscale")
	check(locked > 0 and locked < gallery._grid.get_child_count(), "earned and locked items both displayed")
	if only == "visuals":
		await _shot("gallery_locked_portrait")
		gallery._kind = "background"
		gallery._populate()
		await _wait(0.5)
		await _shot("backgrounds_portrait")
	for dimensions in [[540, 960], [1280, 720]]:
		await _size(dimensions[0], dimensions[1])
		await _go("menu")
		var scene := get_tree().current_scene
		check(scene._buttons.get_child_count() == 5 and scene._buttons.get_child(0).text == "PLAY", "PLAY replaces both mode entries")
		check(scene._title_box.get_node("Logo").texture == Art.ui_texture("sabacc_title"), "custom title artwork")
		if only == "visuals":
			await _shot("menu_%dx%d" % dimensions)
		await _click(_button(scene, "Customization"))
		check(get_tree().current_scene.scene_file_path.ends_with("customization.tscn"), "menu customization pointer navigation")
	print("PRESENTATION: %d checks, %d failed" % [checks, failures])
	winner = null
	loser = null
	if failures:
		get_tree().quit(1)
		return
	await _go("menu")
	print("EXIT: clicking native Exit button")
	await _click(_button(get_tree().current_scene, "Exit"))
	printerr("FAIL: Exit did not terminate application")
	get_tree().quit(1)


func _test_hangar_duel_audio() -> void:
	var chapter := CardDB.chapter("ep4_ch2_deathstar")
	var run := CampaignRun.start(chapter, "SOR_017", 82)
	var node := CampaignRun.node_by_id(chapter, "boss")
	var config := CampaignRun.match_config(run, chapter, node, {})
	config["first"] = 0
	config["rules"].allow_mulligan = false
	config["rules"].starting_resources = 0
	config["players"][1]["ai"] = false
	await _go("match", {"mode": "campaign", "chapter_id": chapter["id"], "node_id": node["id"], "cfg": config})
	var board := get_tree().current_scene
	await _wait_for_conquest_turn(board)
	var game: Match = board.m
	var expected := []
	for round_number in [1, 2]:
		expected.append(Sfx.duel_voice_path(game.objective.vader.data, round_number))
		expected.append(Sfx.duel_voice_path(game.objective.obi_wan.data, round_number))
	var starts := []
	var dialogue := []
	var on_cue := func(path: String):
		if path in expected:
			dialogue.append(path)
			starts.append(Time.get_ticks_msec())
	Sfx.cue_played.connect(on_cue)
	for round_number in [1, 2]:
		game.round_num = round_number
		game.objective.on_round_end(game)
		await board._drain()
	Sfx.cue_played.disconnect(on_cue)
	check(dialogue == expected and expected[1] != expected[3]
		and not expected.any(func(path): return path.is_empty()), "Real Hangar attacks play both speakers in order and vary Obi-Wan")
	if dialogue != expected:
		return
	for i in range(1, starts.size()):
		var clip: AudioStream = load(dialogue[i - 1])
		check(starts[i] - starts[i - 1] >= (clip.get_length() - 0.09) * 1000.0,
			"The next duel line starts after the previous clip finishes")
	check(not Sfx._voice.playing, "The battle waits for the last duel line to finish")
