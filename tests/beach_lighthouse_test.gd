extends SceneTree
## Checks: a click on the Beach and on the Lighthouse opens each; each arrives from the map and its gate goes back; every place
## in them can be reached and the sea cannot; and the beach and the lighthouse cove lead into each other.
## Run: Godot --headless --path . -s res://tests/beach_lighthouse_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.current_location = "home"

	print("Beach")
	save.state.completed_missions = ["M01", "M02", "M03"]
	var map = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	for i in 3:
		await process_frame
	var beach: Dictionary = map.zones.filter(func(z): return z.id == "beach")[0]
	check(map.enter_place(beach) == "went", "entering the Beach opens the beach")
	check(map.transitioning and save.state.current_location == "beach", "and the saved place is the beach")
	map.get_parent().remove_child(map)
	map.free()

	print("Lighthouse")
	save.state.current_location = "home"
	var lit = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(lit)
	current_scene = lit
	for i in 3:
		await process_frame
	var light: Dictionary = lit.zones.filter(func(z): return z.id == "lighthouse")[0]
	check(lit.enter_place(light) == "went", "entering the Lighthouse opens the lighthouse front")
	check(lit.transitioning and save.state.current_location == "lighthouse", "and the saved place is the lighthouse")
	lit.get_parent().remove_child(lit)
	lit.free()
	current_scene = null
	print("The lighthouse front")
	save.state.pending_spawn = "from_map"
	var front = load("res://scenes/LighthouseFront.tscn").instantiate()
	root.add_child(front)
	for i in 3:
		await process_frame
	front.set_physics_process(false)
	await physics_frame
	for goal in [["the tower's door", Vector2(1080, 535)], ["the cove", Vector2(200, 400)], ["the lawn", Vector2(760, 500)], ["behind the tower", Vector2(1100, 335)], ["the way to the beach", Vector2(12, 395)]]:
		var goals: Array[Vector2] = [goal[1]]
		check(front.click_walker.fits(goal[1]) and not front.click_walker.route(front.player.position, goals).is_empty(), "there is a way from the gate to %s" % goal[0])
	for spot in [["the cliff", Vector2(1330, 500)], ["the sea", Vector2(700, 40)], ["the tower", Vector2(1100, 450)]]:
		check(not front.click_walker.fits(spot[1]), "%s is closed" % spot[0])
	check(front.player.position.is_equal_approx(front.SPAWN_FROM_MAP), "arriving from the map appears just inside the gate")
	check(not front.transitioning, "arriving does not send the player straight back to the map")
	for i in 60:
		front.move_player(Vector2(0, 1), 0.0)
		await process_frame
	front._physics_process(0.0)
	check(front.transitioning, "walking south out of the gate goes back to the map")
	front.get_parent().remove_child(front)
	front.free()
	await create_timer(0.5).timeout
	for child in root.get_children():
		if child.name == "WorldMap":
			root.remove_child(child)
			child.free()
	current_scene = null

	print("The beach, and the way between the two")
	await _beach(save)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _open(path: String, spawn: String) -> Node:
	root.get_node("/root/SaveSystem").state.pending_spawn = spawn
	var scene = load(path).instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	await physics_frame
	return scene


## Closes the scene and whatever its exit opened; returns the opened scene's name.
func _close(scene: Node) -> String:
	await create_timer(0.5).timeout
	var opened := ""
	for child in root.get_children():
		if child.name in ["WorldMap", "Beach", "LighthouseFront"]:
			if child != scene:
				opened = child.name
			root.remove_child(child)
			child.free()
	current_scene = null
	return opened


func _beach(save: Node) -> void:
	var beach = await _open("res://scenes/Beach.tscn", "from_map")
	check(beach.player.position.is_equal_approx(beach.SPAWN_FROM_MAP) and not beach.transitioning, "arriving from the map appears just inside the gate")
	for goal in [["the campfire", Vector2(700, 610)], ["the pavilion", Vector2(455, 470)], ["behind the pavilion", Vector2(455, 255)], ["the bench", Vector2(885, 450)], ["the boat", Vector2(860, 300)], ["the water's edge", Vector2(1120, 450)], ["the way to the lighthouse", Vector2(1590, 790)]]:
		var goals: Array[Vector2] = [goal[1]]
		check(beach.click_walker.fits(goal[1]) and not beach.click_walker.route(beach.player.position, goals).is_empty(), "there is a way from the gate to %s" % goal[0])
	for spot in [["the sea", Vector2(1350, 400)], ["the boat's inside", Vector2(910, 240)], ["the grass bank", Vector2(100, 750)]]:
		check(not beach.click_walker.fits(spot[1]), "%s is closed" % spot[0])
	var roof: Node2D = beach.find_child("Pavilion", true, false)
	check(roof != null and roof.get_parent() == beach.player.get_parent() and roof.get_parent().y_sort_enabled and roof.visible, "the pavilion is depth-sorted with Oliver")
	check(roof.position.y > 255.0 and roof.position.y < 470.0, "so it covers him behind it, and not in front")
	for i in 60:
		beach.move_player(Vector2(0, 1), 0.0)
		await process_frame
	beach._physics_process(0.0)
	check(beach.transitioning, "walking south out of the gate leaves the beach")
	check(await _close(beach) == "WorldMap", "and opens the map")

	for way in [["res://scenes/LighthouseFront.tscn", "from_beach", Vector2(-1, 0), "Beach", "from_lighthouse", "beach"], ["res://scenes/Beach.tscn", "from_lighthouse", Vector2(1, 0), "LighthouseFront", "from_beach", "lighthouse"]]:
		var scene = await _open(way[0], way[1])
		check(scene.player.position.is_equal_approx(scene.SPAWNS[way[1]]) and scene.click_walker.fits(scene.player.position), "%s: arrives on free ground" % way[1])
		scene._physics_process(0.0)
		check(not scene.transitioning, "and is not sent straight back")
		for i in 60:
			scene.move_player(way[2], 0.0)
			await process_frame
		scene._physics_process(0.0)
		check(scene.transitioning and save.state.pending_spawn == way[4], "walking on goes to the %s side" % way[5])
		check(await _close(scene) == way[3], "and opens %s" % way[3])

