extends ScreenBase

const War := preload("res://engine/cantina_war.gd")
const Sheet := preload("res://assets/branding/cantina_war.png")
const CantinaTrack := "res://ip/audio/custom/cantina_band.mp3"
const Cantina := "saga_cantina"

var _chapter_id := ""
var _node_id := ""
var _run: Dictionary
var _table_state: Dictionary
var _allowed := false
var _dealing := false
var _playing_track := false
var _table: ColorRect
var _cards: Array[TextureRect] = []
var _burned: Array[TextureRect] = []
var _decks: Array = [[], []]
var _deck_labels: Array[Label] = []
var _remaining: Array = [War.DECK_SIZE, War.DECK_SIZE]
var _card_material := ShaderMaterial.new()
var _card_size := Vector2.ZERO
var _face_centers: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _deck_centers: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _house: Label
var _wallet: HBoxContainer
var _amount: Label
var _delta: Label
var _status: Label
var _deal: Button
var _back: Button
var _rules: Button
var _manual := false
var _drag_start := Vector2.ZERO
var _dragging := false
var _drag_card: TextureRect
var _waiting_flip := false
signal reveal_requested


func build() -> void:
	_chapter_id = Router.params.get("chapter_id", "")
	_node_id = Router.params.get("node_id", "")
	_run = Save.run() if not _chapter_id.is_empty() else {}
	_allowed = _can_enter()
	_table_state = _run.get("war_table", {}) if not _chapter_id.is_empty() else Progression.sabacc_war_table()
	if _table_state.get("version") != War.TABLE_VERSION:
		_table_state = {}
	if _table_state.has("decks"):
		_remaining = _table_state["decks"].map(func(deck): return deck.size())
	bg.set_location(Cantina)
	_account_credit.hide()
	set_header("Sabacc War", "")
	_back = SabaccButton.make("Call game", SabaccButton.Style.GHOST)
	_back.tooltip_text = "End this session and keep your earnings"
	_back.pressed.connect(request_screen_back)
	header.add_child(_back)
	header.move_child(_back, 0)
	_rules = SabaccButton.make("Rules", SabaccButton.Style.GHOST)
	_rules.pressed.connect(_show_rules)
	header.add_child(_rules)
	_card_material.shader = preload("res://ui/kit/cantina_war_art.gdshader")
	_table = ColorRect.new()
	_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var table_material := ShaderMaterial.new()
	table_material.shader = preload("res://ui/screens/sabacc_war_table.gdshader")
	_table.material = table_material
	body.add_child(_table)
	for side in 2:
		for layer in War.DECK_SIZE * 2:
			var card := _make_card(side, War.BACK)
			card.modulate = Color(0.69, 0.58, 0.52) if layer < War.DECK_SIZE - 1 else Color.WHITE
			_decks[side].append(card)
		var count := _label("", 18, Sabacc.C_TEXT)
		_deck_labels.append(count)
	for side in 2:
		_cards.append(_make_card(side, War.BACK))
		_cards[side].hide()
	_cards[0].mouse_filter = Control.MOUSE_FILTER_STOP
	_cards[0].gui_input.connect(func(event: InputEvent):
		if _waiting_flip and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			reveal_requested.emit())
	_house = _label("Cantina gambler", 21, Sabacc.C_TEXT)
	_wallet = UIKit.credit_label(str(_credit_total()))
	_wallet.alignment = BoxContainer.ALIGNMENT_BEGIN
	_wallet.move_child(_wallet.get_node("Amount"), 0)
	_amount = _wallet.get_node("Amount")
	_amount.add_theme_font_override("font", Sabacc.font_title)
	_amount.add_theme_font_size_override("font_size", 44)
	_wallet.get_child(1).custom_minimum_size = Vector2(36, 38)
	body.add_child(_wallet)
	_delta = _label("", 28, Sabacc.C_GOLD)
	_delta.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_status = _label("Draw the top card." if _allowed else "This table is locked.", 20, Sabacc.C_TEXT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deal = SabaccButton.make("", SabaccButton.Style.GOLD, "play", true)
	_deal.pressed.connect(_play_hand)
	body.add_child(_deal)
	_update_deal_button()
	if _allowed:
		Music.set_scene_track(CantinaTrack)
		_playing_track = true


func _exit_tree() -> void:
	if _playing_track:
		Music.set_scene_track("")


func _can_enter() -> bool:
	if _chapter_id.is_empty():
		return Save.is_cleared(War.UNLOCK_CHAPTER)
	if _run.get("chapter", "") != _chapter_id or _run.get("status", "") != "active" or _node_id != "cantina_war":
		return false
	var route := CampaignRun.route(CardDB.chapter(_chapter_id), _run)
	return _node_id in CampaignRun.available_nodes(_run, route)


func _make_card(side: int, value: int) -> TextureRect:
	var card := TextureRect.new()
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.material = _card_material
	card.texture = _face(side, value)
	body.add_child(card)
	return card


func _face(side: int, value: int) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = Sheet
	texture.region = Rect2(roundf(15 + 184.5 * (value - 1)), 35 + 267 * side, 168, 243)
	texture.filter_clip = true
	return texture


func _label(value: String, font_size: int, color: Color) -> Label:
	var label := UIKit.label(value, font_size, color, HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.01, 0.95))
	label.add_theme_constant_override("shadow_offset_y", 2)
	body.add_child(label)
	return label


func relayout(in_portrait: bool, rect: Rect2) -> void:
	var width := minf(rect.size.x, rect.size.y * (0.99 if in_portrait else 1.72))
	var field := Rect2(Vector2((rect.size.x - width) * 0.5, 0), Vector2(width, rect.size.y))
	_table.position = Vector2(field.position.x - width * 0.13, -field.size.y * 0.025)
	_table.size = Vector2(width * 1.16, field.size.y * 0.98)
	_table.position.x = field.position.x - width * 0.08
	var height := minf(width * (0.32 if in_portrait else 0.23), field.size.y * 0.36)
	_card_size = Vector2(height * 168.0 / 243.0, height)
	_face_centers[1] = _point(field, 0.30, 0.30)
	_face_centers[0] = _point(field, 0.55, 0.59)
	_deck_centers[1] = _point(field, 0.82, 0.27)
	_deck_centers[0] = _point(field, 0.82, 0.65)
	for side in 2:
		var face := _cards[side]
		face.size = _card_size
		face.pivot_offset = _card_size / 2.0
		face.position = _face_centers[side] - _card_size / 2.0
		_place_label(_deck_labels[side], _deck_centers[side] + Vector2(0, height * 0.52), 126, 28)
	_layout_decks()
	for i in _burned.size():
		_place_burn(_burned[i], i)
	_place_label(_house, _point(field, 0.27, 0.075), 210, 34)
	_wallet.position = _point(field, 0.16, 0.77)
	_delta.position = _wallet.position - Vector2(0, 27)
	_place_label(_status, _point(field, 0.56, 0.81), width * 0.65, 52)
	var deal_width := minf(width * 0.94, 420.0)
	_deal.size = Vector2(deal_width, 58)
	_deal.position = _point(field, 0.5, 0.94) - Vector2(deal_width / 2.0, 63)


func _point(field: Rect2, x: float, y: float) -> Vector2:
	return field.position + field.size * Vector2(x, y)


func _place_label(label: Label, center_top: Vector2, width: float, height: float) -> void:
	label.position = center_top - Vector2(width * 0.5, 0)
	label.size = Vector2(width, height)


func _layout_decks() -> void:
	for side in 2:
		var layers: Array = _decks[side]
		var visible_count := int(_remaining[side])
		var step := minf(1.0, float(War.DECK_SIZE - 1) / maxi(1, visible_count - 1))
		for i in layers.size():
			var card: TextureRect = layers[i]
			card.visible = i < visible_count
			card.modulate = Color.WHITE if i == visible_count - 1 else Color(0.69, 0.58, 0.52)
			card.size = _card_size * 0.83
			card.position = _deck_centers[side] - card.size / 2.0 - Vector2(1.8, 3.1) * i * step
		_deck_labels[side].text = "%d left" % visible_count


func _input(event: InputEvent) -> void:
	if not _allowed or _dealing or not get_tree().get_nodes_in_group("back_dismissible").is_empty():
		return
	if event is InputEventMouseMotion and _dragging:
		var cursor: Vector2 = body.get_global_transform().affine_inverse() * event.position
		if _drag_card == null and cursor.distance_to(_drag_start) > 8:
			_drag_card = _make_card(0, War.BACK)
			_drag_card.size = _card_size * 0.83
			_drag_card.rotation = -0.08
		if _drag_card:
			_drag_card.position = cursor - _drag_card.size / 2
		return
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var point: Vector2 = body.get_global_transform().affine_inverse() * event.position
	if event.pressed:
		var deck_rect := Rect2(_deck_centers[0] - _card_size * 0.52, _card_size)
		_dragging = deck_rect.has_point(point) and not _deal.disabled
		_drag_start = point
	elif _dragging:
		_dragging = false
		if _drag_card:
			_drag_card.queue_free()
			_drag_card = null
		if (point - _drag_start).length() >= 26 and _table.get_rect().has_point(point) and not _table_finished():
			_manual = true
			_play_hand()


func _place_burn(card: TextureRect, index: int) -> void:
	card.size = _card_size * 0.29
	card.rotation = deg_to_rad((index - 2.5) * 6.0)
	card.position = _face_centers[0].lerp(_face_centers[1], 0.5) + Vector2(-_card_size.x * 1.35 + index * 12.0, 4.0)


func _show_rules() -> void:
	var info := ModalPanel.open(self, 540, Sabacc.C_GOLD)
	info.text("Sabacc War", 30, Sabacc.C_GOLD)
	info.text("Draw one card each. The higher rank takes both cards and shuffles them into their deck. The circle ranks highest and the three lines rank next.", 20)
	info.text("A tie starts War. Each side sets down up to three cards, keeping one to reveal. The winner takes the whole pile. A player with no cards to reveal loses.", 20)
	info.text("Earn 10 credits for each card captured from the gambler. Play until one deck owns every card, or call the game to keep your earnings.", 20)
	var dismiss := SabaccButton.make("Back to the table", SabaccButton.Style.PRIMARY)
	dismiss.pressed.connect(info.close)
	info.add_action(dismiss)


func _credit_total() -> int:
	return Progression.credits() if _chapter_id.is_empty() else int(_run.get("credits", 0))


func _table_finished() -> bool:
	return _table_state.has("decks") and (_remaining[0] == 0 or _remaining[1] == 0) and not _dealing


func _update_deal_button() -> void:
	_deal.text = "New game" if _table_finished() else "Draw"
	_deal.disabled = _dealing or not _allowed


func _play_hand() -> void:
	var before := _credit_total()
	if _dealing or not _allowed:
		return
	if _table_finished():
		_table_state.erase("decks")
	_dealing = true
	_back.disabled = true
	_rules.disabled = true
	_update_deal_button()
	_delta.text = ""
	for burned in _burned:
		burned.queue_free()
	_burned.clear()
	for face in _cards:
		face.hide()
	var decks: Array = _table_state.get("decks", [[], []])
	var shuffle := int(_table_state.get("shuffle", 0))
	var seed_value := int(_table_state.get("seed", _run.get("node_seed", randi())))
	if decks[0].is_empty() or decks[1].is_empty():
		decks = War.shuffle_decks(seed_value + shuffle * 7919)
		shuffle += 1
		_remaining = [War.DECK_SIZE, War.DECK_SIZE]
		_layout_decks()
	var hand := War.resolve(decks[0], decks[1], seed_value + shuffle * 7919)
	var change := int(hand["delta"])
	_table_state = {"version": War.TABLE_VERSION, "decks": hand["decks"], "shuffle": shuffle + 1,
		"seed": seed_value}
	if _chapter_id.is_empty():
		Progression.settle_sabacc_war(change, _table_state)
	else:
		_run["credits"] = before + change
		_run["war_table"] = _table_state
		Save.set_run(_run)
	var daily_reward := Progression.record_play("sabacc_war" if _chapter_id.is_empty() else "campaign", {})
	for reveal in hand["reveals"]:
		_status.text = reveal["caption"]
		await _draw_cards(reveal)
		await get_tree().create_timer(Sabacc.anim(0.32)).timeout
	_remaining = hand["decks"].map(func(deck): return deck.size())
	_layout_decks()
	var winner := int(hand["winner"])
	if winner < 0:
		_status.text = "Tie · Cards returned and shuffled"
	elif _remaining[1 - winner] == 0:
		_status.text = "You captured every card" if winner == 0 else "The gambler captured every card"
	else:
		_status.text = "%s captured %d" % ["You" if winner == 0 else "Gambler", hand["captured"]]
	if daily_reward > 0:
		Fx.banner(self, "Daily streak", Sabacc.C_GOLD, "+%d account credits" % daily_reward)
	if change != 0:
		_delta.text = "%+d" % change
		_delta.modulate = Color(0.65, 1.0, 0.76) if change > 0 else Color(1.0, 0.62, 0.55)
	var after := _credit_total()
	if after != before:
		var count := create_tween()
		count.tween_method(func(value: float): _amount.text = str(roundi(value)), float(before), float(after), Sabacc.anim(0.52))
		await count.finished
	_dealing = false
	_manual = false
	_back.disabled = false
	_rules.disabled = false
	_update_deal_button()


func _draw_cards(reveal: Dictionary) -> void:
	var dealt: Array = reveal["cards"]
	var slide := create_tween().set_parallel()
	var face_down: Array[int] = []
	for side in 2:
		if dealt[side] == 0:
			continue
		var card := _cards[side]
		if dealt[side] == War.BACK:
			card = _make_card(side, War.BACK)
			_burned.append(card)
			_place_burn(card, _burned.size() - 1)
			face_down.append(side)
		else:
			card.texture = _face(side, War.BACK)
			card.show()
		var destination := card.position if dealt[side] == War.BACK else _face_centers[side] - card.size / 2.0
		card.position = _deck_centers[side] - card.size / 2.0 - Vector2(1.8, 3.1) * float(_remaining[side] - 1)
		slide.tween_property(card, "position", destination, Sabacc.anim(0.23)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_remaining = reveal["remaining"]
	_layout_decks()
	Sfx.play("draw")
	await slide.finished
	if not face_down.is_empty():
		return
	if _manual and dealt[0] != 0:
		_status.text = "Tap your card to reveal"
		_waiting_flip = true
		await reveal_requested
		_waiting_flip = false
	var flip := create_tween().set_parallel()
	for side in 2:
		if dealt[side] != 0:
			flip.tween_property(_cards[side], "scale:x", 0.0, Sabacc.anim(0.14)).set_trans(Tween.TRANS_SINE)
	await flip.finished
	flip = create_tween().set_parallel()
	for side in 2:
		if dealt[side] != 0:
			_cards[side].texture = _face(side, dealt[side])
			flip.tween_property(_cards[side], "scale:x", 1.0, Sabacc.anim(0.18)).set_trans(Tween.TRANS_CUBIC)
	await flip.finished


func request_screen_back() -> bool:
	if _dealing:
		return true
	if _chapter_id.is_empty():
		if _allowed:
			Progression.settle_sabacc_war(0, {})
		Router.go("mini_games")
	else:
		if _allowed:
			CampaignRun.complete_node(_run, _node_id)
			_run.erase("war_table")
			Save.set_run(_run)
		Router.go("chapter", {"chapter_id": _chapter_id})
	return true
