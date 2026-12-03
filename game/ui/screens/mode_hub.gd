extends ScreenBase
var _box: VBoxContainer
var _scroll: ScrollContainer


func build() -> void:
	var campaigns: bool = Router.params.get("section", "campaigns") == "campaigns"
	set_header("Campaigns" if campaigns else "Battles", "play")
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 18)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	_scroll.add_child(_box)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var entries := [
		["Saga Campaign", "Story episodes, branching encounters and treasures", "episodes", {}],
	] if campaigns else [
		["Arena", "Ranked Premier · bring your own deck and climb against stronger bots", "quick", {"arena": true}],
		["Traditional Battle", "Standard Star Wars: Unlimited · one pack every two completed games", "quick", {"format": 0}],
		["Custom Battle", "One Lane, Ground, Space and other quick formats", "quick", {"format": 1}],
		["My Decks", "Build and edit decks using your unlocked collection", "decks", {}],
	]
	for entry in entries:
		var button := SabaccButton.make(entry[0], SabaccButton.Style.PRIMARY, "star" if campaigns else "fight")
		button.custom_minimum_size.y = 80
		button.pressed.connect(func(): Router.go(entry[2], entry[3]))
		_box.add_child(button)
		var text := UIKit.label(entry[1], 19, Sabacc.C_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_box.add_child(text)


func relayout(_p: bool, rect: Rect2) -> void:
	var width := minf(rect.size.x, 760)
	_scroll.position = Vector2((rect.size.x - width) / 2, 10)
	_scroll.size = Vector2(width, rect.size.y - 10)
