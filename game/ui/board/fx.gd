class_name Fx
extends RefCounted

## Controls that react to light from bolts and impacts (UnitToken, base and
## leader tiles). Each implements apply_light(color: Color, amount: float, from: Vector2).
static var light_targets: Array = []


static func light_at(pos: Vector2, col: Color, radius: float, strength: float) -> void:
	for t in light_targets:
		if not is_instance_valid(t) or not t.is_visible_in_tree():
			continue
		var r: Rect2 = t.get_global_rect()
		var d := r.get_center().distance_to(pos) - maxf(r.size.x, r.size.y) * 0.35
		var k := clampf(1.0 - d / radius, 0.0, 1.0)
		if k > 0.0:
			t.apply_light(col, k * k * strength, pos)
## GPU-cheap combat effects (spec 8.4): lightsaber swipes coloured per character,
## blaster bolts, impact rings/sparks, shield shatter, floating numbers, banners.
## All effects are self-freeing nodes added to an fx layer Control.


static func float_text(layer: Control, at: Vector2, text: String, col: Color, size := 40) -> void:
	var l := UIKit.label(text, size, col, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", Sabacc.font_title)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.size = Vector2(160, 60)
	l.pivot_offset = l.size / 2.0
	layer.add_child(l)
	l.global_position = at - l.size / 2.0
	l.scale = Vector2(0.4, 0.4)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(1.25, 1.25), Sabacc.anim(0.14)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector2.ONE, Sabacc.anim(0.1))
	tw.parallel().tween_property(l, "position:y", l.position.y - 70, Sabacc.anim(0.9)).set_delay(Sabacc.anim(0.1))
	tw.tween_property(l, "modulate:a", 0.0, Sabacc.anim(0.3))
	tw.tween_callback(l.queue_free)


static func banner(layer: Control, text: String, col: Color, sub := "", font_size := 56) -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := layer.get_viewport_rect().size
	box.size = Vector2(vs.x, 140)
	box.position = Vector2(0, vs.y * 0.42 - 70)
	var bar := ColorRect.new()
	bar.color = Color(0, 0, 0, 0.6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = box.size
	bar.position = box.position
	layer.add_child(bar)
	var l := UIKit.title(text, font_size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	if sub != "":
		box.add_child(UIKit.aurebesh(sub, 22))
	layer.add_child(box)
	box.modulate.a = 0.0
	bar.modulate.a = 0.0
	box.position.x = -vs.x * 0.3
	var tw := box.create_tween().set_parallel(true)
	tw.tween_property(box, "position:x", 0.0, Sabacc.anim(0.25)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(box, "modulate:a", 1.0, Sabacc.anim(0.2))
	tw.tween_property(bar, "modulate:a", 1.0, Sabacc.anim(0.2))
	tw.chain().tween_interval(Sabacc.anim(0.6))
	tw.chain().tween_property(box, "position:x", vs.x * 0.3, Sabacc.anim(0.25)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(box, "modulate:a", 0.0, Sabacc.anim(0.25))
	tw.parallel().tween_property(bar, "modulate:a", 0.0, Sabacc.anim(0.25))
	tw.chain().tween_callback(func():
		box.queue_free()
		bar.queue_free())


static func impact(layer: Control, at: Vector2, col: Color, big := false) -> void:
	var n := FxImpact.new()
	n.color = col
	n.big = big
	layer.add_child(n)
	n.global_position = at


static func shatter(layer: Control, at: Vector2) -> void:
	var s := FxImpact.new()
	s.color = Color(0.5, 0.9, 1.0)
	s.shards = true
	layer.add_child(s)
	s.global_position = at


## Arrow used while dragging an attacker toward a target.
class TargetArrow extends Node2D:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var color := Sabacc.C_EMPIRE
	var _t := 0.0

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var d := to - from
		var len := d.length()
		if len < 4:
			return
		var dir := d / len
		var n := Vector2(-dir.y, dir.x)
		var mid := from + d * 0.5 + n * minf(len * 0.18, 80.0)
		var pts := PackedVector2Array()
		for i in 21:
			var t := i / 20.0
			pts.append(from.lerp(mid, t).lerp(mid.lerp(to, t), t))
		draw_polyline(pts, Color(color, 0.35), 14.0, true)
		draw_polyline(pts, color, 5.0, true)
		# moving chevrons
		for i in 5:
			var t := fposmod(_t * 0.8 + i / 5.0, 1.0)
			var p := from.lerp(mid, t).lerp(mid.lerp(to, t), t)
			draw_circle(p, 4.0, Color.WHITE)
		var tip_dir := (to - pts[18]).normalized()
		var tn := Vector2(-tip_dir.y, tip_dir.x)
		draw_colored_polygon(PackedVector2Array([to + tip_dir * 8, to - tip_dir * 22 + tn * 16, to - tip_dir * 22 - tn * 16]), color)
		draw_arc(to, 30.0 + 4.0 * sin(_t * 8.0), 0, TAU, 32, Color(color, 0.8), 3.0, true)


class CommandGesture extends Node2D:
	const LABELS := ["Inspect", "Leader action"]
	const MIN_DRAG := 42.0
	const REVEAL_TIME := 0.72
	const PIXEL_SIZE := 8.0
	var colors: Array[Color] = []
	var origin := Vector2.ZERO
	var position_labels: Array[Vector2] = []
	var zones: Array[Rect2] = []
	var choice := -1
	var can_act := false
	var vertical_edges := true
	var elapsed := 0.0

	func configure(at: Vector2, viewport_size: Vector2, portrait: bool, actionable: bool, aspects: Array) -> void:
		origin = at
		var identity := Appearance.aspects_for([{"aspects": aspects}])
		colors.clear()
		for i in 2:
			var aspect := identity[mini(i, identity.size() - 1)] if not identity.is_empty() else ""
			colors.append(Appearance.aspect_accent(aspect))
		vertical_edges = portrait
		zones.clear()
		position_labels.clear()
		var extent := viewport_size.x if portrait else viewport_size.y
		var depth := clampf(extent * 0.20, 88.0, 156.0)
		var band := Vector2(depth, viewport_size.y) if portrait else Vector2(viewport_size.x, depth)
		zones.append(Rect2(Vector2.ZERO, band))
		zones.append(Rect2(viewport_size - band, band))
		for zone in zones:
			position_labels.append(zone.get_center())
		choice = -1
		can_act = actionable
		elapsed = 0.0
		show()

	func aim(at: Vector2) -> int:
		choice = -1
		if at.distance_to(origin) >= MIN_DRAG:
			for i in zones.size():
				if zones[i].has_point(at):
					choice = i
					break
		queue_redraw()
		return choice

	func _process(dt: float) -> void:
		if visible:
			elapsed += dt
			queue_redraw()

	func _draw() -> void:
		var progress := clampf(elapsed / Sabacc.anim(REVEAL_TIME), 0.0, 1.0)
		var opacity := smoothstep(0.0, 1.0, progress)
		for i in zones.size():
			var color := colors[i]
			var active := choice == i
			var strength := 0.65 if i == 1 and not can_act else 1.0
			_draw_edge(zones[i], i == 1, color, strength * (0.30 if active else 0.19), progress, opacity)
			var end := Vector2(position_labels[i].x, origin.y) if vertical_edges else Vector2(origin.x, position_labels[i].y)
			_draw_chevrons(end, color, strength * opacity, active)
			_draw_edge_label(position_labels[i], LABELS[i], color, strength * opacity)

	func _draw_edge(rect: Rect2, far_edge: bool, color: Color, intensity: float, progress: float, opacity: float) -> void:
		var edge := rect.end if far_edge else rect.position
		var depth := lerpf(0.38, 1.0, progress)
		var inner := edge.lerp(rect.position if far_edge else rect.end, depth)
		var outer_start := Vector2(edge.x, rect.position.y) if vertical_edges else Vector2(rect.position.x, edge.y)
		var outer_end := Vector2(edge.x, rect.end.y) if vertical_edges else Vector2(rect.end.x, edge.y)
		var inner_start := Vector2(inner.x, rect.position.y) if vertical_edges else Vector2(rect.position.x, inner.y)
		var inner_end := Vector2(inner.x, rect.end.y) if vertical_edges else Vector2(rect.end.x, inner.y)
		var glow := Color(color, intensity * opacity)
		var clear := Color(color, 0.0)
		draw_polygon(PackedVector2Array([outer_start, outer_end, inner_end, inner_start]),
			PackedColorArray([glow, glow, clear, clear]))
		if Sabacc.perf():
			return
		var length := outer_start.distance_to(outer_end)
		for i in range(0, floori(length / PIXEL_SIZE), 2):
			var t := (i + 0.5) * PIXEL_SIZE / length
			var distance := float((i * 17 + i / 6 * 3) % 19) * 0.046
			var at := outer_start.lerp(outer_end, t) + (inner_start - outer_start) * distance
			if far_edge:
				at -= Vector2(PIXEL_SIZE, 0) if vertical_edges else Vector2(0, PIXEL_SIZE)
			var delay := absf(t - 0.5) * 0.84 + distance * 0.24
			var lit := smoothstep(delay, delay + 0.32, progress)
			draw_rect(Rect2(at.floor(), Vector2.ONE * PIXEL_SIZE),
				Color(color, lit * intensity * (1.0 - distance) * 0.65))

	func _draw_chevrons(end: Vector2, color: Color, strength: float, active: bool) -> void:
		var direction := origin.direction_to(end)
		var normal := direction.orthogonal()
		var start := origin + direction * 26.0
		if start.distance_to(end) < 16.0:
			return
		draw_line(start, end, Color(color, (0.55 if active else 0.24) * strength), 4.0, true)
		for step in 5:
			var progress := fposmod(elapsed * 0.85 + step / 5.0, 1.0)
			var at := start.lerp(end, progress)
			var tail := at - direction * 13.0
			draw_polyline(PackedVector2Array([tail + normal * 9.0, at, tail - normal * 9.0]),
				Color(color, strength * (0.48 + progress * 0.52)), 3.5, true)

	func _draw_edge_label(center: Vector2, label: String, color: Color, strength: float) -> void:
		draw_set_transform(center, PI * 0.5 if vertical_edges else 0.0)
		var panel := Rect2(-78, -17, 156, 34)
		draw_rect(panel, Color(0.025, 0.05, 0.09, 0.86 * strength))
		draw_rect(panel, Color(color, strength * 0.65), false, 1.5)
		UIKit.draw_fit(self, Sabacc.font_title, Vector2(-72, 6), label,
			HORIZONTAL_ALIGNMENT_CENTER, 144, 18, Color(color, strength))
		draw_set_transform(Vector2.ZERO)


class FxImpact extends Node2D:
	var color := Color.WHITE
	var big := false
	var shards := false
	var _t := 0.0
	var _sparks: Array = []

	func _ready() -> void:
		var n := 0 if Sabacc.perf() else (14 if big else 8)
		for i in n:
			var a := randf() * TAU
			_sparks.append({"v": Vector2(cos(a), sin(a)) * randf_range(120, 380), "p": Vector2.ZERO})

	func _process(dt: float) -> void:
		_t += dt
		for s in _sparks:
			s["p"] += s["v"] * dt
			s["v"] *= 0.9
		queue_redraw()
		if _t > 0.5:
			queue_free()

	func _draw() -> void:
		if _t >= 0.5:
			return
		var k := _t / 0.5
		var r := (60.0 if big else 38.0) * (0.3 + k)
		draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(color, 1.0 - k), 6.0 * (1.0 - k) + 1.0, true)
		draw_circle(Vector2.ZERO, r * 0.35 * (1.0 - k), Color(1, 1, 1, 0.8 * (1.0 - k)))
		for s in _sparks:
			var p: Vector2 = s["p"]
			if shards:
				var d: Vector2 = s["v"].normalized() * 10.0
				draw_line(p, p + d, Color(color, 1.0 - k), 3.0)
			else:
				draw_line(p, p - s["v"] * 0.03, Color(color.lightened(0.4), 1.0 - k), 2.0)


class FxShockwave extends Node2D:
	var color := Color(1, 0.85, 0.6)
	var _t := 0.0
	var _rocks: Array = []

	func _ready() -> void:
		var n := 0 if Sabacc.perf() else 12
		for i in n:
			var a := randf() * TAU
			_rocks.append({"p": Vector2.ZERO, "v": Vector2(cos(a), sin(a) * 0.6) * randf_range(160, 420), "s": randf_range(3, 7)})

	func _process(dt: float) -> void:
		_t += dt
		for r in _rocks:
			r["p"] += r["v"] * dt
			r["v"] = r["v"] * 0.88 + Vector2(0, 600) * dt
		queue_redraw()
		if _t > 0.6:
			queue_free()

	func _draw() -> void:
		if _t >= 0.6:
			return
		var k := _t / 0.6
		draw_arc(Vector2.ZERO, 30.0 + k * 140.0, 0, TAU, 48, Color(color, (1.0 - k) * 0.9), 10.0 * (1.0 - k) + 1.0, true)
		draw_arc(Vector2.ZERO, 15.0 + k * 90.0, 0, TAU, 48, Color(1, 1, 1, (1.0 - k) * 0.6), 4.0, true)
		for r in _rocks:
			draw_rect(Rect2(r["p"], Vector2(r["s"], r["s"])), Color(0.55, 0.45, 0.35, 1.0 - k))


## Heavier blaster bolt: glow + white core, impact burst on arrival.
static func shockwave(layer: Control, at: Vector2) -> void:
	var s := FxShockwave.new()
	layer.add_child(s)
	s.global_position = at
	Sfx.play("defeat", 1.6)
