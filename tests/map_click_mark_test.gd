extends SceneTree
## Checks the mark of a click on the town map (scripts/map_click_mark.gd): a ring on the road where Oliver will stop, there until he arrives and moved by
## the next click; a cross for a moment where he cannot walk.
## Run: Godot --headless --path . -s res://tests/map_click_mark_test.gd

var failures := 0


func check(passed: bool, what: String) -> void:
	print(("  ok    " if passed else "  FAIL  ") + what)
	if not passed:
		failures += 1


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done"}, true)
	var map = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	for i in 5:
		await physics_frame
	var mark = map.click_mark
	check(mark.goal == Vector2.INF and mark.refused == Vector2.INF, "no mark before a click")
	# Points on open roads some way off that he can walk to, and are no place's gate.
	var goals: Array[Vector2] = []
	for y in range(100, 900, 20):
		for x in range(100, 1600, 20):
			var found: Dictionary = map.road_graph.locate(Vector2(x, y))
			if found.is_empty() or found.distance > 11.0 or map.zones.any(func(z): return map._zone_centre(z).distance_to(found.point) < z.radius + 10.0):
				continue
			var way: Dictionary = map.road_graph.route(map.player.position, found.point)
			if way.ok and way.length > 60.0 and way.length < 260.0:
				goals.append(found.point)
	check(goals.size() > 1, "there are roads to click (%d)" % goals.size())
	if goals.size() < 2:
		quit(1)
		return
	map.click_at(goals[0]) # what a click calls with the mouse's place on the map (a headless run has no mouse)
	await process_frame
	check(map.is_walking() and mark.goal.distance_to(map.target_point) < 0.1 and mark.goal.distance_to(goals[0]) < 8.0, "a click on a road leaves a ring where he will stop")
	map.click_at(goals[-1])
	check(mark.goal.distance_to(goals[-1]) < 8.0, "the next click moves it")
	check(map.click_at(Vector2(5, 5)) == "ignored" and mark.refused == Vector2(5, 5) and mark.goal.distance_to(goals[-1]) < 8.0, "a click off the roads shows a cross; he walks on, and the ring stays")
	mark._process(1.0)
	check(mark.refused == Vector2.INF and mark.goal != Vector2.INF, "the cross is there for a moment only")
	var kept := true
	for i in 1200:
		if not map.is_walking():
			break
		kept = kept and mark.goal != Vector2.INF
		await physics_frame
	check(kept and not map.is_walking() and mark.goal == Vector2.INF, "it stays while he walks and goes when he is there")
	map.free()
	print("map_click_mark_test: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
	quit(0 if failures == 0 else 1)
