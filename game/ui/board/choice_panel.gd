class_name ChoicePanel
extends Control
## Modal picker for engine choices that aren't board targets: mulligan, yes/no,
## resource selection, discard, scry and search. Cards pop in staggered; tap to
## toggle, long-press to inspect.

signal submitted(selection: Array)

var pending: Dictionary
var m: Match
var _sel: Array = []
var _views: Dictionary = {}
var _confirm: SabaccButton
var _count: Label
var _card_grid: GridContainer
var _card_scroll: ScrollContainer


static func open(host: Node, p_match: Match, p_pending: Dictionary) -> ChoicePanel:
	var c := ChoicePanel.new()
	c.m = p_match
	c.pending = p_pending
	var layer := CanvasLayer.new()
	layer.layer = 40
	host.add_child(layer)
	layer.add_child(c)
	c._build()
	return c


func _build() -> void:
	UIKit.fill_rect(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.78)
	UIKit.fill_rect(dim)
	add_child(dim)
	var v := VBoxContainer.new()
	v.name = "Box"
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	_fit()
	get_viewport().size_changed.connect(_fit)
	v.add_child(UIKit.aurebesh("choose", 22))
	var kind: String = pending.get("kind", "")
	var title := UIKit.title(_title_for(kind), 34, Sabacc.C_ACCENT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	var prompt := UIKit.label(pending.get("prompt", ""), 20, Sabacc.C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(prompt)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	if kind == "name_card":
		_build_card_name_picker(v)
	elif kind == "option":
		var src := m.card(pending.get("src", 0))
		if pending.has("reveal"):
			_add_cards(v, pending["reveal"], false)
		elif src:
			_add_cards(v, [src.uid], false)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var labels: Array = pending.get("labels", [])
		for i in labels.size():
			var b := SabaccButton.make(str(labels[i]), SabaccButton.Style.PRIMARY if i == 0 else SabaccButton.Style.GOLD)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var idx: int = pending["options"][i]
			b.pressed.connect(func(): _submit([idx]))
			col.add_child(b)
		if int(pending.get("min", 1)) == 0:
			var skip := SabaccButton.make("Skip", SabaccButton.Style.GHOST)
			skip.pressed.connect(func(): _submit([]))
			col.add_child(skip)
		if pending.get("op") == "_ordered_triggers":
			var scroll := ScrollContainer.new()
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
			scroll.follow_focus = true
			v.add_child(scroll)
			scroll.add_child(col)
		else:
			v.add_child(col)
	elif kind in ["yesno", "mulligan"]:
		if kind == "mulligan":
			_add_cards(v, _hand_uids(), false)
		var yes := SabaccButton.make("Mulligan" if kind == "mulligan" else "Yes", SabaccButton.Style.GOLD if kind == "mulligan" else SabaccButton.Style.PRIMARY)
		var no := SabaccButton.make("Keep hand" if kind == "mulligan" else "No", SabaccButton.Style.PRIMARY if kind == "mulligan" else SabaccButton.Style.GHOST, "", kind == "mulligan")
		yes.custom_minimum_size.x = 220
		no.custom_minimum_size.x = 220
		yes.pressed.connect(func(): _submit([1]))
		no.pressed.connect(func(): _submit([0]))
		buttons.add_child(no)
		buttons.add_child(yes)
	else:
		var shown: Array = pending.get("reveal", pending.get("options", []))
		_add_cards(v, shown, int(pending.get("max", 1)) > 0)
		_count = UIKit.label("", 18, Sabacc.C_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		v.add_child(_count)
		_confirm = SabaccButton.make("Confirm", SabaccButton.Style.PRIMARY, "", true)
		_confirm.custom_minimum_size.x = 240
		_confirm.pressed.connect(func(): _submit(_sel))
		buttons.add_child(_confirm)
		_update()
	v.add_child(buttons)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, Sabacc.anim(0.2))


func _fit() -> void:
	var vs := get_viewport_rect().size
	var v: Control = get_node("Box")
	v.position = Vector2(vs.x * 0.04, vs.y * 0.08)
	v.size = Vector2(vs.x * 0.92, vs.y * 0.84)
	if _card_grid:
		var card_scale := _scale()
		_card_grid.columns = _cols()
		_card_scroll.custom_minimum_size.y = (CardView.PORTRAIT.y * card_scale + 32) * _rows()
		for card: CardView in _views.values():
			card.get_parent().custom_minimum_size = CardView.PORTRAIT * card_scale + Vector2(0, 20)
			card.home_scale = Vector2.ONE * card_scale
			card.scale = card.home_scale


func _build_card_name_picker(container: VBoxContainer) -> void:
	if not pending.get("reveal", []).is_empty():
		_add_cards(container, pending["reveal"], false)
	var search := LineEdit.new()
	search.placeholder_text = "Search card names"
	search.custom_minimum_size.y = 44
	container.add_child(search)
	var results := ItemList.new()
	results.custom_minimum_size.y = 144
	results.size_flags_vertical = Control.SIZE_EXPAND_FILL
	container.add_child(results)
	var choose := SabaccButton.make("Name card", SabaccButton.Style.PRIMARY)
	container.add_child(choose)
	var labels: Array = pending["labels"]
	var refresh := func(query: String):
		results.clear()
		for i in labels.size():
			if query.is_empty() or str(labels[i]).containsn(query):
				results.add_item(labels[i])
				results.set_item_metadata(results.item_count - 1, pending["options"][i])
		choose.disabled = results.item_count == 0
		if results.item_count > 0:
			results.select(0)
	var submit_name := func():
		var selected := results.get_selected_items()
		if not selected.is_empty():
			_submit([results.get_item_metadata(selected[0])])
	search.text_changed.connect(refresh)
	search.text_submitted.connect(func(_query): submit_name.call())
	choose.pressed.connect(submit_name)
	results.item_activated.connect(func(_index): submit_name.call())
	refresh.call("")


func _title_for(kind: String) -> String:
	if kind == "name_card":
		return "Name a card"
	if kind == "disclose":
		return "Disclose aspects"
	if kind == "disclosure_reveal":
		return "Disclosed cards"
	if kind == "ready_resources":
		return "Ready resources"
	if kind == "hand" and pending.get("op", "") == "play_from_hand":
		return "Play a card"
	if kind == "hand" and pending.get("op", "") in ["_resource_hand", "_sundari_resource"]:
		return "Resource a card"
	return {"option": "Choose one", "mulligan": "Opening hand", "resource": "Resources", "hand": "Discard", "scry": "Look at the top of your deck",
		"search": "Search your deck", "yesno": "Optional ability"}.get(kind, "Choose")


func _hand_uids() -> Array:
	var out: Array = []
	for c in m.players[pending["player"]].hand:
		out.append(c.uid)
	return out


func _add_cards(v: VBoxContainer, uids: Array, selectable: bool) -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = (CardView.PORTRAIT.y * _scale() + 32) * _rows()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	# portrait: two rows of cards so they stay readable; landscape: one row
	var row := GridContainer.new()
	_card_grid = row
	_card_scroll = scroll
	row.columns = _cols()
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	center.add_child(row)
	v.add_child(scroll)
	var i := 0
	for uid in uids:
		var ci := m.card(uid)
		if ci == null:
			continue
		var holder := Control.new()
		holder.custom_minimum_size = CardView.PORTRAIT * _scale() + Vector2(0, 20)
		row.add_child(holder)
		var cv := CardView.create(ci.id, ci)
		cv.face_down = pending.get("hidden_cards", false)
		cv.draggable = false
		cv.hover_lift = false
		cv.pivot_offset = Vector2.ZERO
		cv.home_scale = Vector2(_scale(), _scale())
		cv.scale = cv.home_scale
		cv.home_pos = Vector2(0, 10)
		cv.position = cv.home_pos
		holder.add_child(cv)
		var selectable_card: bool = selectable and uid in pending.get("options", [])
		cv.dim = selectable and not selectable_card
		if selectable_card:
			cv.tapped.connect(func(_c): _toggle(uid))
		if not cv.face_down:
			cv.inspect_requested.connect(func(c): InspectOverlay.open(self, c.card_id, c.get_global_rect(), ci))
		_views[uid] = cv
		UIKit.pop_in(cv, i * 0.05)
		i += 1


func _count_cards() -> int:
	if pending.get("kind", "") == "mulligan":
		return maxi(1, m.players[pending["player"]].hand.size())
	return maxi(1, pending.get("reveal", pending.get("options", [])).size())


func _rows() -> int:
	var vs := get_viewport_rect().size
	return 2 if vs.y >= vs.x and _count_cards() > 3 else 1


func _cols() -> int:
	if pending.get("effect", {}).get("whole_deck", false):
		return 3 if get_viewport_rect().size.y >= get_viewport_rect().size.x else 6
	return ceili(_count_cards() / float(_rows()))


func _scale() -> float:
	var vs := get_viewport_rect().size
	var cols := _cols()
	var rows := _rows()
	var by_w := (vs.x * 0.9 - (cols - 1) * 12) / cols / CardView.PORTRAIT.x
	var by_h := (vs.y * (0.5 if vs.y >= vs.x else 0.5) - (rows - 1) * 12) / rows / CardView.PORTRAIT.y
	return clampf(minf(by_w, by_h), 0.3, 1.0)


func _toggle(uid: int) -> void:
	if uid in _sel:
		_sel.erase(uid)
	else:
		if _sel.size() >= int(pending["max"]):
			if int(pending["max"]) == 1:
				_sel.clear()
			else:
				return
		_sel.append(uid)
	Sfx.play("click")
	for k in _views:
		var cv: CardView = _views[k]
		cv.selected = k in _sel
		var target := Vector2(0, -8 if k in _sel else 10)
		cv.create_tween().tween_property(cv, "position", target, Sabacc.anim(0.15)).set_trans(Tween.TRANS_BACK)
	_update()


func _update() -> void:
	if _confirm == null:
		return
	var mn := int(pending["min"])
	var mx := int(pending["max"])
	_confirm.disabled = _sel.size() < mn or _sel.size() > mx
	if pending["kind"] == "disclose" and not pending["effect"].get("any_aspect", false) and not _sel.is_empty():
		_confirm.disabled = not Effects.covers_aspects(m, _sel, pending["effect"].get("aspects", []))
	_count.text = ("Select %d" % mn if mn == mx else "Select %d–%d" % [mn, mx]) + "   (%d chosen)" % _sel.size()
	var budget: int = pending.get("effect", {}).get("combined_cost", -1)
	var hp_budget: int = pending.get("effect", {}).get("combined_hp", -1)
	var power_budget: int = pending.get("effect", {}).get("combined_power", -1)
	_confirm.disabled = _confirm.disabled or not Effects.selection_allowed(m, _sel, pending.get("effect", {}))
	if budget >= 0:
		var total := Effects.selection_cost(m, _sel)
		_count.text += " · %d/%d combined cost" % [total, budget]
	if hp_budget >= 0:
		_count.text += " · %d/%d remaining HP" % [Effects.selection_hp(m, _sel), hp_budget]
	if power_budget >= 0:
		_count.text += " · %d/%d combined power" % [Effects.selection_power(m, _sel), power_budget]
	if mx == 0:
		_count.hide()
		_confirm.text = "Continue"
	elif mn == 0 and _sel.is_empty():
		_confirm.text = "Skip"
	else:
		_confirm.text = "Confirm"


func _submit(sel: Array) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, Sabacc.anim(0.15))
	await tw.finished
	submitted.emit(sel)
	get_parent().queue_free()
