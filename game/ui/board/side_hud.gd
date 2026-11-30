class_name SideHud
extends Control
## One player's HUD: leader, base (HP + attack target), resources, deck/hand
## counts. arrange() lays it out as a row (portrait) or a column (landscape).

signal leader_pressed(hud: SideHud)
signal base_pressed(hud: SideHud)
signal fortification_pressed(hud: SideHud, rect: Rect2)
signal leader_dragged(hud: SideHud, at: Vector2)
signal leader_dropped(hud: SideHud, at: Vector2)
signal resources_pressed(hud: SideHud)
signal inspect(id: String, rect: Rect2, inst: CardInst)

var player_idx := 0
var friendly := true
var campaign := false
var base_view: BaseView
var leader_view: LeaderView
var res_view: ResourceView
var info: Label
var _credit_tokens: HBoxContainer
var _ps: PlayerState
var deck_back: TextureRect
var profile_badge: ProfileBadge
var fortification_tab: Button
var _fortification_art := ""


func _init(idx: int, p_friendly: bool) -> void:
	player_idx = idx
	friendly = p_friendly


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	leader_view = LeaderView.new()
	leader_view.friendly = friendly
	leader_view.pressed.connect(func(): leader_pressed.emit(self))
	leader_view.dragged.connect(func(at): leader_dragged.emit(self, at))
	leader_view.dropped.connect(func(at): leader_dropped.emit(self, at))
	leader_view.inspect.connect(func(): inspect.emit(leader_view.card_id(), leader_view.get_global_rect(), _ps.leader))
	add_child(leader_view)
	base_view = BaseView.new()
	base_view.friendly = friendly
	base_view.pressed.connect(func(): base_pressed.emit(self))
	base_view.inspect.connect(func():
		var subject := _ps.leader if _ps.base.data.get("conquest_command", false) else _ps.base
		if subject:
			inspect.emit(subject.id, base_view.get_global_rect(), subject))
	add_child(base_view)
	fortification_tab = Button.new()
	fortification_tab.hide()
	fortification_tab.focus_mode = Control.FOCUS_NONE
	fortification_tab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	fortification_tab.expand_icon = true
	fortification_tab.add_theme_constant_override("icon_max_width", 19)
	fortification_tab.add_theme_font_size_override("font_size", 14)
	fortification_tab.pressed.connect(func(): fortification_pressed.emit(self, fortification_tab.get_global_rect()))
	add_child(fortification_tab)
	res_view = ResourceView.new()
	res_view.pressed.connect(func(): resources_pressed.emit(self))
	add_child(res_view)
	info = UIKit.fit_label(UIKit.label("", 16, Sabacc.C_DIM))
	add_child(info)
	_credit_tokens = UIKit.credit_label("", true, 28, TableTokens.texture("credit"))
	_credit_tokens.tooltip_text = "Credit tokens"
	add_child(_credit_tokens)
	deck_back = TextureRect.new()
	deck_back.texture = Cosmetics.texture("cardback") if friendly else Art.card_back
	deck_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	deck_back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	deck_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(deck_back)
	if friendly:
		profile_badge = ProfileBadge.new()
		add_child(profile_badge)


func bind(ps: PlayerState) -> void:
	_ps = ps
	var commander := ps.base.is_commander()
	leader_view.visible = not commander and ps.leader != null
	if not commander:
		base_view.campaign_command = campaign
		base_view.set_base(ps.base)
		leader_view.set_leader(ps.leader)
	refresh()


func refresh() -> void:
	if _ps == null:
		return
	base_view.visible = command_token() == null
	base_view.queue_redraw()
	var upgrades: Array = _ps.base.upgrades
	fortification_tab.visible = not _ps.base.is_commander() and not upgrades.is_empty()
	if not upgrades.is_empty():
		fortification_tab.text = upgrades[0].name() if upgrades.size() == 1 else "Fortifications (%d)" % upgrades.size()
		fortification_tab.tooltip_text = "\n".join(upgrades.map(func(up): return up.name()))
	var art_key: String = upgrades.back().data.get("art", upgrades.back().id) if not upgrades.is_empty() else ""
	if art_key != _fortification_art:
		_fortification_art = art_key
		fortification_tab.icon = null
		if art_key != "":
			fortification_tab.icon = Art.request(art_key, func(tex):
				if _fortification_art == art_key:
					fortification_tab.icon = tex)
	leader_view.refresh()
	res_view.ready_n = _ps.ready_resources()
	res_view.total = _ps.resources.size()
	res_view.queue_redraw()
	info.text = "Deck %d   Hand %d   Discard %d" % [_ps.deck.size(), _ps.hand.size(), _ps.discard.size()]
	if _credit_tokens:
		_credit_tokens.visible = _ps.credits > 0
		_credit_tokens.get_node("Amount").text = str(_ps.credits)


func command_token() -> CardInst:
	if _ps.base.is_commander():
		return _ps.base
	if campaign:
		for unit in _ps.units:
			if unit.flags.get("campaign_commander_display", false):
				return unit
	return null


func arrange(r: Rect2, horizontal: bool) -> void:
	position = r.position
	size = r.size
	deck_back.size = Vector2(32, 45)
	deck_back.position = Vector2(r.size.x - 38, r.size.y - 47)
	if profile_badge:
		profile_badge.size = Vector2(40, 40)
		profile_badge.position = Vector2(r.size.x - 84, r.size.y - 44)
	if horizontal:
		var h := r.size.y
		var lw := minf(h * 1.4, r.size.x * 0.24)
		leader_view.position = Vector2(0, 0)
		leader_view.size = Vector2(lw, h - 22)
		var bw := r.size.x * 0.42
		base_view.position = Vector2(lw + 10, 0)
		base_view.size = Vector2(bw, h - 22)
		res_view.position = Vector2(lw + bw + 20, 6)
		res_view.size = Vector2(r.size.x - lw - bw - 24, h * 0.5)
		info.position = Vector2(lw + bw + 20, h * 0.55)
		info.size = Vector2(r.size.x - lw - bw - 24, 24)
		info.size.x = maxf(20, info.size.x - 82)
	else:
		var w := r.size.x
		leader_view.position = Vector2(0, 0)
		leader_view.size = Vector2(w, r.size.y * 0.34)
		base_view.position = Vector2(0, r.size.y * 0.36)
		base_view.size = Vector2(w, r.size.y * 0.34)
		res_view.position = Vector2(0, r.size.y * 0.72)
		res_view.size = Vector2(w, r.size.y * 0.16)
		info.position = Vector2(0, r.size.y * 0.9)
		info.size = Vector2(w, 24)
		info.size.x = maxf(20, w - 82)
	fortification_tab.position = base_view.position + Vector2(3, 3)
	fortification_tab.size = Vector2(maxf(40, base_view.size.x - 6), 26)
	if _ps and (_ps.base.is_commander() or (campaign and not _ps.leader)):
		# The deployed commander occupies one slot, using the space of both old tiles.
		base_view.position = Vector2.ZERO
		base_view.size = Vector2(res_view.position.x - 16.0, r.size.y - 22.0) if horizontal else Vector2(r.size.x, r.size.y * 0.70)
	if _credit_tokens:
		_credit_tokens.position = info.position + Vector2(0, 22) if horizontal else res_view.position - Vector2(0, 28)
		_credit_tokens.position = _credit_tokens.position.max(Vector2.ZERO)
	leader_view.queue_redraw()
	base_view.queue_redraw()


## Base tile: art, HP readout, target highlight, hit flash.
class BaseView extends Control:
	var _light := 0.0
	var _light_col := Color.WHITE

	func apply_light(col: Color, amount: float, _from: Vector2) -> void:
		if amount > _light:
			_light = minf(amount, 1.0)
			_light_col = col
		queue_redraw()

	func _light_overlay() -> void:
		if _light > 0.01:
			draw_rect(Rect2(Vector2.ZERO, size), Color(_light_col.lightened(0.2), 0.28 * _light))
			draw_rect(Rect2(Vector2.ZERO, size), Color(_light_col.lightened(0.4), 0.8 * _light), false, 4.0)
		if _light > 0.0:
			_light = maxf(0.0, _light - get_process_delta_time() * 4.5)
			queue_redraw()

	signal pressed
	signal inspect
	var inst: CardInst
	var friendly := true
	var campaign_command := false
	var targetable := false:
		set(v):
			targetable = v
			queue_redraw()
	var _tex: Texture2D
	var _t := 0.0
	var _flash := 0.0
	var _shown_hp := -1.0
	var _press_t := -1.0
	var _press_position := Vector2.ZERO

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func set_base(b: CardInst) -> void:
		inst = b
		var world: String = b.data.get("command_world", "")
		var art: String = b.data.get("art", b.id)
		_tex = null
		if not art.is_empty():
			_tex = Art.request(art, func(tx): _tex = tx; queue_redraw())
		elif not world.is_empty():
			_tex = ConquestGalaxy.supplied_planet(world)
			if not _tex and ConquestGalaxy.LEGACY_ORBITAL_ART.has(world):
				_tex = Art.ui_texture("planets/" + ConquestGalaxy.LEGACY_ORBITAL_ART[world])
		_shown_hp = b.remaining_hp()

	func _process(dt: float) -> void:
		_t += dt
		if _press_t >= 0.0:
			_press_t += dt
			if _press_t > 0.42:
				_press_t = -1.0
				inspect.emit()
		var target := float(inst.remaining_hp()) if inst else 0.0
		if absf(_shown_hp - target) > 0.01:
			_shown_hp = move_toward(_shown_hp, target, dt * 12.0)
			queue_redraw()
		if _flash > 0.0:
			_flash = maxf(0.0, _flash - dt * 2.5)
			queue_redraw()
		elif targetable:
			queue_redraw()

	func hit() -> void:
		_flash = 1.0
		var tw := create_tween()
		var p := position
		for i in 4:
			tw.tween_property(self, "position", p + Vector2(randf_range(-7, 7), randf_range(-4, 4)), 0.04)
		tw.tween_property(self, "position", p, 0.05)

	func _draw() -> void:
		if inst == null:
			return
		var r := Rect2(Vector2.ZERO, size)
		var side := Appearance.color_at(1) if friendly else Sabacc.C_EMPIRE
		if campaign_command or inst.data.get("conquest_command", false):
			_draw_local_command(r, side)
			return
		if targetable:
			var k := 0.5 + 0.5 * sin(_t * 5.0)
			draw_rect(r.grow(5 + k * 3), Color(Sabacc.C_EMPIRE, 0.5 + 0.4 * k), false, 4.0)
		draw_rect(r, Color("0a0f16"))
		if _tex and _tex != Art.placeholder:
			# landscape base render: crop the art band
			var ts := _tex.get_size()
			var src := Rect2(Vector2(ts.x * 0.04, ts.y * 0.06), Vector2(ts.x * 0.92, ts.y * 0.55))
			var asp := r.size.x / r.size.y
			if src.size.x / src.size.y > asp:
				var nw := src.size.y * asp
				src.position.x += (src.size.x - nw) / 2.0
				src.size.x = nw
			else:
				var nh := src.size.x / asp
				src.size.y = nh
			draw_texture_rect_region(_tex, r, src, Color(1, 1, 1, 0.85))
		else:
			# custom / art-less base: faction gradient + Aurebesh watermark
			for i in 8:
				var k := i / 8.0
				draw_rect(Rect2(Vector2(0, r.size.y * k), Vector2(r.size.x, r.size.y / 8.0 + 1)), side.darkened(0.55 + k * 0.35))
			UIKit.draw_fit(self, Sabacc.font_aurebesh, Vector2(0, r.size.y * 0.42), str(inst.data.get("name", "")).to_lower(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(r.size.y * 0.22), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(Vector2(0, r.size.y * 0.55), Vector2(r.size.x, r.size.y * 0.45)), Color(0, 0, 0, 0.55))
		if _flash > 0:
			draw_rect(r, Color(1, 0.2, 0.1, _flash * 0.45))
		draw_rect(r, side, false, 3.0)
		var maxhp := inst.max_hp()
		var frac := clampf(_shown_hp / maxf(1.0, maxhp), 0.0, 1.0)
		var bar := Rect2(Vector2(8, r.size.y - 14), Vector2(r.size.x - 16, 8))
		draw_rect(bar, Color(0.1, 0.1, 0.12))
		var bc := Sabacc.C_GOOD if frac > 0.5 else (Sabacc.C_GOLD if frac > 0.25 else Sabacc.C_EMPIRE)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), bc)
		var fs := int(clampf(r.size.y * 0.38, 18, 52))
		var hp_txt := str(roundi(_shown_hp))
		var hp_w := Sabacc.font_title.get_string_size(hp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		UIKit.draw_fit(self, Sabacc.font_title, Vector2(10, r.size.y - 22), hp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		var max_txt := "/ %d" % maxhp
		var max_fs := int(fs * 0.45)
		var max_w := Sabacc.font_body.get_string_size(max_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, max_fs).x
		UIKit.draw_fit(self, Sabacc.font_body, Vector2(14 + hp_w, r.size.y - 22), max_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, max_fs, Sabacc.C_DIM)
		# name gets only the space to the right of the HP readout
		var name_x := 24.0 + hp_w + max_w
		var nm: String = inst.data.get("name", "")
		if inst.command_shields > 0:
			nm += " · %d SH" % inst.command_shields
		UIKit.draw_fit(self, Sabacc.font_title, Vector2(name_x, r.size.y - 22), nm.to_upper(), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - name_x - 8, int(clampf(r.size.y * 0.16, 12, 20)), Sabacc.C_TEXT)
		_light_overlay()

	func _draw_local_command(rect: Rect2, accent: Color) -> void:
		var face := rect.grow(-4.0)
		var outline := UnitToken.silhouette(face)
		draw_colored_polygon(outline, Color("#142031"))
		if _tex and _tex != Art.placeholder:
			var uv := UnitToken.ART_UV if campaign_command else Rect2(0, 0, 1, 1)
			if inst.data.get("conquest_command", false) and not inst.data.get("art", "").is_empty():
				uv = Rect2(0.075, 0.18, 0.85, 0.63) if _tex.get_width() > _tex.get_height() else UnitToken.ART_UV
			UnitToken.draw_art(self, face, outline, _tex, Color("#b8ccde"), uv)
		if targetable:
			UnitToken.draw_outline(self, outline, Color(Sabacc.C_EMPIRE, 0.7 + sin(_t * 5.0) * 0.3), 4.0)
		if _flash > 0.0:
			draw_colored_polygon(outline, Color(1.0, 0.2, 0.1, _flash * 0.45))
		UnitToken.draw_face_frame(self, outline, accent, 0.85)
		var badge_scale := clampf(minf(face.size.x / 158.0, face.size.y / 102.0), 0.75, 2.15)
		var inset := 17.0 * badge_scale
		var badge_y := face.end.y - inset
		UnitToken.draw_stat(self, Vector2(face.position.x + inset, badge_y), str(inst.power()), false, false, false, badge_scale)
		UnitToken.draw_stat(self, Vector2(face.end.x - inset, badge_y), str(roundi(_shown_hp)), true, false, inst.damage > 0, badge_scale)
		var label_x := face.position.x + 2.0 * inset
		var label_width := face.size.x - 4.0 * inset
		var label_y := badge_y - 10.0
		draw_rect(Rect2(label_x, label_y - 8.0, label_width, 24.0), Color(0.02, 0.04, 0.08, 0.7))
		var name_at := Vector2(label_x, badge_y + 9.0)
		var title := inst.name() if inst.command_shields == 0 else "%s · %d SH" % [inst.name(), inst.command_shields]
		UIKit.draw_fit(self, Sabacc.font_title, name_at, title, HORIZONTAL_ALIGNMENT_CENTER, label_width, int(clampf(16.0 * badge_scale, 14.0, 23.0)), Sabacc.C_TEXT)

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and friendly and _press_t >= 0.0:
			if ev.position.distance_to(_press_position) >= 18.0:
				_press_t = -1.0
				pressed.emit()
				accept_event()
			return
		if ev is InputEventMouseButton:
			if ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
				inspect.emit()
			elif ev.button_index == MOUSE_BUTTON_LEFT:
				if ev.pressed:
					_press_t = 0.0
					_press_position = ev.position
				elif _press_t >= 0.0:
					_press_t = -1.0
					pressed.emit()
			accept_event()


## Leader tile: shows leader side (landscape) or "DEPLOYED", epic-ready glow.
class LeaderView extends Control:
	var _light := 0.0
	var _light_col := Color.WHITE

	func apply_light(col: Color, amount: float, _from: Vector2) -> void:
		if amount > _light:
			_light = minf(amount, 1.0)
			_light_col = col
		queue_redraw()

	func _light_overlay() -> void:
		if _light > 0.01:
			draw_rect(Rect2(Vector2.ZERO, size), Color(_light_col.lightened(0.2), 0.28 * _light))
			draw_rect(Rect2(Vector2.ZERO, size), Color(_light_col.lightened(0.4), 0.8 * _light), false, 4.0)
		if _light > 0.0:
			_light = maxf(0.0, _light - get_process_delta_time() * 4.5)
			queue_redraw()

	signal pressed
	signal inspect
	var inst: CardInst
	var friendly := true
	var actionable := false:
		set(v):
			actionable = v
			queue_redraw()
	var pilot_actionable := false
	var _tex: Texture2D
	var _art_face := -1
	var _t := 0.0
	var _press_t := -1.0
	var _press_position := Vector2.ZERO
	var _dragging := false
	signal dragged(at: Vector2)
	signal dropped(at: Vector2)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func card_id() -> String:
		return inst.id if inst else ""

	func set_leader(l: CardInst) -> void:
		inst = l
		visible = l != null
		_art_face = -1
		refresh()

	func refresh() -> void:
		if inst and _art_face != inst.leader_face:
			_art_face = inst.leader_face
			var face := _art_face
			var leader := inst
			_tex = Art.request(leader.data.get("art", leader.id), func(texture):
				if leader == inst and face == _art_face:
					_tex = texture
					queue_redraw(), face == 1)
		queue_redraw()

	func _process(dt: float) -> void:
		_t += dt
		if actionable:
			queue_redraw()
		if _press_t >= 0.0:
			_press_t += dt
			if _press_t > 0.42:
				_press_t = -1.0
				inspect.emit()

	func _draw() -> void:
		if inst == null:
			return
		var r := Rect2(Vector2.ZERO, size)
		if actionable:
			var k := 0.5 + 0.5 * sin(_t * 4.0)
			draw_rect(r.grow(4 + 3 * k), Color(Sabacc.C_GOLD, 0.45 + 0.4 * k), false, 4.0)
		var tint := Color(0.5, 0.5, 0.55) if (inst.exhausted or inst.deployed) else Color.WHITE
		if _tex and _tex != Art.placeholder:
			var ts := _tex.get_size()
			# leader front is landscape; crop the portrait art window on its left
			var src := Rect2(Vector2(ts.x * 0.07, ts.y * 0.09), Vector2(ts.x * 0.38, ts.y * 0.72))
			var asp := r.size.x / r.size.y
			if src.size.x / src.size.y > asp:
				var nw := src.size.y * asp
				src.position.x += (src.size.x - nw) / 2.0
				src.size.x = nw
			else:
				var nh := src.size.x / asp
				src.position.y += (src.size.y - nh) * 0.2
				src.size.y = nh
			draw_texture_rect_region(_tex, r, src, tint)
		else:
			draw_rect(r, Color("1a2636"))
		draw_rect(r, Sabacc.C_GOLD, false, 3.0)
		var strip := Rect2(Vector2(0, r.size.y - 22), Vector2(r.size.x, 22))
		draw_rect(strip, Color(0, 0, 0, 0.7))
		var label := inst.name()
		if inst.deployed:
			label = "DEPLOYED"
		elif pilot_actionable:
			label = "DRAG TO PILOT"
		elif inst.exhausted:
			label = "EXHAUSTED"
		UIKit.draw_fit(self, Sabacc.font_title, strip.position + Vector2(0, 16), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Sabacc.C_GOLD if actionable else Sabacc.C_TEXT)
		_light_overlay()

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			if ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
				inspect.emit()
			elif ev.button_index == MOUSE_BUTTON_LEFT:
				if ev.pressed:
					_press_t = 0.0
					_press_position = ev.position
					_dragging = false
				elif _dragging:
					_dragging = false
					dropped.emit(get_global_transform() * ev.position)
				elif _press_t >= 0.0:
					_press_t = -1.0
					pressed.emit()
			accept_event()
		elif ev is InputEventMouseMotion and friendly and inst and not inst.deployed and inst.data.has("pilot"):
			if _press_t >= 0.0 and _press_position.distance_to(ev.position) >= 14.0:
				_dragging = true
				_press_t = -1.0
			if _dragging:
				dragged.emit(get_global_transform() * ev.position)
				accept_event()


## Resource pips: gold = ready, dim = exhausted.
class ResourceView extends Control:
	signal pressed
	var ready_n := 0
	var total := 0
	var _shown := -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var n := maxi(total, 1)
		var pip := clampf(minf(size.x / (minf(n, 8) * 1.15 + 2.5), size.y * 0.75), 12.0, 34.0)
		UIKit.draw_fit(self, Sabacc.font_title, Vector2(0, pip * 0.8), "%d/%d" % [ready_n, total], HORIZONTAL_ALIGNMENT_LEFT, -1, int(pip * 0.8), Sabacc.C_COST)
		var x0 := pip * 2.6
		for i in total:
			var row := i / 8
			var col := i % 8
			var c := Vector2(x0 + col * pip * 1.12, pip * 0.5 + row * pip * 1.05)
			var hexp := PackedVector2Array()
			for k in 6:
				var a := PI / 6 + k * PI / 3.0
				hexp.append(c + Vector2(cos(a), sin(a)) * pip * 0.5)
			var is_ready := i < ready_n
			draw_colored_polygon(hexp, Sabacc.C_COST if is_ready else Color(0.25, 0.22, 0.12))
			hexp.append(hexp[0])
			draw_polyline(hexp, Color(1, 0.95, 0.7, 0.9 if is_ready else 0.3), 1.5, true)

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()
			accept_event()
