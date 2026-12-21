extends SceneTree
## Checks the modular Hollow Cave (data/cave_interior_layout.json, scripts/cave_interior_modular.gd; PARKED, not the live cave, assets/environments/cave/modular/):
## the modules load with transparent corners and the dirt wraps without a seam, the layout is valid, every spawn and exit is walkable
## and reachable from the entrance spawn on the click-walk grid, nothing walkable lies in the water or in a prop footprint, and the
## links with the cave entrance and the temple resolve.
## Run: Godot --headless --path . -s res://tests/cave_modular_test.gd

const LAYOUT := "res://data/cave_interior_layout.json"
const MOD := "res://assets/environments/cave/modular/"
## Reachable cells (4-neighbour, 8 px) from the entrance spawn, measured on this layout: 4747 of 4755 free cells.
const MIN_REACH_CELLS := 4500

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _corners_clear(image: Image) -> bool:
	var w := image.get_width()
	var h := image.get_height()
	for p in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]:
		if image.get_pixelv(p).a > 0.01:
			return false
	return true


func _seam_ratio(img: Image) -> float:
	# mean colour step across the wrap edges against the mean step between neighbouring pixels inside
	var n := img.get_width()
	var wrap := 0.0
	var inner := 0.0
	var count := 0
	for i in range(0, n, 3):
		for j in range(8, n - 8, 5):
			wrap += _dist(img.get_pixel(n - 1, i), img.get_pixel(0, i)) + _dist(img.get_pixel(i, n - 1), img.get_pixel(i, 0))
			inner += _dist(img.get_pixel(j, i), img.get_pixel(j + 1, i)) + _dist(img.get_pixel(i, j), img.get_pixel(i, j + 1))
			count += 1
	return wrap / maxf(inner, 0.0001)


func _dist(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)


func _free_cells(cw) -> Dictionary:
	cw._grid = null
	cw._ensure_grid()
	var free := {}
	for row in cw._rows:
		for col in cw._cols:
			if not cw._grid.is_point_solid(Vector2i(col, row)):
				free[Vector2i(col, row)] = true
	return free


func _reach_set(cw, free: Dictionary, from: Vector2) -> Dictionary:
	var start: Vector2i = cw._nearest_free(cw._cell_of(from))
	var seen := {start: true}
	var stack: Array[Vector2i] = [start]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if free.has(n) and not seen.has(n):
				seen[n] = true
				stack.append(n)
	return seen


func _initialize() -> void:
	await process_frame
	var layout = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	check(typeof(layout) == TYPE_DICTIONARY, "the layout JSON parses")
	if typeof(layout) != TYPE_DICTIONARY:
		quit(1)
		return

	print("Layout")
	for key in ["image_size", "picture", "collision", "ring", "dirt", "spawns", "exits", "props", "water", "grades"]:
		check(layout.has(key), "layout has '%s'" % key)
	check(layout.spawns.has("default") and layout.spawns.has("from_entrance") and layout.spawns.has("from_temple_stairs"), "spawns default, from_entrance, from_temple_stairs exist")
	check(FileAccess.file_exists(layout.collision) and ResourceLoader.exists(layout.picture), "the baked picture and its collision file exist")
	var ids := {}
	var dup := false
	for p in layout.props:
		if ids.has(p.id):
			dup = true
		ids[p.id] = true
		check(layout.grades.has(p.get("grade", "glow")), "prop %s uses a known grade" % p.id)
	check(not dup, "prop ids are unique")

	print("Modules")
	var files := {layout.ring.image: true}
	for p in layout.props:
		files[p.image] = true
	for d in layout.get("decals", []) + layout.get("front_decals", []):
		files[d.image] = true
	for name in files:
		var image := Image.load_from_file(ProjectSettings.globalize_path(MOD + name))
		check(image != null and _corners_clear(image), "%s loads with transparent corners" % name)
	var tile := Image.load_from_file(ProjectSettings.globalize_path(MOD + layout.dirt.image))
	check(tile != null and tile.get_width() == tile.get_height(), "the dirt tile loads and is square")
	if tile != null:
		tile.convert(Image.FORMAT_RGBA8)
		var ratio := _seam_ratio(tile)
		check(ratio < 1.8, "the dirt tile wraps without a seam (edge step %.2f x an ordinary neighbour step, under 1.8)" % ratio)

	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["temple_stairs_open"] = true
	save.state.pending_spawn = "from_entrance"
	var cave = load("res://scenes/CaveInterior_modular.tscn").instantiate()
	root.add_child(cave)
	current_scene = cave
	for i in 3:
		await physics_frame
	var cw = cave.click_walker
	var free := _free_cells(cw)

	print("Spawns and exits")
	var entry: Vector2 = cave.SPAWNS["from_entrance"]
	var reach := _reach_set(cw, free, entry)
	for spawn_id in cave.SPAWNS:
		check(cw.fits(cave.SPAWNS[spawn_id]) and reach.has(cw._cell_of(cave.SPAWNS[spawn_id])), "spawn %s is walkable and reachable from the entrance spawn" % spawn_id)
	check(cw.fits(cave.SPAWN_DEFAULT) and reach.has(cw._cell_of(cave.SPAWN_DEFAULT)), "the default spawn is walkable and reachable")
	var spots: Array[Vector2] = [entry, cave.SPAWN_DEFAULT]
	for spawn_id in cave.SPAWNS:
		spots.append(cave.SPAWNS[spawn_id])
	for exit in cave.EXITS:
		var r: Rect2 = exit.rect
		var hit := false
		for y in range(int(r.position.y), int(r.end.y), 4):
			for x in range(int(r.position.x), int(r.end.x), 4):
				if reach.has(cw._cell_of(Vector2(x, y))):
					hit = true
		check(hit, "exit to %s (%s) has walkable ground reachable from the entrance spawn" % [exit.scene.get_file(), exit.spawn])
		check(not cw.route(entry, [r.get_center()] as Array[Vector2]).is_empty(), "a click-walk route from the entrance spawn to the exit to %s exists" % exit.scene.get_file())
		for s in spots:
			check(not r.has_point(s), "spawn %s is outside the exit to %s" % [s, exit.scene.get_file()])
		check(ResourceLoader.exists(exit.scene), "%s exists" % exit.scene)
	check(cave.EXITS[0].rect.intersects(cave.EXITS[1].rect) == false, "the two exits do not overlap")

	print("Reachability")
	var reach_n := reach.size()
	check(reach_n >= MIN_REACH_CELLS, "the entrance spawn reaches %d cells (at least %d)" % [reach_n, MIN_REACH_CELLS])
	var share := float(reach_n) / float(free.size())
	check(share >= 0.97, "%.1f%% of the free cells are reachable, so no walkable area is cut off (at least 97%%)" % (share * 100.0))
	var landmarks := {"pool south-east": Vector2(1200, 745), "pool east": Vector2(1290, 715), "north-west lobe": Vector2(560, 250), "north-east lobe": Vector2(1100, 260), "centre": Vector2(850, 380), "lower-west lobe": Vector2(450, 580), "crates": Vector2(500, 662)}
	for name in landmarks:
		var spot: Vector2 = landmarks[name]
		check(reach.has(cw._cell_of(spot)), "%s %s is reachable on foot" % [name, spot])

	print("Water, walls and footprints stay solid")
	var water_points: Array[Vector2] = []
	for key in ["pond", "fall_pool"]:
		var e: Array = layout.water[key].ellipse
		water_points.append(Vector2(e[0], e[1]))
		water_points.append(Vector2(e[0] - e[2] * 0.6, e[1]))
		water_points.append(Vector2(e[0] + e[2] * 0.6, e[1]))
	for p in water_points:
		check(not free.has(cw._cell_of(p)), "no walkable cell in the water at %s" % p)
	var bad_water := 0
	for key in ["pond", "fall_pool"]:
		var e: Array = layout.water[key].ellipse
		for y in range(int(e[1] - e[3]), int(e[1] + e[3]) + 1, 4):
			for x in range(int(e[0] - e[2]), int(e[0] + e[2]) + 1, 4):
				var dx: float = (x - e[0]) / e[2]
				var dy: float = (y - e[1]) / e[3]
				if dx * dx + dy * dy < 0.9 and free.has(cw._cell_of(Vector2(x, y))):
					bad_water += 1
	check(bad_water == 0, "no walkable cell inside either water ellipse (%d found)" % bad_water)
	var footprints := 0
	var bad_prints := 0
	for child in cave.get_children():
		if child.name.begins_with("PropSolid_"):
			footprints += 1
			var size: Vector2 = child.get_child(0).shape.size
			if free.has(cw._cell_of(child.position)) and size.x > 12.0:
				bad_prints += 1
	check(footprints >= 8, "%d prop footprints were built" % footprints)
	check(bad_prints == 0, "the centre of every prop footprint is solid (%d walkable)" % bad_prints)
	var cave_walls := [Vector2(150, 700), Vector2(200, 400), Vector2(800, 60), Vector2(1550, 500), Vector2(900, 900), Vector2(370, 930)]
	for p in cave_walls:
		check(not free.has(cw._cell_of(p)), "the wall or void at %s is solid" % p)
	var sorted_props := 0
	for child in cave._depth_root.get_children():
		if child.name.begins_with("Prop_"):
			sorted_props += 1
	check(sorted_props == layout.props.size() and cave._depth_root.y_sort_enabled, "%d props stand in the sorted group (they sort by their feet)" % sorted_props)

	print("Links")
	var entrance_script = load("res://scripts/cave_entrance.gd").new()
	var to_interior := {}
	for e in entrance_script.EXITS:
		if e.scene == "res://scenes/CaveInterior.tscn":
			to_interior = e
	check(not to_interior.is_empty() and cave.SPAWNS.has(to_interior.spawn), "CaveEntrance leads in with spawn %s, which the cave has" % to_interior.get("spawn", "?"))
	entrance_script.free()
	var back: Dictionary = cave.EXITS[0]
	var entrance_scene = load(back.scene).instantiate()
	check(entrance_scene.SPAWNS.has(back.spawn), "the way out arrives at CaveEntrance's spawn %s" % back.spawn)
	entrance_scene.free()
	var temple_json = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/temple_interior.json"))
	var found := false
	for opening in temple_json.get("exits", []):
		if opening.get("to_room", "") == "cave_interior":
			found = true
			check(cave.SPAWNS.has(opening.to_spawn), "the temple's stairs arrive at the cave's spawn %s" % opening.to_spawn)
	if not found:
		var text := FileAccess.get_file_as_string("res://data/rooms/temple_interior.json")
		check(text.contains("\"to_room\": \"cave_interior\"") and text.contains("\"to_spawn\": \"from_temple_stairs\""), "the temple's data points at cave_interior / from_temple_stairs")
	check(load("res://scripts/room.gd").new().ROOM_SCENES.get("cave_interior", "") == "res://scenes/CaveInterior.tscn" if "ROOM_SCENES" in load("res://scripts/room.gd").new() else FileAccess.get_file_as_string("res://scripts/room.gd").contains("\"cave_interior\": \"res://scenes/CaveInterior.tscn\""), "room.gd still maps cave_interior to CaveInterior.tscn")
	var temple_exit: Dictionary = cave.EXITS[1]
	check(temple_exit.scene == "res://scenes/TempleInterior.tscn" and temple_exit.has("requires") and temple_exit.requires == "temple_stairs_open", "the hidden path to the temple still waits for temple_stairs_open")
	check(ResourceLoader.exists("res://scenes/CaveInterior_modular.tscn") and ResourceLoader.exists("res://scenes/CaveInterior.tscn"), "the modular cave is parked as CaveInterior_modular.tscn; CaveInterior.tscn is the live painted cave")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
		quit(0)
	else:
		print("%d CHECK(S) FAILED" % failures.size())
		quit(1)
