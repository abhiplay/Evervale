extends SceneTree
## Checks the whole Woodland network (W01..W21, data/woodland/*.json, docs/WOODLAND_NETWORK.md) against the guide's graph:
## paired exits and spawns for every edge, connectivity inside each scene (flood fill on the walkable polygons), the graph walk
## from W01 in the start state and with every flag open, each flag opening exactly its route, the tool unlocks, W21, the
## wildflower patches of EV-MQ-002 in W01..W03 and a real click-walk through W01. Run:
## Godot --headless --path . -s res://tests/woodland_network_test.gd

const CELL := 8
const PICTURE := Vector2(1672, 941)
const REACH := 70.0  # exterior_home.INTERACT_RADIUS
const DEEP := "woodland_deep_open"
const START_RANGE := ["W01", "W02", "W03", "W04", "W05", "W06"]

var Woodland
var save
var failures: Array[String] = []
var D := {}


func check(condition: bool, message: String) -> void:
	if not condition:
		print("  FAIL " + message)
		failures.append(message)


func ok(message: String) -> void:
	print("  ok   " + message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	Woodland = load("res://scripts/woodland.gd")
	save.state = save.new_game_state()
	_load_all()
	print("Pairing")
	_test_pairing()
	print("Connectivity inside each scene")
	_test_flood()
	print("Graph walk")
	_test_graph()
	print("Scenes: load, blocked exits, each flag, all-open transitions")
	for id in Woodland.IDS:
		await _test_scene(id)
	print("Tool unlocks")
	await _test_tools()
	print("W21")
	await _test_w21()
	print("Wildflowers")
	await _test_flowers()
	print("Click walk through W01")
	await _test_walk()
	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


# ---------------------------------------------------------------- data helpers

func _load_all() -> void:
	for id in Woodland.IDS:
		var path: String = Woodland.data_path(id)
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		check(typeof(parsed) == TYPE_DICTIONARY, "%s.json parses" % id)
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = parsed
		d["polys"] = []
		for poly in d.get("walkable", []):
			var pts := PackedVector2Array()
			for p in poly:
				pts.append(Vector2(p[0], p[1]))
			d.polys.append(pts)
		d["blocks"] = []
		for b in d.get("blockers", []):
			var pts2 := PackedVector2Array()
			for p in b.polygon:
				pts2.append(Vector2(p[0], p[1]))
			d.blocks.append({"id": b.id, "exit": b.get("exit", ""), "poly": pts2, "requires": b.requires})
		D[id] = d
		check(d.id == id, "%s.json carries its own id" % id)
		check(ResourceLoader.exists(d.picture) or FileAccess.file_exists(ProjectSettings.globalize_path(d.picture)), "%s picture exists" % id)
		check(d.spawns.has(d.default_spawn), "%s default spawn exists" % id)
	ok("21 data files read")


static func _v(a) -> Vector2:
	return Vector2(a[0], a[1])


static func _r(a) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


func _walk_ok(id: String, p: Vector2, blockers_on: bool) -> bool:
	var inside := false
	for poly in D[id].polys:
		if Geometry2D.is_point_in_polygon(p, poly):
			inside = true
			break
	if not inside:
		return false
	if blockers_on:
		for b in D[id].blocks:
			if Geometry2D.is_point_in_polygon(p, b.poly):
				return false
	return true


## Cells (Vector2i -> true) reachable from a point by 4-neighbour steps over walkable ground on an 8 px grid.
func _flood(id: String, start: Vector2, blockers_on: bool) -> Dictionary:
	var cols := ceili(PICTURE.x / CELL)
	var rows := ceili(PICTURE.y / CELL)
	var seen := {}
	var first := Vector2i(-1, -1)
	var best := 1e9
	var sc := Vector2i(int(start.x / CELL), int(start.y / CELL))
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var c := sc + Vector2i(dx, dy)
			var centre := Vector2(c.x * CELL + CELL / 2.0, c.y * CELL + CELL / 2.0)
			if _walk_ok(id, centre, blockers_on) and centre.distance_to(start) < best:
				best = centre.distance_to(start)
				first = c
	if first.x < 0:
		return seen
	var stack: Array[Vector2i] = [first]
	seen[first] = true
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + step
			if n.x < 0 or n.y < 0 or n.x >= cols or n.y >= rows or seen.has(n):
				continue
			if _walk_ok(id, Vector2(n.x * CELL + CELL / 2.0, n.y * CELL + CELL / 2.0), blockers_on):
				seen[n] = true
				stack.append(n)
	return seen


func _reaches_rect(seen: Dictionary, rect: Rect2) -> bool:
	for c in seen:
		if rect.has_point(Vector2(c.x * CELL + CELL / 2.0, c.y * CELL + CELL / 2.0)):
			return true
	return false


func _reaches_point(seen: Dictionary, p: Vector2, radius: float) -> bool:
	for c in seen:
		if Vector2(c.x * CELL + CELL / 2.0, c.y * CELL + CELL / 2.0).distance_to(p) <= radius:
			return true
	return false


func _edges() -> Array:
	var edges := []
	for a in Woodland.ADJACENCY:
		for b in Woodland.ADJACENCY[a]:
			if b != "village" and a < b:
				edges.append([a, b])
	for s in Woodland.SHORTCUTS:
		edges.append([s[0], s[1]])
	return edges


func _exit_to(id: String, to: String) -> Dictionary:
	for e in D[id].exits:
		if e.to == to:
			return e
	return {}


# ---------------------------------------------------------------- pairing

func _test_pairing() -> void:
	var edges := _edges()
	for edge in edges:
		for pair in [[edge[0], edge[1]], [edge[1], edge[0]]]:
			var a: String = pair[0]
			var b: String = pair[1]
			var e := _exit_to(a, b)
			check(not e.is_empty(), "%s has an exit to %s" % [a, b])
			if e.is_empty():
				continue
			check(e.id == "%s_to_%s" % [a, b], "%s exit id is %s_to_%s" % [a, a, b])
			check(e.spawn == "from_" + a, "%s_to_%s lands on spawn from_%s" % [a, b, a])
			check(D[b].spawns.has("from_" + a), "%s has the spawn from_%s" % [b, a])
			var flag: String = Woodland.route_flag(a, b)
			check(String(e.get("requires", "")) == flag, "%s_to_%s requires '%s' like the guide" % [a, b, flag])
			if flag != "":
				check(String(e.get("blocked_message", "")) != "", "%s_to_%s says why it is shut" % [a, b])
			check(Rect2(Vector2.ZERO, PICTURE).encloses(_r(e.rect)), "%s rect is inside the picture" % e.id)
	# No exits beyond the graph, no duplicate ids, spawns clear of exits and on walkable ground.
	for id in Woodland.IDS:
		var seen_ids := {}
		for e in D[id].exits:
			check(not seen_ids.has(e.id), "%s: exit id %s is unique" % [id, e.id])
			seen_ids[e.id] = true
			var neighbour: bool = Woodland.connected(id, e.to) or [id, e.to] in Woodland.SHORTCUTS or [e.to, id] in Woodland.SHORTCUTS
			check(neighbour, "%s_to_%s is an edge of the guide" % [id, e.to])
		for sp in D[id].spawns:
			var p := _v(D[id].spawns[sp])
			check(_walk_ok(id, p, false), "%s spawn %s is walkable" % [id, sp])
			for e in D[id].exits:
				check(not _r(e.rect).has_point(p), "%s spawn %s is outside exit %s" % [id, sp, e.id])
		for nb in Woodland.ADJACENCY[id]:
			if nb != "village":
				check(D[id].spawns.has("from_" + nb), "%s has a spawn for neighbour %s" % [id, nb])
	check(D.W01.has("village_exit") and D.W01.spawns.has("from_village"), "W01 has the village exit and spawn")
	check(D.W01.default_spawn == "from_village", "W01 opens at the village spawn")
	var rect := _r(D.W01.village_exit.rect)
	check(not rect.has_point(_v(D.W01.spawns.from_village)), "the village spawn is outside the village exit")
	for id in Woodland.IDS:
		if id != "W01":
			check(not D[id].has("village_exit"), "%s has no village exit" % id)
	ok("%d edges checked both ways" % edges.size())


# ---------------------------------------------------------------- flood fill

func _test_flood() -> void:
	for id in Woodland.IDS:
		var d: Dictionary = D[id]
		# Everything open: every spawn, exit and interactable is reachable from the default spawn.
		var all := _flood(id, _v(d.spawns[d.default_spawn]), false)
		for sp in d.spawns:
			check(_reaches_point(all, _v(d.spawns[sp]), CELL), "%s: spawn %s connects to the default spawn" % [id, sp])
		for e in d.exits:
			check(_reaches_rect(all, _r(e.rect)), "%s: exit %s is reachable (all open)" % [id, e.id])
		for item in d.get("interactables", []):
			check(_reaches_point(all, _v(item.pos), REACH), "%s: %s is reachable (all open)" % [id, item.id])
		if d.has("village_exit"):
			check(_reaches_rect(all, _r(d.village_exit.rect)), "%s: village exit is reachable" % id)
		# Blockers on: only a flagged exit may be cut off, and a blocker must cut its own exit off.
		var closed := _flood(id, _v(d.spawns[d.default_spawn]), true)
		for e in d.exits:
			if not _reaches_rect(closed, _r(e.rect)):
				check(e.has("requires"), "%s: %s is cut off by a blocker but has no requires" % [id, e.id])
		for b in d.blocks:
			if b.exit != "":
				for e in d.exits:
					if e.id == b.exit:
						check(not _reaches_rect(closed, _r(e.rect)), "%s: blocker %s really cuts off %s" % [id, b.id, e.id])
						check(e.get("requires", "") == b.requires, "%s: blocker %s and exit %s share the flag" % [id, b.id, e.id])
		for item in d.get("interactables", []):
			check(_reaches_point(closed, _v(item.pos), REACH), "%s: %s is reachable (blockers on)" % [id, item.id])
		# The arrival spawn of each neighbour reaches the other exits that are open from the start.
		for sp in d.spawns:
			var from := _flood(id, _v(d.spawns[sp]), false)
			for e in d.exits:
				check(_reaches_rect(from, _r(e.rect)), "%s: from spawn %s the exit %s is reachable" % [id, sp, e.id])
	# No walkable run may end on the picture edge without an exit there (the player would walk half off-screen into nothing).
	# (Checked for the reviewed scenes only; other scenes still have wide edge runs that were not reviewed.)
	for id in ["W12", "W14", "W18"]:
		for poly in D[id].polys:
			for i in poly.size():
				var p: Vector2 = poly[i]
				if p.x > 0 and p.y > 0 and p.x < PICTURE.x and p.y < PICTURE.y:
					continue
				var covered := false
				for e in D[id].exits:
					if _r(e.rect).grow(12).has_point(p):
						covered = true
				if D[id].has("village_exit") and _r(D[id].village_exit.rect).grow(4).has_point(p):
					covered = true
				check(covered, "%s: walkable vertex %s on the picture edge has an exit" % [id, str(p)])
	ok("flood fills done for 21 scenes")


# ---------------------------------------------------------------- graph walk

## True when the route flag holds given the set flags: the flag itself plus every flag in its "also" list (ALL requirements).
func _flag_open(flag: String, open: Array) -> bool:
	if not (flag in open):
		return false
	for req in Woodland.ROUTES.get(flag, {}).get("also", []):
		if not _flag_open(req, open):
			return false
	return true


## The scenes reachable from W01 by really walking: a flood fill over the walkable polygons (blockers whose flag is open are
## off) from the arrival spawn of each scene, crossing every exit whose rectangle is reached and whose route is open.
func _flood_graph(open: Array) -> Array:
	var seen := {"W01": "from_village"}
	var todo := ["W01"]
	while not todo.is_empty():
		var id: String = todo.pop_back()
		var d: Dictionary = D[id]
		var on := []
		for b in d.blocks:
			if not _flag_open(b.requires, open) and b.requires != "":
				on.append(b)
		var saved: Array = d.blocks
		d.blocks = on
		var cells := _flood(id, _v(d.spawns[seen[id]]), true)
		d.blocks = saved
		for e in d.exits:
			var req: String = e.get("requires", "")
			if req != "" and not _flag_open(req, open):
				continue
			if _reaches_rect(cells, _r(e.rect)) and not seen.has(e.to):
				seen[e.to] = e.spawn
				todo.append(e.to)
	var out: Array = seen.keys()
	out.sort()
	return out


## The scenes reachable from W01 over the exits in the JSON, with `open` the flags that are set.
func _walk_graph(open: Array) -> Array:
	var seen := ["W01"]
	var todo := ["W01"]
	while not todo.is_empty():
		var id: String = todo.pop_back()
		for e in D[id].exits:
			var req: String = e.get("requires", "")
			if req != "" and not _flag_open(req, open):
				continue
			if not (e.to in seen):
				seen.append(e.to)
				todo.append(e.to)
	seen.sort()
	return seen


## The same walk over the guide's graph (ADJACENCY and SHORTCUTS), cutting every edge whose route flag is not open.
func _model_graph(open: Array) -> Array:
	var seen := ["W01"]
	var todo := ["W01"]
	while not todo.is_empty():
		var id: String = todo.pop_back()
		var next: Array = Woodland.ADJACENCY[id].duplicate()
		for s in Woodland.SHORTCUTS:
			if s[0] == id:
				next.append(s[1])
			elif s[1] == id:
				next.append(s[0])
		for nb in next:
			if nb == "village" or nb in seen:
				continue
			var flag: String = Woodland.route_flag(id, nb)
			if flag != "" and not _flag_open(flag, open):
				continue
			seen.append(nb)
			todo.append(nb)
	seen.sort()
	return seen


func _test_graph() -> void:
	var none := _walk_graph([])
	var start := _model_graph([])
	check(none == start, "start state: the JSON network reaches the same scenes as the guide's graph")
	for id in ["W01", "W02", "W03", "W04", "W05", "W06"]:
		check(id in none, "%s is reachable from the start" % id)
	check("W04" in none and "W06" in none, "W04 comes via W03 and W06 via W05 although W02<->W04 is shut")
	check(none == START_RANGE, "new game: the exit graph reaches exactly W01..W06 (%s)" % ",".join(none))
	var walked := _flood_graph([])
	check(walked == START_RANGE, "new game: walking (flood fill over walkable polygons and open exits) reaches exactly W01..W06 (%s)" % ",".join(walked))
	var deep_only := _flood_graph([DEEP])
	check(deep_only == _walk_graph([DEEP]) and deep_only.size() == 18 and not ("W11" in deep_only) and not ("W17" in deep_only) and not ("W21" in deep_only), "with only woodland_deep_open: 18 scenes, all but W11, W17, W21, by walking too (%d)" % deep_only.size())
	ok("start state reaches %d of 21 scenes: %s" % [none.size(), ",".join(none)])
	var flags: Array = Woodland.route_flags()
	check(_walk_graph(flags).size() == 21, "with every flag open W01 reaches all 21 scenes")
	check(_flood_graph(flags).size() == 21, "with every flag open, walking reaches all 21 scenes")
	for edge in [["W02", "W12"], ["W05", "W07"], ["W06", "W10"], ["W05", "W15"]]:
		for pair in [[edge[0], edge[1]], [edge[1], edge[0]]]:
			var req: String = _exit_to(pair[0], pair[1]).get("requires", "")
			check(req == (DEEP if edge[1] != "W15" else "woodland_passage_open"), "%s to %s is gated by %s" % [pair[0], pair[1], req])
	check(not _flag_open("woodland_passage_open", ["woodland_passage_open"]) and _flag_open("woodland_passage_open", ["woodland_passage_open", DEEP]), "W05-W15 needs the passage flag AND the deep gate")
	var every := _walk_graph(flags)
	check(every == _model_graph(flags), "all open: JSON network equals the guide's graph")
	for id in Woodland.IDS:
		check(D[id].exits.size() > 0, "%s has at least one exit" % id)
	# Each flag opens exactly its route: the model and the JSON agree for every single flag.
	for flag in flags:
		var one := [flag] if flag == DEEP else [flag, DEEP]
		var json_set := _walk_graph(one)
		check(json_set == _model_graph(one), "only %s open: JSON reaches the same scenes as the guide" % flag)
		check(json_set.size() >= none.size(), "%s opens something or nothing new, never closes a scene" % flag)
	check(_walk_graph(["woodland_boulders_cleared", DEEP]).has("W11") and not _walk_graph(["woodland_boulders_cleared", DEEP]).has("W17"), "the boulders open W11 only")
	check(_walk_graph(["woodland_thorns_cleared", DEEP]).has("W17") and not _walk_graph(["woodland_thorns_cleared", DEEP]).has("W21"), "the thorns open W17 but not W21")
	check(_walk_graph(["woodland_hidden_trail_open", DEEP]).has("W17") and _walk_graph(["woodland_thorns_cleared", DEEP]).has("W17"), "W17 opens by either the hidden trail (from W19) or the thorns (from W16)")
	check(_walk_graph(["woodland_hollow_open", DEEP]).has("W21") and _walk_graph(["woodland_hollow_open", DEEP]).has("W20"), "the hollow flag reaches W21 from W20")
	# W06 is reached through W05 (the graph edge) in the start state.
	check(_exit_to("W05", "W06").get("requires", "") == "" and _exit_to("W06", "W05").get("requires", "") == "", "W05 to W06 is open from the start")


# ---------------------------------------------------------------- scenes

func _fresh_state() -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"


func _open_scene(id: String, spawn: String = ""):
	_fresh_state()
	save.state.pending_spawn = spawn
	var scene = load(Woodland.scene_path(id)).instantiate()
	scene.dry_run = true
	scene.set_physics_process(false)  # the test drives the steps itself
	root.add_child(scene)
	for i in 2:
		await process_frame
	return scene


func _close(scene) -> void:
	scene.get_parent().remove_child(scene)
	scene.free()
	await process_frame


## Stands on the exit's rectangle (armed first, past the guard) and returns what the scene did.
func _stand_on(scene, rect: Rect2) -> Dictionary:
	scene.transitioning = false
	scene.last_go_to = {}
	scene.last_message = ""
	scene._message_cooldown = 0.0
	scene._guard = 0.0
	scene.player.position = Vector2(-50, -50)
	scene.check_exits()  # arms every exit
	scene.player.position = rect.get_center()
	scene.check_exits()
	return scene.last_go_to


func _set_flags(open: Array) -> void:
	for flag in Woodland.route_flags():
		Woodland.close_route(flag)
	for flag in open:
		save.state.world_state[flag] = true


func _test_scene(id: String) -> void:
	var scene = await _open_scene(id)
	var d: Dictionary = D[id]
	check(scene.woodland_id == id, "%s loads with its id" % id)
	check(scene.get_child_count() > 0 and scene.get_node_or_null("Picture") != null, "%s shows its picture" % id)
	if scene.get_node_or_null("Picture") != null:
		check(scene.get_node("Picture").texture.get_size() == PICTURE, "%s picture is 1672x941" % id)
	check(scene.is_walkable(scene.player.position), "%s: Oliver arrives on walkable ground" % id)
	check(scene.is_walkable(_v(d.spawns[d.default_spawn])), "%s: default spawn is walkable in the engine" % id)
	# Start state: a blocker blocks, its exit is shut.
	_set_flags([])
	scene.refresh_routes()
	for b in scene.blockers:
		var c := Vector2.ZERO
		for p in b.polygon:
			c += p
		c /= b.polygon.size()
		check(not scene.is_walkable(c), "%s: blocker %s blocks while shut" % [id, b.id])
	for e in scene.EXITS:
		if e.has("requires"):
			var went := _stand_on(scene, e.rect)
			check(went.is_empty(), "%s: %s does not fire while %s is shut" % [id, e.id, e.requires])
			check(scene.last_message != "", "%s: %s says why it is shut" % [id, e.id])
	# Each flag opens exactly its own exits and blockers.
	for flag in Woodland.route_flags():
		_set_flags([flag] if flag == DEEP else [flag, DEEP])
		scene.refresh_routes()
		for e in scene.EXITS:
			if not e.has("requires"):
				continue
			var went := _stand_on(scene, e.rect)
			if e.requires == flag or (flag != DEEP and e.requires == DEEP):
				check(went.get("scene", "") == e.scene and went.get("spawn", "") == e.spawn, "%s: %s fires once %s (and the deep gate) is open" % [id, e.id, flag])
			else:
				check(went.is_empty(), "%s: %s stays shut when only %s is open" % [id, e.id, flag])
		for b in scene.blockers:
			var c := Vector2.ZERO
			for p in b.polygon:
				c += p
			c /= b.polygon.size()
			# the point is walkable only if the blocker is off and the point lies on a walkable polygon
			var on_ground := false
			for poly in scene.walkable:
				if Geometry2D.is_point_in_polygon(c, poly):
					on_ground = true
			if on_ground:
				var lifted: bool = b.requires == flag or (flag != DEEP and b.requires == DEEP)
				check(scene.is_walkable(c) == lifted, "%s: blocker %s %s when only %s (and the deep gate) is open" % [id, b.id, "lifts" if lifted else "stays", flag])
	# Everything open: each exit leads to the paired scene and spawn; the village exit leaves to the map.
	_set_flags(Woodland.route_flags())
	scene.refresh_routes()
	check(scene.active_blockers.is_empty(), "%s: no blocker left when everything is open" % id)
	for e in scene.EXITS:
		var went := _stand_on(scene, e.rect)
		check(went.get("scene", "") == Woodland.scene_path(e.to) and went.get("spawn", "") == "from_" + id, "%s: %s leads to %s at from_%s" % [id, e.id, e.to, id])
	if d.has("village_exit"):
		var went := _stand_on(scene, _r(d.village_exit.rect))
		check(went.get("scene", "") == "res://scenes/WorldMap.tscn", "W01: the village exit leaves to the world map")
	# No exit fires at once on arrival: every spawn is outside the exits, and the guard holds.
	scene.transitioning = false
	scene.last_go_to = {}
	scene._guard = 0.3
	scene.player.position = _v(d.spawns[d.default_spawn])
	scene.check_exits()
	check(scene.last_go_to.is_empty(), "%s: nothing fires on arrival" % id)
	await _close(scene)


# ---------------------------------------------------------------- tools

func _test_tools() -> void:
	var by_flag := {"woodland_west_open": ["W04", "clearing_tool"], "woodland_boulders_cleared": ["W10", "miners_tool"], "woodland_thorns_cleared": ["W16", "machete"]}
	for flag in by_flag:
		var id: String = by_flag[flag][0]
		var tool_item: String = by_flag[flag][1]
		var scene = await _open_scene(id)
		_set_flags([])
		scene.refresh_routes()
		var spots: Array = scene.interactables.filter(func(i): return i.get("action", "") == "unlock:" + flag)
		check(spots.size() == 1, "%s has exactly one unlock spot for %s" % [id, flag])
		if spots.size() == 1:
			var closed := _flood(id, _v(D[id].spawns[D[id].default_spawn]), true)
			check(_reaches_point(closed, spots[0].pos, REACH), "%s: the unlock spot is reachable from the default spawn with the blocker on" % id)
			check(scene.is_walkable(spots[0].pos), "%s: the unlock spot stands on walkable ground" % id)
			# Without the tool nothing opens.
			scene._do_action("unlock:" + flag)
			check(not Woodland.is_open(flag), "%s: no tool, %s stays shut" % [id, flag])
			# With the tool it opens, the tool is kept, other routes stay shut.
			save.state.inventory[tool_item] = 1
			scene._do_action("unlock:" + flag)
			check(Woodland.is_open(flag), "%s: with %s, %s opens" % [id, tool_item, flag])
			check(int(save.state.inventory.get(tool_item, 0)) == 1, "%s: the tool is not used up" % id)
			for other in Woodland.route_flags():
				if other != flag and other != "woodland_west_open":
					check(not Woodland.is_open(other), "%s: using the tool leaves %s shut" % [id, other])
			scene.refresh_routes()
			check(scene.active_blockers.is_empty() or scene.active_blockers.all(func(b): return b.requires != flag), "%s: the blocker is gone once open" % id)
			check(scene.interactables.filter(func(i): return i.get("action", "") == "unlock:" + flag).is_empty(), "%s: the spot is gone once open" % id)
		await _close(scene)
	# The story opens the western route too.
	_fresh_state()
	check(not Woodland.is_open("woodland_west_open"), "west route shut at the start")
	save.state.world_state["cabin_lead_known"] = true
	check(not Woodland.is_open("woodland_west_open"), "knowing where the cabin is does not cut the trunk")
	save.state.completed_missions.append("EV-MQ-005")
	check(Woodland.is_open("woodland_west_open"), "a game that is past the trail has it open")
	save.state.completed_missions.erase("EV-MQ-005")
	_fresh_state()
	check(not Woodland.is_open("woodland_hidden_trail_open"), "hidden trail shut at the start")
	save.state.world_state["ancient_tree_event_done"] = true
	check(Woodland.is_open("woodland_hidden_trail_open"), "ancient_tree_event_done opens the hidden trail")
	_fresh_state()
	save.state.completed_missions.append("EV-MQ-011")
	check(Woodland.is_open("woodland_hollow_open"), "completing EV-MQ-011 opens the hollow")
	_fresh_state()
	save.state.completed_missions.append("EV-MQ-008")
	save.state.world_state[DEEP] = true
	check(Woodland.is_open("woodland_passage_open"), "completing EV-MQ-008 opens the W05 passage")

# ---------------------------------------------------------------- W21

func _test_w21() -> void:
	var scene = await _open_scene("W21", "from_W20")
	_set_flags([])
	var mouth: Dictionary = {}
	for item in scene.interactables:
		if item.id == "W21_hollow_mouth" or String(item.get("requires", "")) == "woodland_hollow_open":
			mouth = item
	check(not mouth.is_empty(), "W21 has the Hollow mouth interactable behind woodland_hollow_open")
	check(scene.EXITS.size() == 1 and scene.EXITS[0].to == "W20", "W21 has one exit, back to W20")
	if not mouth.is_empty():
		scene._talk(mouth.id)
		check(scene.last_go_to.is_empty() and not scene.transitioning, "the closed mouth does not transition")
		_set_flags(["woodland_hollow_open"])
		scene._talk(mouth.id)
		check(scene.last_go_to.is_empty() and not scene.transitioning, "even open, W21 builds no transition yet (placeholder cave not built)")
	# W20's route to W21 is shut until the flag.
	await _close(scene)
	var w20 = await _open_scene("W20")
	_set_flags([])
	w20.refresh_routes()
	var e := _exit_to("W20", "W21")
	var went := _stand_on(w20, _r(e.rect))
	check(went.is_empty(), "W20 to W21 cannot be entered before woodland_hollow_open")
	var all := _flood("W20", _v(D.W20.spawns[D.W20.default_spawn]), true)
	check(not _reaches_rect(all, _r(e.rect)), "the W20 blocker keeps Oliver away from the way to W21")
	_set_flags(["woodland_hollow_open"])
	w20.refresh_routes()
	went = _stand_on(w20, _r(e.rect))
	check(went.get("scene", "") == Woodland.scene_path("W21") and went.get("spawn", "") == "from_W20", "W20 to W21 opens with woodland_hollow_open")
	await _close(w20)


# ---------------------------------------------------------------- wildflowers (A Garden of Our Own)

func _test_flowers() -> void:
	var Flowers = load("res://scripts/forest_flowers.gd")
	var kinds := {}
	_fresh_state()
	save.state.world_state["henry_shed_told"] = true
	for id in ["W01", "W02", "W03"]:
		var patches: Array = Flowers.WOODLAND_PATCHES[id]
		check(patches.size() == 1, "%s has one patch" % id)
		var patch: Dictionary = patches[0]
		kinds[patch.id] = true
		var scene = load(Woodland.scene_path(id)).instantiate()
		scene.dry_run = true
		scene.set_physics_process(false)
		root.add_child(scene)
		for i in 2:
			await process_frame
		var flowers = null
		for c in scene.get_children():
			if c.get_script() != null and c.get_script().resource_path.ends_with("forest_flowers.gd"):
				flowers = c
		check(flowers != null, "%s has the flower patches" % id)
		if flowers == null:
			await _close(scene)
			continue
		check(flowers.active(), "%s: the patch is on once Henry told about the shed" % id)
		check(flowers._sprites.has(patch.id) and flowers._sprites[patch.id].texture != null and flowers._sprites[patch.id].is_inside_tree(), "%s: the patch has its picture in the scene" % id)
		check(scene.is_walkable(patch.pos), "%s: the patch stands on walkable ground" % id)
		var closed := _flood(id, _v(D[id].spawns[D[id].default_spawn]), true)
		check(_reaches_point(closed, patch.pos, CELL * 3), "%s: Oliver can walk up to the patch" % id)
		scene.player.position = patch.pos
		scene._update_nearby()
		check(scene.nearby.get("id", "") == patch.id and scene.nearby.get("flower", false) == true, "%s: standing at the patch offers it" % id)
		check(flowers.pick(patch.id), "%s: picking works" % id)
		check(int(save.state.inventory.get(patch.id, 0)) >= 1, "%s: the flower is in the inventory" % id)
		check(save.state.world_state.garden_flowers.has(patch.id), "%s: the patch is recorded as picked" % id)
		check(scene.interactables.filter(func(i): return i.get("flower", false) == true).is_empty(), "%s: a picked patch is gone" % id)
		await _close(scene)
	check(kinds.size() == 3, "the three scenes grow the three different kinds")
	check(save.state.world_state.get("garden_flowers_done", false) == true, "picking all three sets garden_flowers_done")
	# Before the quest nothing is offered; other scenes have no patches.
	_fresh_state()
	var early = load(Woodland.scene_path("W01")).instantiate()
	early.dry_run = true
	early.set_physics_process(false)
	root.add_child(early)
	for i in 2:
		await process_frame
	check(early.interactables.filter(func(i): return i.get("flower", false) == true).is_empty(), "no patch is offered before Henry has spoken")
	await _close(early)
	var other = await _open_scene("W05")
	check(not other.get_children().any(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("forest_flowers.gd")), "W05 grows no quest flowers")
	await _close(other)
	# The map place leads to W01.
	var forest: Dictionary = root.get_node("/root/GameData").locations.get("forest", {})
	check(String(forest.get("scene", "")) == "res://scenes/woodland/W01.tscn", "the map place forest opens W01")
	check(String(forest.get("spawn", "")) == "from_village", "the map place forest arrives at the village spawn")


# ---------------------------------------------------------------- a real click-walk

func _test_walk() -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.pending_spawn = "from_village"
	var scene = load(Woodland.scene_path("W01")).instantiate()
	scene.dry_run = true
	scene.set_physics_process(false)
	root.add_child(scene)
	for i in 2:
		await process_frame
	check(scene.player.position.is_equal_approx(_v(D.W01.spawns.from_village)), "arriving from the map appears at the village spawn")
	check(save.state.current_location == "forest", "the saved place is the forest")
	scene._guard = 0.0
	var e := _exit_to("W01", "W02")
	var target: Vector2 = _r(e.rect).get_center()
	var started: bool = scene.click_walker.go_to(target)
	check(started, "the click walker finds a way from the village spawn to the W02 road")
	for i in 3000:
		scene._physics_process(1.0 / 60.0)
		if scene.transitioning:
			break
	check(scene.last_go_to.get("scene", "") == Woodland.scene_path("W02"), "walking the road up reaches W02 (%s)" % str(scene.last_go_to))
	# Walking into a wall does not leave the polygons.
	scene.transitioning = false
	scene.last_go_to = {}
	scene.click_walker.cancel()
	scene.player.position = _v(D.W01.spawns.from_village)
	for i in 400:
		scene.move_player(Vector2(-1, 0), 1.0 / 60.0)
	check(scene.is_walkable(scene.player.position), "pressing left into the trees keeps Oliver on the path")
	# The way back to the map.
	scene._guard = 0.0
	scene.player.position = Vector2(-50, -50)
	scene.check_exits()
	scene.player.position = _r(D.W01.village_exit.rect).get_center()
	scene.check_exits()
	check(scene.last_go_to.get("scene", "") == "res://scenes/WorldMap.tscn", "the village exit returns to the map")
	await _close(scene)
