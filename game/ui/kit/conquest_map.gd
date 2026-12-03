extends Control

signal world_selected(world: String)
signal fleet_selected(index: int)
signal fleet_dropped(index: int, world: String)
signal fleet_traded(source: int, target: int)
signal reserve_selected(world: String)

const GALAXY := preload("res://engine/conquest_galaxy.gd")
const MAP := preload("res://assets/branding/galactic_map.jpg")

var run: ConquestRun
var selected := ""
var fleet_index := 0
const INITIAL_ZOOM := 1.6
const ZOOM_MIN := 0.5
const ZOOM_MAX := 3.6
const DRAG_THRESHOLD := 7.0
const MARKER_TEXTURE_SIZE := 128
const PLANET_ICON_SIZE := 30.0
const FLEET_FACE_SCALE := 0.45
const FLEET_OFFSETS := [Vector2(-56, -29), Vector2(56, -29), Vector2(-56, 25), Vector2(56, 25), Vector2(0, -76)]
const MAP_BACKGROUND := Color("#07111e")
const MAP_IMAGE_INSET := 6.0
const MAP_EDGE_FADE := 36.0

var zoom := INITIAL_ZOOM
var camera_offset := Vector2.ZERO
var _previous_size := Vector2.ZERO
var _camera_region := Rect2()
var _world_bounds := Rect2()
var _clock := 0.0
var _pointer_down := false
var _moved := false
var _pointer_origin := Vector2.ZERO
var _pan_origin := Vector2.ZERO
var _touches := {}
var _drag_fleet := -1
var _drag_position := Vector2.ZERO
var _leaders := {}
var _planet_art := {}
var _inactive_worlds: Array = []
var _symbols := {}
var _planet_icon_centers := {}
var _reserve_faces := {}
var _fleet_positions := {}
var _marker := UnitEffects.new()


func _ready() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	resized.connect(_resize_camera)
	_resize_camera()
	add_child(_marker)
	_marker.set_status(true, false, false)
	_marker.z_index = 2
	_world_bounds = Rect2(GALAXY.WORLDS[run.state["worlds"].keys()[0]], Vector2.ZERO)
	_inactive_worlds = GALAXY.worlds_for_size(GALAXY.FULL_SIZE).filter(func(world): return not run.state["worlds"].has(world))
	for world in _inactive_worlds:
		_world_bounds = _world_bounds.merge(_world_label_rect(world))
	for world in run.state["worlds"]:
		_world_bounds = _world_bounds.expand(GALAXY.WORLDS[world])
		var planet := GALAXY.supplied_planet(world)
		if not planet and GALAXY.LEGACY_ORBITAL_ART.has(world):
			planet = Art.ui_texture("planets/" + GALAXY.LEGACY_ORBITAL_ART[world])
		if planet:
			var sprite := planet.get_image()
			var scale_factor := float(MARKER_TEXTURE_SIZE) / maxi(sprite.get_width(), sprite.get_height())
			if scale_factor < 1.0:
				var dimensions := Vector2i(Vector2(sprite.get_size()) * scale_factor)
				sprite.resize(dimensions.x, dimensions.y, Image.INTERPOLATE_LANCZOS)
			sprite.generate_mipmaps()
			_planet_art[world] = ImageTexture.create_from_image(sprite)
	_arrange_planet_icons()


func _arrange_planet_icons() -> void:
	var occupied: Array[Rect2] = []
	for world in run.state["worlds"]:
		var at: Vector2 = GALAXY.WORLDS[world]
		var radius := _planet_radius(world)
		occupied.append(Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0).grow(2))
		occupied.append(_world_label_rect(world).grow(2))
	for world in _inactive_worlds:
		occupied.append(_world_label_rect(world).grow(2))
	var worlds: Array = run.state["worlds"].keys()
	var special := worlds.filter(func(world): return not GALAXY.planet_icon(world, -1).is_empty())
	for world in special + worlds.filter(func(world): return world not in special):
		var at: Vector2 = GALAXY.WORLDS[world]
		var center := at - Vector2(0, _planet_radius(world) + 7.0 + PLANET_ICON_SIZE / 2.0)
		var border := Vector2.ONE * (PLANET_ICON_SIZE + 6.0)
		var badge := Rect2(center - border / 2.0, border)
		var tier := 0
		while true:
			badge.position.y = center.y - border.y / 2.0 - tier * 20.0
			var found := false
			for offset in [0.0, 24.0, -24.0, 42.0, -42.0]:
				badge.position.x = center.x + offset - border.x / 2.0
				if not occupied.any(func(rect): return rect.intersects(badge)):
					found = true
					break
			if found:
				break
			tier += 1
		_planet_icon_centers[world] = badge.get_center()
		occupied.append(badge)
		_world_bounds = _world_bounds.merge(badge)


func _planet_radius(world: String) -> float:
	return 14.0 if _planet_art.has(world) else 6.0


func _process(delta: float) -> void:
	_clock += delta
	if (_pointer_down or not _touches.is_empty()) and not run.incoming_attack().is_empty():
		_pointer_down = false
		_touches.clear()
		_drag_fleet = -1
		mouse_default_cursor_shape = Control.CURSOR_DRAG
	if _drag_fleet >= 0 and _moved and _camera_region.has_point(_drag_position):
		var inset := _camera_region.grow(-32.0)
		if inset.has_area():
			var edge := _drag_position - _drag_position.clamp(inset.position, inset.end)
			if not edge.is_zero_approx():
				_set_offset(camera_offset - edge * delta * 8.0)
	_marker.visible = not selected.is_empty()
	if _marker.visible:
		_marker.scale = Vector2.ONE * 0.42 * zoom
		_marker.position = world_position(selected) + Vector2(-35, -25) * zoom
	queue_redraw()


func _draw() -> void:
	if not run:
		return
	draw_rect(Rect2(Vector2.ZERO, size), MAP_BACKGROUND)
	draw_set_transform(camera_offset, 0.0, Vector2.ONE * zoom)
	var map_area := Rect2(Vector2.ZERO, MAP.get_size()).grow(-MAP_IMAGE_INSET)
	draw_texture_rect_region(MAP, map_area, map_area)
	draw_rect(map_area, Color(0.015, 0.032, 0.068, 0.62))
	_fade_chart_edge(map_area.position, Vector2(map_area.end.x, map_area.position.y), Vector2.DOWN)
	_fade_chart_edge(Vector2(map_area.position.x, map_area.end.y), map_area.end, Vector2.UP)
	_fade_chart_edge(map_area.position, Vector2(map_area.position.x, map_area.end.y), Vector2.RIGHT)
	_fade_chart_edge(Vector2(map_area.end.x, map_area.position.y), map_area.end, Vector2.LEFT)
	var worlds: Dictionary = run.state["worlds"]
	var faction := int(run.state["player"])
	_layout_fleets(faction)
	var planner := run.fleet(faction, fleet_index)
	var preview := run.path(faction, planner["world"], selected) if run.idle(planner) else []
	var active_edges := {}
	var previous: String = planner["world"]
	for world in planner["route"] if not planner["route"].is_empty() else preview:
		active_edges[[previous, world]] = true
		active_edges[[world, previous]] = true
		previous = world
	for name in _inactive_worlds:
		var at: Vector2 = GALAXY.WORLDS[name]
		draw_circle(at, 6, Color("#192734"), true, -1.0, true)
		draw_arc(at, 6, 0.0, TAU, 16, Color("#7b8997"), 1.3, true)
		_draw_world_label(name, Color("#87919b"))
	for lane in run.lanes():
		if worlds.has(lane[0]) and worlds.has(lane[1]):
			var active: bool = active_edges.has(lane.slice(0, 2))
			var points := GALAXY.lane_points(lane)
			var owner := int(worlds[lane[0]]["owner"])
			var controlled := owner >= 0 and owner == int(worlds[lane[1]]["owner"])
			var tint: Color = GALAXY.FACTIONS[owner]["color"] if controlled else Color("#7297b5")
			if active and not controlled:
				tint = GALAXY.FACTIONS[faction]["color"]
			if controlled or active:
				draw_polyline(points, Color(tint, 0.12), 11.0, true)
				draw_polyline(points, Color(tint, 0.26), 6.2, true)
				draw_polyline(points, Color(tint, 0.90), 2.9 if active else 2.1, true)
				if active:
					draw_polyline(points, tint.lerp(Color.WHITE, 0.56), 1.0, true)
			else:
				draw_polyline(points, Color("#071721"), 3.4, true)
				draw_polyline(points, Color(tint, 0.52), 1.5, true)
	for name in worlds:
		_draw_world(name, worlds[name])
	for battle in run.state["battles"].values():
		var world: String = battle["world"]
		if not run.visible_to(faction, world) and not faction in [int(battle["attacker"]), int(battle["defender"])]:
			continue
		var radius := _planet_radius(world) + 7.0
		var at: Vector2 = GALAXY.WORLDS[world]
		var progress := 1.0
		if battle.has("resolve_at"):
			progress = clampf((float(battle["resolve_at"]) - float(run.state["time"])) / ConquestRun.BOT_BATTLE_TIME, 0.0, 1.0)
		draw_arc(at, radius, -PI / 2.0, TAU * progress - PI / 2.0, 28, Color(Sabacc.C_EMPIRE, 0.8), 2.3, true)
	for name in _planet_icon_centers:
		var owner := int(worlds[name]["owner"])
		var symbol := GALAXY.planet_icon(name, -1)
		if symbol.is_empty():
			if owner < 0:
				continue
			symbol = GALAXY.FACTION_ICONS[owner]
		var identity := GALAXY.territory_identity(name, owner)
		var center: Vector2 = _planet_icon_centers[name]
		var planet: Vector2 = GALAXY.WORLDS[name]
		var direction := planet.direction_to(center)
		var tint: Color = identity["color"]
		var border := PLANET_ICON_SIZE / 2.0 + 2.0
		draw_line(planet + direction * (_planet_radius(name) + 2), center - direction * border, Color(tint, 0.7), 1.5, true)
		draw_circle(center, border, Color("#091723"), true, -1.0, true)
		draw_arc(center, border, 0, TAU, 32, Color(tint, 0.5), 1.0, true)
		_draw_symbol(symbol, center, tint, _icon_phase(planet), PLANET_ICON_SIZE)
	_draw_reserves(faction)
	for owner in GALAXY.FACTIONS.size():
		for index in run.fleets(owner).size():
			var task := run.fleet(owner, index)
			if _fleet_positions.has(Vector2i(owner, index)):
				_draw_fleet(owner, task, index)
	for shipment in run.state["shipments"]:
		if int(shipment["faction"]) != faction and not run.visible_to(faction, shipment["world"]):
			continue
		var at := _traveler_at(shipment)
		var color: Color = GALAXY.FACTIONS[int(shipment["faction"])]["color"]
		draw_circle(at, 6.0, Color("#081821"))
		draw_circle(at, 3.5, color)
		draw_arc(at, 7.0, 0, TAU, 12, color, 1, true)
	for probe in run.state["probes"]:
		if int(probe["faction"]) == faction:
			var at := _traveler_at(probe)
			draw_arc(at, 6.0, 0, TAU, 8, Color("#b8ffe6"), 1.5, true)
	for world in worlds:
		_draw_world_label(world)
	if _drag_fleet >= 0 and _moved:
		var target := _trade_target(_drag_position, _drag_fleet)
		var goal := _world_at((_drag_position - camera_offset) / zoom)
		if target >= 0:
			var anchor: Vector2 = _fleet_placement(faction, run.fleet(faction, target), target)[1]
			var face := Rect2(anchor - Vector2(46, 27), Vector2(92, 54))
			UnitToken.draw_outline(self, UnitToken.silhouette(face), Appearance.color_at(), 2.0)
		elif not goal.is_empty() and run.can_order(faction, goal, _drag_fleet):
			draw_arc(GALAXY.WORLDS[goal], _planet_radius(goal) + 9, 0, TAU, 32, Appearance.color_at(), 2.0, true)
		var task := run.fleet(faction, _drag_fleet)
		_draw_commander(faction, task, (_drag_position - camera_offset) / zoom, 1.0)


func _fade_chart_edge(start: Vector2, end: Vector2, direction: Vector2) -> void:
	var fade := direction * MAP_EDGE_FADE
	var clear := Color(MAP_BACKGROUND, 0.0)
	draw_polygon(PackedVector2Array([start, end, end + fade, start + fade]),
		PackedColorArray([MAP_BACKGROUND, MAP_BACKGROUND, clear, clear]))


func _draw_reserves(faction: int) -> void:
	_reserve_faces.clear()
	var worlds: Dictionary = run.state["worlds"]
	var occupied := {}
	var obstacles: Array[Rect2] = []
	for world in worlds:
		obstacles.append(_world_label_rect(world))
		var radius := _planet_radius(world)
		var planet: Vector2 = GALAXY.WORLDS[world]
		obstacles.append(Rect2(planet - Vector2.ONE * radius, Vector2.ONE * radius * 2.0))
	for center in _planet_icon_centers.values():
		var radius := PLANET_ICON_SIZE * 0.5 + 2.0
		obstacles.append(Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0))
	for owner in GALAXY.FACTIONS.size():
		for index in run.fleets(owner).size():
			var task := run.fleet(owner, index)
			if not task["world"].is_empty() and run.idle(task) and task["leader_alive"]:
				occupied[task["world"]] = true
			if _fleet_positions.has(Vector2i(owner, index)):
				var at: Vector2 = _fleet_placement(owner, task, index)[1]
				obstacles.append(_fleet_hit_box(at).grow(5.0))
	for world in worlds:
		var site: Dictionary = worlds[world]
		var owner := int(site["owner"])
		var count: int = site["cards"].size()
		if owner < 0 or count == 0 or occupied.has(world) or not run.visible_to(faction, world):
			continue
		var planet: Vector2 = GALAXY.WORLDS[world]
		var phase := planet.x * 0.06 + (0.0 if Sabacc.perf() else _clock * 0.55)
		var extent := _planet_radius(world) + 20.0
		var direction := Vector2.from_angle(phase)
		var face := Rect2()
		for offset in [0.0, 8.0, 16.0, 24.0, 32.0, 40.0]:
			var at: Vector2 = planet + direction * (extent + offset)
			face = Rect2(at - Vector2(16, 10), Vector2(32, 20))
			var footprint := Rect2(face.position, face.size + Vector2(4, 4)).grow(3.0)
			if not obstacles.any(func(obstacle): return obstacle.intersects(footprint)):
				break
		var center := face.get_center()
		var tint: Color = GALAXY.FACTIONS[owner]["color"]
		draw_arc(planet, extent + 3.0, 0.0, TAU, 30, Color(tint, 0.24), 1.0, true)
		for offset in [Vector2(4, 4), Vector2(2, 2), Vector2.ZERO]:
			var shape := UnitToken.silhouette(Rect2(face.position + offset, face.size))
			draw_colored_polygon(shape, Color("#112838"))
			UnitToken.draw_outline(self, shape, tint, 1.1)
		draw_string(Sabacc.font_body, center + Vector2(-12, 4), str(count), HORIZONTAL_ALIGNMENT_CENTER, 24, 13, Color.WHITE)
		obstacles.append(face.grow(4.0))
		if owner == faction:
			_reserve_faces[world] = face.grow(5.0)


func _draw_world(name: String, world: Dictionary) -> void:
	var at: Vector2 = GALAXY.WORLDS[name]
	var owner := int(world["owner"])
	var identity := GALAXY.territory_identity(name, owner)
	var tint: Color = identity["color"]
	var art: Texture2D = _planet_art.get(name)
	var radius := _planet_radius(name)
	draw_circle(at, radius + 4, Color(tint, 0.24 if selected == name else 0.11), true, -1.0, true)
	if art:
		var dimensions := art.get_size() * (radius * 2.0 / maxf(art.get_width(), art.get_height()))
		draw_texture_rect(art, Rect2(at - dimensions * 0.5, dimensions), false)
	else:
		draw_circle(at, 5, Color("#071723"))
		draw_circle(at, 2.5, Color("#edfaff"))
	draw_arc(at, radius + 1.0, 0, TAU, 28, tint, 1.4, true)


func _icon_phase(at: Vector2) -> float:
	return at.x * 0.05 + (0.0 if Sabacc.perf() else _clock * 0.86)


func _draw_symbol(symbol_id: String, center: Vector2, tint: Color, phase: float, extent: float) -> void:
	if not _symbols.has(symbol_id):
		var asset := "res://assets/conquest/icons/%s.png" % symbol_id
		_symbols[symbol_id] = load(asset) as Texture2D
	var symbol: Texture2D = _symbols[symbol_id]
	if not symbol:
		return
	var image_size := symbol.get_size()
	var dimensions := image_size * (extent / maxf(image_size.x, image_size.y))
	var rect := Rect2(center - dimensions * 0.5, dimensions)
	if symbol_id == "shadow-raiders":
		draw_circle(center, extent * 0.46, Color("#ded4f0"), true, -1.0, true)
	if symbol_id in ["ancient-sith", "shadow-raiders"]:
		tint = Color.WHITE
	var light := 0.86 if Sabacc.perf() else 0.83 + 0.12 * sin(phase * 19.0)
	draw_texture_rect(symbol, rect, false, Color(tint, light))
	if Sabacc.perf():
		return
	var band := 0.13
	var scan := fposmod(phase * 0.7, 1.0 - band)
	var source := Rect2(0, image_size.y * scan, image_size.x, image_size.y * band)
	var overlay := Rect2(rect.position + Vector2(sin(phase * 23.0) * 1.2, rect.size.y * scan),
		Vector2(rect.size.x, rect.size.y * band))
	draw_texture_rect_region(symbol, overlay, source, Color(tint.lerp(Color.WHITE, 0.5), 0.58))


func _world_label_rect(world: String) -> Rect2:
	var label := GALAXY.display_name(world)
	var label_width := Sabacc.font_body.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	return Rect2(GALAXY.WORLDS[world] + Vector2(-label_width * 0.5 - 4, _planet_radius(world) + 3), Vector2(label_width + 8, 16))


func _draw_world_label(world: String, tint := Color.TRANSPARENT) -> void:
	var rect := _world_label_rect(world)
	if tint == Color.TRANSPARENT:
		tint = GALAXY.territory_identity(world, int(run.state["worlds"][world]["owner"]))["color"]
	draw_rect(rect, Color(0.03, 0.07, 0.12, 0.9))
	draw_string(Sabacc.font_body, rect.position + Vector2(4, 12), GALAXY.display_name(world), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)


func _traveler_at(task: Dictionary) -> Vector2:
	if not task["route"].is_empty():
		return GALAXY.travel_position(task["world"], task["route"][0], run.travel_progress(task), run.lanes())
	return GALAXY.WORLDS[task["world"]]


func _fleet_placement(faction: int, task: Dictionary, index: int) -> Array:
	var key := Vector2i(faction, index)
	if _fleet_positions.has(key):
		return _fleet_positions[key]
	return _preferred_fleet_placement(faction, task, index)


func _fleet_hit_box(center: Vector2) -> Rect2:
	var size_at := (UnitToken.FACE.size * FLEET_FACE_SCALE).max(Vector2(44, 36) / zoom)
	return Rect2(center - size_at * 0.5, size_at)


func _layout_fleets(faction: int) -> void:
	_fleet_positions.clear()
	var occupied: Array[Rect2] = []
	for owner in GALAXY.FACTIONS.size():
		for index in run.fleets(owner).size():
			var task := run.fleet(owner, index)
			var entering: bool = owner >= GALAXY.PLAYER_FACTIONS and task["world"].is_empty() and (
				not task["route"].is_empty() or run.state["battles"].has(task["engagement"]))
			if not entering and (task["world"].is_empty() or (owner != faction and not run.visible_to(faction, task["world"])
					and (task["route"].is_empty() or not run.visible_to(faction, task["route"][0])))):
				continue
			var preferred := _preferred_fleet_placement(owner, task, index)
			var face := _fleet_hit_box(preferred[1]).grow(6.0)
			var center := _next_fleet_slot(face, occupied)
			_fleet_positions[Vector2i(owner, index)] = [preferred[0], center]
			occupied.append(Rect2(center - face.size * 0.5, face.size))


func _next_fleet_slot(face: Rect2, occupied: Array[Rect2]) -> Vector2:
	var row := 0
	while true:
		for column in [0, -1, 1, -2, 2]:
			var shift := Vector2((column + 0.5 * (row % 2)) * face.size.x, -row * face.size.y + (absi(column) % 2) * 10.0)
			var candidate := Rect2(face.position + shift, face.size)
			if not occupied.any(func(rect): return rect.intersects(candidate)):
				return candidate.get_center()
		row += 1
	return face.get_center()


func _preferred_fleet_placement(faction: int, task: Dictionary, index: int) -> Array:
	var battle: Dictionary = run.state["battles"].get(task["engagement"], {})
	var node: Vector2
	if not battle.is_empty():
		node = GALAXY.WORLDS[battle["world"]]
	elif task["world"].is_empty():
		var target: Vector2 = GALAXY.WORLDS[task["route"][0]]
		var direction := Vector2.from_angle(-TAU / 8.0 if faction == GALAXY.SHADOW_COLLECTIVE else TAU * 3.0 / 8.0)
		node = (target + direction * 135.0).lerp(target, run.travel_progress(task))
	else:
		node = _traveler_at(task)
	var offset: Vector2 = FLEET_OFFSETS[mini(index, FLEET_OFFSETS.size() - 1)]
	if faction == 2:
		offset.x = -offset.x
	if not task["engagement"].is_empty():
		# Separate the fleets when they share an attack site.
		offset = [Vector2(56, -28), Vector2(-56, -28), Vector2(0, -62),
			Vector2(66, 22), Vector2(-66, 22)][faction]
	return [node, node + offset]


func _draw_fleet(faction: int, task: Dictionary, index: int) -> void:
	var placement := _fleet_placement(faction, task, index)
	var node: Vector2 = placement[0]
	var center: Vector2 = placement[1]
	var color: Color = GALAXY.FACTIONS[faction]["color"]
	draw_line(node, center, Color(color, 0.62), 1.2, true)
	var opacity := 0.36 if faction == int(run.state["player"]) and index == _drag_fleet and _moved else 1.0
	_draw_commander(faction, task, center, opacity, center.x < node.x)


func _draw_commander(faction: int, task: Dictionary, center: Vector2, opacity: float, badge_left := false) -> void:
	var color := Color(GALAXY.FACTIONS[faction]["color"], opacity)
	var dimensions := UnitToken.FACE.size * FLEET_FACE_SCALE
	var face := Rect2(center - dimensions * 0.5, dimensions)
	var shape := UnitToken.silhouette(face)
	var id: String = task["leader"] if task["leader_alive"] else ""
	var aspects: Array = CardDB.card(id).get("aspects", [])
	UnitToken.draw_alignment_edge(self, shape, aspects, FLEET_FACE_SCALE)
	UnitToken.draw_art(self, face, shape, _deployed_leader_art(id), Color(Color.WHITE, opacity), UnitToken.ART_UV)
	var aspect: String = task.get("base_aspect", "") if run.uses_aspects() else ""
	var outline := color if aspect.is_empty() else Color(Sabacc.aspect_color(aspect), opacity)
	UnitToken.draw_face_frame(self, shape, outline, FLEET_FACE_SCALE)
	var badge_side := -1.0 if badge_left else 1.0
	var badge := center + Vector2(dimensions.x * 0.44 * badge_side, dimensions.y * 0.30)
	draw_circle(badge, 9.5, Color("#0a1928"))
	draw_arc(badge, 9.5, 0.0, TAU, 20, color, 1.0, true)
	draw_string(Sabacc.font_body, badge + Vector2(-8, 4), "%d" % task["cards"].size(), HORIZONTAL_ALIGNMENT_CENTER, 16, 10, color)
	if faction >= GALAXY.PLAYER_FACTIONS:
		var insignia := center + Vector2(0, -dimensions.y * 0.36)
		_draw_symbol(GALAXY.FACTION_ICONS[faction], insignia, color, _icon_phase(insignia), 17.0)


func _deployed_leader_art(id: String) -> Texture2D:
	if id.is_empty():
		return null
	if not _leaders.has(id):
		var art: String = CardDB.card(id).get("art", id)
		_leaders[id] = Art.request(art, func(loaded): _leaders[id] = loaded, Art.has_art(art, true))
	return _leaders[id]


func world_position(world: String) -> Vector2:
	return GALAXY.WORLDS[world] * zoom + camera_offset


func center_on(world: String) -> void:
	var point: Vector2 = GALAXY.WORLDS[world] * zoom
	var chart_bounds := _chart_pan_bounds()
	var offset := (camera_center() - point).clamp(chart_bounds.position, chart_bounds.end)
	var safe_region := _camera_clearance()
	if safe_region.has_area():
		offset = (point + offset).clamp(safe_region.position, safe_region.end) - point
	_set_offset(offset)


func camera_center() -> Vector2:
	return _camera_region.get_center() if _camera_region.has_area() else size * 0.5


func set_camera_region(region: Rect2) -> void:
	if region.is_equal_approx(_camera_region):
		return
	var previous := camera_center()
	_camera_region = region
	_set_offset(camera_offset + (camera_center() - previous))


func _resize_camera() -> void:
	if not _camera_region.has_area():
		_set_offset(camera_offset + (size - _previous_size) * 0.5)
	_previous_size = size


func _chart_pan_bounds() -> Rect2:
	var gap := size - MAP.get_size() * zoom
	var rest := gap.max(Vector2.ZERO) * 0.5
	return Rect2(gap.min(Vector2.ZERO) + rest, (-gap).max(Vector2.ZERO))


func _camera_clearance() -> Rect2:
	var padding := minf(32.0 * zoom, minf(_camera_region.size.x, _camera_region.size.y) * 0.25)
	return _camera_region.grow(-padding)


func _set_offset(offset: Vector2) -> void:
	var chart_bounds := _chart_pan_bounds()
	var lower := chart_bounds.position
	var upper := chart_bounds.end
	if _camera_region.has_area() and _world_bounds.has_area():
		# The outermost cards in crowded orbits also need to pan clear of the controls.
		var bounds := _world_bounds
		for placement in _fleet_positions.values():
			bounds = bounds.merge(_fleet_hit_box(placement[1]))
		var clearance := _camera_clearance()
		lower = lower.min(clearance.end - bounds.end * zoom)
		upper = upper.max(clearance.position - bounds.position * zoom)
	camera_offset = offset.clamp(lower, upper)
	queue_redraw()


func zoom_at(factor: float, anchor: Vector2, next_anchor: Vector2) -> void:
	var previous := zoom
	zoom = clampf(previous * factor, ZOOM_MIN, ZOOM_MAX)
	_set_offset(next_anchor - (anchor - camera_offset) * (zoom / previous))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch(event)
		accept_event()
		return
	if event is InputEventScreenDrag:
		_touch_drag(event.index, event.position)
		accept_event()
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMagnifyGesture:
		zoom_at(event.factor, event.position, event.position)
		accept_event()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var factor := pow(1.15, maxf(1.0, event.factor))
		zoom_at(factor if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / factor, event.position, event.position)
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pointer_down = true
			_begin_pointer(event.position)
			mouse_default_cursor_shape = Control.CURSOR_MOVE
		elif _pointer_down:
			_pointer_down = false
			mouse_default_cursor_shape = Control.CURSOR_DRAG
			_end_pointer(event.position)
		accept_event()
	elif event is InputEventMouseMotion and _pointer_down:
		_pan_pointer(event.position)
		accept_event()


func _begin_pointer(point: Vector2) -> void:
	_moved = false
	_pointer_origin = point
	_pan_origin = camera_offset
	_drag_fleet = _fleet_at(point)
	_drag_position = point


func _end_pointer(point: Vector2, canceled := false) -> void:
	var index := _drag_fleet
	_drag_fleet = -1
	if canceled:
		return
	var map_point := (point - camera_offset) / zoom
	var world := _world_at(map_point)
	if index >= 0:
		var target := _trade_target(point, index) if _moved else -1
		if target >= 0:
			fleet_traded.emit(index, target)
		elif _moved and not world.is_empty():
			fleet_dropped.emit(index, world)
		elif not _moved:
			fleet_selected.emit(index)
	elif not _moved:
		for reserve_world in _reserve_faces:
			if _reserve_faces[reserve_world].has_point(map_point):
				reserve_selected.emit(reserve_world)
				return
		if not world.is_empty():
			world_selected.emit(world)


func _pan_pointer(point: Vector2) -> void:
	var movement := point - _pointer_origin
	_moved = _moved or movement.length() > DRAG_THRESHOLD
	if _drag_fleet >= 0:
		_drag_position = point
	elif _moved:
		_set_offset(_pan_origin + movement)


func _touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_touches[event.index] = event.position
		if _touches.size() == 1:
			_begin_pointer(event.position)
		else:
			_drag_fleet = -1
			_moved = true
	elif _touches.erase(event.index):
		if _touches.is_empty():
			_end_pointer(event.position, event.canceled)
		elif _touches.size() == 1:
			_pointer_origin = _touches.values()[0]
			_pan_origin = camera_offset


func _touch_drag(index: int, point: Vector2) -> void:
	if not _touches.has(index):
		return
	var old: Vector2 = _touches[index]
	_touches[index] = point
	if _touches.size() == 1:
		_pan_pointer(point)
		return
	var fingers := _touches.keys()
	if not index in fingers.slice(0, 2):
		return
	var other: Vector2 = _touches[fingers[1] if fingers[0] == index else fingers[0]]
	var distance := old.distance_to(other)
	if distance > 1.0:
		zoom_at(point.distance_to(other) / distance, (old + other) * 0.5, (point + other) * 0.5)


func _trade_target(point: Vector2, source: int) -> int:
	var target := _fleet_at(point)
	if target < 0 or target == source:
		return -1
	var faction := int(run.state["player"])
	return target if run.fleet(faction, source)["leader_alive"] and run.fleet(faction, target)["leader_alive"] else -1


func _fleet_at(point: Vector2) -> int:
	var faction := int(run.state["player"])
	var tasks := run.fleets(faction)
	for index in range(tasks.size() - 1, -1, -1):
		var task: Dictionary = tasks[index]
		if task["world"].is_empty():
			continue
		var center: Vector2 = _fleet_placement(faction, task, index)[1]
		if _fleet_hit_box(center).has_point((point - camera_offset) / zoom):
			return index
	return -1


func _world_at(point: Vector2) -> String:
	var closest := ""
	var best := 23.0
	for name in run.state["worlds"]:
		var distance := point.distance_to(GALAXY.WORLDS[name])
		if distance < best:
			closest = name
			best = distance
	return closest
