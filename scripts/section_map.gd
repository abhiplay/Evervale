class_name SectionMap
extends RefCounted
## The section maps (data/section_maps.json): for each part of the town, its places as rooms on a plan, the doors and paths
## between them, and which of those are open now. A blocked way is red and a way that can be travelled is green, by the same flags
## the scenes' own exits use. Drawn by the Map button's screen (ui/floor_map.gd) and the pause menu's Area Map.

const Woodland = preload("res://scripts/woodland.gd")

const DATA_PATH := "res://data/section_maps.json"
const PICTURES := "res://assets/ui/section_map/%s.webp"
## One column and one row of a plan, before it is scaled to the space there is.
const CELL := Vector2(120, 84)
const GAP := 7.0

const OPEN := Color("#5fd35f")
const BLOCKED := Color("#e5403a")
const GOLD := Color("#e8c77a")
const EDGE := Color("#a8834a")
const EDGE_FAINT := Color(0.55, 0.45, 0.32, 0.4)
const INK := Color(0.07, 0.045, 0.03)
const TEXT := Color("#f7ead0")
const PULSE_SECONDS := 1.6


## The data as read, kept: the mini map asks for its section again and again.
static var _sections := {}


## The id of the place this scene is: SCENE_ID, or room_id in a room of scripts/room.gd (the temple). Empty when it has none.
static func id_of(scene: Node) -> String:
	for key in ["SCENE_ID", "room_id"]:
		if scene != null and scene.get(key) != null:
			return str(scene.get(key))
	return ""


## The section that holds this scene, with its id and the state of its rooms and links now. Empty when no section has it.
## Each room gets "seen" (Oliver has been there), "shown" and "named"; each link gets "open" and "shown".
static func for_scene(scene_id: String) -> Dictionary:
	if scene_id == "":
		return {}
	if _sections.is_empty():
		_sections = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)).sections
	var sections := _sections
	for id in sections:
		for room in sections[id].rooms:
			if room.scene == scene_id:
				var section: Dictionary = sections[id].duplicate(true)
				section["id"] = id
				section["here"] = room.id
				_read_state(section)
				return section
	return {}


static func _read_state(section: Dictionary) -> void:
	var world: Dictionary = SaveSystem.state.world_state
	var been: Array = world.get("visited_scenes", []) + world.get("rooms_visited", [])
	var discover: bool = section.get("discover", false)
	var rooms := {}
	for room in section.rooms:
		rooms[room.id] = room
		room["seen"] = room.id == section.here or been.has(room.scene)
		room["named"] = room.seen or not discover
		room["shown"] = room.seen or not (discover and room.get("secret", false))
	for link in section.links:
		link["open"] = Woodland.is_open(link.get("requires", ""))
		# Where places are still to be found, a way is on the map once he has been at one of its ends.
		var known: bool = not discover or rooms[link.from].seen or (rooms.has(link.to) and rooms[link.to].seen)
		link["shown"] = known and (link.open or not link.get("secret", false))
		if link.shown and rooms.has(link.to):
			rooms[link.from].shown = true
			rooms[link.to].shown = true


## Draws the section inside space. font_size is for the rooms' names, and the doors go by it; time moves the glow round the room he
## is in. Without names the drawing can be small.
static func paint(canvas: CanvasItem, section: Dictionary, space: Rect2, font_size: int, time := 0.0, names := true) -> void:
	var bounds := _bounds(section)
	# Room for the ways out and their words at the edges.
	var margin := Vector2(font_size * 1.6, font_size * 2.4)
	for link in section.links:
		if link.shown and link.get("side", "") in ["left", "right"]:
			margin.x = font_size * 6.5
	var k := minf(minf((space.size.x - margin.x * 2.0) / bounds.size.x, (space.size.y - margin.y * 2.0) / bounds.size.y), 2.1)
	_paint_at(canvas, section, space.get_center() - bounds.get_center() * k, k, font_size, time, names)


## The mini map: the same drawing, without names, close enough to read the ways out of the place he is in, which is kept in the
## middle as far as the section reaches. A section that fits is drawn whole; least is the smallest it is drawn.
static func paint_near(canvas: CanvasItem, section: Dictionary, space: Rect2, door_size: int, least: float) -> void:
	var bounds := _bounds(section).grow(door_size * 1.6)
	var k := clampf(minf(space.size.x / bounds.size.x, space.size.y / bounds.size.y), least, 0.9)
	var here: Rect2 = _box(section.rooms.filter(func(room): return room.id == section.here)[0])
	var middle := here.get_center()
	for axis in 2:
		var half: float = space.size[axis] / k / 2.0
		if bounds.size[axis] <= half * 2.0:
			middle[axis] = bounds.get_center()[axis]
		else:
			middle[axis] = clampf(middle[axis], bounds.position[axis] + half, bounds.end[axis] - half)
	_paint_at(canvas, section, space.get_center() - middle * k, k, door_size, 0.0, false)


## Round every room that is drawn. Not round the others: a gap on one side would say that something is hidden there.
static func _bounds(section: Dictionary) -> Rect2:
	var bounds := Rect2()
	for room in section.rooms.filter(func(r): return r.shown):
		bounds = _box(room) if bounds.size == Vector2.ZERO else bounds.merge(_box(room))
	return bounds


static func _paint_at(canvas: CanvasItem, section: Dictionary, origin: Vector2, k: float, font_size: int, time: float, names: bool) -> void:
	var rects := {}
	for room in section.rooms:
		var box := _box(room)
		rects[room.id] = Rect2(origin + box.position * k, box.size * k).grow(-GAP * 0.5 * minf(k, 1.0))
	for link in section.links:
		if link.shown and link.has("path"):
			_paint_path(canvas, link, origin, k)
	for room in section.rooms:
		if room.shown:
			_paint_room(canvas, room, rects[room.id], font_size, section.here == room.id, time, names)
	for link in section.links:
		if link.shown:
			_paint_link(canvas, link, rects, origin, k, font_size, names)
	var here: Rect2 = rects[section.here]
	if names and here.size.y < font_size * 5.0:
		# A very small room: a smaller pin over its name.
		_paint_pin(canvas, here.position + here.size * Vector2(0.56, 0.36), font_size / 13.0 * 0.8, time)
	else:
		_paint_pin(canvas, _pin_tip(here, font_size), font_size / 13.0, time)


static func _box(room: Dictionary) -> Rect2:
	return Rect2(Vector2(room.box[0], room.box[1]) * CELL, Vector2(room.box[2], room.box[3]) * CELL)


static func _paint_room(canvas: CanvasItem, room: Dictionary, rect: Rect2, font_size: int, here: bool, time: float, names: bool) -> void:
	if not room.named:
		canvas.draw_rect(rect, Color(0.12, 0.085, 0.055, 0.75))
		canvas.draw_rect(rect, EDGE_FAINT, false, 1.5)
		_words(canvas, "?", rect, font_size + 5, Color(TEXT, 0.4), true)
		return
	canvas.draw_rect(rect, Color(0.17, 0.115, 0.075))
	var picture := _picture(room.scene)
	if picture != null:
		# The middle of the picture, as much as fills the box.
		var size := picture.get_size()
		var part := rect.size * minf(size.x / rect.size.x, size.y / rect.size.y)
		var bright := 1.0 if here else (0.72 if room.seen else 0.4)
		canvas.draw_texture_rect_region(picture, rect, Rect2((size - part) / 2.0, part), Color(bright, bright, bright))
	if here:
		var pulse := 0.5 + 0.5 * sin(time * TAU / PULSE_SECONDS)
		canvas.draw_rect(rect.grow(3.0), Color(GOLD, 0.3 + 0.35 * pulse), false, 4.0)
	canvas.draw_rect(rect, GOLD if here else EDGE, false, 2.5 if here else 2.0)
	if names:
		_words(canvas, room.name, rect, font_size, Color("#fff1c9") if here else TEXT, false)


static var _pictures := {}


static func _picture(scene_id: String) -> Texture2D:
	if not _pictures.has(scene_id):
		var path := PICTURES % scene_id
		_pictures[scene_id] = load(path) if ResourceLoader.exists(path) else null
	return _pictures[scene_id]


## A name at the foot of its room, broken into lines that fit, on a dark band; or in the middle of it.
static func _words(canvas: CanvasItem, text: String, rect: Rect2, font_size: int, colour: Color, middle: bool) -> void:
	var font := UiKit.bold_font()
	var lines := _lines(font, text, rect.size.x - 10.0, font_size)
	# In a small room the letters are smaller, so that the name leaves some of the picture free.
	while font_size > 10 and (lines.size() * font_size * 1.15 > rect.size.y * 0.52 or _widest(font, lines, font_size) > rect.size.x - 8.0):
		font_size -= 1
		lines = _lines(font, text, rect.size.x - 10.0, font_size)
	var step := font_size * 1.15
	var high := step * lines.size()
	var top := rect.get_center().y - high / 2.0 if middle else rect.end.y - high - font_size * 0.75
	if not middle:
		canvas.draw_rect(Rect2(rect.position.x + 1.0, top - 3.0, rect.size.x - 2.0, rect.end.y - top + 2.0), Color(0.06, 0.035, 0.02, 0.72))
	for i in lines.size():
		var wide := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var at := Vector2(rect.get_center().x - wide / 2.0, top + step * i + font_size * 0.88)
		canvas.draw_string_outline(font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(INK, 0.9))
		canvas.draw_string(font, at, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


static func _lines(font: Font, text: String, wide: float, font_size: int) -> PackedStringArray:
	var lines := PackedStringArray([""])
	for word in text.split(" "):
		var longer := (lines[-1] + " " + word).strip_edges()
		if lines[-1] != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > wide:
			lines.append(word)
		else:
			lines[-1] = longer
	return lines


static func _widest(font: Font, lines: PackedStringArray, font_size: int) -> float:
	var wide := 0.0
	for line in lines:
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return wide


## A way between rooms that do not touch: a lane from one to the other.
static func _paint_path(canvas: CanvasItem, link: Dictionary, origin: Vector2, k: float) -> void:
	var points := PackedVector2Array()
	for point in link.path:
		points.append(origin + Vector2(point[0], point[1]) * CELL * k)
	canvas.draw_polyline(points, INK, 9.0)
	canvas.draw_polyline(points, Color(OPEN if link.open else BLOCKED, 0.65), 4.0)


static func _paint_link(canvas: CanvasItem, link: Dictionary, rects: Dictionary, origin: Vector2, k: float, font_size: int, names: bool) -> void:
	var a: Rect2 = rects[link.from]
	var colour := OPEN if link.open else BLOCKED
	var long := font_size * 1.7
	var thick := font_size * 0.8
	if link.has("side"):
		var ways := {"left": Vector2.LEFT, "right": Vector2.RIGHT, "top": Vector2.UP, "bottom": Vector2.DOWN}
		var way: Vector2 = ways[link.side]
		var at := a.get_center() + way * a.size / 2.0
		_paint_door(canvas, at, Vector2(thick, long) if way.x != 0.0 else Vector2(long, thick), colour, link.open)
		# An arrow out of the section, and where it goes.
		var tip := at + way * font_size * 1.35
		var side := Vector2(-way.y, way.x) * font_size * 0.42
		canvas.draw_colored_polygon(PackedVector2Array([tip, tip - way * font_size * 0.6 + side, tip - way * font_size * 0.6 - side]), colour)
		if not names:
			return
		var font := UiKit.font()
		var wide := font.get_string_size(link.label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var words := tip + Vector2(-wide / 2.0, font_size * 1.0)
		if way == Vector2.UP:
			words = tip + Vector2(-wide / 2.0, -font_size * 0.35)
		elif way == Vector2.LEFT:
			words = tip + Vector2(-wide - 5.0, font_size * 0.35)
		elif way == Vector2.RIGHT:
			words = tip + Vector2(5.0, font_size * 0.35)
		canvas.draw_string(font, words, link.label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, TEXT)
		return
	if link.has("path"):
		# A door at each end of the lane, lying along the wall it goes through. Smaller on a small plan, where two share a wall.
		var fit := clampf(k / 0.8, 0.65, 1.0) if names else 1.0
		for end in [[link.path[0], link.path[1]], [link.path[-1], link.path[-2]]]:
			var at := origin + Vector2(end[0][0], end[0][1]) * CELL * k
			var upright := is_equal_approx(end[0][1], end[1][1])
			_paint_door(canvas, at, (Vector2(thick, long) if upright else Vector2(long, thick)) * fit, colour, link.open)
		return
	var b: Rect2 = rects[link.to]
	var left := maxf(a.position.x, b.position.x)
	var right := minf(a.end.x, b.end.x)
	if right > left:
		var upper := a if a.position.y < b.position.y else b
		var lower := b if upper == a else a
		_paint_door(canvas, Vector2((left + right) / 2.0, (upper.end.y + lower.position.y) / 2.0), Vector2(long, thick), colour, link.open)
	else:
		var near := a if a.position.x < b.position.x else b
		var far := b if near == a else a
		var y := (maxf(a.position.y, b.position.y) + minf(a.end.y, b.end.y)) / 2.0
		# Across a wider gap (the lane runs through it) the way itself is drawn too.
		if far.position.x - near.end.x > thick * 1.5:
			canvas.draw_line(Vector2(near.end.x, y), Vector2(far.position.x, y), INK, 9.0)
			canvas.draw_line(Vector2(near.end.x, y), Vector2(far.position.x, y), Color(colour, 0.65), 4.0)
			_paint_door(canvas, Vector2(near.end.x, y), Vector2(thick, long), colour, link.open)
			_paint_door(canvas, Vector2(far.position.x, y), Vector2(thick, long), colour, link.open)
		else:
			_paint_door(canvas, Vector2((near.end.x + far.position.x) / 2.0, y), Vector2(thick, long), colour, link.open)


## A door: green when it can be gone through; red, with a bar across it, when it is blocked.
static func _paint_door(canvas: CanvasItem, at: Vector2, size: Vector2, colour: Color, open: bool) -> void:
	var rect := Rect2(at - size / 2.0, size)
	canvas.draw_rect(rect.grow(2.0), INK)
	canvas.draw_rect(rect, colour)
	canvas.draw_rect(Rect2(rect.position, Vector2(size.x, size.y * 0.35)), Color(1, 1, 1, 0.22))
	if not open:
		canvas.draw_line(rect.position + Vector2(2, 2), rect.end - Vector2(2, 2), INK, 2.5)
		canvas.draw_line(Vector2(rect.end.x - 2, rect.position.y + 2), Vector2(rect.position.x + 2, rect.end.y - 2), INK, 2.5)


static func _pin_tip(rect: Rect2, font_size: int) -> Vector2:
	# In a small room it stands to the left, clear of a door in the middle of the wall above.
	var x := rect.get_center().x if rect.size.y > font_size * 7.0 else rect.position.x + rect.size.x * 0.24
	return Vector2(x, rect.position.y + maxf((rect.size.y - font_size * 1.9) * 0.62, font_size * 2.2))


## The location pointer: a gold drop with a dark eye, its point in the room Oliver is in.
static func _paint_pin(canvas: CanvasItem, tip: Vector2, k: float, time: float) -> void:
	var bob := Vector2(0, -2.0 * absf(sin(time * PI / PULSE_SECONDS)) * k)
	canvas.draw_circle(tip, 3.5 * k, Color(0, 0, 0, 0.45))
	for grow in [2.2 * k, 0.0]:
		var head := tip + bob + Vector2(0, -20.0 * k)
		var radius: float = 8.5 * k + grow
		var colour := INK if grow > 0.0 else Color("#ffb52e")
		canvas.draw_circle(head, radius, colour)
		canvas.draw_colored_polygon(PackedVector2Array([head + Vector2(-radius * 0.86, radius * 0.5), head + Vector2(radius * 0.86, radius * 0.5), tip + bob + Vector2(0, grow * 1.4)]), colour)
	canvas.draw_circle(tip + bob + Vector2(0, -20.0 * k), 3.6 * k, INK)
