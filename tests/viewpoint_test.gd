extends SceneTree
## Checks: a click on the Viewpoint opens it; it arrives from the map and its gate goes back; the terrace, telescope, bench and
## signal mast can be reached, and the cliff and the forest cannot; and the tall things are depth-sorted with Oliver.
## Run: Godot --headless --path . -s res://tests/viewpoint_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://test_viewpoint.json"
	save.state = save.new_game_state()
	save.state.completed_missions = ["M01", "M02", "M03"]
	var map = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	for i in 3:
		await process_frame
	check(map.enter_place(map.zone_by_id("viewpoint")) == "went" and save.state.current_location == "viewpoint", "entering the Viewpoint opens it")
	root.remove_child(map)
	map.free()
	current_scene = null

	save.state.pending_spawn = "from_map"
	var place = load("res://scenes/Viewpoint.tscn").instantiate()
	root.add_child(place)
	for i in 3:
		await process_frame
	place.set_physics_process(false)
	await physics_frame
	place._physics_process(0.0)
	check(place.player.position.is_equal_approx(place.SPAWN_FROM_MAP) and not place.transitioning, "arriving from the map appears just inside the gate, and stays")
	for goal in [["the compass", Vector2(907, 420)], ["the telescope", Vector2(1055, 450)], ["the bench", Vector2(860, 345)], ["the grass behind the bench", Vector2(740, 235)], ["the signal mast and its box", Vector2(500, 410)], ["behind the mast", Vector2(460, 270)], ["the south lawn", Vector2(800, 740)]]:
		var goals: Array[Vector2] = [goal[1]]
		check(place.click_walker.fits(goal[1]) and not place.click_walker.route(place.player.position, goals).is_empty(), "there is a way from the gate to %s" % goal[0])
	for spot in [["the terrace wall", Vector2(1130, 420)], ["the cliff", Vector2(1190, 300)], ["the sea", Vector2(1450, 400)], ["the beach below", Vector2(1350, 830)], ["the forest", Vector2(80, 300)], ["the box", Vector2(505, 345)]]:
		check(not place.click_walker.fits(spot[1]), "%s is closed" % spot[0])
	check(place._depth_root.get_children().any(func(n): return n.get_meta("thing", "") == "Bench"), "Bench is depth-sorted with Oliver") # in pieces, along its slanting back edge
	for part in [["Mast", 345.0], ["Lamp", 548.0], ["Telescope", 427.0], ["Wall", 628.0]]:
		var node: Node2D = place.find_child(part[0], true, false)
		check(node != null and node.get_parent() == place.player.get_parent() and is_equal_approx(node.position.y, part[1]), "%s is depth-sorted with Oliver" % part[0])
	for i in 60:
		place.move_player(Vector2(-1, 0), 0.0)
		await process_frame
	place._physics_process(0.0)
	check(place.transitioning, "walking west out of the gate goes back to the map")
	await create_timer(0.5).timeout
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
