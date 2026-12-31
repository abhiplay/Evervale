extends Node2D
## The fish of a stretch of water, seen from above (scripts/fishing.gd adds it): dark shapes in the colour and size of the kinds that live
## there (data/fish.json, "shoals"), swimming from place to place inside the ellipses of open water. They are drawn over the picture and its
## moving water, and under everything that stands on it. While Oliver fishes, the one that takes the bait comes to the float.

const Log := preload("res://scripts/fishing_log.gd")
const DEPTH := 0.62 # how strongly a fish shows through the water

var fish: Array = []
var _areas: Array = []
var _scene: Node2D
var _guest := {}
var _rings: Array = [] # [place, age]
var _rng := RandomNumberGenerator.new()


func _init(entry: Dictionary = {}, scene: Node2D = null) -> void:
	name = "FishShoal"
	z_index = -6
	_scene = scene
	_areas = entry.get("areas", [])
	_rng.seed = hash(str(entry))
	var kinds: Array = Log.data().fish.filter(func(one): return one.water == entry.get("water", "") and not one.has("needs"))
	for i in int(entry.get("count", 0)):
		var area: Array = _areas[i % _areas.size()]
		var at := _place(area)
		fish.append(_one(kinds[i % kinds.size()], area, at))


func _one(kind: Dictionary, area: Array, at: Vector2) -> Dictionary:
	return {"kind": kind.id, "tint": Color(kind.tint), "length": float(kind.length) * 1.2, "area": area, "at": at, "goal": _place(area), "way": Vector2.RIGHT.rotated(_rng.randf() * TAU),
		"pace": _rng.randf_range(14.0, 30.0), "beat": _rng.randf() * TAU, "rest": 0.0}


## Somewhere inside an ellipse [x, y, half width, half height].
func _place(area: Array) -> Vector2:
	return Vector2(area[0], area[1]) + Vector2.RIGHT.rotated(_rng.randf() * TAU) * sqrt(_rng.randf()) * Vector2(area[2], area[3])


## The one that will bite: it comes up from the deep to the float in this many seconds.
func come(kind: Dictionary, to: Vector2, seconds: float) -> void:
	var from := to + Vector2.from_angle(_rng.randf_range(-PI, 0.0)) * 90.0
	_guest = _one(kind, [to.x, to.y, 1.0, 1.0], from)
	_guest.merge({"goal": to, "from": from, "time": 0.0, "seconds": maxf(seconds, 0.1), "held": false}, true)


## On the hook: it goes where the line takes it.
func pull(to: Vector2) -> void:
	if not _guest.is_empty():
		_guest.held = true
		_guest.goal = to


func leave() -> void:
	_guest = {}


func ripple(at: Vector2) -> void:
	_rings.append([at, 0.0])


func _process(delta: float) -> void:
	for one in fish:
		_swim(one, delta)
	if not _guest.is_empty():
		_guest.beat += delta * (16.0 if _guest.held else 7.0)
		var before: Vector2 = _guest.at
		if _guest.held:
			_guest.at = _guest.goal
			_guest.way = Vector2(sin(_guest.beat * 0.2), -0.7).normalized()
		else:
			_guest.time += delta
			_guest.at = (_guest.from as Vector2).lerp(_guest.goal, smoothstep(0.35, 1.0, _guest.time / _guest.seconds))
			if _guest.at.distance_to(before) > 0.01:
				_guest.way = (_guest.at - before).normalized()
	for ring in _rings:
		ring[1] += delta
	_rings = _rings.filter(func(ring): return ring[1] < 1.2)
	queue_redraw()


func _swim(one: Dictionary, delta: float) -> void:
	one.beat += delta * (3.0 + one.pace * 0.16)
	if one.rest > 0.0:
		one.rest -= delta
		return
	var to: Vector2 = one.goal - one.at
	if to.length() < 14.0:
		one.goal = _place(one.area)
		one.rest = _rng.randf_range(0.0, 2.5)
		return
	one.way = (one.way as Vector2).slerp(to.normalized(), minf(1.0, delta * 1.6)).normalized()
	one.at += one.way * one.pace * delta
	# A wide turn may carry it a little past the edge of the open water: it is drawn back in.
	var area: Array = one.area
	var out: Vector2 = (one.at - Vector2(area[0], area[1])) / Vector2(area[2], area[3])
	if out.length() > 1.0:
		one.at = Vector2(area[0], area[1]) + out.normalized() * Vector2(area[2], area[3])


func _draw() -> void:
	for one in fish:
		_draw_fish(one, DEPTH)
	if not _guest.is_empty():
		_draw_fish(_guest, 0.75 if _guest.held else 0.65 * clampf(_guest.time * 1.5, 0.0, 1.0))
	for ring in _rings:
		draw_set_transform(ring[0], 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 6.0 + ring[1] * 34.0, 0.0, TAU, 32, Color(0.9, 0.97, 0.97, 0.6 * (1.0 - ring[1] / 1.2)), 1.6, true)
	draw_set_transform(Vector2.ZERO)


## From above: a body that is widest behind the head, bending from side to side, and a tail.
func _draw_fish(one: Dictionary, strength: float) -> void:
	var long: float = one.length
	var wide := long * (0.09 if one.kind in ["blackwater_eel", "needle_gar"] else (0.34 if one.kind == "saltleaf_flounder" else 0.15))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var spine := PackedVector2Array()
	for i in 9:
		var t := i / 8.0 # nose to tail
		var bend := sin(one.beat - t * 3.4) * long * 0.1 * t * t
		var half := wide * pow(sin(PI * pow(clampf(t * 0.94 + 0.03, 0.0, 1.0), 0.62)), 0.8)
		var mid := Vector2(long * (0.5 - t), bend)
		spine.append(mid)
		left.append(mid + Vector2(0, -half))
		right.append(mid + Vector2(0, half))
	right.reverse()
	left.append_array(right)
	var tail := spine[8]
	var flick := cos(one.beat - 3.4) * long * 0.1
	var fin := PackedVector2Array([tail + Vector2(long * 0.05, 0), tail + Vector2(-long * 0.2, -wide * 0.95 + flick), tail + Vector2(-long * 0.12, flick * 0.7), tail + Vector2(-long * 0.2, wide * 0.95 + flick)])
	# Seen a little from the front of the picture, as everything is: flatter up and down.
	var turn := Transform2D(one.way.angle(), Vector2.ZERO)
	var flat := Transform2D(Vector2(1, 0), Vector2(0, 0.72), one.at)
	draw_set_transform_matrix(Transform2D(0.0, Vector2(3, 6)) * flat * turn)
	draw_colored_polygon(left, Color(0.0, 0.05, 0.08, 0.3 * strength))
	draw_set_transform_matrix(flat * turn)
	var tone: Color = (one.tint as Color).darkened(0.12)
	tone.a = strength
	draw_colored_polygon(fin, Color(tone, strength * 0.7))
	draw_colored_polygon(left, tone)
	draw_polyline(spine.slice(1, 8), Color((one.tint as Color).lightened(0.35), strength * 0.55), maxf(1.0, wide * 0.35), true)
	draw_set_transform(Vector2.ZERO)
