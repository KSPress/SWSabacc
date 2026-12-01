extends "res://ui/kit/conquest_hold_button.gd"
## Selectable Sabacc card in a planet's production catalog.

var card: Dictionary
var credits := -1
var show_variant := false
var show_subtitle := false
var show_cost := true
var card_extent := Vector2(158, 75)
var highlighted := false
var base_aspect := ""
var _sentinel: UnitEffects
var _production: Tween
var _unpack := 1.0:
	set(value):
		_unpack = value
		queue_redraw()


func set_selected(selected: bool) -> void:
	set_pressed_no_signal(selected)
	if highlighted == selected:
		return
	highlighted = selected
	if selected:
		_sentinel = UnitEffects.new()
		add_child(_sentinel)
		_sentinel.set_status(true, false, false)
		_layout()
	elif is_instance_valid(_sentinel):
		_sentinel.queue_free()
		_sentinel = null
	queue_redraw()


func play_production() -> void:
	if _production and _production.is_running():
		_production.kill()
	_unpack = 0.0
	_production = create_tween()
	_production.tween_property(self, "_unpack", 1.0, Sabacc.anim(0.44)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
var copies := 0:
	set(value):
		copies = value
		queue_redraw()
var _art: Texture2D
var _name_label: Label
var _price_label: HBoxContainer


func _ready() -> void:
	super._ready()
	custom_minimum_size = card_extent + Vector2(0, 76 if credits >= 0 else 57)
	for key in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	var subtitle: String = card.get("subtitle", "")
	tooltip_text = "%s · Hold to inspect" % card["name"] if subtitle.is_empty() else "%s · %s · Hold to inspect" % [card["name"], subtitle]
	if card.get("implemented") in ["partial", "manual"]:
		tooltip_text += "\nSome printed abilities are pending implementation."
	var art_key: String = card.get("art", card["id"])
	_art = Art.request(art_key, func(texture):
		_art = texture
		queue_redraw(), show_variant and Art.has_art(art_key, true))
	var title: String = card["name"]
	if (show_variant or show_subtitle) and not subtitle.is_empty():
		title += "\n" + subtitle
	_name_label = UIKit.label(title, 17, Sabacc.C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.max_lines_visible = 2
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_name_label)
	if credits >= 0:
		_price_label = UIKit.credit_label(str(credits), true, 18)
		add_child(_price_label)
	held.connect(func(): InspectOverlay.open(self, card["id"], get_global_rect()))
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	if is_instance_valid(_sentinel):
		_sentinel.scale = Vector2.ONE * 0.66
		_sentinel.position = Vector2(floorf(size.x * 0.5) - 52, 16)
	_name_label.position = Vector2(3, card_extent.y + 11)
	_name_label.size = Vector2(size.x - 6, 47)
	if _price_label:
		_price_label.position = Vector2(3, card_extent.y + 58)
		_price_label.size = Vector2(size.x - 6, 18)
	queue_redraw()


func _draw() -> void:
	if card.is_empty():
		return
	var face := Rect2(12, 4, size.x - 24, card_extent.y)
	var aspects: Array = card.get("aspects", [])
	var accent := UnitToken.frame_color(aspects) if base_aspect.is_empty() else Sabacc.aspect_color(base_aspect)
	for depth in range(2 if copies == 0 else copies - 1, 0, -1):
		var layer := UnitToken.silhouette(Rect2(face.position + Vector2(depth * 3.0, depth * 4.0), face.size))
		draw_colored_polygon(layer, Color("#0c1722"))
		UnitToken.draw_outline(self, layer, Color(accent, 0.30), 1.4)
	if not is_equal_approx(_unpack, 1.0):
		var height := face.size.y * lerpf(0.08, 1.0, _unpack)
		face = Rect2(face.position.x, face.get_center().y - height * 0.5, face.size.x, height)
	var outline := UnitToken.silhouette(face)
	UnitToken.draw_alignment_edge(self, outline, aspects, 0.75)
	UnitToken.draw_art(self, face, outline, _art, Color("#8994a7") if disabled else Color.WHITE, UnitToken.ART_UV)
	UnitToken.draw_face_frame(self, outline, Sabacc.C_GOLD if base_aspect.is_empty() and (highlighted or (is_hovered() and not disabled)) else accent, 0.85)
	if _unpack < 1.0:
		draw_colored_polygon(outline, Color(Sabacc.C_GOLD, 0.65 * (1.0 - _unpack)))
		return
	if show_cost:
		_draw_badge(face.position + Vector2(8, 13), str(int(card.get("cost", 0))))
	if copies > 0:
		_draw_badge(face.end - Vector2(8, 13), "%d×" % copies)


func _draw_badge(at: Vector2, value: String) -> void:
	draw_circle(at, 13, Color("#101b28"), true, -1.0, true)
	draw_arc(at, 13, 0, TAU, 20, Sabacc.C_GOLD, 1.3, true)
	UIKit.draw_fit(self, Sabacc.font_title, at + Vector2(-12, 5), value, HORIZONTAL_ALIGNMENT_CENTER, 24, 15, Sabacc.C_TEXT)
