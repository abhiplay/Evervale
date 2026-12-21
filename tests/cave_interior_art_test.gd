extends SceneTree
## Checks the cave interior's kit dressing (data/cave_interior_props.json): the cut-outs load with transparent corners, the
## props are built and sorted by their base, they change no walkable cell, and the spawns and exits are clear of them. Also the central stalagmite cluster cut (cluster_central.png, four sorted slices, footprint collision, walk-behind routes).
## Run: Godot --headless --path . -s res://tests/cave_interior_art_test.gd

const CUT := ["barrel_a", "barrel_b", "sack", "stalagmite_a", "stalagmite_c", "rock_pile_a", "rock_pile_b", "rock_pile_c"]
## Reachable from the entrance spawn before the dressing was added (4-neighbour cells of 8 px, measured on the unchanged scene).
const BASELINE_REACH_CELLS := 891
## After the pinched passage near (770-800, 476-510) was opened (the stray solid at 784,476 size 20x16 removed): 2830 measured.
## After the dirt in front of the outcrop, the torch nook and the pool's south shore were opened (baked solids trimmed): 3165.
const MIN_REACH_CELLS := 2800
## After the central stalagmite cluster was cut and its baked collision corrected (the dirt north and east of it opened, its real footprint made solid): 3675.
## After the dirt behind the pool outcrop (the corridor along its cliff top and a stray solid in the north-east dirt) was opened: 3040 measured (3026 + the stray block), 12753 lattice positions (12558 before).
## After the north-west loop (temple side) and the south-west corner were opened (carved boxes, cave_rock_exceptions.json floor/rock polygons): 3167 measured, 14692 lattice positions (12753 before).
const MIN_REACH_CELLS_CLUSTER := 3100

## After the rock walls, ledges, torch-nook alcoves and rubble edges were walled off (tests/fixtures/cave_rock_exceptions.json + 420 solids named
## solid_nr_N), the walkable dirt measured 2830 cells of 8 px (3675 before: the 845 lost were rock/wall cells and the edge cells touching rock).
const FloorMask := preload("res://tests/cave_floor_mask.gd")
## A feet position is rock when this share of its 18 x 12 footprint lies on non-floor pixels of the picture.
const ROCK_FRACTION_MAX := 0.30
## Positions on a 4 px lattice reachable from the entrance, measured after the fix: see the test output.
const MIN_REACH_LATTICE_4PX := 14600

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


func _free_cells(cw) -> Dictionary:
	cw._grid = null
	cw._ensure_grid()
	var free := {}
	for row in cw._rows:
		for col in cw._cols:
			if not cw._grid.is_point_solid(Vector2i(col, row)):
				free[Vector2i(col, row)] = true
	return free


func _reach(cw, free: Dictionary, from: Vector2) -> int:
	return _reach_set(cw, free, from).size()


func _reach_set(cw, free: Dictionary, from: Vector2) -> Dictionary:
	var start: Vector2i = cw._cell_of(from)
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


## Share of the feet rectangle (18 x 12, standing at spot) that lies on pixels the floor mask calls non-floor.
func _rock_fraction(fsat: PackedInt32Array, fw: int, fh: int, spot: Vector2) -> float:
	var x0 := clampi(int(spot.x) - 9, 0, fw)
	var x1 := clampi(int(spot.x) + 9, 0, fw)
	var y0 := clampi(int(spot.y) - 12, 0, fh)
	var y1 := clampi(int(spot.y), 0, fh)
	var n := fsat[y1 * (fw + 1) + x1] - fsat[y0 * (fw + 1) + x1] - fsat[y1 * (fw + 1) + x0] + fsat[y0 * (fw + 1) + x0]
	return float(n) / 216.0


## The baked collision (data/cave_interior_collision.json) as body id -> Array of {p: polygon, r: bounding Rect2}.
func _baked_polygons(baked: Dictionary) -> Dictionary:
	var out := {}
	for body in baked.bodies:
		var list: Array = []
		for poly in body.polygons:
			var pts := PackedVector2Array()
			for v in poly:
				pts.append(Vector2(v[0], v[1]))
			var r := Rect2(pts[0], Vector2.ZERO)
			for v in pts:
				r = r.expand(v)
			list.append({"p": pts, "r": r.grow(1.0)})
		out[body.id] = list
	return out


## True when the picture pixel (x, y) (its centre) lies inside one of the polygons.
func _covered(polys: Array, x: int, y: int) -> bool:
	var c := Vector2(x + 0.5, y + 0.5)
	for entry in polys:
		if entry.r.has_point(c) and Geometry2D.is_point_in_polygon(c, entry.p):
			return true
	return false


func _initialize() -> void:
	await process_frame
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cave_interior_props.json"))
	var props: Array = data.props

	print("Art files")
	for name in CUT:
		var image := Image.load_from_file(ProjectSettings.globalize_path("res://assets/environments/cave/%s.png" % name))
		check(image != null and _corners_clear(image), "%s: cut-out loads with transparent corners" % name)
	for prop in props:
		var tex: Texture2D = load(prop.image)
		check(tex != null and _corners_clear(tex.get_image()), "%s: graded art loads with transparent corners" % prop.id)

	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.pending_spawn = "from_entrance"
	var cave = load("res://scenes/CaveInterior.tscn").instantiate()
	root.add_child(cave)
	current_scene = cave
	for i in 3:
		await physics_frame

	print("Props built")
	var sprites := {}
	for child in cave._depth_root.get_children():
		if child.name.begins_with("Prop_"):
			sprites[str(child.name).substr(5)] = child
	check(sprites.size() == props.size() and props.size() >= 4, "%d props built in the sorted group" % sprites.size())
	check(cave._depth_root.y_sort_enabled, "the group sorts by base line")
	for prop in props:
		var s: Sprite2D = sprites.get(prop.id)
		check(s != null and s.position.is_equal_approx(Vector2(prop.pos[0], prop.pos[1])) and s.offset.y < 0.0, "%s sorts by its base line (%d) and hangs up from it" % [prop.id, prop.pos[1]])
		# Real footprint rectangles only, small, and on the base.
		for r in prop.get("collision", []):
			check(r[2] <= 100 and r[3] <= 16 and r[1] + r[3] <= 0.5, "%s: footprint rectangle is small and sits on the base" % prop.id)

	print("Walkable ground unchanged")
	var cw = cave.click_walker
	var with_props := _free_cells(cw)
	var reach_with := _reach(cw, with_props, cave.SPAWNS["from_entrance"])
	var solids: Array = []
	for child in cave.get_children():
		if child.name.begins_with("PropSolid_"):
			solids.append(child)
	check(solids.size() >= 1, "%d footprint solids were added" % solids.size())
	var rects: Array[Rect2] = []
	for body in solids:
		var size: Vector2 = body.get_child(0).shape.size
		rects.append(Rect2(body.position - size / 2.0, size))
		body.get_parent().remove_child(body)
		body.free()
	await physics_frame
	await physics_frame
	var without_props := _free_cells(cw)
	for c in without_props:
		if not with_props.has(c):
			print("  newly solid cell ", cw._centre(c))
	check(with_props.size() == without_props.size(), "the footprints add no solid cell to the walkable ground (%d free cells either way)" % with_props.size())
	check(reach_with >= BASELINE_REACH_CELLS, "the entrance spawn still reaches %d cells (baseline %d)" % [reach_with, BASELINE_REACH_CELLS])

	print("Spawns, exits and routes")
	for spawn_id in cave.SPAWNS:
		var spot: Vector2 = cave.SPAWNS[spawn_id]
		check(cw.fits(spot), "spawn %s: the feet fit there" % spawn_id)
		for r in rects:
			check(not r.grow(14.0).has_point(spot), "spawn %s is not in a prop footprint" % spawn_id)
	check(cave.player.position.is_equal_approx(cave.SPAWNS["from_entrance"]), "arriving from the entrance puts the player on its spawn")
	for exit in cave.EXITS:
		for r in rects:
			check(not r.intersects(exit.rect), "exit to %s is clear of the footprints" % exit.scene.get_file())
	var goals: Array[Vector2] = [Vector2(1000, 560)]
	check(not cw.route(cave.SPAWNS["from_entrance"], goals).is_empty(), "a route from the entrance spawn to the middle path still exists")
	goals = [Vector2(1000, 800)]
	check(not cw.route(cave.SPAWNS["from_entrance"], goals).is_empty(), "a route from the entrance spawn to the lower path still exists")
	# The passage near (770-800, 476-510) used to be pinched shut by one stray solid; the entrance spawn must join the west.
	var entry: Vector2 = cave.SPAWNS["from_entrance"]
	check(reach_with >= MIN_REACH_CELLS_CLUSTER, "the entrance spawn reaches %d cells (at least %d, with the dirt around the central cluster opened)" % [reach_with, MIN_REACH_CELLS_CLUSTER])
	var reached := _reach_set(cw, with_props, entry)
	var named := {
		"forest way (999, 889)": Vector2(999, 889),
		"dirt in front of the temple door (518, 177)": Vector2(518, 177),
		"crossroads (600, 520)": Vector2(600, 520),
		"the repaired passage (790, 515)": Vector2(790, 515),
		"dirt in front of the outcrop (1110, 650)": Vector2(1110, 650),
		"torch nook floor by the pool (1310, 575)": Vector2(1310, 575),
		"pool west shore path (1290, 600)": Vector2(1290, 600),
		"pool south shore (1440, 815)": Vector2(1440, 815),
	}
	for label in named:
		var spot: Vector2 = named[label]
		goals = [spot]
		check(reached.has(cw._cell_of(spot)), "the entrance spawn's walkable ground contains the %s" % label)
		check(not cw.route(entry, goals).is_empty(), "a click-walk route entrance spawn -> %s exists" % label)
	for exit in cave.EXITS:
		var inside := false
		for cell in reached:
			if exit.rect.has_point(cw._centre(cell)):
				inside = true
				break
		check(inside, "exit to %s is reachable from the entrance spawn" % exit.scene.get_file())

	print("Central stalagmite cluster (cut, sliced, sorted)")
	var cluster := Image.load_from_file(ProjectSettings.globalize_path("res://assets/environments/cave/cluster_central.png"))
	check(cluster != null and cluster.get_size() == Vector2i(320, 270) and _corners_clear(cluster), "cluster_central.png is 320x270 at native resolution with transparent corners")
	var picture := Image.load_from_file(ProjectSettings.globalize_path("res://assets/environments/cave_interior.webp"))
	picture.convert(Image.FORMAT_RGBA8)
	var mismatch := 0
	var opaque_px := 0
	for y in cluster.get_height():
		for x in cluster.get_width():
			var c := cluster.get_pixel(x, y)
			if c.a > 0.0:
				opaque_px += 1
				var p := picture.get_pixel(x + 838, y + 258)
				if absf(c.r - p.r) + absf(c.g - p.g) + absf(c.b - p.b) > 0.004:
					mismatch += 1
	check(opaque_px > 30000 and mismatch == 0, "the cut's pixels equal the picture's (%d visible px, %d differ): it overlays the picture exactly, no grading" % [opaque_px, mismatch])
	var slices: Array = []
	for prop in props:
		if str(prop.id).begins_with("cluster_central_"):
			slices.append(prop)
	check(slices.size() == 4, "the cluster is drawn as 4 slices (%d)" % slices.size())
	var covered := 0
	var baked: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cave_interior_collision.json"))
	var baked_polys := _baked_polygons(baked)
	var cluster_polys: Array = baked_polys.get("Props_CentralCluster", [])
	check(cluster_polys.size() >= 1, "%d footprint polygons of the cluster are in the baked collision (body Props_CentralCluster)" % cluster_polys.size())
	for sl in slices:
		var rg: Array = sl.region
		check(sl.image == "res://assets/environments/cave/cluster_central.png" and sl.get("collision", []).is_empty(), "%s: a slice of the cut, footprint comes from the baked collision" % sl.id)
		check(rg[0] == covered and rg[1] == 0 and rg[3] == 270, "%s: slice starts where the last ended (x %d)" % [sl.id, rg[0]])
		covered += int(rg[2])
		# The slice's picture origin is pos - foot; its base line must lie above the bottom of every footprint solid under it,
		# so anyone standing south of the footprint is in front of the slice.
		var origin := Vector2(sl.pos[0] - sl.foot[0], sl.pos[1] - sl.foot[1])
		check(origin.is_equal_approx(Vector2(838 + rg[0], 258)), "%s: drawn exactly over the picture (origin %s)" % [sl.id, origin])
		var x_from: float = 838.0 + rg[0]
		var x_to: float = x_from + rg[2]
		# The footprint's bottom edge per picture column (first covered pixel row from the south); the base line sits at the highest of them.
		var lowest := 100000.0
		for col in range(int(x_from), int(x_to)):
			for row in range(560, 258, -1):
				if _covered(cluster_polys, col, row):
					lowest = minf(lowest, float(row + 1))
					break
		check(lowest < 100000.0 and sl.pos[1] <= lowest and sl.pos[1] >= lowest - 6.0, "%s: base line y=%d is at the footprint's lowest bottom edge (%d)" % [sl.id, sl.pos[1], lowest])
	check(covered == 320, "the slices cover the whole cut (%d of 320 px)" % covered)
	# The scene's Collision tree (Collision/<group>/<body>/Poly_NN, CollisionPolygon2D) equals the json, polygon for polygon.
	var collision_root: Node = cave.get_node_or_null("Collision")
	check(collision_root != null and collision_root.get_child_count() == baked.groups.size(), "the scene has a Collision node with one group node per json group (%s)" % ", ".join(PackedStringArray(baked.groups)))
	var scene_bodies := 0
	var scene_polys := 0
	var json_polys := 0
	var tree_matches := true
	var stray_shapes := 0
	for jb in baked.bodies:
		json_polys += jb.polygons.size()
		var body: Node = null
		if collision_root != null:
			body = collision_root.get_node_or_null("%s/%s" % [jb.group, jb.id])
		if not (body is StaticBody2D) or body.get_child_count() != jb.polygons.size():
			tree_matches = false
			continue
		scene_bodies += 1
		for i in jb.polygons.size():
			var node = body.get_child(i)
			if not (node is CollisionPolygon2D) or node.build_mode != CollisionPolygon2D.BUILD_SOLIDS or node.disabled:
				tree_matches = false
				continue
			scene_polys += 1
			var want := PackedVector2Array()
			for v in jb.polygons[i]:
				want.append(Vector2(v[0], v[1]))
			if node.polygon != want or not body.position.is_zero_approx():
				tree_matches = false
	for child in cave.get_children():
		if child is StaticBody2D and not str(child.name).begins_with("PropSolid_"):
			stray_shapes += 1
	check(tree_matches and scene_bodies == baked.bodies.size() and scene_polys == json_polys, "the scene's collision tree equals data/cave_interior_collision.json (%d bodies, %d polygons each)" % [baked.bodies.size(), json_polys])
	check(stray_shapes == 0, "no loose collision bodies outside the Collision tree (besides the runtime PropSolid_ footprints)")
	check(baked.bodies.size() >= 20 and baked.bodies.size() <= 80 and json_polys <= 400, "the collision is %d named bodies with %d polygons (readable: 20-80 bodies)" % [baked.bodies.size(), json_polys])
	check(baked_polys.has("Water_PoolAndFall") and baked_polys.has("Void_OuterRim") and baked_polys.has("Props_CentralCluster") and baked_polys.has("Props_PoolOutcrop"), "water, outer rim and the cluster / outcrop footprints are bodies of their own")
	var cw2 = cave.click_walker
	for spot in [Vector2(1034, 400), Vector2(1070, 420), Vector2(930, 470), Vector2(1000, 380), Vector2(1100, 400)]:
		check(not cw2.fits(spot), "the cluster's footprint at %s is solid for the feet" % spot)
	var free_now := _free_cells(cw2)
	var reach_now := _reach_set(cw2, free_now, cave.SPAWNS["from_entrance"])
	for label in ["behind the tallest spire", "north edge beside the tip", "north-east corridor", "east corridor", "west of the cluster", "south of the cluster, front"]:
		var spot: Vector2 = {"behind the tallest spire": Vector2(1034, 262), "north edge beside the tip": Vector2(1000, 276), "north-east corridor": Vector2(1100, 300), "east corridor": Vector2(1120, 340), "west of the cluster": Vector2(850, 340), "south of the cluster, front": Vector2(1040, 534)}[label]
		check(cw2.fits(spot) and reach_now.has(cw2._cell_of(spot)), "%s %s is walkable and reachable from the entrance" % [label, spot])
		check(not cw2.route(cave.SPAWNS["from_entrance"], [spot] as Array[Vector2]).is_empty(), "a click-walk route entrance spawn -> %s exists" % label)
	# Sorting: the player node sorts by its feet like the slices do.
	var p_node = cave.player
	check(p_node.get_parent() == cave._depth_root, "the player is in the sorted group")
	var by_id := {}
	for child in cave._depth_root.get_children():
		if str(child.name).begins_with("Prop_cluster_central_"):
			by_id[str(child.name).substr(5)] = child
	for pair in [["cluster_central_b", Vector2(1034, 250), true], ["cluster_central_b", Vector2(1034, 500), false], ["cluster_central_c", Vector2(1076, 330), true], ["cluster_central_c", Vector2(1076, 470), false], ["cluster_central_a", Vector2(950, 330), true], ["cluster_central_a", Vector2(950, 520), false], ["cluster_central_d", Vector2(1124, 380), true], ["cluster_central_d", Vector2(1124, 425), false]]:
		var behind: bool = pair[1].y < by_id[pair[0]].position.y
		check(behind == pair[2], "player feet %s are %s %s" % [pair[1], "behind" if pair[2] else "in front of", pair[0]])

	print("The pool stays solid")
	var water: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cave_interior_water.json"))
	var pool := PackedVector2Array()
	for p in water.pool.polygon:
		pool.append(Vector2(p[0], p[1]))
	for spot in [Vector2(1430, 700), Vector2(1400, 690), Vector2(1500, 700), Vector2(1470, 650), Vector2(1450, 730)]:
		check(not cw.fits(spot), "the water at %s is solid for the feet" % spot)
	var wet := 0
	for cell in reached:
		if Geometry2D.is_point_in_polygon(cw._centre(cell), pool):
			wet += 1
	check(wet == 0, "no cell inside the pool polygon is walkable from the entrance (%d)" % wet)

	print("Rock, ledges and walls are not walkable (floor mask: tests/cave_floor_mask.gd)")
	var fm: Dictionary = FloorMask.build()
	var fmask: PackedByteArray = fm.mask
	var fw: int = fm.w
	var fh: int = fm.h
	var fsat := PackedInt32Array()
	fsat.resize((fw + 1) * (fh + 1))
	for y in fh:
		var run := 0
		for x in fw:
			run += 1 - fmask[y * fw + x]
			fsat[(y + 1) * (fw + 1) + x + 1] = fsat[y * (fw + 1) + x + 1] + run
	# 8 px click-walk cells reachable from the entrance
	var worst8 := 0.0
	var bad8 := 0
	for cell in reached:
		var c: Vector2 = cw._centre(cell)
		var f8 := _rock_fraction(fsat, fw, fh, c)
		worst8 = maxf(worst8, f8)
		if f8 >= ROCK_FRACTION_MAX:
			bad8 += 1
	check(bad8 == 0, "no reachable 8 px cell has %d%% or more of its feet area on rock/wall/water/void (worst %.2f)" % [ROCK_FRACTION_MAX * 100, worst8])
	# And every feet position on a 4 px lattice reachable from the entrance (the keyboard can stand between the 8 px cells)
	var lat := {}
	var lat_start := Vector2i(int(entry.x / 4.0), int(entry.y / 4.0))
	var lat_stack: Array[Vector2i] = [lat_start]
	lat[lat_start] = true
	var worst4 := 0.0
	var bad4 := 0
	while not lat_stack.is_empty():
		var lc: Vector2i = lat_stack.pop_back()
		var lp := Vector2(lc.x * 4 + 2, lc.y * 4 + 2)
		var f4 := _rock_fraction(fsat, fw, fh, lp)
		worst4 = maxf(worst4, f4)
		if f4 >= ROCK_FRACTION_MAX:
			bad4 += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var ln: Vector2i = lc + d
			if lat.has(ln):
				continue
			var lq := Vector2(ln.x * 4 + 2, ln.y * 4 + 2)
			if cw.fits(lq):
				lat[ln] = true
				lat_stack.append(ln)
	check(bad4 == 0, "no reachable 4 px feet position (%d of them) has %d%% or more of its feet area on rock (worst %.2f)" % [lat.size(), ROCK_FRACTION_MAX * 100, worst4])
	check(lat.size() >= MIN_REACH_LATTICE_4PX, "the 4 px lattice reachable from the entrance has %d positions (at least %d: no dirt was walled off)" % [lat.size(), MIN_REACH_LATTICE_4PX])
	# The forest arrival (1070, 858) lies on the dirt about 45 px east of the forest way, which is the owner's mark at (999, 889).
	check(entry.is_equal_approx(Vector2(1070, 858)) and cave.SPAWN_DEFAULT.is_equal_approx(entry), "the entrance spawn and the default spawn are the forest arrival (1070, 858)")
	check(_rock_fraction(fsat, fw, fh, entry) < 0.05 and cw.fits(entry), "the arrival point is dirt, off rock (%.2f), and the feet fit" % _rock_fraction(fsat, fw, fh, entry))
	var clear_radius := 0
	for rr in range(2, 40, 2):
		var all_free := true
		for ang in 16:
			if not cw.fits(entry + Vector2.RIGHT.rotated(ang * TAU / 16.0) * rr):
				all_free = false
		if not all_free:
			break
		clear_radius = rr
	check(clear_radius >= 12, "the arrival point has dirt all round it for %d px (at least 12)" % clear_radius)
	var out_exit: Dictionary = {}
	for ex in cave.EXITS:
		if ex.scene == "res://scenes/CaveEntrance.tscn":
			out_exit = ex
	check(not out_exit.is_empty() and out_exit.spawn == "from_interior" and load("res://scripts/cave_entrance.gd").new().SPAWNS.has("from_interior"), "the way out names the entrance's from_interior spawn, which exists")
	check(load("res://scripts/cave_entrance.gd").new().EXITS[1].spawn == "from_entrance" and cave.SPAWNS.has("from_entrance"), "the cave mouth names this cave's from_entrance spawn, which exists")
	var nearest := 100000.0
	var exit_cells := 0
	for cell in reached:
		var cc: Vector2 = cw._centre(cell)
		if out_exit.rect.has_point(cc):
			exit_cells += 1
			nearest = minf(nearest, cc.distance_to(entry))
	check(not out_exit.rect.has_point(entry) and exit_cells >= 3 and nearest >= 30.0, "the way out (%d reachable cells) is not under the arrival point and its nearest cell is %d px away (at least 30)" % [exit_cells, nearest])
	check(not cw.route(entry, [Vector2(999, 889)] as Array[Vector2]).is_empty(), "a click-walk route from the arrival point to the way out exists")
	for ex in cave.EXITS:
		if ex != out_exit:
			check(not ex.rect.has_point(entry), "the arrival point is not inside the exit to %s" % ex.scene.get_file())
	# The ledge in the owner's screenshot: the grey outcrop west of the pool, the torch nook's wall and alcove, the stalactite curtain.
	var ledge := {
		"outcrop top (1150, 480)": Vector2(1150, 480), "outcrop face (1175, 520)": Vector2(1175, 520), "outcrop ledge (1195, 500)": Vector2(1195, 500),
		"outcrop shoulder (1215, 455)": Vector2(1215, 455), "alcove above the torch (1265, 470)": Vector2(1265, 470), "wall behind the torch (1280, 515)": Vector2(1280, 515),
		"wall left of the torch (1245, 500)": Vector2(1245, 500), "wall base left of the torch (1250, 540)": Vector2(1250, 540), "dark alcove (1300, 470)": Vector2(1300, 470),
		"dark alcove right (1330, 500)": Vector2(1330, 500), "alcove floor edge (1345, 530)": Vector2(1345, 530), "stalactite curtain (1370, 470)": Vector2(1370, 470),
		"wall above the nook (1290, 440)": Vector2(1290, 440),
	}
	for label in ledge:
		var lp2: Vector2 = ledge[label]
		check(not cw.fits(lp2) and not lat.has(Vector2i(int(lp2.x / 4.0), int(lp2.y / 4.0))), "the %s is not walkable" % label)
	# The dirt beside it stays walkable: the torch nook's floor, the path along the outcrop, the pool's west shore.
	for label in {"nook floor in front of the torch (1280, 575)": Vector2(1280, 575), "nook floor right (1330, 580)": Vector2(1330, 580), "path along the outcrop (1150, 670)": Vector2(1150, 670), "west shore (1215, 720)": Vector2(1215, 720)}:
		var dp: Vector2 = {"nook floor in front of the torch (1280, 575)": Vector2(1280, 575), "nook floor right (1330, 580)": Vector2(1330, 580), "path along the outcrop (1150, 670)": Vector2(1150, 670), "west shore (1215, 720)": Vector2(1215, 720)}[label]
		check(cw.fits(dp) and reached.has(cw._cell_of(dp)), "the %s is dirt and walkable" % label)

	print("Two doors: the forest way and the temple door (the owner's marks, picture (999, 889) and (518, 127))")
	var forest_ex: Dictionary = cave.EXITS[0]
	var temple_ex: Dictionary = cave.EXITS[1]
	check(cave.EXITS.size() == 2, "the cave has exactly two doors")
	check(forest_ex.scene == "res://scenes/CaveEntrance.tscn" and forest_ex.spawn == "from_interior" and not forest_ex.has("requires"), "door 0 is the forest way: CaveEntrance, spawn from_interior, never gated")
	check(temple_ex.scene == "res://scenes/TempleInterior.tscn" and temple_ex.spawn == "from_cave_stairs" and temple_ex.get("requires", "") == "temple_stairs_open", "door 1 is the temple door: TempleInterior, spawn from_cave_stairs, gated by temple_stairs_open")
	check(forest_ex.rect.size.is_equal_approx(Vector2(54, 54)) and forest_ex.rect.get_center().is_equal_approx(Vector2(999, 889)), "the forest trigger is the owner's 54x54 square centred on the mark (999, 889)")
	check(temple_ex.rect.size.is_equal_approx(Vector2(54, 54)) and absf(temple_ex.rect.get_center().x - 518.0) < 1.0 and temple_ex.rect.has_point(Vector2(518, 154)), "the temple trigger is a 54x54 square under the door mark (518, 127), x-centred on it, from the door's foot down onto the dirt")
	var door_cells := {"forest": 0, "temple": 0}
	for cell in reached:
		var cc: Vector2 = cw._centre(cell)
		if forest_ex.rect.has_point(cc):
			door_cells.forest += 1
		if temple_ex.rect.has_point(cc):
			door_cells.temple += 1
	check(door_cells.forest >= 20 and door_cells.temple >= 20, "both triggers overlap reachable dirt (8 px cells: forest %d, temple %d, at least 20 each)" % [door_cells.forest, door_cells.temple])
	var door_lat := {"forest": 0, "temple": 0}
	for key in lat:
		var lq := Vector2(key.x * 4 + 2, key.y * 4 + 2)
		if forest_ex.rect.has_point(lq):
			door_lat.forest += 1
		if temple_ex.rect.has_point(lq):
			door_lat.temple += 1
	check(door_lat.forest >= 60 and door_lat.temple >= 60, "and the 4 px lattice (keyboard) reaches %d / %d positions inside them, all off rock (checked above)" % [door_lat.forest, door_lat.temple])
	check(cw.fits(temple_ex.rect.get_center()) and cw.fits(forest_ex.rect.get_center()), "each trigger's centre line is standing room, so a click on the door walks into it")
	var spawn_forest: Vector2 = cave.SPAWNS["from_entrance"]
	var spawn_temple: Vector2 = cave.SPAWNS["from_temple_stairs"]
	check(cave.SPAWN_DEFAULT.is_equal_approx(spawn_forest), "the default spawn is the forest arrival")
	check(not cave.SPAWNS.has("from_temple") and cave.SPAWNS.size() == 2, "the spawn names are unchanged: from_entrance and from_temple_stairs only")
	for pair in [["forest arrival", spawn_forest], ["temple arrival", spawn_temple]]:
		var sp: Vector2 = pair[1]
		check(cw.fits(sp) and _rock_fraction(fsat, fw, fh, sp) < 0.05, "%s %s: feet fit, dirt, off rock (%.2f)" % [pair[0], sp, _rock_fraction(fsat, fw, fh, sp)])
		check(lat.has(Vector2i(int(sp.x / 4.0), int(sp.y / 4.0))) or reached.has(cw._cell_of(sp)), "%s is in the walkable ground reached from the forest arrival" % pair[0])
		for ex in cave.EXITS:
			var nearest_cell := 100000.0
			for cell in reached:
				var cc2: Vector2 = cw._centre(cell)
				if ex.rect.has_point(cc2):
					nearest_cell = minf(nearest_cell, cc2.distance_to(sp))
			check(not ex.rect.has_point(sp) and nearest_cell >= 30.0, "%s is outside the trigger to %s and %d px from its nearest standing cell (at least 30)" % [pair[0], ex.scene.get_file(), nearest_cell])
		var radius := 0
		for rr in range(2, 40, 2):
			var all_ok := true
			for ang in 16:
				if not cw.fits(sp + Vector2.RIGHT.rotated(ang * TAU / 16.0) * rr):
					all_ok = false
			if not all_ok:
				break
			radius = rr
		check(radius >= 12, "%s has dirt all round it for %d px (at least 12)" % [pair[0], radius])
	var door_goal_forest: Array[Vector2] = [forest_ex.rect.get_center()]
	var door_goal_temple: Array[Vector2] = [temple_ex.rect.get_center()]
	check(not cw.route(spawn_forest, door_goal_temple).is_empty(), "a click-walk route forest arrival -> temple door exists")
	check(not cw.route(spawn_temple, door_goal_forest).is_empty(), "a click-walk route temple arrival -> forest way exists")
	check(not cw.route(spawn_temple, [spawn_forest] as Array[Vector2]).is_empty() and not cw.route(spawn_forest, [spawn_temple] as Array[Vector2]).is_empty(), "the two arrival points are joined both ways")
	# The marks are mirrored by the scene's marker nodes, which the editor shows.
	for i in 2:
		var mk: Marker2D = cave.get_node("Exit_%d" % i)
		var ex2: Dictionary = cave.EXITS[i]
		check(mk.position.is_equal_approx(ex2.rect.get_center()) and mk.get_meta("area") == ex2.rect and mk.get_meta("scene") == ex2.scene and mk.get_meta("spawn") == ex2.spawn, "marker Exit_%d mirrors door %d" % [i, i])
	check(cave.get_node("Spawn_from_entrance").position.is_equal_approx(spawn_forest) and cave.get_node("Spawn_default").position.is_equal_approx(spawn_forest) and cave.get_node("Spawn_from_temple_stairs").position.is_equal_approx(spawn_temple), "the spawn markers mirror SPAWNS")
	# The temple's own link points at the spawn name this cave keeps.
	var temple_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/temple_interior.json"))
	var link_ok := false
	for opening in temple_data.get("exits", []):
		if opening.get("to_room", "") == "cave_interior":
			link_ok = cave.SPAWNS.has(opening.to_spawn) and opening.to_spawn == "from_temple_stairs" and opening.get("requires", "") == "temple_stairs_open"
	check(link_ok, "the temple's stairs arrive at this cave's from_temple_stairs and keep their temple_stairs_open gate")


	print("Pool outcrop wall (cut, sliced, sorted; the dirt behind it is walkable)")
	var wall := Image.load_from_file(ProjectSettings.globalize_path("res://assets/environments/cave/outcrop_wall.png"))
	const WX := 1088
	const WY := 346
	check(wall != null and wall.get_size() == Vector2i(480, 282) and _corners_clear(wall), "outcrop_wall.png is 480x282 at native resolution with transparent corners")
	var wall_mismatch := 0
	var wall_opaque := 0
	var wall_teal := 0
	var wall_in_water := 0
	var water_polys: Array = []
	for key in ["pool", "fall"]:
		var wp := PackedVector2Array()
		for p in water[key].polygon:
			wp.append(Vector2(p[0], p[1]))
		water_polys.append(wp)
	for y in wall.get_height():
		for x in wall.get_width():
			var wc := wall.get_pixel(x, y)
			if wc.a <= 0.0:
				continue
			wall_opaque += 1
			var pc := picture.get_pixel(x + WX, y + WY)
			if absf(wc.r - pc.r) + absf(wc.g - pc.g) + absf(wc.b - pc.b) > 0.004:
				wall_mismatch += 1
			var hue := pc.h * 360.0
			if hue >= 165.0 and hue <= 215.0 and pc.s > 0.3 and pc.v > 0.3:
				wall_teal += 1
			for wp in water_polys:
				if Geometry2D.is_point_in_polygon(Vector2(x + WX + 0.5, y + WY + 0.5), wp):
					wall_in_water += 1
	check(wall_opaque > 60000 and wall_mismatch == 0, "the wall cut's pixels equal the picture's (%d visible px, %d differ): no grading, it overlays the picture exactly" % [wall_opaque, wall_mismatch])
	check(wall_teal == 0 and wall_in_water == 0, "the wall cut holds no water-coloured pixel (%d) and none inside the pool or fall polygon (%d): the shader still animates them" % [wall_teal, wall_in_water])
	var wall_slices: Array = []
	for prop in props:
		if str(prop.id).begins_with("outcrop_wall_"):
			wall_slices.append(prop)
	check(wall_slices.size() == 12, "the wall is drawn as 12 slices (%d)" % wall_slices.size())
	var wall_covered := 0
	var solid_px := {}
	var all_polys: Array = []
	for body_id in baked_polys:
		all_polys.append_array(baked_polys[body_id])
	for yy in range(WY, WY + 300):
		for xx in range(WX, WX + 480):
			if _covered(all_polys, xx, yy):
				solid_px[Vector2i(xx, yy)] = true
	for sl in wall_slices:
		var rg: Array = sl.region
		check(sl.image == "res://assets/environments/cave/outcrop_wall.png" and sl.get("collision", []).is_empty() and rg[2] >= 40 and rg[2] <= 80 and rg[1] == 0 and rg[3] == 282, "%s: a 40-80 px slice of the cut, its footprint comes from the baked collision" % sl.id)
		check(rg[0] == wall_covered, "%s: slice starts where the last ended (x %d)" % [sl.id, rg[0]])
		wall_covered += int(rg[2])
		var origin := Vector2(sl.pos[0] - sl.foot[0], sl.pos[1] - sl.foot[1])
		check(origin.is_equal_approx(Vector2(WX + rg[0], WY)), "%s: drawn exactly over the picture (origin %s)" % [sl.id, origin])
		# base line = 2 px above the lowest footprint edge under the slice, taken at the column where that edge is highest
		# (so a player south of the wall is always in front of it): per column, the bottom of the solid run under the lowest opaque
		# pixel, at most 8 px below that pixel.
		var base := 100000
		for xx in range(rg[0], rg[0] + rg[2]):
			var yb := -1
			for yy in range(281, -1, -1):
				if wall.get_pixel(xx, yy).a > 0.5:
					yb = yy
					break
			if yb < 0:
				continue
			var e := WY + yb
			if solid_px.has(Vector2i(WX + xx, WY + yb - 2)):
				e = WY + yb - 2
				while solid_px.has(Vector2i(WX + xx, e + 1)):
					e += 1
				e = mini(e + 1, WY + yb + 8)
			base = mini(base, e)
		check(base < 100000 and int(sl.pos[1]) == base - 2, "%s: base line y=%d is 2 px above the lowest footprint edge under it (%d)" % [sl.id, sl.pos[1], base])
	check(wall_covered == 480, "the slices cover the whole cut (%d of 480 px)" % wall_covered)
	var wall_nodes := {}
	for child in cave._depth_root.get_children():
		if str(child.name).begins_with("Prop_outcrop_wall_"):
			wall_nodes[str(child.name).substr(5)] = child
	check(wall_nodes.size() == 12, "%d wall slices are built in the sorted group" % wall_nodes.size())
	# Player sorting: the player node sorts by its feet (y) in the same group, so it is behind a slice with its feet north of the base line
	# and in front with its feet south of it. Checked with the real node positions, both sides, for every slice.
	var sort_bad := 0
	for sl in wall_slices:
		var node: Sprite2D = wall_nodes[sl.id]
		for off in [-40.0, -3.0, 3.0, 14.0]:
			var feet_y: float = float(sl.pos[1]) + off
			var behind := feet_y < node.position.y
			if behind != (off < 0.0):
				sort_bad += 1
	check(sort_bad == 0, "the player is behind every slice with its feet 3-40 px north of the base line and in front of it 3-14 px south of it")
	# Nobody standing on the reachable ground north of a slice's base is covered by dirt: the cut has no opaque pixel under the feet
	# box (18 x 12) of any reachable position that sorts behind a slice.
	var cover_bad := 0
	var cover_checked := 0
	var cover_worst := 0
	for key in lat:
		var fx: int = key.x * 4 + 2
		var fy: int = key.y * 4 + 2
		if fx < WX or fx >= WX + 480:
			continue
		var sl_index := clampi(int((fx - WX) / 40), 0, 11)
		var sl2: Dictionary = wall_slices[sl_index]
		if float(fy) >= float(sl2.pos[1]):
			continue
		cover_checked += 1
		var hit_px := 0
		for yy in range(fy - 12, fy):
			for xx in range(fx - 9, fx + 9):
				var ix := xx - WX
				var iy := yy - WY
				if ix >= 0 and iy >= 0 and ix < 480 and iy < 282 and wall.get_pixel(ix, iy).a > 0.34:
					hit_px += 1
		cover_worst = maxi(cover_worst, hit_px)
		if hit_px > 24:
			cover_bad += 1
			print("    covered feet position ", Vector2(fx, fy), " by ", sl2.id, ": ", hit_px, " px")
	check(cover_checked > 1500 and cover_bad == 0, "no reachable feet position that sorts behind a slice stands on its pixels: at most 24 of the 216 feet-box pixels touch the cut at the cliff edge (%d positions checked, %d over, worst %d px)" % [cover_checked, cover_bad, cover_worst])
	# The dirt behind the wall.
	for pair in [["west end of the north corridor", Vector2(1120, 320)], ["north of the stalactite curtain", Vector2(1340, 352)], ["north of the torch nook", Vector2(1285, 382)], ["north of the left tower", Vector2(1190, 386)], ["corridor east end", Vector2(1410, 300)], ["north-east dirt", Vector2(1470, 220)]]:
		var bp: Vector2 = pair[1]
		check(cw.fits(bp) and lat.has(Vector2i(int(bp.x / 4.0), int(bp.y / 4.0))), "behind the wall: %s %s is walkable and reachable from the entrance" % [pair[0], bp])
		check(not cw.route(entry, [bp] as Array[Vector2]).is_empty(), "a click-walk route entrance spawn -> %s exists" % pair[0])
	var neck_min := 1000
	for nx in range(1150, 1390, 10):
		var best_run := 0
		var run := 0
		for ny in range(300, 400, 4):
			if lat.has(Vector2i(nx / 4, ny / 4)):
				run += 4
				best_run = maxi(best_run, run)
			else:
				run = 0
		neck_min = mini(neck_min, best_run)
	check(neck_min >= 20, "the dirt path along the wall's cliff top is never narrower than %d px of feet travel (+12 px feet depth; at least 20 + 12)" % neck_min)
	for blocked in [Vector2(1320, 372), Vector2(1250, 410), Vector2(1380, 380), Vector2(1200, 420)]:
		check(not cw.fits(blocked) and not lat.has(Vector2i(int(blocked.x / 4.0), int(blocked.y / 4.0))), "the cliff top rock at %s is not walkable" % blocked)

	print("Opened dirt paths: the north-west loop (temple side), its south and east necks, the south-west corner")
	# 4 px lattice flood from the temple arrival: it must reach exactly the ground the forest arrival reaches (the cave is one connected floor).
	var lat_t := {}
	var t_start := Vector2i(int(spawn_temple.x / 4.0), int(spawn_temple.y / 4.0))
	lat_t[t_start] = true
	var t_stack: Array[Vector2i] = [t_start]
	while not t_stack.is_empty():
		var tc: Vector2i = t_stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var tn: Vector2i = tc + d
			if not lat_t.has(tn) and cw.fits(Vector2(tn.x * 4 + 2, tn.y * 4 + 2)):
				lat_t[tn] = true
				t_stack.append(tn)
	check(lat_t.size() == lat.size(), "the 4 px lattice reached from the temple arrival (%d) equals the one from the forest arrival (%d): one connected floor" % [lat_t.size(), lat.size()])
	var opened := {
		"loop, by the north-west torch (300, 205)": Vector2(300, 205),
		"loop, north-west bend (290, 250)": Vector2(290, 250),
		"loop, west side (236, 330)": Vector2(236, 330),
		"loop, south-west bend (230, 410)": Vector2(230, 410),
		"loop, south end (272, 424)": Vector2(272, 424),
		"loop, north-east arm towards the temple door (400, 215)": Vector2(400, 215),
		"loop, bend west of the crate nook (290, 300)": Vector2(290, 300),
		"south neck, crossroads side (300, 434)": Vector2(300, 434),
		"south-west corner by the rails (230, 760)": Vector2(230, 760),
		"south-west corner, west end (190, 735)": Vector2(190, 735),
		"stray block removed in the path (346, 658)": Vector2(346, 658),
	}
	for label in opened:
		var op_spot: Vector2 = opened[label]
		check(cw.fits(op_spot) and lat.has(Vector2i(int(op_spot.x / 4.0), int(op_spot.y / 4.0))) and lat_t.has(Vector2i(int(op_spot.x / 4.0), int(op_spot.y / 4.0))), "opened path: %s is walkable and reachable from both arrivals" % label)
		check(not cw.route(entry, [op_spot] as Array[Vector2]).is_empty() and not cw.route(spawn_temple, [op_spot] as Array[Vector2]).is_empty(), "a click-walk route from both arrivals to %s exists" % label)
	# The loop is a loop: it can be walked from the south end up to the temple side and back round, so a route between its two ends exists both ways.
	check(not cw.route(Vector2(272, 424), [Vector2(400, 215)] as Array[Vector2]).is_empty() and not cw.route(Vector2(400, 215), [Vector2(272, 424)] as Array[Vector2]).is_empty(), "the loop's south end and its north-east arm are joined both ways")
	# Objects and walls the floor mask must not hand to the player: the torch pedestals, the crates, the lit rock wall above the north-west torch.
	for label in {"north-west torch pedestal (272, 182)": Vector2(272, 182), "north-west torch pedestal base (270, 198)": Vector2(270, 198), "lit rock above the north-west torch (300, 140)": Vector2(300, 140), "lit rock column left of the torch (225, 150)": Vector2(225, 150), "south-west torch pedestal (150, 745)": Vector2(150, 745), "crate stack (425, 345)": Vector2(425, 345), "crate stack, upper (420, 325)": Vector2(420, 325)}:
		var closed_spot: Vector2 = {"north-west torch pedestal (272, 182)": Vector2(272, 182), "north-west torch pedestal base (270, 198)": Vector2(270, 198), "lit rock above the north-west torch (300, 140)": Vector2(300, 140), "lit rock column left of the torch (225, 150)": Vector2(225, 150), "south-west torch pedestal (150, 745)": Vector2(150, 745), "crate stack (425, 345)": Vector2(425, 345), "crate stack, upper (420, 325)": Vector2(420, 325)}[label]
		check(not cw.fits(closed_spot) and not lat.has(Vector2i(int(closed_spot.x / 4.0), int(closed_spot.y / 4.0))), "the %s is not walkable" % label)
	# Dirt that stays closed: isolated patches on rock ledges that no path reaches (no dirt connects them to the network).
	for label in {"dirt patch on the crate-nook plateau (380, 288)": Vector2(380, 288), "dirt patch in the west rock (240, 640)": Vector2(240, 640)}:
		var patch: Vector2 = {"dirt patch on the crate-nook plateau (380, 288)": Vector2(380, 288), "dirt patch in the west rock (240, 640)": Vector2(240, 640)}[label]
		check(not lat.has(Vector2i(int(patch.x / 4.0), int(patch.y / 4.0))), "the %s stays closed (not reachable)" % label)
	# How narrow the opened necks are (reported, with a floor so they are not closed again): lattice rows reachable in one column.
	var south_neck := 0
	for nx in range(292, 312, 4):
		var rows_here := 0
		for ny in range(412, 448, 4):
			if lat.has(Vector2i(nx / 4, ny / 4)):
				rows_here += 1
		south_neck = maxi(south_neck, rows_here)
	check(south_neck >= 2, "the south neck keeps at least 2 lattice rows of travel (%d; the natural dirt there is a 12-20 px band, narrower than the 36 px aimed for)" % south_neck)
	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
		quit(0)
	else:
		print("%d CHECK(S) FAILED" % failures.size())
		quit(1)
