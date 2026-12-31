extends SceneTree
## Checks the road graph's A* on a small square of roads, and on the town's own graph: the shortest route, snapping a click
## off the roads to the nearest road point, routes that start and end mid-road, locked edges and nodes, and that every place
## can be reached from Home once the roads are open.
## Run: Godot --headless --path . -s res://tests/road_graph_test.gd

var failures: Array[String] = []
var save
## The road graph class, loaded when the test runs: a test script compiles before the autoloads exist, and the graph reads them.
var GraphClass


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func near(a: float, b: float, tolerance: float = 0.6) -> bool:
	return absf(a - b) <= tolerance


## A square of roads A(0,0) B(200,0) C(200,200) D(0,200), and a diagonal A-C that is shut until the flag toy_open.
func _toy():
	return GraphClass.from_data({
		"nodes": [
			{"id": "A", "pos": [0, 0]}, {"id": "B", "pos": [200, 0]},
			{"id": "C", "pos": [200, 200]}, {"id": "D", "pos": [0, 200]},
		],
		"edges": [
			{"id": "ab", "a": "A", "b": "B", "via": []}, {"id": "bc", "a": "B", "b": "C", "via": []},
			{"id": "cd", "a": "C", "b": "D", "via": []}, {"id": "da", "a": "D", "b": "A", "via": []},
			{"id": "ac", "a": "A", "b": "C", "via": [], "unlock_when": ["flag:toy_open"]},
		],
	})


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	GraphClass = load("res://scripts/road_graph.gd")
	save.state = save.new_game_state()

	print("Shortest route on a small square")
	var toy = _toy()
	var r: Dictionary = toy.route(Vector2(0, 0), Vector2(200, 200))
	check(r.ok and near(r.length, 400.0), "with the diagonal shut, A to C goes round the square (%.0f)" % r.length)
	save.state.world_state["toy_open"] = true
	r = toy.route(Vector2(0, 0), Vector2(200, 200))
	check(r.ok and near(r.length, 282.84, 1.0), "with the diagonal open, A to C takes it (%.0f)" % r.length)
	save.state.world_state.erase("toy_open")

	print("Starting and ending on the middle of a road")
	r = toy.route(Vector2(50, 0), Vector2(150, 0))
	check(r.ok and near(r.length, 100.0), "two points on one road: straight along it")
	r = toy.route(Vector2(100, 0), Vector2(200, 100))
	check(r.ok and near(r.length, 200.0), "from mid-road to mid-road across a corner: 100 + 100")
	r = toy.route(Vector2(30, 0), Vector2(0, 170))
	check(r.ok and near(r.length, 200.0), "a point near the corner is reached the short way round (via A) (%.0f)" % r.length)
	var turns := true
	for i in range(1, r.points.size()):
		if r.points[i].x != 0.0 and r.points[i].y != 0.0:
			turns = false
	check(turns, "and every point of the route is on a road")

	print("A click off the roads")
	r = toy.route(Vector2(0, 0), Vector2(260, 100))
	check(r.ok and r.target.is_equal_approx(Vector2(200, 100)) and near(r.length, 300.0), "snaps to the nearest road point and walks to it")
	r = toy.route(Vector2(0, 0), Vector2(120, 60))
	check(r.ok and r.target.is_equal_approx(Vector2(120, 0)), "a click on the terrain beside a locked road walks to the nearest open road, not through the terrain (%s)" % str(r.target))
	r = toy.route(Vector2(0, 0), Vector2(100, 100))
	check(not r.ok and r.reason == "locked", "a click right on the locked diagonal is refused")

	print("Locked roads and nodes")
	var locked = GraphClass.from_data({
		"nodes": [{"id": "A", "pos": [0, 0]}, {"id": "B", "pos": [100, 0]}, {"id": "C", "pos": [200, 0]}],
		"edges": [{"id": "ab", "a": "A", "b": "B", "via": []}, {"id": "bc", "a": "B", "b": "C", "via": []}],
	}, [{"id": "gate", "near": [150, 0], "unlock_when": ["flag:gate_open"]}])
	r = locked.route(Vector2(0, 0), Vector2(150, 0))
	check(not r.ok and r.reason == "locked", "walking onto a locked road is refused as locked")
	r = locked.route(Vector2(0, 0), Vector2(100, 0))
	check(r.ok, "the road before the lock is still open")
	save.state.world_state["gate_open"] = true
	r = locked.route(Vector2(0, 0), Vector2(200, 0))
	check(r.ok and near(r.length, 200.0), "once the flag is set the whole road opens")
	save.state.world_state.erase("gate_open")
	var node_lock = GraphClass.from_data({
		"nodes": [{"id": "A", "pos": [0, 0]}, {"id": "B", "pos": [100, 0]}, {"id": "C", "pos": [200, 0]}],
		"edges": [{"id": "ab", "a": "A", "b": "B", "via": []}, {"id": "bc", "a": "B", "b": "C", "via": []}],
	}, [{"id": "closed", "kind": "node", "near": [200, 0], "unlock_when": ["flag:never"]}])
	r = node_lock.route(Vector2(0, 0), Vector2(190, 0))
	check(not r.ok and r.reason == "locked", "a locked node shuts the roads that end at it")
	var broken = GraphClass.from_data({
		"nodes": [{"id": "A", "pos": [0, 0]}, {"id": "B", "pos": [100, 0]}, {"id": "C", "pos": [200, 0]}, {"id": "D", "pos": [300, 0]}],
		"edges": [{"id": "ab", "a": "A", "b": "B", "via": []}, {"id": "cd", "a": "C", "b": "D", "via": []}],
	})
	r = broken.route(Vector2(0, 0), Vector2(300, 0))
	check(not r.ok and r.reason == "no_route", "two roads that do not join have no route between them")
	var stray = GraphClass.from_data({"nodes": [{"id": "A", "pos": [0, 0]}, {"id": "B", "pos": [100, 0]}],
		"edges": [{"id": "ab", "a": "A", "b": "B", "via": []}]}, [{"id": "lost", "near": [900, 900], "unlock_when": ["flag:x"]}])
	check(stray.warnings.size() == 1, "a lock with no road near its point is reported")

	print("Cases found in review")
	var detour = GraphClass.from_data({
		"nodes": [{"id": "A", "pos": [0, 0]}, {"id": "B", "pos": [100, 0]}],
		"edges": [{"id": "long", "a": "A", "b": "B", "via": [[0, 500], [100, 500]]}, {"id": "short", "a": "A", "b": "B", "via": []}],
	})
	r = detour.route(Vector2(0, 10), Vector2(100, 10))
	check(r.ok and near(r.length, 120.0, 2.0), "two points on one winding road take the short parallel road when it is quicker (%.0f)" % r.length)
	var spur = GraphClass.from_data({
		"nodes": [{"id": "J", "pos": [0, 0]}, {"id": "M", "pos": [100, 0]}, {"id": "P", "pos": [200, 0]}, {"id": "K", "pos": [0, 100]}],
		"edges": [{"id": "jm", "a": "J", "b": "M", "via": []}, {"id": "mp", "a": "M", "b": "P", "via": []}, {"id": "jk", "a": "J", "b": "K", "via": []}],
	}, [{"id": "shut", "near": [50, 0], "unlock_when": ["flag:never"]}])
	r = spur.route(Vector2(0, 0), Vector2(200, 0))
	check(not r.ok and r.reason == "locked", "standing at a junction, he does not walk out through a locked road beside it")
	r = spur.route(Vector2(0, 100), Vector2(0, 0))
	check(r.ok and r.target.distance_to(Vector2(0, 0)) < 1.0, "a click on a junction with a locked road is not refused when an open road reaches it")
	var pocket = GraphClass.from_data({
		"nodes": [{"id": "A", "pos": [0, 0]}, {"id": "B", "pos": [100, 0]}, {"id": "C", "pos": [200, 0]}, {"id": "D", "pos": [300, 0]}, {"id": "E", "pos": [0, 100]}],
		"edges": [{"id": "ab", "a": "A", "b": "B", "via": []}, {"id": "bc", "a": "B", "b": "C", "via": []}, {"id": "cd", "a": "C", "b": "D", "via": []}, {"id": "ae", "a": "A", "b": "E", "via": []}],
	}, [{"id": "bridge", "near": [150, 0], "unlock_when": ["flag:never"]}])
	r = pocket.route(Vector2(0, 0), Vector2(250, 60))
	check(r.ok and r.target.distance_to(Vector2(100, 0)) < 1.0, "a click on terrain by a cut-off pocket of road walks to the nearest road he can reach (%s)" % str(r.target))
	r = pocket.route(Vector2(0, 0), Vector2(250, 0))
	check(not r.ok and r.reason == "locked", "but a click on the cut-off road itself says it is locked")
	var closed_under = GraphClass.from_data({
		"nodes": [{"id": "A", "pos": [0, 0]}, {"id": "B", "pos": [100, 0]}, {"id": "C", "pos": [200, 0]}],
		"edges": [{"id": "ab", "a": "A", "b": "B", "via": []}, {"id": "bc", "a": "B", "b": "C", "via": []}],
	}, [{"id": "shut", "near": [50, 0], "unlock_when": ["flag:never"]}])
	r = closed_under.route(Vector2(30, 0), Vector2(80, 0))
	check(not r.ok, "standing on a road that has locked, he cannot walk along it")
	r = closed_under.route(Vector2(30, 0), Vector2(150, 0))
	check(not r.ok, "and cannot cross the locked road to reach the far side of it")
	print("The town's roads")
	var secret = GraphClass.load_default()
	check(secret.locate(Vector2(330, 170)).distance > 60.0, "the trail to the cabin is not a road before the cabin is found")
	save.state.world_state["visited_scenes"] = ["woodland_W06"]
	var town = GraphClass.load_default()
	check(town.warnings.is_empty(), "every lock in data/road_locks.json finds its road (%s)" % ", ".join(town.warnings))
	check(town.edges.size() >= 20 and town.node_ids.size() >= 20, "the town graph has roads and nodes (%d, %d)" % [town.edges.size(), town.node_ids.size()])
	var straight := true
	for edge in town.edges:
		for k in edge.pts.size() - 1:
			var step: Vector2 = (edge.pts[k + 1] - edge.pts[k]).abs()
			# The bridge is an arch, and the cabin's trail winds under the trees.
			var on_bridge := Rect2(1240, 500, 120, 60).has_point(edge.pts[k])
			var on_trail: bool = edge.pts[k].y < 190.0 and edge.pts[k].x < 420.0
			if minf(step.x, step.y) > 6.0 and not on_bridge and not on_trail:
				straight = false
	check(straight, "every road runs straight along the grid")
	var locked_count := 0
	for i in town.edges.size():
		if not town.edge_open(i):
			locked_count += 1
	check(locked_count == 0, "no road is locked on the new map")
	var home: Vector2 = town.node_pos[town.node_for_place("home")]
	var places := ["town_square", "library", "college", "forest", "forest_cabin", "lake", "viewpoint", "beach", "lighthouse", "residential", "farm", "greenhouse", "riverbank"]
	for place in places:
		var node: String = town.node_for_place(place)
		var route: Dictionary = town.route(home, town.node_pos[node]) if node != "" else {"ok": false}
		check(node != "" and route.ok and route.points[-1].distance_to(town.node_pos[node]) < 1.0, "Home to %s has a walk (%.0f px)" % [place, route.get("length", 0.0)])
		if route.ok:
			# The cottages lie just behind Home, but the only way there is round by the main road.
			var crow: float = home.distance_to(town.node_pos[node])
			check(route.length >= crow - 1.0 and (place == "residential" or route.length < crow * 3.0 + 80.0), "and it is a sensible walk along the roads, not a long detour (%.0f vs %.0f straight)" % [route.length, crow])
	var bridge: Dictionary = town.route(town.node_pos[town.node_for_place("town_square")], town.node_pos[town.node_for_place("riverbank")])
	check(bridge.ok and bridge.length > 400.0, "the Town Square to the Riverbank crosses the bridge (%.0f px)" % bridge.length)
	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
