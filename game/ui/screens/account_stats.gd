extends ScreenBase

const HEATMAP_WEEKS := 12
const MODE_NAMES := {"campaigns": "Campaigns", "battles": "Battles", "conquest": "Galactic Conquest", "mini_games": "Mini Games"}
const MODE_COLORS := {"campaigns": Color("#e8bd54"), "battles": Color("#ad5243"),
	"conquest": Color("#36b5b6"), "mini_games": Color("#9c81cc")}
const ASPECT_COLORS := {"vigilance": Color("#3297e3"), "command": Color("#5ba664"),
	"aggression": Color("#e34c49"), "cunning": Color("#e7be4b")}

var _scroll: ScrollContainer


func build() -> void:
	set_header("Account Stats")
	var stats := Progression.account_stats()
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	_scroll.add_child(content)
	_add_daily_activity(content, stats["daily_play"])

	var wins := int(stats["wins"])
	var draws := int(stats["draws"])
	var losses := maxi(0, int(stats["matches"]) - wins - draws)
	var results := UIKit.panel(Sabacc.C_PANEL, Sabacc.C_LINE)
	var chart := VBoxContainer.new()
	chart.add_theme_constant_override("separation", 10)
	chart.add_child(UIKit.label("Win / Loss Ratio", 24))
	var bar := SaberRatio.new()
	bar.wins = wins
	bar.losses = losses
	bar.custom_minimum_size.y = 32
	chart.add_child(bar)
	var counts := HBoxContainer.new()
	var win_label := UIKit.label("%d wins" % wins, 18, Color("74b4ff"))
	win_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	counts.add_child(win_label)
	counts.add_child(UIKit.label("%d losses" % losses, 18, Color("ff8792")))
	chart.add_child(counts)
	if draws > 0:
		chart.add_child(UIKit.label("%d draws" % draws, 16, Sabacc.C_DIM))
	results.add_child(chart)
	content.add_child(results)

	var aspect := _favorite(stats["played_aspects"], ["vigilance", "command", "aggression", "cunning"])
	var alignment := _favorite(stats["aspects"], ["heroism", "villainy"])
	var leader := _favorite(stats["leaders"], stats["leaders"].keys())
	var art := preload("res://ui/kit/set_art.gd")
	var expansion := _favorite(stats["boosters"], art.SETS)
	var packs_bought := 0
	for count in stats["boosters"].values():
		packs_bought += int(count)
	if aspect.is_empty():
		_add_stat(content, "Favorite Aspect", "")
	else:
		_center_item(content, "Favorite Aspect", AspectIcon.make(aspect, 65))
	if alignment.is_empty():
		_add_stat(content, "Hero or Villain", "")
	else:
		var alignment_box := VBoxContainer.new()
		alignment_box.alignment = BoxContainer.ALIGNMENT_CENTER
		var word := UIKit.aurebesh(alignment, 30, Color("fff0ae") if alignment == "heroism" else Color("de83ff"))
		word.visible = true
		word.tooltip_text = alignment.capitalize()
		alignment_box.add_child(word)
		var symbol := AspectIcon.make(alignment, 65)
		symbol.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		alignment_box.add_child(symbol)
		_center_item(content, "Hero or Villain", alignment_box)
	if leader.is_empty():
		_add_stat(content, "Favorite Leader", "")
	else:
		var tile := Control.new()
		var card := CardView.create(leader)
		tile.custom_minimum_size = CardView.LANDSCAPE * 0.82
		card.pivot_offset = Vector2.ZERO
		card.scale = Vector2.ONE * 0.82
		card.draggable = false
		card.hover_lift = false
		card.tapped.connect(func(c): InspectOverlay.open(self, c.card_id, c.get_global_rect()))
		card.inspect_requested.connect(func(c): InspectOverlay.open(self, c.card_id, c.get_global_rect()))
		tile.add_child(card)
		_center_item(content, "Favorite Leader", tile)
	_center_item(content, "Total Credits Earned", UIKit.credit_label(str(int(stats["credits_earned"]))))
	_add_stat(content, "Total Games Played", str(int(stats["matches"])))
	var logo := art.texture(expansion, "logo")
	if logo:
		var image := TextureRect.new()
		image.texture = logo
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size = Vector2(240, 86)
		image.tooltip_text = CardLibrary.expansion_title(expansion)
		_center_item(content, "Favorite Set", image)
	else:
		_add_stat(content, "Favorite Set", CardLibrary.expansion_title(expansion))
	_add_stat(content, "Total Boosters Purchased", str(packs_bought))


func _add_daily_activity(content: VBoxContainer, days: Dictionary) -> void:
	var section := UIKit.panel(Sabacc.C_PANEL, Sabacc.C_LINE)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	section.add_child(column)
	content.add_child(section)
	var today := Progression.today()
	var streak := Progression.daily_streak(today)
	column.add_child(UIKit.label("%d-day play streak" % streak, 25))
	var reward := UIKit.label("Earn 100 credits with your first completed game each day.", 17, Sabacc.C_DIM)
	reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(reward)
	var grid := GridContainer.new()
	grid.columns = HEATMAP_WEEKS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	column.add_child(grid)
	var detail := UIKit.label("Select a played day for details.", 18, Sabacc.C_TEXT)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(detail)
	var legend := UIKit.label("Top half shows the mode. Bottom half shows the aspect. Brightness reflects play time. White glow marks Heroism. Dark shadow marks Villainy.", 16, Sabacc.C_DIM)
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(legend)
	for offset in range(1 - HEATMAP_WEEKS * 7, 1):
		var date := Progression.play_date(today, offset)
		var activity: Dictionary = days.get(date, {})
		if activity.is_empty():
			continue
		var cell := DayCell.new()
		grid.add_child(cell)
		cell.play_seconds = float(activity.get("seconds", -1.0))
		var modes: Dictionary = activity.get("modes", {})
		if modes.is_empty():
			modes = activity.get("durations", {})
		var aspects: Dictionary = activity.get("aspects", {})
		var favorite_mode := _favorite(modes, MODE_NAMES.keys())
		var favorite_aspect := _favorite(aspects, ASPECT_COLORS.keys())
		var alignment := signi(int(aspects.get("heroism", 0)) - int(aspects.get("villainy", 0)))
		var summary := "%s  ·  %s  ·  %s" % [date, MODE_NAMES.get(favorite_mode, "Played"),
			favorite_aspect.capitalize() if not favorite_aspect.is_empty() else "No aspect played"]
		if cell.play_seconds >= 0.0:
			var minutes := floori(cell.play_seconds / 60.0)
			summary += "  ·  " + ("%d min played" % minutes if minutes > 0 else "Under 1 min played")
		if alignment != 0:
			summary += "  ·  " + ("Heroism" if alignment > 0 else "Villainy")
		cell.mode_tint = MODE_COLORS.get(favorite_mode, DayCell.EMPTY)
		cell.aspect_tint = ASPECT_COLORS.get(favorite_aspect, DayCell.EMPTY)
		cell.polarity = alignment
		cell.today = offset == 0
		cell.tooltip_text = summary
		cell.accessibility_name = summary
		cell.pressed.connect(func(): detail.text = summary)
		cell.queue_redraw()
		if cell.today:
			detail.text = summary
	if grid.get_child_count() == 0:
		detail.text = "Play a game to fill the heat map."


func _center_item(content: VBoxContainer, caption: String, item: Control) -> void:
	var panel := UIKit.panel(Sabacc.C_PANEL, Sabacc.C_LINE)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.add_child(UIKit.label(caption, 19, Sabacc.C_DIM, HORIZONTAL_ALIGNMENT_CENTER))
	item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(item)
	panel.add_child(column)
	content.add_child(panel)


func _favorite(counts: Dictionary, candidates: Array) -> String:
	var best := ""
	var most := 0.0
	for id in candidates:
		var count := float(counts.get(id, 0))
		if count > most or (count == most and count > 0 and str(id) < best):
			most = count
			best = str(id)
	return best


func _add_stat(content: VBoxContainer, caption: String, value: String) -> void:
	var panel := UIKit.panel(Sabacc.C_PANEL, Sabacc.C_LINE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := UIKit.label(caption, 19, Sabacc.C_DIM)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var amount := UIKit.label("—" if value.is_empty() else value, 20, Sabacc.C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(amount)
	panel.add_child(row)
	content.add_child(panel)


func relayout(_p: bool, rect: Rect2) -> void:
	var width := minf(760.0, rect.size.x)
	_scroll.position.x = (rect.size.x - width) * 0.5
	_scroll.size = Vector2(width, rect.size.y)

class DayCell extends Button:
	const EMPTY := Color("#253041")
	const CELL_SIZE := 29.0
	var play_seconds := -1.0
	var mode_tint := EMPTY
	var aspect_tint := EMPTY
	var polarity := 0
	var today := false

	func _ready() -> void:
		custom_minimum_size = Vector2.ONE * CELL_SIZE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for style in ["normal", "pressed", "hover", "disabled", "focus"]:
			add_theme_stylebox_override(style, StyleBoxEmpty.new())
		resized.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func fill_opacity() -> float:
		return 1.0 if play_seconds < 0.0 else clampf(play_seconds / 600.0, 0.0, 1.0)

	func glow_strength() -> float:
		var tiers := maxi(0, floori((play_seconds - 600.0) / 300.0))
		return 1.0 - pow(0.78, tiers)

	func _draw() -> void:
		var extent := minf(size.x, size.y) - 4.0
		var tile := Rect2((size - Vector2.ONE * extent) * 0.5, Vector2.ONE * extent)
		var nw := tile.position
		var ne := Vector2(tile.end.x, tile.position.y)
		var se := tile.end
		var sw := Vector2(tile.position.x, tile.end.y)
		var opacity := fill_opacity()
		var glow := glow_strength()
		if glow > 0.0:
			var tint := mode_tint.lerp(aspect_tint, 0.4).lightened(glow * 0.52)
			for layer in range(4, 0, -1):
				draw_rect(tile.grow(layer), Color(tint, glow * 0.20))
		if polarity > 0:
			draw_rect(tile.grow(2.0), Color(1.0, 1.0, 1.0, 0.2 * opacity))
			draw_rect(tile.grow(1.0), Color(1.0, 1.0, 1.0, 0.68 * opacity))
		elif polarity < 0:
			draw_rect(tile.grow(1.5), Color(Color("#050609"), opacity))
		draw_colored_polygon(PackedVector2Array([nw, ne, se]), Color(mode_tint.lightened(glow * 0.42), opacity))
		draw_colored_polygon(PackedVector2Array([nw, se, sw]), Color(aspect_tint.lightened(glow * 0.42), opacity))
		if today or has_focus():
			draw_rect(tile.grow(1.0), Sabacc.C_TEXT, false, 1.0)


class SaberRatio extends Control:
	var wins := 0
	var losses := 0
	var time := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _process(delta: float) -> void:
		if not Sabacc.perf() and wins + losses > 0:
			time += delta
			queue_redraw()

	func _draw() -> void:
		var total := wins + losses
		var center := size.y / 2
		draw_line(Vector2(0, center), Vector2(size.x, center), Color("243140"), 4, true)
		if total == 0:
			return
		var split := size.x * float(wins) / total
		_blade(0.0, split, Color("458cff"), time)
		_blade(split, size.x, Color("ff404d"), time + 1.2)

	func _blade(start: float, finish: float, tint: Color, phase: float) -> void:
		if finish <= start:
			return
		var intensity := 0.78 + 0.14 * sin(phase * 17) + 0.08 * sin(phase * 37)
		var from := Vector2(start, size.y / 2)
		var to := Vector2(finish, size.y / 2)
		for width in [27.0, 18.0, 11.0]:
			draw_line(from, to, Color(tint, intensity * 2.7 / width), width, true)
		draw_line(from, to, Color(tint, intensity), 7.0, true)
		draw_line(from, to, tint.lerp(Color.WHITE, intensity * 0.85), 2.5, true)
