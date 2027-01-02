extends Node2D
## Arrows on the floor where a way is easy to miss: the paths of the forest, the trail and the cave, and anywhere else a way that was hidden or
## locked and has opened. Doors, gates, stairs and streets that show what they are have none, except the one the objective is behind now
## (talk_marks.gd, doors_wanted). A child of the scene (exterior_home.gd and
## room.gd add it; no class_name, load it by path).
##
## Each arrow lies in front of its way, on ground Oliver can stand on, and points where he goes. A way that is still shut ("requires")
## gets its arrow when it opens, so a locked or secret way is not given away. They lie under people and furniture.

const Woodland = preload("res://scripts/woodland.gd")
const TalkMarks = preload("res://scripts/talk_marks.gd")

const GOLD := Color("#ffdf8e")
const INK := Color(0.12, 0.07, 0.03)
## An arrow's width against Oliver's height, and how much the floor's slant flattens it.
const WIDTH := 0.42
const FLAT := 0.62
const CHEVRONS := 2
## Two ways out along the same path (closer than this, against his height) share one arrow.
const SHARED := 0.7
const DRIFT_SECONDS := 1.5
const REFRESH := 0.4
## The scenes whose paths are easy to miss; every scene of the woodland network counts too.
const WILD := ["forest", "campground", "mountain_trail", "cave_entrance", "cave_interior"]
## Doors that are used with E and are not in a scene's list of exits: where the arrow lies, which way it points, and the flag
## (or the woodland route) that opens them.
const ACTION_DOORS := {
	"woodland_W21": {"pos": Vector2(845, 372), "dir": Vector2.DOWN, "requires": "woodland_hollow_open"},
}
## Places where the rule below puts an arrow badly: "<scene file> <number of the exit in its list>".
const PLACED := {
	"TownSquare 1": {"pos": Vector2(671, 503), "dir": Vector2.UP}, # the café: out from behind the noticeboard
	"CaveInterior 1": {"pos": Vector2(518, 212), "dir": Vector2.UP}, # up to the round door
	# Clear of the bushes, posts and door frames that would cover them:
	"W04 1": {"pos": Vector2(1605, 150), "dir": Vector2.RIGHT},
	"W08 0": {"pos": Vector2(105, 397), "dir": Vector2.LEFT},
	"W12 2": {"pos": Vector2(1590, 422), "dir": Vector2.RIGHT},
	"W19 2": {"pos": Vector2(1255, 490), "dir": Vector2.UP},
}

var _host: Node2D
## {pos, dir, to} of each arrow that is shown.
var arrows: Array[Dictionary] = []
var _ways: Array[Dictionary] = []
var _tall := 100.0
var _time := 0.0
var _wait := 0.0
var _ready_frames := 2 # the walls are in the physics space after a frame or two


func _init(host: Node2D) -> void:
	_host = host
	name = "ExitArrows"
	z_index = -8


func _ready() -> void:
	var player_scale = _host.get("PLAYER_SCALE")
	_tall = PlayerCharacter.HEIGHT * float(player_scale if player_scale != null else _host.sprite.scale.y)
	var all := _find_ways()
	for i in all.size():
		all[i]["number"] = i
	for way in all:
		way["always"] = _is_easy_to_miss(way)
	_ways = all


func _physics_process(delta: float) -> void:
	_time += delta
	visible = _host.get("scripted") != true
	if _ready_frames > 0:
		_ready_frames -= 1
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = REFRESH
		_open_ways()
	queue_redraw()


func _is_easy_to_miss(way: Dictionary) -> bool:
	var scene := String(_host.get("SCENE_ID") if _host.get("SCENE_ID") != null else "")
	return scene in WILD or scene.begins_with("woodland_") or way.requires != ""


## Every way of the scene: {rect, to, requires} or, for a door, {pos, dir, to, requires}.
func _find_ways() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if _host.get("EXITS") == null: # a room of room.gd
		for opening in _host.data.get("exits", []):
			var r: Array = opening.rect
			found.append({"rect": Rect2(r[0], r[1], r[2], r[3]), "to": String(opening.to_room), "requires": String(opening.get("requires", ""))})
		return found
	for exit in _host.EXITS:
		found.append({"rect": exit.rect, "to": String(exit.scene).get_file().get_basename(), "requires": String(exit.get("requires", ""))})
	if _host.GATE_RECT.has_area():
		found.append({"rect": _host.GATE_RECT, "to": "WorldMap", "requires": ""})
	if _host.HAS_DOOR:
		found.append({"pos": _host.ENTER_POSITION, "dir": Vector2.UP, "to": String(_host.ENTER_HOME_SCENE).get_file().get_basename(), "requires": ""})
	if ACTION_DOORS.has(_host.SCENE_ID):
		found.append(ACTION_DOORS[_host.SCENE_ID].merged({"to": "door"}))
	return found


static func _is_open(flag: String) -> bool:
	return flag == "" or SaveSystem.state.world_state.get(flag, false) == true or (Woodland.ROUTES.has(flag) and Woodland.is_open(flag))


## Lays the arrow of each way that is open and has none yet, and takes up that of a way that has shut.
func _open_ways() -> void:
	arrows.clear()
	var wanted: Array = TalkMarks.doors_wanted(_host).map(func(door): return String(door.scene).get_file().get_basename())
	for way in _ways:
		if not _is_open(way.requires) or not (way.always or way.to in wanted):
			way.erase("arrow")
			continue
		if not way.has("arrow"):
			way["arrow"] = _lay(way)
		if not _shares(way.arrow):
			arrows.append(way.arrow)


## True when an arrow that is already down points the same way from the same place.
func _shares(arrow: Dictionary) -> bool:
	for other in arrows:
		if other.dir == arrow.dir and other.pos.distance_to(arrow.pos) < _tall * SHARED:
			return true
	return false


func _lay(way: Dictionary) -> Dictionary:
	var key := "%s %d" % [_host.scene_file_path.get_file().get_basename(), way.number]
	if PLACED.has(key):
		return PLACED[key].merged({"to": way.to})
	if way.has("pos"):
		return {"pos": way.pos, "dir": way.dir, "to": way.to}
	var picture := Rect2(Vector2.ZERO, _picture_size())
	var rect: Rect2 = way.rect.intersection(picture)
	var inside := _inside(rect)
	var dir := _direction(way.rect, picture, inside)
	# In front of the way, then step by step further from it, until his feet fit there.
	var start := rect.get_center() - dir * (rect.size * dir.abs() / 2.0).length() - dir * _tall * 0.28
	for i in 12:
		var at := start - dir * _tall * 0.1 * i
		for aside in [0.0, 0.15, -0.15, 0.3, -0.3]:
			var spot: Vector2 = at + dir.orthogonal() * _tall * aside
			if _fits(spot):
				return {"pos": spot, "dir": dir, "to": way.to}
	return {"pos": inside, "dir": dir, "to": way.to}


## The arrival point next to a way: where he stands when he has come through it.
func _inside(rect: Rect2) -> Vector2:
	var points: Array = _host.SPAWNS.values() if _host.get("SPAWNS") != null else _host.data.get("spawns", {}).values().map(func(p): return Vector2(p[0], p[1]))
	var best := _picture_size() / 2.0
	var best_d := INF
	for point in points:
		var d: float = point.distance_to(point.clamp(rect.position, rect.end))
		if d < best_d:
			best_d = d
			best = point
	return best


## Out over the edge for a way at the picture's edge; otherwise from the arrival point to the way.
func _direction(rect: Rect2, picture: Rect2, inside: Vector2) -> Vector2:
	if rect.position.x <= 1.0 and rect.size.y >= rect.size.x:
		return Vector2.LEFT
	if rect.end.x >= picture.end.x - 1.0 and rect.size.y >= rect.size.x:
		return Vector2.RIGHT
	if rect.position.y <= 1.0:
		return Vector2.UP
	if rect.end.y >= picture.end.y - 1.0:
		return Vector2.DOWN
	var way := rect.get_center() - inside
	return Vector2(signf(way.x), 0) if absf(way.x) > absf(way.y) else Vector2(0, signf(way.y) if way.y != 0.0 else 1.0)


func _fits(spot: Vector2) -> bool:
	var walker = _host.get("click_walker")
	return Rect2(Vector2.ZERO, _picture_size()).has_point(spot) and (walker == null or walker.fits(spot))


func _picture_size() -> Vector2:
	var size = _host.get("IMAGE_SIZE")
	return size if size != null else Vector2(_host.data.size[0], _host.data.size[1])


func _draw() -> void:
	var wide := _tall * WIDTH
	var phase := fmod(_time / DRIFT_SECONDS, 1.0)
	for arrow in arrows:
		# Turned the way it points first, then flattened as the floor is.
		var turn := Transform2D(arrow.dir.angle() + PI / 2.0, Vector2.ZERO)
		var floor_plane := Transform2D(Vector2(1, 0), Vector2(0, FLAT), arrow.pos) * turn
		for i in CHEVRONS:
			var along := (i + phase) / CHEVRONS # 0 at the back, 1 at the front
			var strength := sqrt(sin(along * PI))
			var shape: PackedVector2Array = floor_plane * _chevron(wide, Vector2(0, lerpf(wide * 0.45, -wide * 0.45, along)))
			var edge := shape.duplicate()
			edge.append(shape[0])
			draw_polyline(edge, Color(INK, 0.7 * strength), wide * 0.13, true)
			draw_colored_polygon(shape, Color(GOLD, strength))


## A chevron that points up, its middle at the given place.
static func _chevron(wide: float, at: Vector2) -> PackedVector2Array:
	var half := wide / 2.0
	var thick := wide * 0.27
	return PackedVector2Array([
		at + Vector2(0, -half * 0.55), at + Vector2(half, half * 0.3), at + Vector2(half, half * 0.3 + thick),
		at + Vector2(0, -half * 0.55 + thick), at + Vector2(-half, half * 0.3 + thick), at + Vector2(-half, half * 0.3),
	])
