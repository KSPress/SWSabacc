extends Node
## Screen navigation with a hyperspace-style fade. Screens read Router.params.

signal screen_changed(path: String)

const SCREENS := {
	"play": "res://ui/screens/play_carousel.tscn",
	"conquest": "res://ui/screens/galactic_conquest.tscn",
	"mini_games": "res://ui/screens/mini_games.tscn",
	"sabacc_war": "res://ui/screens/sabacc_war.tscn",
	"hub": "res://ui/screens/mode_hub.tscn",
	"packs": "res://ui/screens/pack_opening.tscn",
	"customization": "res://ui/screens/customization.tscn",
	"menu": "res://ui/screens/main_menu.tscn",
	"welcome": "res://ui/screens/welcome.tscn",
	"episodes": "res://ui/screens/episode_select.tscn",
	"chapter": "res://ui/screens/chapter_map.tscn",
	"match": "res://ui/screens/match_screen.tscn",
	"reward": "res://ui/screens/reward_screen.tscn",
	"collection": "res://ui/screens/collection.tscn",
	"stats": "res://ui/screens/account_stats.tscn",
	"settings": "res://ui/screens/settings_screen.tscn",
	"quick": "res://ui/screens/quick_match.tscn",
	"decks": "res://ui/screens/decks.tscn",
	"spotlight": "res://ui/screens/spotlight_select.tscn",
	"spotlight_run": "res://ui/screens/spotlight_map.tscn",
	"deck_editor": "res://ui/screens/deck_editor.tscn",
}

var params: Dictionary = {}
var _layer: CanvasLayer
var _fade: ColorRect
var _busy := false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and handle_back():
		get_viewport().set_input_as_handled()


## Dismiss only the highest modal, then navigate back from ordinary screens.
## Android Back must not quit the app or abandon an active match.
func handle_back() -> bool:
	if _busy:
		return true
	var top: Control
	var highest := -1
	for candidate in get_tree().get_nodes_in_group("back_dismissible"):
		if not candidate.is_visible_in_tree():
			continue
		var layer := candidate.get_parent() as CanvasLayer
		if layer and layer.layer > highest:
			highest = layer.layer
			top = candidate
	if top:
		top.request_back()
		return true
	var scene := get_tree().current_scene as ScreenBase
	if scene:
		return scene.request_screen_back()
	return false


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_fade)


func go(screen: String, p := {}) -> void:
	if _busy:
		return
	if screen != "match":
		Appearance.end_match()
	_busy = true
	params = p
	var path: String = SCREENS.get(screen, screen)
	Sfx.play("whoosh")
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, Sabacc.anim(0.18))
	await tw.finished
	var conquest_settings: bool = screen == "settings" and p.get("return_to") == "conquest"
	var conquest_battle: bool = screen == "match" and p.get("mode") == "conquest"
	if screen == "conquest" or conquest_battle or conquest_settings:
		var faction := maxi(0, Appearance.conquest_faction)
		if Conquest.run and not conquest_settings:
			faction = int(Conquest.run.state["player"])
		Appearance.set_conquest_faction(faction)
	else:
		Appearance.set_conquest_faction(-1)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, Sabacc.anim(0.25))
	await tw2.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
	screen_changed.emit(path)
