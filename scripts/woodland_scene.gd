extends "res://scripts/exterior_home.gd"
## One scene of the Woodland network (W01..W21, docs/WOODLAND_CONTRACT.md). Generic and data driven: everything comes from
## data/woodland/<id>.json (the id is the scene's metadata "woodland_id"; tests can set `data_path` before adding the scene).
##
## Movement is limited to the walkable polygons (picture pixels), not to physics solids: a step is allowed only when the
## target point is inside a walkable polygon and not inside an active blocker. Click-to-walk finds its way on the same
## polygons. Exits are rectangles on the path mouths; each leads to the paired scene's `from_<this id>` spawn. A blocked
## route (exit/blocker "requires" flag) has its blocker subtracted from the walkable area and its exit inactive until the
## flag holds (Woodland.is_open). Tools open a route through an auto-made interactable at the blocker ("Clear the trunk").
##
## JSON keys used (see the contract): id, name, picture, default_spawn, spawns{name:[x,y]}, walkable[[[x,y]..]..],
## exits[{id,to,spawn,rect,requires?,blocked_message?}], village_exit{rect}, blockers[{id,exit?,polygon,requires,message?}],
## interactables[{id,pos,label,lines,speaker?,flag?,requires?,lines_open?}].
## A blocker may carry "art": {"blocked": png, "cleared"?: png, "pos": [x, y] (bottom middle, picture pixels), "width": px}. The blocked
## picture stands in the depth-sorted group (Oliver passes behind it) while the blocker is active; once the route flag is open it
## is replaced by the cleared picture (a ground piece) or just removed. "blocked" may be left out when the obstacle is painted in the scene's own
## picture. Art never changes collision: the polygon does.
## A blocker may carry "open", what changes in the scene once its route is open: {"walkable": the ground instead of the scene's, "layers": the name in
## data/scene_layers.json of the cut-outs instead of the scene's, "spawns": {name: [x, y]}, "looks": {interactable id: {label?, lines?}}}.
## An interactable with "requires" shows `lines` while that flag is not open and `lines_open` once it is.
## "scripts": [res://scripts/x.gd, ..] (optional) adds a phase node per script, made with .new(scene). An interactable action
## with a prefix other than talk: or unlock: is passed to the children's act(action) -> String until one returns non-empty.

const Woodland = preload("res://scripts/woodland.gd")

## Set before the scene enters the tree to read another JSON file (the tests' fixture).
var data_path := ""
## When true a transition is recorded in last_go_to but the scene is not changed (tests).
var dry_run := false
var last_go_to := {}
var woodland_id := ""
var data: Dictionary = {}
## Polygons of the walkable area, and the blockers: {id, exit, polygon, requires, message}.
var walkable: Array[PackedVector2Array] = []
var blockers: Array = []
var active_blockers: Array = []
## The blockers whose "open" changes are in the scene now.
var _opened: Array[String] = []
## Blocker art: blocker id -> {"blocked": Sprite2D, "cleared": Sprite2D or null}. Tests read it.
var blocker_art := {}
## The last "pressed against it" message shown (tests read it).
var last_message := ""
var _message_cooldown := 0.0
var _refresh_timer := 0.0
## Seconds after arriving in which no exit fires.
const ARRIVAL_GUARD := 0.3
var _guard := ARRIVAL_GUARD
## Exits the player has been outside of since arriving: an exit fires only when armed, so a spawn that lies in an
## exit's rectangle never re-triggers until the player has walked out and back.
var _armed := {}
var _debug := false
## Paths of the phase scripts from the data's optional "scripts" key; each becomes a child node in _ready.
var _phase_scripts: Array[String] = []


## Click-to-walk on the walkable polygons instead of physics solids.
class WalkerGrid extends ClickWalker:
	var scene

	func _init(body: CharacterBody2D, area: Rect2, owner_scene) -> void:
		super(body, area)
		scene = owner_scene

	func _ensure_grid() -> void:
		if _grid != null:
			return
		_cols = ceili(_area.size.x / cell)
		_rows = ceili(_area.size.y / cell)
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(0, 0, _cols, _rows)
		_grid.cell_size = Vector2(cell, cell)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		_grid.update()
		for row in _rows:
			for col in _cols:
				if not scene.is_walkable(_centre(Vector2i(col, row))):
					_grid.set_point_solid(Vector2i(col, row), true)
		# Down the middle of the lanes, not over the tips of the bends in their outlines.
		_weigh_edges()

	## Cells at the edge of a lane cost more. Only the cells right beside them are looked at, which keeps the first click quick.
	func _weigh_edges() -> void:
		for row in range(1, _rows - 1):
			for col in range(1, _cols - 1):
				var at := Vector2i(col, row)
				if _grid.is_point_solid(at):
					continue
				for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					if _grid.is_point_solid(at + side):
						_grid.set_point_weight_scale(at, 4.0)
						break

	## Two cells side by side can still have the tip of a bend between them. A way that crosses one is planned again with those cells
	## dear, so that it goes round (the first leg, from wherever he stands, is left as it is).
	func route(from: Vector2, goals: Array[Vector2]) -> Array[Vector2]:
		var points := super(from, goals)
		for _again in 6:
			var crossed := false
			for i in range(1, points.size()):
				if not _clear(points[i - 1], points[i]):
					crossed = true
					_grid.set_point_weight_scale(_cell_of(points[i - 1]), 50.0)
					_grid.set_point_weight_scale(_cell_of(points[i]), 50.0)
			if not crossed:
				break
			points = super(from, goals)
		return points

	## As long a straight stretch as is clear, then the next. The length is found by doubling and then halving, because every line is
	## checked pixel by pixel.
	func _straightened(points: Array[Vector2]) -> Array[Vector2]:
		var result: Array[Vector2] = []
		var last := points.size() - 1
		var at := 0
		while at < last:
			var hop := 1
			while at + hop * 2 <= last and _clear(points[at], points[at + hop * 2]):
				hop *= 2
			var more := hop
			while more > 0:
				if at + hop + more <= last and _clear(points[at], points[at + hop + more]):
					hop += more
				more /= 2
			at += hop
			result.append(points[at])
		return result

	## A bend counts as reached a little early, but only when the way on is clear from there; otherwise he first walks right up to
	## the bend. The lanes have no solids to slide along, so a line that leaves one would stop him.
	func steer(delta: float) -> Vector2:
		var step: float = scene.PLAYER_SPEED * HudEvents.walk_multiplier() * maxf(delta, 1.0 / 120.0)
		while _path.size() > 1 and _body.position.distance_to(_path[0]) <= maxf(arrive, step):
			if not _clear(_body.position, _path[1]) and _clear(_body.position, _path[0]):
				if _body.position.distance_to(_path[0]) > step:
					return _body.position.direction_to(_path[0])
				_body.position = _path[0]
			_path.remove_at(0)
		return super(delta)

	func _fits(spot: Vector2) -> bool:
		return _area.has_point(spot) and scene.is_walkable(spot)

	func _clear(a: Vector2, b: Vector2) -> bool:
		# Every pixel: a coarser step misses the thin tip of a bend.
		var steps := ceili(a.distance_to(b))
		for s in range(steps + 1):
			if not scene.is_walkable(a.lerp(b, s / float(maxi(steps, 1)))):
				return false
		return true


func _ready() -> void:
	woodland_id = String(get_meta("woodland_id", ""))
	_load_data()
	HAS_DOOR = false
	MAP_PLACE = "forest"
	SCENE_ID = "woodland_" + woodland_id
	_debug = OS.has_environment("WOODLAND_DEBUG")
	super()
	_build_interactables()
	_build_blocker_art()
	refresh_routes()
	# The quest wildflowers (A Garden of Our Own) that grow in W01 to W03.
	var patches: Array = load("res://scripts/forest_flowers.gd").WOODLAND_PATCHES.get(woodland_id, [])
	if not patches.is_empty():
		add_child(load("res://scripts/forest_flowers.gd").new(self, patches))
	# Coco follows Oliver like in the Forest (only while her quest is on).
	add_child(load("res://scripts/coco_follower.gd").new(self))
	# Phase nodes from the data's "scripts" key (for example trail_signs.gd in W03 to W05). Each is made with .new(self).
	# A path that does not exist is skipped.
	for path in _phase_scripts:
		if ResourceLoader.exists(path):
			add_child(load(path).new(self))
	if _debug:
		queue_redraw()


## Reads the scene's JSON into the base script's variables.
func _load_data() -> void:
	var path := data_path if data_path != "" else Woodland.data_path(woodland_id)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[Woodland] Could not read %s" % path)
		parsed = {}
	data = parsed
	_phase_scripts = []
	for script_path in data.get("scripts", []):
		_phase_scripts.append(String(script_path))
	PICTURE_PATH = String(data.get("picture", ""))
	IMAGE_SIZE = Vector2(1672, 941)
	ARRIVES_FACING = {"from_cabin": Vector2.DOWN} # out of the cabin's door, which is not an exit of the picture
	SPAWNS = {}
	for spawn_name in data.get("spawns", {}):
		SPAWNS[spawn_name] = _vec(data.spawns[spawn_name])
	var default_name := String(data.get("default_spawn", ""))
	if SPAWNS.has(default_name):
		SPAWN_DEFAULT = SPAWNS[default_name]
	elif not SPAWNS.is_empty():
		SPAWN_DEFAULT = SPAWNS.values()[0]
	for b in data.get("blockers", []):
		if b.has("open") and Woodland.is_open(String(b.get("requires", ""))):
			for spawn in b.open.get("spawns", {}):
				SPAWNS[spawn] = _vec(b.open.spawns[spawn])
	SPAWN_FROM_MAP = SPAWNS.get("from_village", SPAWN_DEFAULT)
	GATE_RECT = Rect2()
	if data.has("village_exit"):
		GATE_RECT = _rect(data.village_exit.rect)
	walkable.clear()
	for poly in data.get("walkable", []):
		walkable.append(_poly(poly))
	EXITS = []
	for i in data.get("exits", []).size():
		var e: Dictionary = data.exits[i]
		var entry := {
			"id": String(e.get("id", "exit_%d" % i)),
			"rect": _rect(e.rect),
			"scene": Woodland.scene_path(String(e.get("to", ""))),
			"to": String(e.get("to", "")),
			"spawn": String(e.get("spawn", "")),
			"blocked_message": String(e.get("blocked_message", "")),
		}
		if e.has("requires") and String(e.requires) != "":
			entry["requires"] = String(e.requires)
		EXITS.append(entry)
	blockers = []
	for b in data.get("blockers", []):
		blockers.append({
			"id": String(b.get("id", "")),
			"exit": String(b.get("exit", "")),
			"polygon": _poly(b.polygon),
			"requires": String(b.get("requires", "")),
			"message": String(b.get("message", "")),
			"art": b.get("art", {}),
			"open": b.get("open", {}),
		})


static func _vec(a) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


static func _rect(a) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))


static func _poly(points) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(_vec(p))
	return out


# ---------------------------------------------------------------- picture and collisions

## The picture is the ground. Not a Sprite from a scene resource: Woodland.load_picture falls back to reading the PNG from
## disk when it has not been imported yet.
func _build_ground() -> void:
	var texture := Woodland.load_picture(PICTURE_PATH)
	if texture == null:
		push_error("[Woodland] Could not load the picture %s" % PICTURE_PATH)
		return
	IMAGE_SIZE = texture.get_size()
	var picture := Sprite2D.new()
	picture.name = "Picture"
	picture.texture = texture
	picture.centered = false
	picture.z_index = -10
	add_child(picture)


## No physics solids: the walkable polygons limit movement.
func _build_collisions() -> void:
	pass


func _build_player() -> void:
	super()
	# Click-to-walk on the polygons, not the physics grid.
	remove_child(click_walker)
	click_walker.free()
	click_walker = WalkerGrid.new(player, Rect2(Vector2.ZERO, IMAGE_SIZE), self)
	add_child(click_walker)


# ---------------------------------------------------------------- walkable area

## True when the point may be stood on: inside a walkable polygon and not inside an active blocker.
func is_walkable(point: Vector2) -> bool:
	var inside := false
	for poly in walkable:
		if Geometry2D.is_point_in_polygon(point, poly):
			inside = true
			break
	if not inside:
		return false
	for b in active_blockers:
		if Geometry2D.is_point_in_polygon(point, b.polygon):
			return false
	return true


## Recomputes which blockers are active from the route flags (Woodland.is_open), drops the unlock spots of opened routes,
## and tells the click walker to rebuild its grid.
func refresh_routes() -> void:
	var now: Array = []
	for b in blockers:
		if not Woodland.is_open(b.requires):
			now.append(b)
	var changed := now.size() != active_blockers.size()
	active_blockers = now
	interactables = interactables.filter(func(item): return not item.has("blocker") or _blocker_active(item.blocker))
	if changed and click_walker != null:
		click_walker.invalidate()
	_sync_blocker_art()
	for b in blockers:
		if not b.get("open", {}).is_empty() and not _opened.has(b.id) and Woodland.is_open(b.requires):
			_opened.append(b.id)
			_apply_open(b.open)


## The scene after an obstacle painted in its picture is gone: the ground, the cut-outs and the remarks that go with the cleared picture.
func _apply_open(open: Dictionary) -> void:
	if open.has("walkable"):
		walkable.assign(open.walkable.map(func(points): return _poly(points)))
		if click_walker != null:
			click_walker.invalidate()
		if player != null and not is_walkable(player.position):
			player.position = _nearest_ground(player.position)
	if open.has("layers") and DEPTH_SORTED:
		load("res://scripts/scene_layers.gd").apply(self, open.layers)
	for id in open.get("looks", {}):
		_item_by_id(id).merge(open.looks[id], true)


## The walkable point nearest to a point.
func _nearest_ground(point: Vector2) -> Vector2:
	for reach in range(4, 400, 4):
		for i in 24:
			var p := point + Vector2.from_angle(TAU * i / 24.0) * reach
			if is_walkable(p):
				return p
	return point


## Makes the pictures of the blockers that have "art" (see the header). Missing files are reported and skipped, never fatal.
func _build_blocker_art() -> void:
	for b in blockers:
		var art: Dictionary = b.art
		if art.is_empty():
			continue
		var pos := _vec(art.get("pos", [0, 0]))
		var entry := {"blocked": null, "cleared": null}
		if String(art.get("blocked", "")) != "":
			entry.blocked = _art_sprite(String(art.blocked), pos, float(art.get("width", 0)), true)
		if String(art.get("cleared", "")) != "":
			entry.cleared = _art_sprite(String(art.cleared), pos, float(art.get("cleared_width", art.get("width", 0))), false)
		blocker_art[b.id] = entry


func _art_sprite(path: String, pos: Vector2, width: float, sorted: bool) -> Sprite2D:
	var texture := Woodland.load_picture(path)
	if texture == null:
		push_error("[Woodland] Could not load the blocker art %s" % path)
		return null
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
	var s := width / float(texture.get_width()) if width > 0.0 else 1.0
	sprite.scale = Vector2(s, s)
	sprite.position = pos
	if sorted and DEPTH_SORTED:
		sprite.z_index = 0
		_depth_root.add_child(sprite)
	else:
		sprite.z_index = -9 if not sorted else 0
		add_child(sprite)
	return sprite


## Shows the blocked picture while the blocker is active, the cleared one (if any) once the route is open.
func _sync_blocker_art() -> void:
	for id in blocker_art:
		var active := _blocker_active(id)
		var entry: Dictionary = blocker_art[id]
		if entry.blocked != null:
			entry.blocked.visible = active
		if entry.cleared != null:
			entry.cleared.visible = not active


func _blocker_active(blocker_id: String) -> bool:
	for b in active_blockers:
		if b.id == blocker_id:
			return true
	return false


## True when the point is inside the polygon or within `margin` pixels of its edge.
static func _near_polygon(point: Vector2, polygon: PackedVector2Array, margin: float) -> bool:
	if Geometry2D.is_point_in_polygon(point, polygon):
		return true
	for i in polygon.size():
		var closest := Geometry2D.get_closest_point_to_segment(point, polygon[i], polygon[(i + 1) % polygon.size()])
		if closest.distance_to(point) <= margin:
			return true
	return false


## Moves the player by one step in the direction, only onto walkable ground (sliding along an edge by trying each axis).
## Also used by the headless tests. delta 0 means one physics frame.
func move_player(dir: Vector2, delta: float) -> void:
	var dt := delta if delta > 0.0 else maxf(get_physics_process_delta_time(), 1.0 / 120.0)
	var speed_now := PLAYER_SPEED
	var moved := false
	if dir != Vector2.ZERO:
		# The walking pace setting (HudEvents.walk_multiplier) scales the speed. The walkable ground and the blockers are polygons
		# tested at a point, so a fast step is made in pieces of at most about 3 px: he stops at a blocker's edge, never jumps it.
		var pace := HudEvents.walk_multiplier()
		var piece := dir * PLAYER_SPEED * pace * dt / maxi(ceili(pace), 1)
		for _i in maxi(ceili(pace), 1):
			var went := false
			for attempt in [piece, Vector2(piece.x, 0), Vector2(0, piece.y)]:
				if attempt != Vector2.ZERO and is_walkable(player.position + attempt):
					player.position += attempt
					went = true
					break
			if went:
				moved = true
			else:
				_pressed_against(player.position + piece)
				break
		speed_now = PLAYER_SPEED * pace
	player.velocity = dir * speed_now if moved else Vector2.ZERO
	sprite.speed_scale = HudEvents.walk_multiplier()
	sprite.update_movement(dir if moved else Vector2.ZERO)


## A step was refused: when it was against an active blocker, say why (not more often than every few seconds).
func _pressed_against(target: Vector2) -> void:
	for b in active_blockers:
		if _near_polygon(target, b.polygon, 14.0):
			_say_blocked(_blocker_message(b))
			return


func _blocker_message(b: Dictionary) -> String:
	if b.message != "":
		return b.message
	for e in EXITS:
		if e.id == b.exit and e.blocked_message != "":
			return e.blocked_message
	var route: Dictionary = Woodland.ROUTES.get(b.requires, {})
	return String(route.get("missing", [""])[0])


func _say_blocked(text: String) -> void:
	if text == "" or _message_cooldown > 0.0:
		return
	_message_cooldown = 2.5
	last_message = text
	HudEvents.notification_requested.emit(text)


# ---------------------------------------------------------------- frame

func _physics_process(delta: float) -> void:
	_message_cooldown = maxf(_message_cooldown - delta, 0.0)
	_guard = maxf(_guard - delta, 0.0)
	_refresh_timer += delta
	if _refresh_timer >= 0.25:
		_refresh_timer = 0.0
		refresh_routes()
	if scripted:
		click_walker.cancel()
		_update_nearby()
		return
	var locked := scene_dialogue.is_open or HudEvents.screen_open
	var dir := Vector2.ZERO
	if not transitioning and not locked:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if dir != Vector2.ZERO:
			click_walker.cancel()
		elif click_walker.is_walking():
			dir = click_walker.steer(delta)
	move_player(dir, delta)
	_update_nearby()
	if locked or transitioning:
		return
	check_exits()


## Fires the exit the player stands in (armed, past the arrival guard, route open), or says why a blocked one is shut.
func check_exits() -> void:
	for exit in EXITS:
		if not exit.rect.has_point(player.position):
			_armed[exit.id] = true
	if GATE_RECT.has_point(player.position) and _guard <= 0.0:
		_go_to("res://scenes/WorldMap.tscn", "")
		return
	for exit in EXITS:
		if not exit.rect.has_point(player.position) or not _armed.get(exit.id, false) or _guard > 0.0:
			continue
		if exit.has("requires") and not Woodland.is_open(exit.requires):
			var route: Dictionary = Woodland.ROUTES.get(exit.requires, {})
			_say_blocked(exit.blocked_message if exit.blocked_message != "" else String(route.get("missing", [""])[0]))
			continue
		_go_to(exit.scene, exit.spawn)
		return


func _go_to(scene_path: String, spawn: String) -> void:
	last_go_to = {"scene": scene_path, "spawn": spawn}
	if dry_run:
		transitioning = true
		SaveSystem.state.pending_spawn = spawn
		return
	super(scene_path, spawn)


# ---------------------------------------------------------------- interactables

func _build_interactables() -> void:
	for raw in data.get("interactables", []):
		var item := {
			"id": String(raw.get("id", "")),
			"pos": _vec(raw.pos),
			"label": String(raw.get("label", "Look")),
			"speaker": String(raw.get("speaker", "Oliver")),
			"lines": raw.get("lines", []),
			"action": "talk:" + String(raw.get("id", "")),
			"requires": String(raw.get("requires", "")),
			"lines_open": raw.get("lines_open", []),
			"flag": String(raw.get("flag", "")),
		}
		interactables.append(item)
	# A tool route: a spot at the blocker where the tool is used (the tool is not consumed).
	for b in blockers:
		var route: Dictionary = Woodland.ROUTES.get(b.requires, {})
		if not route.has("item"):
			continue
		interactables.append({
			"id": "unlock_" + b.id, "pos": _spot_at(b), "label": String(route.get("label", "Use the tool")),
			"action": "unlock:" + b.requires, "blocker": b.id,
		})


## The walkable point (outside blockers) nearest to the middle of a blocker, where the unlock prompt stands.
## It lies on the near side: not farther toward the blocked exit than the blocker's middle, so the player can reach it.
func _spot_at(blocker: Dictionary) -> Vector2:
	var polygon: PackedVector2Array = blocker.polygon
	var centre := Vector2.ZERO
	for p in polygon:
		centre += p
	centre /= maxf(polygon.size(), 1)
	var beyond := Vector2.INF
	for e in EXITS:
		if e.id == blocker.exit or (blocker.exit == "" and e.get("requires", "") == blocker.requires):
			beyond = e.rect.get_center()
			break
	var all_off: Array = active_blockers
	active_blockers = blockers  # blockers count as solid while looking for the spot
	var best := centre
	var best_d := INF
	var reach := 160
	for pass_index in 2:
		for dy in range(-reach, reach + 1, 6):
			for dx in range(-reach, reach + 1, 6):
				var p := centre + Vector2(dx, dy)
				var d := p.distance_to(centre)
				if d >= best_d or not is_walkable(p):
					continue
				if pass_index == 0 and beyond != Vector2.INF and p.distance_to(beyond) < centre.distance_to(beyond):
					continue
				best_d = d
				best = p
		if best_d < INF:
			break
	active_blockers = all_off
	return best


func _do_action(action: String) -> void:
	if action.begins_with("talk:"):
		_talk(action.substr(5))
	elif action.begins_with("unlock:"):
		_unlock(action.substr(7))
	else:
		# Any other prefix belongs to a phase node: the first child whose act() returns non-empty handles it.
		for child in get_children():
			if child.has_method("act") and String(child.act(action)) != "":
				break


func _item_by_id(id: String) -> Dictionary:
	for item in interactables:
		if item.get("id", "") == id:
			return item
	return {}


## A look at something in the picture: its lines (or, behind a "requires" flag, the closed or open lines), and its seen flag.
func _talk(id: String) -> void:
	var item := _item_by_id(id)
	if item.is_empty():
		return
	var lines: Array = item.lines
	var gate: String = item.get("requires", "")
	if gate != "" and Woodland.is_open(gate):
		# TODO(story): W21 only. Once woodland_hollow_open is set the Hollow mouth should transition into the cave interior
		# scene, which is not built yet; until then the open mouth only says so.
		lines = item.lines_open if not item.lines_open.is_empty() else ["The way is open now, but there is nothing built beyond it yet."]
	var flag: String = item.get("flag", "")
	if flag == "":
		var short := id.trim_prefix(woodland_id + "_")
		flag = "woodland_%s_%s_seen" % [woodland_id, short]
	SaveSystem.state.world_state[flag] = true
	SaveSystem.save_game()
	if not lines.is_empty():
		scene_dialogue.say(item.get("speaker", "Oliver"), lines)


## Using the tool at a blocker: opens the route when Oliver has the tool (not consumed), otherwise says what is missing.
func _unlock(flag: String) -> void:
	var route: Dictionary = Woodland.ROUTES.get(flag, {})
	if Woodland.is_open(flag):
		refresh_routes()
		return
	if Woodland.has_tool(flag):
		for child in get_children(): # a phase node may make a scene of it
			if child.has_method("opens_route") and child.opens_route(flag):
				return
		Woodland.open_route(flag)
		refresh_routes()
		scene_dialogue.say("Oliver", route.get("use", ["Done."]))
	else:
		scene_dialogue.say("Oliver", route.get("missing", ["I can not get through here."]))


func _draw() -> void:
	if not _debug:
		return
	for poly in walkable:
		draw_polyline(poly + PackedVector2Array([poly[0]]) if poly.size() > 0 else poly, Color(0.2, 1, 0.3, 0.9), 3.0)
	for b in blockers:
		draw_polyline(b.polygon + PackedVector2Array([b.polygon[0]]) if b.polygon.size() > 0 else b.polygon, Color(1, 0.2, 0.2, 0.9), 3.0)
	for e in EXITS:
		draw_rect(e.rect, Color(0.2, 0.5, 1, 0.5))
	if GATE_RECT.size != Vector2.ZERO:
		draw_rect(GATE_RECT, Color(1, 0.8, 0.2, 0.5))
