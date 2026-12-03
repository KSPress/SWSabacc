extends Control
## The match board. Drives the Match engine, plays its events as animations,
## and turns touch/mouse input into engine actions:
##   drag a hand card up onto the board  -> play it
##   drag (or tap-then-tap) a unit onto an enemy unit/base -> attack
##   tap leader -> leader action / deploy;  tap resources -> smuggle
##   drag power to attack, tap health for actions, hold the commander to inspect
##   long-press / right-click other cards -> inspect
## Layout reflows live between portrait (stacked arenas) and landscape
## (side-by-side arenas with HUD columns).

const HUMAN := 0

var m: Match
var params: Dictionary = {}
var tokens: Dictionary = {}          # uid -> UnitToken
var busy := false
var portrait := true

var theme_bg: BoardTheme
var board_layer: Control             # tokens live here
var fx_layer: Control
var ui_layer: Control
var hud: Array = []                  # SideHud x2 (index = player)
var hand: HandView
var enemy_hand_label
var pass_btn: SabaccButton
var retreat_btn: SabaccButton
var _conquest_treasury: HBoxContainer
var tray: BoxContainer
var coin: TableTokens.InitiativeCoin
var force_orbs: Array = []
var prompt_bar: PanelContainer
var prompt_label: Label
var prompt_skip: SabaccButton
var prompt_confirm: SabaccButton
var tracker: Label
var log_panel: PanelContainer
var log_text: RichTextLabel
var menu_popup: PanelContainer
var arena_rects: Dictionary = {}     # "ground_0" -> Rect2 (player 0 row) etc.
var _arena_area: Rect2
const PORTRAIT_UNITS_PER_ROW := 4
var arena_bands: Dictionary = {}     # "ground" -> Rect2
var _arena_labels: Dictionary = {}
var _hand_top := 0.0
var _command_slots: Array[Rect2] = [Rect2(), Rect2()]
var _withdrawal_result := {}

var _selected: UnitToken
var _arrow: Fx.TargetArrow
var _target_sel: Array = []
var _choice_open := false
var _result_recorded := false


func _ready() -> void:
	params = Router.params.duplicate()
	var cfg: Dictionary = params.get("cfg", {})
	if cfg.is_empty():
		cfg = QuickMatch.default_config()
		params["mode"] = "quick"
	var player: Dictionary = cfg.get("players", [{}])[0]
	Appearance.set_deck(player.get("leader", ""), player.get("base", ""), player.get("deck", []))
	Appearance.begin_match(cfg["players"])
	theme = UIKit.build_theme()
	Appearance.changed.connect(func(): theme = UIKit.build_theme())
	m = Match.new()
	_build()
	m.setup(CardDB.lib, cfg)
	hud[0].bind(m.players[0])
	hud[1].bind(m.players[1])
	var faces: Array = []
	for ps in m.players:
		if ps.leader:
			faces.append(ps.leader)
		else:
			# leaderless campaign enemies: judge the fleet by their units
			var d: Dictionary = {}
			for c in ps.deck + ps.units:
				if c.card_type() == "unit":
					d = c.data
					break
			faces.append(d)
	theme_bg.set_leaders(faces)
	get_viewport().size_changed.connect(_layout)
	coin.holder = m.initiative
	_layout()
	tracker.text = m.objective.tracker(m)
	Fx.banner(fx_layer, params.get("title", "Battle"), Appearance.color_at(0), m.objective.describe())
	await get_tree().create_timer(Sabacc.anim(0.9)).timeout
	_step()


# ================================================================ build

func _build() -> void:
	theme_bg = BoardTheme.new()
	UIKit.fill_rect(theme_bg)
	add_child(theme_bg)
	var location: String = params.get("theme", "auto")
	theme_bg.setup(location, params.get("mode") == "campaign" or (params.get("mode") == "spotlight" and location != "auto"))
	if params.has("battle_world"):
		theme_bg.set_conquest_world(params["battle_world"])
	board_layer = Control.new()
	UIKit.fill_rect(board_layer)
	board_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board_layer)
	ui_layer = Control.new()
	UIKit.fill_rect(ui_layer)
	ui_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui_layer)
	for i in 2:
		var h := SideHud.new(i, i == HUMAN)
		h.campaign = params.get("mode") in ["campaign", "spotlight"]
		ui_layer.add_child(h)
		h.leader_pressed.connect(_on_leader_pressed)
		h.base_pressed.connect(_on_base_pressed)
		h.fortification_pressed.connect(_on_fortification_pressed)
		h.leader_dragged.connect(_on_leader_dragged)
		h.leader_dropped.connect(_on_leader_dropped)
		h.resources_pressed.connect(_on_resources_pressed)
		h.inspect.connect(func(id, r, inst): InspectOverlay.open(self, id, r, inst))
		hud.append(h)
	for a in ["ground", "space"]:
		var arena_name: String = params.get("arena_names", {}).get(a, a)
		var l := UIKit.aurebesh(arena_name.to_lower(), 20, Color(1, 1, 1, 0.18))
		var l2 := UIKit.label(arena_name.to_upper() + " ARENA", 14, Color(1, 1, 1, 0.3))
		board_layer.add_child(l)
		board_layer.add_child(l2)
		_arena_labels[a] = [l, l2]
	if params.get("reveal_enemy_hand", false):
		var surveillance := SabaccButton.make("Enemy hand", SabaccButton.Style.GHOST)
		surveillance.pressed.connect(_show_surveillance)
		enemy_hand_label = surveillance
	else:
		enemy_hand_label = UIKit.fit_label(UIKit.label("", 16, Sabacc.C_DIM))
	ui_layer.add_child(enemy_hand_label)
	tracker = UIKit.fit_label(UIKit.label("", 18, Appearance.ui_accent(Sabacc.C_GOLD), HORIZONTAL_ALIGNMENT_CENTER))
	tracker.add_theme_constant_override("outline_size", 6)
	tracker.add_theme_color_override("font_outline_color", Color.BLACK)
	ui_layer.add_child(tracker)
	tray = BoxContainer.new()
	tray.add_theme_constant_override("separation", 8)
	ui_layer.add_child(tray)
	coin = TableTokens.InitiativeCoin.new()
	coin.pressed.connect(_on_coin_pressed)
	for i in 2:
		var orb := TableTokens.ForceOrb.new()
		force_orbs.append(orb)
	pass_btn = SabaccButton.make("PASS", SabaccButton.Style.PRIMARY, "", true)
	pass_btn.custom_minimum_size = Vector2(150, 64)
	pass_btn.pressed.connect(_on_pass)
	ui_layer.add_child(pass_btn)
	if params.get("mode") == "conquest":
		retreat_btn = SabaccButton.make("Retreat", SabaccButton.Style.GHOST)
		retreat_btn.disabled = true
		retreat_btn.pressed.connect(_open_retreat)
		ui_layer.add_child(retreat_btn)
		if Conquest.run:
			var run := Conquest.run
			var faction := int(run.state["player"])
			_conquest_treasury = UIKit.conquest_treasury(faction, 0)
			ui_layer.add_child(_conquest_treasury)
			var refresh := func():
				_conquest_treasury.get_node("Amount").text = str(int(run.state["factions"][faction]["credits"]))
				_layout_conquest_treasury()
			Conquest.changed.connect(refresh)
			_conquest_treasury.tree_exiting.connect(func(): Conquest.changed.disconnect(refresh))
			refresh.call()
	var log_btn := SabaccButton.make("", SabaccButton.Style.GHOST, "log")
	log_btn.custom_minimum_size = Vector2(56, 56)
	log_btn.name = "LogBtn"
	log_btn.pressed.connect(_toggle_log)
	ui_layer.add_child(log_btn)
	var menu_btn := SabaccButton.make("", SabaccButton.Style.GHOST, "gear")
	menu_btn.custom_minimum_size = Vector2(56, 56)
	menu_btn.name = "MenuBtn"
	menu_btn.pressed.connect(_open_menu)
	ui_layer.add_child(menu_btn)
	hand = HandView.new()
	ui_layer.add_child(hand)
	hand.card_tapped.connect(_on_hand_tapped)
	hand.card_inspect.connect(func(c): InspectOverlay.open(self, c.card_id, c.get_global_rect(), c.inst))
	hand.card_drag_moved.connect(_on_hand_drag_moved)
	hand.card_dropped.connect(_on_hand_drop)
	# prompt bar for board targeting
	prompt_bar = UIKit.panel(Color(0.02, 0.05, 0.09, 0.92), Appearance.ui_accent(Sabacc.C_GOLD), 12, 10)
	prompt_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ph := HBoxContainer.new()
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_theme_constant_override("separation", 10)
	prompt_bar.add_child(ph)
	prompt_label = UIKit.label("", 19, Sabacc.C_TEXT)
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ph.add_child(prompt_label)
	prompt_confirm = SabaccButton.make("OK", SabaccButton.Style.PRIMARY)
	prompt_confirm.custom_minimum_size = Vector2(90, 48)
	prompt_confirm.pressed.connect(func(): _submit_targets(_target_sel))
	ph.add_child(prompt_confirm)
	prompt_skip = SabaccButton.make("Skip", SabaccButton.Style.GHOST)
	prompt_skip.custom_minimum_size = Vector2(90, 48)
	prompt_skip.pressed.connect(func(): _submit_targets([]))
	ph.add_child(prompt_skip)
	prompt_bar.visible = false
	ui_layer.add_child(prompt_bar)
	# log
	log_panel = UIKit.panel(Color(0.02, 0.04, 0.07, 0.95), Sabacc.C_LINE, 12)
	log_text = RichTextLabel.new()
	log_text.scroll_following = true
	log_text.add_theme_font_size_override("normal_font_size", 16)
	log_panel.add_child(log_text)
	log_panel.visible = false
	ui_layer.add_child(log_panel)
	ui_layer.add_child(coin)
	for orb in force_orbs:
		ui_layer.add_child(orb)
	fx_layer = Control.new()
	UIKit.fill_rect(fx_layer)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)
	_arrow = Fx.TargetArrow.new()
	_arrow.visible = false
	fx_layer.add_child(_arrow)


# ================================================================ layout

func _layout() -> void:
	var vs := get_viewport_rect().size
	portrait = vs.y >= vs.x
	var has_commander: bool = m.players[HUMAN].base.is_commander()
	var enemy_commander: bool = m.players[1].base.is_commander() or hud[1].campaign
	var command_h := clampf(vs.y * 0.17, 70, 212)
	var command_w := minf(vs.x * 0.55, 340.0)
	var arena_area: Rect2
	if portrait:
		var top_inset := 38.0 if _conquest_treasury else 0.0
		var top_h := (command_h + 16.0 if enemy_commander else vs.y * 0.105) + top_inset
		var hud_h := command_h if has_commander else vs.y * 0.1
		var hand_h := vs.y * 0.13
		hud[1].arrange(Rect2(Vector2(10, 8 + top_inset), Vector2(vs.x - 20, top_h - 8 - top_inset)), true)
		hud[0].arrange(Rect2(Vector2(10, vs.y - hand_h - hud_h), Vector2(vs.x - 20, hud_h - 6)), true)
		arena_area = Rect2(Vector2(0, top_h + 34), Vector2(vs.x, vs.y - top_h - hud_h - hand_h - 34 - 70))
		_hand_top = vs.y - hand_h
		hand.card_scale = clampf(vs.x / 4.6 / CardView.PORTRAIT.x, 0.45, 1.0)
		hand.position = Vector2(0, vs.y - hand_h)
		hand.size = Vector2(vs.x, hand_h)
		var row_y := arena_area.end.y + 8
		pass_btn.custom_minimum_size = Vector2(150, 64)
		pass_btn.size = Vector2(150, 64)
		pass_btn.position = Vector2(vs.x - 170, row_y)
		tray.vertical = false
		tray.position = Vector2(12 + TableTokens.InitiativeCoin.SIZE + 16, row_y + 4)
		tracker.position = Vector2(0, top_h + 4)
		tracker.size = Vector2(vs.x, 26)
		enemy_hand_label.position = Vector2(vs.x * 0.7, 97.0 + top_inset if enemy_commander else top_h - 26)
		enemy_hand_label.size = Vector2(vs.x * 0.3 - 10, 24)
		ui_layer.get_node("LogBtn").position = Vector2(vs.x - 236, row_y + 4)
		ui_layer.get_node("MenuBtn").position = Vector2(vs.x - 300, row_y + 4)
		var prompt_left := 24.0 + TableTokens.InitiativeCoin.SIZE
		prompt_bar.position = Vector2(prompt_left, top_h + 32)
		prompt_bar.size = Vector2(vs.x - prompt_left - 12, 70)
		log_panel.position = Vector2(vs.x * 0.05, vs.y * 0.15)
		log_panel.size = Vector2(vs.x * 0.9, vs.y * 0.55)
	else:
		var side_w := clampf(vs.x * 0.17, 220, 420)
		var right_w := clampf(vs.x * 0.13, 190, 320)
		var hand_h := vs.y * 0.2
		hud[1].arrange(Rect2(Vector2(12, 12), Vector2(side_w, vs.y * 0.45)), false)
		hud[0].arrange(Rect2(Vector2(12, vs.y * 0.52), Vector2(side_w, vs.y * 0.45)), false)
		arena_area = Rect2(Vector2(side_w + 30, 50),
			Vector2(vs.x - side_w - right_w - 60, vs.y - hand_h - 60))
		_hand_top = vs.y - hand_h
		hand.card_scale = clampf(hand_h * 1.25 / CardView.PORTRAIT.y, 0.4, 1.0)
		hand.position = Vector2(side_w + 30, vs.y - hand_h)
		hand.size = Vector2(vs.x - side_w - right_w - 60, hand_h)
		var rx := vs.x - right_w - 12
		pass_btn.position = Vector2(rx, vs.y * 0.5 - 32)
		pass_btn.custom_minimum_size.x = right_w
		pass_btn.size = Vector2(right_w, 64)
		tray.vertical = true
		tray.position = Vector2(rx, vs.y * 0.5 + (108 if retreat_btn else 50))
		tracker.position = Vector2(side_w + 30, 12)
		tracker.size = Vector2(arena_area.size.x, 26)
		enemy_hand_label.position = Vector2(rx, 50 if _conquest_treasury else 20)
		enemy_hand_label.size = Vector2(right_w, 24)
		ui_layer.get_node("LogBtn").position = Vector2(rx, vs.y - 80)
		ui_layer.get_node("MenuBtn").position = Vector2(rx + 70, vs.y - 80)
		prompt_bar.position = Vector2(side_w + 30, 44)
		prompt_bar.size = Vector2(arena_area.size.x, 70)
		log_panel.position = Vector2(vs.x * 0.25, vs.y * 0.1)
		log_panel.size = Vector2(vs.x * 0.5, vs.y * 0.7)
	var command_x := (vs.x - command_w) * 0.5
	_layout_conquest_treasury()
	var slot_size := Vector2(command_w, command_h - 6.0)
	for p in 2:
		_command_slots[p] = Rect2()
		var side: SideHud = hud[p]
		var local_base: bool = side.campaign and not m.players[p].leader
		if not m.players[p].base.is_commander() and not local_base:
			continue
		if not portrait:
			_command_slots[p] = side.base_view.get_global_rect()
			continue
		_command_slots[p] = Rect2(Vector2(command_x, _hand_top - command_h if p == HUMAN else side.position.y + 4.0), slot_size)
		if local_base:
			side.base_view.position = _command_slots[p].position - side.position
			side.base_view.size = slot_size
			side.fortification_tab.position = side.base_view.position + Vector2(3, 3)
		var rhs := _command_slots[p].end.x + 6.0 - side.position.x
		var remaining := side.size.x - rhs
		side.res_view.position = Vector2(rhs, 2)
		side.res_view.size = Vector2(remaining, minf(48, command_h * 0.34))
		side.info.position = Vector2(rhs, side.res_view.size.y + 4)
		side.info.size.x = remaining
		side._credit_tokens.position = side.info.position + Vector2(0, 22)
		if p != HUMAN:
			enemy_hand_label.position = side.position + Vector2(rhs, maxf(94.0, command_h * 0.60))
			enemy_hand_label.size.x = remaining
	if retreat_btn:
		var width := minf(command_x - 20, 150.0) if portrait else pass_btn.size.x
		retreat_btn.custom_minimum_size = Vector2(width, 44)
		retreat_btn.size = Vector2(width, 44)
		retreat_btn.position = Vector2(10, _hand_top - maxf(command_h * 0.68, 45)) if portrait else Vector2(pass_btn.position.x, pass_btn.position.y + 84)
	_arena_area = arena_area
	hand.spawn_from = hud[0].global_position + hud[0].size
	coin.position = coin_pos(coin.holder)
	for i in 2:
		var br: Rect2 = hud[i].base_view.get_rect()
		var orb: Control = force_orbs[i]
		orb.position = hud[i].position + br.position + Vector2(br.size.x - orb.size.x - 4, -orb.size.y * 0.35 if i == 0 else br.size.y * 0.3)
		if _command_slots[i].has_area():
			var slot := _command_slots[i]
			orb.position = Vector2(slot.end.x - orb.size.x, slot.position.y if i == HUMAN else slot.end.y - orb.size.y)
	_layout_arenas()
	_position_tokens(false)
	hand.layout()


func _layout_conquest_treasury() -> void:
	if _conquest_treasury:
		_conquest_treasury.reset_size()
		_conquest_treasury.position = Vector2(get_viewport_rect().size.x - _conquest_treasury.size.x - 14, 5)


func _layout_arenas() -> void:
	var arena_area := _arena_area
	var arenas: Array = m.rules.arenas
	arena_bands.clear()
	arena_rects.clear()
	for a in ["ground", "space"]:
		for l in _arena_labels[a]:
			l.visible = false
	if portrait:
		# Allocate vertical space in proportion to row count across both arenas.
		var order := ["space", "ground"] if arenas.size() > 1 else arenas
		var weights := {}
		var total := 0.0
		for a in order:
			for p in [1, 0]:
				var count := _arena_units(p, a).size()
				var weight := maxf(1.0, ceili(count / float(PORTRAIT_UNITS_PER_ROW)))
				weights[a + "_" + str(p)] = weight
				total += weight
		var y := arena_area.position.y
		var row_height := (arena_area.size.y - 12.0 * (order.size() - 1)) / total
		for a in order:
			for p in [1, 0]:
				var key: String = a + "_" + str(p)
				var height: float = row_height * weights[key]
				arena_rects[key] = Rect2(arena_area.position.x, y, arena_area.size.x, height)
				y += height
			arena_bands[a] = arena_rects[a + "_1"].merge(arena_rects[a + "_0"])
			y += 12.0
	else:
		var bands := [[arenas[0], arena_area]]
		if arenas.size() > 1:
			var gw := arena_area.size.x * 0.56
			bands = [["ground", Rect2(arena_area.position, Vector2(gw - 8, arena_area.size.y))],
				["space", Rect2(arena_area.position + Vector2(gw + 8, 0), Vector2(arena_area.size.x - gw - 8, arena_area.size.y))]]
		for band in bands:
			var a: String = band[0]
			var r: Rect2 = band[1]
			arena_bands[a] = r
			arena_rects[a + "_1"] = Rect2(r.position, Vector2(r.size.x, r.size.y / 2.0))
			arena_rects[a + "_0"] = Rect2(r.position + Vector2(0, r.size.y / 2.0), Vector2(r.size.x, r.size.y / 2.0))
	for a in arena_bands:
		var divider: Vector2 = arena_rects[a + "_0"].position
		var ls: Array = _arena_labels[a]
		ls[0].visible = true
		ls[1].visible = true
		if m.rules.single_lane:
			ls[1].text = "BATTLEFIELD · ONE LANE"
		ls[0].position = divider + Vector2(8, -30)
		ls[1].position = divider + Vector2(8, -8)
	board_layer.queue_redraw()
	if not board_layer.draw.is_connected(_draw_board):
		board_layer.draw.connect(_draw_board)


func _draw_board() -> void:
	for a in arena_bands:
		var r: Rect2 = arena_bands[a]
		var col := Color(0.4, 0.7, 1.0, 0.06) if a == "space" else Color(1.0, 0.8, 0.5, 0.06)
		board_layer.draw_rect(r, col)
		board_layer.draw_rect(r, Color(1, 1, 1, 0.08), false, 2.0)
		var y: float = arena_rects[a + "_0"].position.y
		board_layer.draw_line(Vector2(r.position.x + 140, y), Vector2(r.end.x - 20, y), Color(Appearance.color_at(0), 0.25), 2.0)


func _token_scale(arena: String, player: int) -> float:
	var vs := get_viewport_rect().size
	var best := 1.2 if vs.x > 1400 else 1.0
	if m.rules.arenas.size() == 1:
		best = 1.4
	for k in arena_rects:
		if portrait and k != arena + "_" + str(player):
			continue
		var r: Rect2 = arena_rects[k]
		var parts: PackedStringArray = k.split("_")
		var count := _arena_units(int(parts[1]), parts[0]).size()
		var reserved_columns := 4 if portrait and m.rules.arenas.size() > 1 else 3
		var columns := _arena_columns(r, maxi(count, reserved_columns))
		var rows := maxi(1, ceili(count / float(columns)))
		best = minf(best, ((r.size.x - 24.0) / columns - 8.0) / UnitToken.SIZE.x)
		best = minf(best, ((r.size.y - 14.0) / rows - 8.0) / UnitToken.SIZE.y)
	return maxf(0.08, best)


func _arena_columns(rect: Rect2, count: int) -> int:
	if portrait:
		return clampi(count, 1, PORTRAIT_UNITS_PER_ROW)
	return clampi(floori((rect.size.x - 24.0) / (UnitToken.SIZE.x * 0.58 + 8.0)), 1, maxi(1, count))


func _arena_units(player: int, arena: String) -> Array:
	return m.players[player].units_in(arena).filter(
		func(unit): return not unit.is_commander() and not unit.flags.get("campaign_commander_display", false))


func _position_tokens(animate := true) -> void:
	for p in 2:
		var command: CardInst = hud[p].command_token()
		var commander: UnitToken = tokens.get(command.uid) if command else null
		if commander:
			var slot := _command_slots[p]
			var layers := commander.inst.upgrades.any(func(upgrade): return not upgrade.is_token)
			var token_height := UnitToken.SIZE.y if layers else UnitToken.FACE.end.y + 8.0
			var scale_factor := minf((slot.size.x - 6.0) / UnitToken.SIZE.x, (slot.size.y - 2.0) / token_height)
			commander.custom_minimum_size.y = token_height
			commander.size.y = token_height
			commander.scale = Vector2.ONE * scale_factor
			var at := slot.get_center() - (commander.size * 0.5 - UnitToken.FACE_CENTER) * scale_factor
			commander.home_pos = board_layer.get_global_transform().affine_inverse() * at - commander.pivot_offset
			commander.position = commander.home_pos
		for a in m.rules.arenas:
			var key: String = a + "_" + str(p)
			if not arena_rects.has(key):
				continue
			var r: Rect2 = arena_rects[key]
			var sc := _token_scale(a, p)
			var units := _arena_units(p, a)
			var n := units.size()
			var columns := _arena_columns(r, n)
			var rows := ceili(n / float(columns))
			var step := UnitToken.SIZE * sc + Vector2(8, 8)
			var y := r.position.y + (r.size.y - step.y * rows + 8.0) / 2.0
			for i in n:
				var tok: UnitToken = tokens.get(units[i].uid)
				if tok == null:
					continue
				var row := floori(i / float(columns))
				var row_size := mini(columns, n - row * columns)
				var x := r.position.x + (r.size.x - step.x * row_size + 8.0) / 2.0
				tok.scale = Vector2(sc, sc) if not tok._dying else tok.scale
				tok.place(Vector2(x + (i % columns) * step.x, y + row * step.y) - tok.pivot_offset * (1.0 - sc), animate)


# ================================================================ main loop

func _step() -> void:
	if busy:
		return
	busy = true
	while true:
		await _drain()
		_sync()
		Appearance.set_acting_player(m.active)
		if m.is_over():
			busy = false
			_game_over()
			return
		if not m.pending.is_empty():
			var who: int = m.pending["player"]
			if m.players[who].is_ai:
				await get_tree().create_timer(Sabacc.anim(0.3)).timeout
				AiBot.choose(m)
				continue
			busy = false
			_show_pending()
			return
		if m.phase == "action" and m.players[m.active].is_ai:
			await get_tree().create_timer(Sabacc.anim(0.55)).timeout
			AiBot.act(m)
			continue
		break
	busy = false
	_sync()


func _act(a: Dictionary) -> void:
	if busy or not m.can_act(HUMAN):
		return
	_clear_selection()
	var payer: PlayerState = m.players[HUMAN]
	if m.do_action(a.merged({"payment_choices": {"credits": payer.credit_payment_priority,
		"droids": payer.preferred_droid_payments.duplicate()}})):
		_step()


# ================================================================ events -> animation

func _drain() -> void:
	var evs := m.take_events()
	for e in evs:
		match e["t"]:
			"log":
				log_text.append_text(e["text"] + "\n")
			"target_unavailable":
				Fx.banner(fx_layer, e["text"], Sabacc.C_GOLD, "", 22)
			"control":
				_position_tokens()
			"move_arena":
				if portrait:
					_layout_arenas()
				_position_tokens()
			"reveal_top":
				var revealed := m.card(e["uid"])
				if revealed:
					Fx.banner(fx_layer, revealed.name(), Sabacc.C_GOLD, "Revealed from deck")
					await _wait(0.8)
			"enter":
				_ensure_token(m.card(e["uid"]), true)
				if m.card(e["uid"]):
					var played := m.card(e["uid"])
					Sfx.entered(played.data, m.players[1 - played.controller].units)
				_position_tokens()
				Sfx.play("play")
				await _wait(0.18)
			"play":
				await _anim_play(e)
			"upgrade":
				var host: UnitToken = tokens.get(e["on"])
				if host:
					await host.animate_attachment(m.card(e["uid"]))
			"attack", "overwhelm":
				await _anim_attack(m.card(e["a"]), m.card(e["target"]), e["t"] == "attack", int(e.get("duel_round", 0)))
			"damage":
				_anim_damage(m.card(e["uid"]), int(e["n"]), m.card(int(e.get("src", 0))))
				await _wait(0.12)
			"heal":
				var hc := m.card(e["uid"])
				var healed_token: UnitToken = tokens.get(e["uid"])
				if healed_token:
					healed_token.effects.heal()
					healed_token.queue_redraw()
				Fx.float_text(fx_layer, _card_center(hc), "+%d" % int(e["n"]), Sabacc.C_GOOD)
			"shield_break":
				Sfx.shield_sound(true)
				var shielded_token: UnitToken = tokens.get(e["uid"])
				if shielded_token and UnitEffects.sheet("shield_break"):
					shielded_token.effects.break_shield(int(e["remaining"]) > 0)
					shielded_token.queue_redraw()
					await _wait(0.55)
				else:
					Fx.shatter(fx_layer, _card_center(m.card(e["uid"])))
					await _wait(0.15)
			"token":
				if e["kind"] == "shield":
					Sfx.shield_sound()
				var tk: UnitToken = tokens.get(e["on"])
				if tk:
					tk.refresh()
					tk.flash(Appearance.color_at(0) if e["kind"] == "shield" else Sabacc.C_GOLD)
					Fx.float_text(fx_layer, tk.center_global(), e["kind"].capitalize(), Appearance.color_at(0), 26)
					if e["kind"] != "shield":
						Sfx.play("deploy", 1.3)
				await _wait(0.15)
			"buff":
				if e.get("kw") == "shielded":
					Sfx.shield_sound()
				var bt: UnitToken = tokens.get(e["uid"])
				if bt:
					bt.refresh()
					var txt: String = e.get("kw", "").capitalize() if e.has("kw") else "%+d/%+d" % [int(e.get("p", 0)), int(e.get("h", 0))]
					Fx.float_text(fx_layer, bt.center_global(), txt, Sabacc.C_GOLD, 26)
			"defeat":
				var dead := m.card(e["uid"])
				var duel: bool = dead != null and dead.flags.get("story_duelist", false)
				if dead:
					Sfx.defeated(dead.data, dead.arena())
				var killer := m.card(e.get("src", 0))
				if killer and not duel:
					Sfx.unit_kill(killer.data)
				if duel:
					await Sfx.wait_for_voice()
				var dt: UnitToken = tokens.get(e["uid"])
				if dt:
					tokens.erase(e["uid"])
					Sfx.play("defeat")
					Fx.impact(fx_layer, dt.center_global(), Color(1, 0.5, 0.2), true)
					dt.die()
				await _wait(0.25)
			"bounce":
				var bt2: UnitToken = tokens.get(e["uid"])
				if bt2:
					tokens.erase(e["uid"])
					bt2.die()
			"exhaust", "ready":
				var et: UnitToken = tokens.get(e["uid"])
				if et:
					et.refresh()
			"deploy":
				var l := m.card(e["uid"])
				var headline := "%s powers up" % l.name() if l.is_commander() else "%s deploys" % l.name()
				Fx.banner(fx_layer, headline, Sabacc.C_GOLD, "deploy")
				Sfx.play("deploy")
				await _wait(0.5)
			"claim":
				var tok_name: String = e["token"]
				if tok_name == "initiative":
					await coin.fly_to(coin_pos(int(e["p"])), int(e["p"]), true)
					continue
				Fx.float_text(fx_layer, hud[e["p"]].get_global_rect().get_center(), tok_name.capitalize().replace("_", " "), Sabacc.C_GOLD, 34)
				Sfx.play("turn")
				await _wait(0.3)
			"phase":
				if e["phase"] == "action":
					coin.flip_to(false)
					Fx.banner(fx_layer, "Round %d" % int(e["round"]), Appearance.color_at(0), "round")
				else:
					Fx.banner(fx_layer, "Regroup", Sabacc.C_GOLD, "regroup")
				Sfx.play("turn", 0.8)
				await _wait(0.75)
			"turn":
				if e["p"] == HUMAN:
					Sfx.play("turn")
			"pass":
				if not e.get("auto", false):
					Fx.float_text(fx_layer, hud[e["p"]].get_global_rect().get_center(), "Pass", Sabacc.C_DIM, 30)
			"discard":
				pass
			"force":
				force_orbs[int(e["p"])].gather()
				Fx.float_text(fx_layer, force_orbs[int(e["p"])].get_global_rect().get_center(), "The Force is with you", Color(0.7, 0.9, 1.0), 24)
				await _wait(0.6)
			"force_used":
				force_orbs[int(e["p"])].spend()
				await _wait(0.3)
			"ability":
				if m.card(e["uid"]):
					Sfx.acted(m.card(e["uid"]).data)
				var at: UnitToken = tokens.get(e["uid"])
				if at:
					at.flash(Sabacc.C_GOLD)
				Sfx.play("deploy", 1.6)
				await _wait(0.2)
		hud[0].refresh()
		hud[1].refresh()


func _wait(t: float) -> void:
	await get_tree().create_timer(Sabacc.anim(t)).timeout


func _card_center(c: CardInst) -> Vector2:
	if c == null:
		return get_viewport_rect().get_center()
	if tokens.has(c.uid):
		return tokens[c.uid].center_global()
	if c.zone == "base":
		return hud[c.controller].base_view.get_global_rect().get_center()
	return get_viewport_rect().get_center()


func _show_surveillance() -> void:
	var panel := ModalPanel.open(self, 640.0)
	panel.text("Imperial surveillance", 27, Sabacc.C_GOLD)
	if m.players[1].hand.is_empty():
		panel.text("The enemy hand is empty.")
	for card in m.players[1].hand:
		var entry := SabaccButton.make(card.title(), SabaccButton.Style.GHOST)
		entry.pressed.connect(func(): InspectOverlay.open(self, card.id, entry.get_global_rect()))
		panel.add(entry)
	var done := SabaccButton.make("Close")
	done.pressed.connect(panel.close)
	panel.add(done)


func _anim_play(e: Dictionary) -> void:
	var c := m.card(e["uid"])
	if c == null:
		return
	Sfx.play("play")
	# Show the played card large for a beat (enemy plays and all events).
	if e["p"] != HUMAN or c.card_type() == "event":
		var cv := CardView.create(c.id, c)
		cv.draggable = false
		cv.hover_lift = false
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fx_layer.add_child(cv)
		var vs := get_viewport_rect().size
		var sc := clampf(vs.y * 0.34 / CardView.PORTRAIT.y, 0.5, 1.1)
		cv.pivot_offset = cv.size / 2.0
		cv.position = vs / 2.0 - cv.size / 2.0 + Vector2(0, -vs.y * (0.25 if e["p"] != HUMAN else -0.2))
		cv.scale = Vector2(sc * 0.5, sc * 0.5)
		cv.modulate.a = 0.0
		var tw := cv.create_tween().set_parallel(true)
		tw.tween_property(cv, "position", vs / 2.0 - cv.size / 2.0, Sabacc.anim(0.25)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(cv, "scale", Vector2(sc, sc), Sabacc.anim(0.25)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(cv, "modulate:a", 1.0, Sabacc.anim(0.15))
		tw.chain().tween_interval(Sabacc.anim(0.65))
		tw.chain().tween_property(cv, "modulate:a", 0.0, Sabacc.anim(0.2))
		tw.parallel().tween_property(cv, "scale", Vector2(sc * 0.7, sc * 0.7), Sabacc.anim(0.2))
		tw.chain().tween_callback(cv.queue_free)
		await _wait(0.75)


func _anim_attack(a: CardInst, t: CardInst, announce_action := true, duel_round := 0) -> void:
	if a == null or t == null:
		return
	var attacker: UnitToken = tokens.get(a.uid)
	if attacker == null:
		return
	if duel_round > 0:
		await Sfx.wait_for_voice()
		var line := Sfx.duel_voice_path(a.data, duel_round)
		if not line.is_empty():
			Sfx.play_clip(line, "voice")
	elif announce_action:
		Sfx.acted(a.data)
	var target := _card_center(t)
	var defender: UnitToken = tokens.get(t.uid)
	var impact_scale := defender.scale.x if defender else attacker.scale.x
	var attack_style := AttackStyle.of(a)
	var style: String = attack_style["style"]
	var palette: String = attack_style["palette"]
	attacker.z_index = 20
	if style in ["saber", "claw", "melee"]:
		await _anim_close_attack(attacker, target, style, palette, impact_scale)
	else:
		await _anim_burst(attacker, target, style, palette, impact_scale)
	attacker.z_index = 0
	if duel_round > 0:
		await Sfx.wait_for_voice()


func _anim_close_attack(attacker: UnitToken, target: Vector2, style: String, palette: String, impact_scale: float) -> void:
	var start := attacker.position
	var direction := attacker.center_global().direction_to(target)
	var target_position := start + target - attacker.center_global() - direction * 62.0 * attacker.scale.x
	var approach := create_tween()
	approach.tween_property(attacker, "position", target_position, Sabacc.anim(0.22)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await approach.finished

	if style == "saber":
		Sfx.play("swing")
		var slash := CombatSprite.spawn(fx_layer, CombatSprite.slash_sheet(palette), target,
			UnitToken.FACE.size.x * 1.1 * impact_scale, Sabacc.anim(0.40))
		if direction.x < -0.1:
			slash.scale.x = -1.0
		await _wait(0.12)
		Sfx.play("saber_hit")
	elif style == "claw":
		Sfx.play("melee")
		CombatSprite.spawn(fx_layer, "Claw Slash", target, UnitToken.FACE.size.x * 0.82 * impact_scale, Sabacc.anim(0.42))
	else:
		Sfx.play("melee")
		Sfx.play("hit")
	await _wait(0.18)
	var retreat := create_tween()
	retreat.tween_property(attacker, "position", start, Sabacc.anim(0.24)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await retreat.finished


func _anim_burst(attacker: UnitToken, target: Vector2, style: String, palette: String, impact_scale: float) -> void:
	var start := attacker.position
	var direction := attacker.center_global().direction_to(target)
	var side := Vector2(-direction.y, direction.x)
	var paired := style in ["heavy", "ship"]
	var scale_factor := attacker.scale.x
	var ready_position := start + direction * (25.0 if paired else 14.0) * scale_factor
	var aim := create_tween()
	aim.tween_property(attacker, "position", ready_position, Sabacc.anim(0.14))
	await aim.finished

	var muzzle := attacker.center_global() + direction * 42.0 * scale_factor
	var travel := clampf(muzzle.distance_to(target) / 1200.0, 0.16, 0.42)
	var lanes := [-12.0, 12.0] if paired else [0.0]
	var bursts := randi_range(1, 3)
	var sheet := "Bolt " + palette.capitalize()
	var cue := Sfx.attack_sound(attacker.inst.data, style)
	for burst in bursts:
		for lane in lanes.size():
			var offset := side * float(lanes[lane]) * scale_factor
			var impact_offset := side * float(lanes[lane]) * impact_scale
			_launch_bolt(muzzle + offset, target + impact_offset, sheet, cue, travel, scale_factor, impact_scale)
			if lane + 1 < lanes.size():
				await _wait(0.022)
		if burst + 1 < bursts:
			await _wait(0.12)
	await _wait(travel + 0.16)
	var retreat := create_tween()
	retreat.tween_property(attacker, "position", start, Sabacc.anim(0.21)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await retreat.finished


func _launch_bolt(origin: Vector2, target: Vector2, sheet: String, cue: String, travel: float, scale_factor: float, impact_scale: float) -> void:
	Sfx.play(cue)
	var duration := Sabacc.anim(travel)
	var bolt := CombatSprite.spawn(fx_layer, sheet, origin, maxf(62.0, 94.0 * scale_factor),
		duration, (target - origin).angle(), 0.8)
	bolt.free_on_finish = false
	bolt.first_frame = 4
	bolt.last_frame = 8
	var flight := create_tween()
	flight.tween_property(bolt, "global_position", target, duration)
	await flight.finished
	bolt.queue_free()
	CombatSprite.spawn(fx_layer, sheet + " HIT", target, maxf(25.0, UnitToken.FACE.size.x * 0.7 * impact_scale), Sabacc.anim(0.38))
	Sfx.play("hit")


func _anim_damage(c: CardInst, n: int, src: CardInst = null) -> void:
	if c == null:
		return
	var pos := _card_center(c)
	var from := _card_center(src) if src and src != c else Vector2.INF
	Fx.float_text(fx_layer, pos, "-%d" % n, Color(1, 0.25, 0.2), 44 + mini(n, 6) * 3)
	if tokens.has(c.uid):
		var tk: UnitToken = tokens[c.uid]
		tk.flash(Color(1, 0.95, 0.85))
		tk.hit_punch(from)
		tk.refresh()
	elif c.zone == "base":
		hud[c.controller].base_view.hit()


# ================================================================ sync

func _ensure_token(c: CardInst, animate: bool) -> UnitToken:
	if c == null or not c.in_play():
		return null
	if tokens.has(c.uid):
		return tokens[c.uid]
	var tok := UnitToken.create(c)
	tok.command_input = c.is_commander() and c.controller == HUMAN
	board_layer.add_child(tok)
	tokens[c.uid] = tok
	Fx.light_targets.append(tok)
	tok.pressed.connect(_on_token_pressed)
	tok.inspect_requested.connect(func(t): InspectOverlay.open(self, t.inst.id, t.get_global_rect(), t.inst))
	tok.drag_started.connect(_on_token_drag_start)
	tok.drag_moved.connect(_on_token_drag_moved)
	tok.drag_released.connect(_on_token_drag_released)
	if tok.command_input:
		tok.command_action_requested.connect(_on_command_action_requested)
	var sc := _token_scale(c.zone, c.controller)
	tok.scale = Vector2(sc, sc)
	if animate and not c.is_commander():
		tok.pop_in()
		create_tween().tween_property(tok, "scale", Vector2(sc, sc), Sabacc.anim(0.4)).set_trans(Tween.TRANS_BACK)
	return tok


func _register_lights() -> void:
	var list: Array = tokens.values()
	for h in hud:
		list.append(h.base_view)
		list.append(h.leader_view)
	Fx.light_targets = list


func _sync() -> void:
	_register_lights()
	var alive := {}
	for u in m.all_units():
		alive[u.uid] = true
		var tok := _ensure_token(u, false)
		if tok:
			tok.refresh()
	for uid in tokens.keys():
		if not alive.has(uid):
			var t: UnitToken = tokens[uid]
			tokens.erase(uid)
			t.die()
	if portrait:
		_layout_arenas()
	_position_tokens()
	# hand
	var playable := {}
	var unit_play := {}
	var pilot_play := {}
	var costs := {}
	var legal := m.legal_actions(HUMAN)
	for a in legal:
		if a["a"] in ["play", "pilot", "play_alt"]:
			playable[a["uid"]] = true
		if a["a"] == "play":
			unit_play[a["uid"]] = true
		elif a["a"] == "pilot":
			pilot_play[a["uid"]] = true
	for c in m.players[HUMAN].hand:
		costs[c.uid] = m.play_cost(HUMAN, c)
		if pilot_play.has(c.uid) and not unit_play.has(c.uid):
			costs[c.uid] = m.play_cost(HUMAN, c, false, {"piloting": true})
	hand.sync(m.players[HUMAN].hand, playable, costs)
	# highlights
	var can_attack := {}
	var commander_attack_ready := false
	for a in legal:
		if a["a"] == "attack" and a["uid"] == m.players[HUMAN].base.uid:
			commander_attack_ready = true
		if a["a"] == "deploy" and m.players[HUMAN].base.is_commander():
			can_attack[int(a.get("uid", m.players[HUMAN].base.uid))] = true
		elif a["a"] in ["attack", "ability"] and a.has("uid"):
			can_attack[a["uid"]] = true
	for uid in tokens:
		var t2: UnitToken = tokens[uid]
		t2.command_attack_ready = t2.command_input and commander_attack_ready
		if t2 == _selected:
			continue
		t2.highlight = UnitToken.Hi.CAN_ACT if can_attack.has(uid) and m.pending.is_empty() else UnitToken.Hi.NONE
	var lv: SideHud.LeaderView = hud[HUMAN].leader_view
	lv.actionable = false
	lv.pilot_actionable = false
	for a in legal:
		if a["a"] == "deploy_pilot":
			lv.pilot_actionable = true
		if a["a"] in ["deploy", "deploy_pilot"] or (a["a"] == "ability" and m.players[HUMAN].leader and a["uid"] == m.players[HUMAN].leader.uid):
			lv.actionable = true
	hud[0].refresh()
	hud[1].refresh()
	for player in 2:
		var force: TableTokens.ForceOrb = force_orbs[player]
		if m.players[player].force_token and not force.active:
			force.gather()
		elif not m.players[player].force_token and force.active:
			force.spend()
	hud[1].base_view.targetable = false
	hud[0].base_view.targetable = false
	# controls
	var my_turn := m.can_act(HUMAN)
	pass_btn.disabled = not my_turn
	if retreat_btn:
		var route := Conquest.run.withdrawal_plan(params["battle"]) if Conquest.run else []
		retreat_btn.disabled = not my_turn or route.is_empty()
		retreat_btn.tooltip_text = "No available route to a friendly planet." if route.is_empty() else "Withdraw to %s." % ConquestGalaxy.display_name(route.back())
	pass_btn.breathe = my_turn
	pass_btn.text = ("END TURN" if m.rules.turn_mode == RuleSet.TurnMode.BURST else "PASS") if my_turn else "ENEMY…"
	if not m.pending.is_empty() and m.pending["player"] == HUMAN:
		pass_btn.text = "CHOOSE"
	_rebuild_tray(legal)
	var can_claim := false
	for a in legal:
		if a["a"] == "claim" and a["token"] == "initiative":
			can_claim = true
	coin.claimable = can_claim
	enemy_hand_label.text = "Enemy hand: %d" % m.players[1].hand.size()
	if params.get("reveal_enemy_hand", false):
		var names := PackedStringArray()
		for card in m.players[1].hand:
			names.append(card.title())
		enemy_hand_label.tooltip_text = "\n".join(names)
	tracker.text = "%s   ·   Round %d   ·   Initiative: %s" % [m.objective.tracker(m), m.round_num, "You" if m.initiative == HUMAN else "Enemy"]


func _rebuild_tray(legal: Array) -> void:
	for c in tray.get_children():
		tray.remove_child(c)
		c.queue_free()
	for tk in m.tokens:
		if tk["id"] == "initiative":
			continue
		var claimable := false
		for a in legal:
			if a["a"] == "claim" and a["token"] == tk["id"]:
				claimable = true
		var claimed_by: int = m.tokens_claimed.get(tk["id"], -1)
		var art := TableTokens.texture(tk["id"])
		if art:
			var tb := TableTokens.TokenButton.new()
			tb.tex = art
			tb.label = tk.get("name", tk["id"])
			tb.claimable = claimable
			tb.claimed = claimed_by >= 0
			tb.tooltip_text = tk.get("desc", "")
			var tid: String = tk["id"]
			tb.pressed.connect(func(): _act({"a": "claim", "token": tid}))
			tray.add_child(tb)
			continue
		var b := SabaccButton.make(tk.get("name", tk["id"]), SabaccButton.Style.GOLD)
		b.wrap_text = false
		b.custom_minimum_size = Vector2(150 if portrait else 0, 52)
		b.disabled = not claimable
		b.tooltip_text = tk.get("desc", "")
		if claimed_by >= 0:
			b.text = "%s ✓" % tk.get("name", "")
		var id: String = tk["id"]
		b.pressed.connect(func(): _act({"a": "claim", "token": id}))
		tray.add_child(b)
		b.add_theme_font_size_override("font_size", 18)
		b.autowrap_mode = TextServer.AUTOWRAP_OFF


# ================================================================ human input

func _on_pass() -> void:
	_act({"a": "pass"})


func _legal_for(uid: int, kind: String) -> Array:
	var out: Array = []
	for a in m.legal_actions(HUMAN):
		if a["a"] == kind and int(a.get("uid", -1)) == uid:
			out.append(a)
	return out


func _on_hand_drag_moved(card: CardView, at: Vector2) -> void:
	card.selected = at.y < _hand_top - 30 and card.playable
	if card.inst and card.inst.data.has("pilot"):
		_show_pilot_targets(card.inst, "pilot")


func _show_pilot_targets(pilot: CardInst, action: String) -> void:
	_clear_pilot_targets()
	if busy or _legal_for(pilot.uid, action).is_empty():
		return
	for host in Effects.upgrade_targets(m, HUMAN, pilot, true):
		if tokens.has(host.uid):
			tokens[host.uid].highlight = UnitToken.Hi.TARGET


func _clear_pilot_targets() -> void:
	for token in tokens.values():
		if token.highlight == UnitToken.Hi.TARGET:
			token.highlight = UnitToken.Hi.NONE


func _unit_at_drop(at: Vector2) -> CardInst:
	for token: UnitToken in tokens.values():
		if Rect2(Vector2.ZERO, UnitToken.SIZE).has_point(token.get_global_transform().affine_inverse() * at):
			return token.inst
	return null


func _drop_pilot(pilot: CardInst, host: CardInst, action: String, at: Vector2) -> bool:
	if host and not busy and not _legal_for(pilot.uid, action).is_empty() and host in Effects.upgrade_targets(m, HUMAN, pilot, true):
		_act({"a": action, "uid": pilot.uid, "target": host.uid})
		return true
	Fx.float_text(fx_layer, at, "Choose an eligible friendly Vehicle", Sabacc.C_GOLD, 18)
	return false


func _on_leader_dragged(h: SideHud, _at: Vector2) -> void:
	if h.player_idx == HUMAN and m.players[HUMAN].leader:
		_show_pilot_targets(m.players[HUMAN].leader, "deploy_pilot")


func _on_leader_dropped(h: SideHud, at: Vector2) -> void:
	if h.player_idx != HUMAN:
		return
	_clear_pilot_targets()
	var leader: CardInst = m.players[HUMAN].leader
	if leader:
		_drop_pilot(leader, _unit_at_drop(at), "deploy_pilot", at)


func _on_hand_tapped(card: CardView) -> void:
	if not _show_alt_payment(card) and not _show_pilot_options(card):
		InspectOverlay.open(self, card.card_id, card.get_global_rect(), card.inst)


func _show_alt_payment(card: CardView) -> bool:
	if card.inst == null:
		return false
	var uid := card.inst.uid
	var alternate := _legal_for(uid, "play_alt")
	if alternate.is_empty():
		return false
	var options: Array = []
	var normal := _legal_for(uid, "play")
	if not normal.is_empty():
		options.append(["Pay %d resources" % m.play_cost(HUMAN, card.inst), normal[0]])
	options.append(["Discard a Cunning card", alternate[0]])
	options.append(["Inspect", {"inspect": uid}])
	_popup_menu(card.get_global_rect(), options)
	return true


func _show_pilot_options(card: CardView) -> bool:
	if card.inst == null or not card.inst.data.has("pilot"):
		return false
	var uid := card.inst.uid
	var pilots := _legal_for(uid, "pilot")
	if pilots.is_empty():
		return false
	var opts: Array = []
	var plays := _legal_for(uid, "play")
	if not plays.is_empty():
		opts.append(["Play as unit (%d)" % m.play_cost(HUMAN, card.inst), plays[0]])
	opts.append(["Play as Pilot (%d)" % m.play_cost(HUMAN, card.inst, false, {"piloting": true}), pilots[0]])
	opts.append(["Inspect", {"inspect": uid}])
	_popup_menu(card.get_global_rect(), opts)
	return true


func _on_hand_drop(card: CardView, at: Vector2) -> void:
	card.selected = false
	if card.inst and card.inst.data.has("pilot"):
		_clear_pilot_targets()
		var host := _unit_at_drop(at)
		if host and not busy and m.can_act(HUMAN):
			card.spring_home()
			_drop_pilot(card.inst, host, "pilot", at)
			return
	var uid: int = card.get_meta("uid")
	if card.inst and card.inst.has_kw("fortify") and hud[HUMAN].base_view.get_global_rect().has_point(at):
		card.spring_home()
		if not _legal_for(uid, "play").is_empty():
			_act({"a": "play", "uid": uid, "target": m.players[HUMAN].base.uid})
		return
	if at.y < _hand_top - 30 and card.playable and m.can_act(HUMAN):
		if _show_alt_payment(card) or _show_pilot_options(card):
			card.spring_home()
			return
		var removed := hand.remove_card(uid)
		if removed:
			# fly into the arena then vanish; the token/event animation takes over
			var tw := removed.create_tween().set_parallel(true)
			tw.tween_property(removed, "scale", removed.scale * 0.4, Sabacc.anim(0.18))
			tw.tween_property(removed, "modulate:a", 0.0, Sabacc.anim(0.18))
			tw.chain().tween_callback(removed.queue_free)
		_act({"a": "play", "uid": uid})
	else:
		if at.y < _hand_top - 30 and not card.playable:
			Fx.float_text(fx_layer, at, "Can't play that now", Sabacc.C_EMPIRE, 24)
		card.spring_home()


func _on_token_pressed(tok: UnitToken) -> void:
	# Answering a board-target prompt?
	if prompt_bar.visible and not m.pending.is_empty():
		_toggle_target(tok.inst.uid)
		return
	if tok.command_input:
		return
	if not m.can_act(HUMAN):
		InspectOverlay.open(self, tok.inst.id, tok.get_global_rect(), tok.inst)
		return
	if _selected and tok.inst.controller != HUMAN:
		_try_attack(_selected, tok.inst.uid)
		return
	var attacks := _legal_for(tok.inst.uid, "attack")
	var abilities := _legal_for(tok.inst.uid, "ability")
	if not abilities.is_empty():
		_unit_menu(tok, not attacks.is_empty(), abilities)
		return
	if not attacks.is_empty():
		_select_attacker(tok)
		return
	InspectOverlay.open(self, tok.inst.id, tok.get_global_rect(), tok.inst)


func _show_commander_actions(tok: UnitToken) -> void:
	var legal := m.legal_actions(HUMAN)
	var options: Array = []
	for source in [tok.inst] + tok.inst.upgrades:
		var actions: Array = source.abilities_with("action")
		for i in actions.size():
			var act := {"a": "ability", "uid": source.uid, "idx": i}
			var label: String = actions[i].get("text", "Leader action")
			var reason := "" if act in legal else "Unavailable this action"
			options.append([label if source == tok.inst else "%s · %s" % [source.name(), label], act, reason])
	var cost := m.command_boost_cost(tok.inst)
	if cost >= 0:
		var strength: Dictionary = tok.inst.data["leader_unit"]
		var epic := {"a": "deploy"}
		var resources: int = m.players[HUMAN].resources.size()
		var reason := ""
		if epic not in legal:
			reason = "%d/%d resources" % [resources, cost] if resources < cost else "Wait for your action"
		options.append(["Epic Action · %d base power, +%d battle HP" % [strength["power"], strength["hp"]], epic, reason])
	options.append_array(_support_options())
	var available := options.filter(func(option): return option.size() < 3 or str(option[2]).is_empty())
	if available.size() == 1 and available[0][1].get("a") == "ability" and available[0][1].get("uid") == tok.inst.uid:
		_act(available[0][1])
		return
	if options.is_empty():
		options.append(["Leader action", {}, "No action available"])
	_popup_menu(tok.get_global_rect(), options)


func _on_command_action_requested(tok: UnitToken) -> void:
	if not m.pending.is_empty():
		_on_token_pressed(tok)
	elif not busy and m.can_act(HUMAN):
		_show_commander_actions(tok)


func _select_attacker(tok: UnitToken) -> void:
	_clear_selection()
	_selected = tok
	tok.highlight = UnitToken.Hi.SELECTED
	Sfx.play("click")
	var targets := m.attack_targets(tok.inst)
	for uid in targets:
		if tokens.has(uid):
			tokens[uid].highlight = UnitToken.Hi.HOSTILE_TARGET
		elif uid == m.players[1].base.uid:
			hud[1].base_view.targetable = true


func _clear_selection() -> void:
	if _selected and is_instance_valid(_selected):
		_selected.highlight = UnitToken.Hi.NONE
	_selected = null
	for uid in tokens:
		if tokens[uid].highlight in [UnitToken.Hi.HOSTILE_TARGET, UnitToken.Hi.SELECTED]:
			tokens[uid].highlight = UnitToken.Hi.NONE
	hud[1].base_view.targetable = false
	_arrow.visible = false


func _try_attack(tok: UnitToken, target_uid: int) -> void:
	if target_uid in m.attack_targets(tok.inst):
		_act({"a": "attack", "uid": tok.inst.uid, "target": target_uid})
	else:
		Fx.float_text(fx_layer, tok.center_global(), "Invalid target", Sabacc.C_EMPIRE, 24)
		_clear_selection()


func _on_token_drag_start(tok: UnitToken) -> void:
	if not m.can_act(HUMAN) or tok.inst.controller != HUMAN or _legal_for(tok.inst.uid, "attack").is_empty():
		return
	_select_attacker(tok)
	_arrow.from = tok.power_badge_global() if tok.command_input else tok.center_global()
	_arrow.to = _arrow.from
	_arrow.color = Sabacc.C_EMPIRE
	_arrow.visible = true


func _on_token_drag_moved(tok: UnitToken, at: Vector2) -> void:
	if _arrow.visible and _selected == tok:
		_arrow.from = tok.power_badge_global() if tok.command_input else tok.center_global()
		_arrow.to = at
		_arrow.color = Sabacc.C_GOLD if _target_at(at) >= 0 else Sabacc.C_EMPIRE


func _on_token_drag_released(tok: UnitToken, at: Vector2) -> void:
	if not _arrow.visible or _selected != tok:
		return
	_arrow.visible = false
	var t := _target_at(at)
	if t >= 0:
		_try_attack(tok, t)
	else:
		_clear_selection()


func _target_at(at: Vector2) -> int:
	if _selected == null:
		return -1
	var legal := m.attack_targets(_selected.inst)
	for uid in tokens:
		var tk: UnitToken = tokens[uid]
		if uid in legal and tk.get_global_rect().has_point(at):
			return uid
	var b: CardInst = m.players[1].base
	if b.uid in legal and hud[1].base_view.get_global_rect().has_point(at):
		return b.uid
	return -1


func _on_base_pressed(h: SideHud) -> void:
	var b: CardInst = m.players[h.player_idx].base
	if prompt_bar.visible and not m.pending.is_empty():
		_toggle_target(b.uid)
		return
	if _selected and h.player_idx != HUMAN:
		_try_attack(_selected, b.uid)
		return
	if h.player_idx == HUMAN:
		var can_peek := b.abilities_with("constant").any(func(ability): return ability.get("flag") == "peek_own_deck")
		var opts: Array = []
		for source in [b] + b.upgrades:
			var abilities: Array = source.abilities_with("action")
			var legal: Array = _legal_for(source.uid, "ability")
			for i in abilities.size():
				var action := {"a": "ability", "uid": source.uid, "idx": i}
				var reason := ""
				if action not in legal:
					reason = "Epic Action already used" if abilities[i].get("epic", false) and source.epic_used else "Unavailable this action"
				var label: String = abilities[i].get("text", "Base action")
				opts.append([label if source == b else "%s · %s" % [source.name(), label], action, reason])
		if not opts.is_empty() or can_peek:
			if can_peek and not m.players[HUMAN].deck.is_empty():
				opts.append(["Look at top card", {"inspect": m.players[HUMAN].deck[0].uid}])
			opts.append(["Inspect base", {"inspect": b.uid}])
			_popup_menu(h.base_view.get_global_rect(), opts)
			return
	InspectOverlay.open(self, b.id, h.base_view.get_global_rect(), b)


func _on_fortification_pressed(h: SideHud, rect: Rect2) -> void:
	if (prompt_bar.visible and not m.pending.is_empty()) or (_selected and h.player_idx != HUMAN):
		_on_base_pressed(h)
		return
	var base: CardInst = m.players[h.player_idx].base
	if base.upgrades.is_empty():
		return
	var opts: Array = []
	for up in base.upgrades:
		opts.append(["Inspect %s" % up.name(), {"inspect": up.uid}])
		if h.player_idx != HUMAN:
			continue
		if base.abilities_with("constant").any(func(ability):
			return ability.get("flag") == "peek_own_deck" and ability.get("grant_source", 0) == up.uid):
			if not m.players[HUMAN].deck.is_empty():
				opts.append(["Look at top card", {"inspect": m.players[HUMAN].deck[0].uid}])
		for source in [up, base]:
			var abilities: Array = source.abilities_with("action")
			var legal := _legal_for(source.uid, "ability")
			for i in abilities.size():
				if source == base and abilities[i].get("grant_source", 0) != up.uid:
					continue
				var action := {"a": "ability", "uid": source.uid, "idx": i}
				opts.append([abilities[i].get("text", up.name()), action, "" if action in legal else "Unavailable this action"])
	_popup_menu(rect, opts)


func _on_leader_pressed(h: SideHud) -> void:
	var l: CardInst = m.players[h.player_idx].leader
	if l == null:
		return
	if h.player_idx != HUMAN:
		InspectOverlay.open(self, l.id, h.leader_view.get_global_rect(), l)
		return
	var options := _leader_options(l)
	options.append_array(_support_options())
	_popup_menu(h.leader_view.get_global_rect(), options)


func _support_options() -> Array:
	var support: CardInst = m.players[HUMAN].support_leader
	if not support:
		return []
	var options := _leader_options(support)
	for option in options:
		option[0] = "%s · %s" % [support.name(), option[0]]
	return options


## Every leader ability, usable ones first; others greyed with the reason.
## Entry: [label, action-dict, disabled-reason ("" = enabled)].
func _leader_options(l: CardInst) -> Array:
	var opts: Array = []
	var legal := m.legal_actions(HUMAN)
	var my_turn := m.can_act(HUMAN)
	var ps: PlayerState = m.players[HUMAN]
	if not l.deployed:
		var acts := l.abilities_with("action")
		for i in acts.size():
			var ab: Dictionary = acts[i]
			var act := {"a": "ability", "uid": l.uid, "idx": i}
			var ok := false
			for la in legal:
				if la["a"] == "ability" and la["uid"] == l.uid and int(la["idx"]) == i:
					ok = true
			var why := ""
			if not ok:
				var cost: Dictionary = ab.get("cost", {})
				if not my_turn:
					why = "wait for your action"
				elif cost.get("exhaust", false) and l.exhausted:
					why = "leader is exhausted"
				elif ps.ready_resources() < int(cost.get("resources", 0)):
					why = "needs %d ready resource(s)" % int(cost.get("resources", 0))
				else:
					why = "can't be paid right now"
			opts.append([ab.get("text", "Leader action"), act, why])
		# printed actions the engine can't run yet
		for line in str(l.data.get("text", "")).split("\n"):
			if line.strip_edges().begins_with("Action [") and not _has_compiled(acts, line):
				opts.append([line.strip_edges(), {}, "not automated yet"])
		var epic := int(l.data.get("epic_cost", 0))
		var deployment := {"a": "deploy"} if l == ps.leader else {"a": "deploy", "uid": l.uid}
		var deploy_ok := deployment in legal
		var dwhy := ""
		if not deploy_ok:
			if l.epic_used:
				dwhy = "Epic Action already used"
			elif not my_turn:
				dwhy = "wait for your action"
			else:
				dwhy = "needs %d resources (you have %d)" % [epic, ps.resources.size()]
		opts.append(["Epic Action: deploy %s" % l.name(), deployment, dwhy])
		if l.data.has("pilot"):
			var pilot := {"a": "deploy_pilot", "uid": l.uid}
			var flip: bool = l.data["pilot"].has("flip_cost")
			opts.append(["%s as Pilot" % ("Flip" if flip else "Deploy"), pilot,
				"" if pilot in legal else "Requires an eligible Vehicle and available action"])
	elif l.is_pilot_upgrade():
		for i in l.abilities_with("action").size():
			var action := {"a": "ability", "uid": l.uid, "idx": i}
			opts.append([l.abilities_with("action")[i].get("text", "Pilot action"), action,
				"" if action in legal else "Unavailable this action"])
	else:
		opts.append(["%s is deployed — tap the unit on the board to attack or use its abilities" % l.name(), {}, "deployed"])
	opts.append(["Inspect leader", {"inspect": l.uid}, ""])
	return opts


func _has_compiled(acts: Array, line: String) -> bool:
	var printed := line.replace(" (paying its cost)", "").strip_edges()
	for ab in acts:
		if str(ab.get("text", "")).replace(" (paying its cost)", "").strip_edges() == printed:
			return true
	return false


func _on_resources_pressed(h: SideHud) -> void:
	if h.player_idx != HUMAN:
		return
	var opts: Array = []
	var payer: PlayerState = m.players[HUMAN]
	if m.can_act(HUMAN):
		if payer.spendable_credits() > 0:
			opts.append(["Use ready resources before Credits", {"payment_credits": 0}])
		for amount in range(1, payer.spendable_credits() + 1):
			opts.append(["Spend up to %d Credit%s first%s" % [amount, "s" if amount != 1 else "",
				" (selected)" if amount == payer.credit_payment_priority else ""], {"payment_credits": amount}])
		for droid in m.payment_droids(HUMAN):
			var selected: bool = droid.uid in payer.preferred_droid_payments
			opts.append(["%s %s for resource payments" % ["Deselect" if selected else "Select", droid.name()], {"payment_droid": droid.uid}])
	for a in m.legal_actions(HUMAN):
		if a["a"] == "smuggle":
			var c := m.card(a["uid"])
			opts.append(["Smuggle %s (%d)" % [c.name(), m.play_cost(HUMAN, c, true)], a])
		elif a["a"] == "play" and m.card(a["uid"]).zone == "discard":
			var c := m.card(a["uid"])
			opts.append(["Play %s from discard (%d)" % [c.name(), m.play_cost(HUMAN, c, false, m.discard_play_options(HUMAN, c))], a])
		elif a["a"] == "ability" and m.card(a["uid"]).zone == "discard":
			var c := m.card(a["uid"])
			var ability: Dictionary = c.abilities_with("action")[int(a["idx"])]
			opts.append(["%s · %s" % [c.name(), ability["text"]], a])
	if opts.is_empty():
		Fx.float_text(fx_layer, h.res_view.get_global_rect().get_center(), "%d ready / %d resources" % [m.players[HUMAN].ready_resources(), m.players[HUMAN].resources.size()], Sabacc.C_COST, 22)
		return
	_popup_menu(h.res_view.get_global_rect(), opts)


func _unit_menu(tok: UnitToken, can_attack: bool, abilities: Array) -> void:
	var opts: Array = []
	if can_attack:
		opts.append(["Attack", {"select": tok.inst.uid}])
	for a in abilities:
		var source := m.card(a["uid"])
		var ab: Dictionary = source.abilities_with("action")[int(a["idx"])]
		var label: String = ab.get("text", "Action")
		opts.append([label if source == tok.inst else "%s · %s" % [source.name(), label], a])
	opts.append(["Inspect", {"inspect": tok.inst.uid}])
	_popup_menu(tok.get_global_rect(), opts)


func _popup_menu(anchor: Rect2, opts: Array) -> void:
	if menu_popup:
		menu_popup.queue_free()
	menu_popup = UIKit.panel(Color(0.03, 0.06, 0.1, 0.97), Appearance.ui_accent(Sabacc.C_GOLD), 12, 12)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var vs := get_viewport_rect().size
	if (opts.size() + 1) * 62 > vs.y * 0.7:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(minf(vs.x * 0.85, 480), vs.y * 0.7)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(v)
		menu_popup.add_child(scroll)
	else:
		menu_popup.add_child(v)
	for o in opts:
		var why: String = o[2] if o.size() > 2 else ""
		var label := str(o[0]) if why == "" else "%s\n(%s)" % [o[0], why]
		var b := SabaccButton.make(label, SabaccButton.Style.GOLD if not o[1].has("inspect") else SabaccButton.Style.GHOST)
		b.disabled = why != ""
		b.add_theme_font_size_override("font_size", 17)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(minf(vs.x * 0.8, 460), 54)
		var act: Dictionary = o[1]
		b.pressed.connect(func():
			menu_popup.queue_free()
			menu_popup = null
			if act.has("inspect"):
				var ci := m.card(act["inspect"])
				InspectOverlay.open(self, ci.id, anchor, ci)
			elif act.has("select"):
				_select_attacker(tokens[act["select"]])
			elif act.has("retreat"):
				_confirm_retreat()
			elif act.has("payment_credits"):
				m.players[HUMAN].credit_payment_priority = act["payment_credits"]
			elif act.has("payment_droid"):
				var preferences: Array = m.players[HUMAN].preferred_droid_payments
				if act["payment_droid"] in preferences:
					preferences.erase(act["payment_droid"])
				else:
					preferences.append(act["payment_droid"])
			else:
				_act(act))
		v.add_child(b)
	var cancel := SabaccButton.make("Cancel", SabaccButton.Style.GHOST)
	cancel.pressed.connect(func():
		menu_popup.queue_free()
		menu_popup = null)
	v.add_child(cancel)
	ui_layer.add_child(menu_popup)
	await get_tree().process_frame
	var pos := anchor.position + Vector2(0, -menu_popup.size.y - 8)
	pos.x = clampf(pos.x, 8, vs.x - menu_popup.size.x - 8)
	pos.y = clampf(pos.y, 8, vs.y - menu_popup.size.y - 8)
	menu_popup.position = pos
	UIKit.pop_in(menu_popup)


# ================================================================ pending choices (human)

func _show_pending() -> void:
	var pd := m.pending
	var kind: String = pd["kind"]
	var board_options: bool = pd["options"].all(func(uid):
		return tokens.has(uid) or uid in [m.players[0].base.uid, m.players[1].base.uid])
	if kind in ["target", "attack_target", "damage_assignment"] and board_options:
		_target_sel = []
		prompt_label.text = pd.get("prompt", "Choose a target")
		prompt_skip.visible = int(pd["min"]) == 0
		prompt_confirm.visible = int(pd["max"]) > 1
		prompt_bar.visible = true
		UIKit.pop_in(prompt_bar)
		_highlight_options()
		return
	if _choice_open:
		return
	_choice_open = true
	var cp := ChoicePanel.open(self, m, pd)
	cp.submitted.connect(func(sel):
		_choice_open = false
		m.submit_choice(sel)
		_step())


func _highlight_options() -> void:
	var pd := m.pending
	var hostile: bool = pd.get("hostile", false)
	var effect: Dictionary = pd.get("effect", {})
	var prompt: String = pd.get("prompt", "Choose a target")
	if effect.has("combined_hp"):
		prompt += " · %d/%d remaining HP" % [Effects.selection_hp(m, _target_sel), int(effect["combined_hp"])]
	if effect.has("combined_cost"):
		prompt += " · %d/%d combined cost" % [Effects.selection_cost(m, _target_sel), int(effect["combined_cost"])]
	prompt_label.text = prompt
	prompt_confirm.disabled = _target_sel.size() < int(pd["min"])
	for uid in tokens:
		var tk: UnitToken = tokens[uid]
		if uid in _target_sel:
			tk.highlight = UnitToken.Hi.SELECTED
		elif uid in pd["options"] and Effects.selection_allowed(m, _target_sel + [uid], effect):
			tk.highlight = UnitToken.Hi.HOSTILE_TARGET if hostile else UnitToken.Hi.TARGET
		else:
			tk.highlight = UnitToken.Hi.NONE
	for p in 2:
		hud[p].base_view.targetable = m.players[p].base.uid in pd["options"]


func _toggle_target(uid: int) -> void:
	var pd := m.pending
	if not (uid in pd["options"]):
		return
	if int(pd["max"]) == 1:
		if Effects.selection_allowed(m, [uid], pd.get("effect", {})):
			_submit_targets([uid])
		return
	if uid in _target_sel:
		_target_sel.erase(uid)
	elif _target_sel.size() < int(pd["max"]) and Effects.selection_allowed(m, _target_sel + [uid], pd.get("effect", {})):
		_target_sel.append(uid)
	_highlight_options()


func _submit_targets(sel: Array) -> void:
	if m.pending.is_empty():
		return
	if not m.submit_choice(sel):
		return
	prompt_bar.visible = false
	for p in 2:
		hud[p].base_view.targetable = false
	_step()


# ================================================================ misc UI

func _toggle_log() -> void:
	log_panel.visible = not log_panel.visible
	if log_panel.visible:
		UIKit.pop_in(log_panel)


func _open_retreat() -> void:
	if busy or not m.can_act(HUMAN) or not Conquest.run:
		return
	var route := Conquest.run.withdrawal_plan(params["battle"])
	if not route.is_empty():
		_popup_menu(retreat_btn.get_global_rect(), [
			["Withdraw to %s" % ConquestGalaxy.display_name(route.back()), {"retreat": true}],
		])


func _confirm_retreat() -> void:
	if busy:
		return
	_withdrawal_result = Conquest.withdraw_player_battle(params["battle"], m)
	if not _withdrawal_result.is_empty():
		_step()
	else:
		_sync()


func _open_menu() -> void:
	_popup_menu(Rect2(get_viewport_rect().size / 2.0, Vector2.ZERO), [
		["Concede", {"concede": true}],
	])
	# Re-wire the concede button (popup handles actions generically).
	await get_tree().process_frame
	if menu_popup:
		var first: SabaccButton = menu_popup.get_child(0).get_child(0)
		for c in first.pressed.get_connections():
			first.pressed.disconnect(c["callable"])
		first.pressed.connect(func():
			menu_popup.queue_free()
			menu_popup = null
			m.set_winner(1, "conceded")
			_step())


func _game_over() -> void:
	if _result_recorded:
		return
	_result_recorded = true
	var won := m.winner == HUMAN
	var identity := "%s_%s" % [Time.get_unix_time_from_system(), get_instance_id()]
	var player: PlayerState = m.players[HUMAN]
	var leader_id := player.leader.id if player.leader else ""
	var mode: String = params.get("mode", "quick")
	var conquest_battle := mode == "conquest"
	var daily_reward := Progression.record_play(mode, m.played_aspect_counts[HUMAN])
	var cosmetic_reward := {} if conquest_battle else Cosmetics.record_match(won, identity, m.winner, player.aspect_pool(), leader_id, m.played_aspect_counts[HUMAN])
	var credits_earned := 0
	if mode in ["quick", "arena"] and m.winner != 2:
		credits_earned = Progression.award_credits("battle:" + identity, Progression.BATTLE_WIN if won else Progression.BATTLE_LOSS)
	var pack_reward := ""
	if mode in ["quick", "arena"] and params.get("traditional", params.get("format", -1) == 0):
		pack_reward = Progression.traditional_result(identity)
	for c in get_tree().root.find_children("*", "", true, false):
		if c is ChoicePanel or c is InspectOverlay:
			c.get_parent().queue_free()
	prompt_bar.visible = false
	if menu_popup:
		menu_popup.queue_free()
		menu_popup = null
	Sfx.play("draw" if m.winner == 2 else ("win" if won else "lose"))
	if m.winner in [0, 1]:
		var victor: PlayerState = m.players[m.winner]
		var aspects := Appearance.aspects_for([victor.leader.data if victor.leader else {}, victor.base.data])
		Sfx.result_cues(victor.leader, m.players[1 - m.winner].leader, won, aspects)
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var root := Control.new()
	UIKit.fill_rect(root)
	layer.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	UIKit.fill_rect(dim)
	root.add_child(dim)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	UIKit.fill_rect(v)
	root.add_child(v)
	var withdrawn := not _withdrawal_result.is_empty()
	v.add_child(UIKit.aurebesh("retreat" if withdrawn else ("victory" if won else "defeat"), 30))
	var t := UIKit.title("Fleet withdrew" if withdrawn else ("Victory" if won else ("Draw" if m.winner == 2 else "Defeat")), 64 if withdrawn else 72, Sabacc.C_GOLD if won else Sabacc.C_EMPIRE)
	v.add_child(t)
	UIKit.pop_in(t)
	v.add_child(UIKit.label(m.log_lines.back() if not m.log_lines.is_empty() else "", 20, Sabacc.C_DIM, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	if credits_earned > 0:
		var credit_reward := UIKit.credit_label("+%d credits" % credits_earned)
		v.add_child(credit_reward)
		v.move_child(credit_reward, row.get_index())
	if daily_reward > 0:
		var daily := UIKit.credit_label("+%d daily streak reward" % daily_reward)
		v.add_child(daily)
		v.move_child(daily, row.get_index())
	if not pack_reward.is_empty():
		v.add_child(UIKit.label("Card pack earned! Open it from Card Packs.", 23, Sabacc.C_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var open_pack := SabaccButton.make("Open earned pack", SabaccButton.Style.GOLD, "star")
		open_pack.pressed.connect(func(): Router.go("packs"))
		v.add_child(open_pack)
	if not cosmetic_reward.is_empty():
		var reward := UIKit.label("Cosmetic unlocked: " + cosmetic_reward["name"], 25, Appearance.color_at(1), HORIZONTAL_ALIGNMENT_CENTER)
		reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(reward)
		v.move_child(reward, row.get_index())
	if mode == "arena":
		var ladder: Dictionary = Save.data["arena"]
		var old_tier := ArenaLadder.tier(int(ladder.get("wins", 0)))
		ArenaLadder.record(ladder, m.winner)
		Save.write()
		var wins := int(ladder["wins"])
		var standing := ArenaLadder.standing(wins)
		if ArenaLadder.tier(wins) > old_tier:
			standing = "Promoted to " + standing
		v.add_child(UIKit.label(standing, 24, Sabacc.C_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
		var next := SabaccButton.make("Return to Arena", SabaccButton.Style.PRIMARY, "play", true)
		next.pressed.connect(func(): Router.go("quick", {"arena": true}))
		row.add_child(next)
	elif conquest_battle:
		var result := _withdrawal_result if withdrawn else Conquest.finish_player_battle(params["battle"], m)
		if not result.is_empty():
			v.add_child(UIKit.label(Conquest.run.state["report"], 22, Sabacc.C_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
			var faction := int(Conquest.run.state["player"])
			var balance := UIKit.conquest_treasury(faction, int(Conquest.run.state["factions"][faction]["credits"]))
			v.add_child(balance)
			v.move_child(balance, 0)
			if int(result.get("credits", 0)) > 0:
				v.add_child(UIKit.credit_label("+%d" % result["credits"], true, 22))
		var cont := SabaccButton.make("Return to galaxy", SabaccButton.Style.PRIMARY, "back", true)
		cont.pressed.connect(func(): Router.go("conquest"))
		row.add_child(cont)
	elif params.get("mode", "quick") == "spotlight":
		var sres := SpotlightFlow.on_match_end(params, m)
		var scont := SabaccButton.make("Continue", SabaccButton.Style.PRIMARY, "play", true)
		scont.custom_minimum_size.x = 260
		scont.pressed.connect(func(): SpotlightFlow.after_match(sres))
		row.add_child(scont)
	elif params.get("mode", "quick") == "campaign":
		var res := CampaignFlow.on_match_end(params, m)
		if res["won"] and res["boss"] and res["chapter_id"] == "ep4_ch2_deathstar":
			Sfx.play_effect("saga_chapter_2_end", "result")
		var cont := SabaccButton.make("Continue", SabaccButton.Style.PRIMARY, "play", true)
		cont.custom_minimum_size.x = 260
		cont.pressed.connect(func(): CampaignFlow.after_match(res))
		row.add_child(cont)
	else:
		var again := SabaccButton.make("Rematch", SabaccButton.Style.PRIMARY, "play", true)
		again.custom_minimum_size.x = 220
		again.pressed.connect(func():
			# fresh shuffle and fresh bot decks for the rematch
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			var p2 := params.duplicate()
			var cfg: Dictionary = p2.get("cfg", {}).duplicate(true)
			if not cfg.is_empty():
				# same decks, new shuffle
				cfg["seed"] = rng.randi()
				cfg["rules"] = params["cfg"]["rules"]
				p2["cfg"] = cfg
			Router.go("match", p2))
		row.add_child(again)
		var menu := SabaccButton.make("Menu", SabaccButton.Style.GHOST, "back")
		menu.custom_minimum_size.x = 180
		menu.pressed.connect(func(): Router.go("menu"))
		row.add_child(menu)


## Where the initiative coin rests for player p (just inside that player's side).
func coin_pos(p: int) -> Vector2:
	var vs := get_viewport_rect().size
	var c := TableTokens.InitiativeCoin.SIZE
	if portrait:
		if p == HUMAN:
			return Vector2(12, hud[0].position.y - c - 42)
		if _command_slots[1].has_area():
			return Vector2(12, _command_slots[1].position.y + 19)
		return Vector2(12, hud[1].position.y + hud[1].size.y + 34)
	# landscape: right-hand column, enemy's near the top, yours just above PASS
	var x: float = pass_btn.position.x + (pass_btn.size.x - c) / 2.0
	if p == HUMAN:
		return Vector2(x, pass_btn.position.y - c - 34)
	return Vector2(x, 56)


func _on_coin_pressed() -> void:
	if coin.claimable:
		_act({"a": "claim", "token": "initiative"})
		return
	var why := "Initiative already claimed this round" if m.tokens_claimed.has("initiative") else "Wait for your action"
	Fx.float_text(fx_layer, coin.get_global_rect().get_center() + Vector2(0, -50), why, Sabacc.C_GOLD, 20)
