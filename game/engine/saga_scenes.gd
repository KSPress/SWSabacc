class_name SagaScenes
extends RefCounted

const FILM := preload("res://ui/kit/datapad_film.gdshader")
static var _scenes: Dictionary = {}


static func catalog() -> Dictionary:
	if _scenes.is_empty():
		_scenes = JSON.parse_string(FileAccess.get_file_as_string("res://data/saga_scenes.json"))
	return _scenes


static func film_layer() -> TextureRect:
	var overlay := TextureRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var material := ShaderMaterial.new()
	material.shader = FILM
	material.set_shader_parameter("animated", not Sabacc.perf())
	overlay.material = material
	overlay.resized.connect(_update_crop.bind(overlay))
	return overlay


static func set_film_photo(layer: TextureRect, photo: Texture2D, enabled: bool,
		focus_y := -1.0, motion_path := "") -> void:
	layer.texture = _scene_texture(layer, photo if enabled else null, motion_path if enabled else "")
	layer.visible = layer.texture != null
	layer.set_meta("crop_focus_y", focus_y)
	layer.stretch_mode = TextureRect.STRETCH_SCALE if focus_y >= 0.0 else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_update_crop(layer)
	(layer.material as ShaderMaterial).set_shader_parameter("animated", not Sabacc.perf())


static func _scene_texture(layer: TextureRect, photo: Texture2D, motion_path: String) -> Texture2D:
	var player := layer.get_node_or_null("SceneMotion") as VideoStreamPlayer
	if motion_path.is_empty() or Sabacc.perf():
		if player:
			player.stop()
			player.stream = null
		return photo
	if not player:
		player = VideoStreamPlayer.new()
		player.name = "SceneMotion"
		player.loop = true
		player.buffering_msec = 100
		player.hide()
		layer.add_child(player)
	if not player.stream or player.stream.resource_path != motion_path:
		player.stream = load(motion_path) as VideoStream
	if player.stream and not player.is_playing():
		player.play()
	var frame := player.get_video_texture() if player.is_playing() else null
	return frame if frame else photo


static func _update_crop(layer: TextureRect) -> void:
	var region := Vector4(0.0, 0.0, 1.0, 1.0)
	var focus_y: float = layer.get_meta("crop_focus_y", -1.0)
	if focus_y >= 0.0 and layer.texture and layer.size.x > 0.0 and layer.size.y > 0.0:
		var art_size := layer.texture.get_size()
		var cover_scale := maxf(layer.size.x / art_size.x, layer.size.y / art_size.y)
		var visible_fraction := layer.size / cover_scale / art_size
		region = Vector4((1.0 - visible_fraction.x) * 0.5,
			clampf(focus_y - visible_fraction.y * 0.5, 0.0, maxf(0.0, 1.0 - visible_fraction.y)),
			visible_fraction.x, visible_fraction.y)
	(layer.material as ShaderMaterial).set_shader_parameter("photo_crop", region)
