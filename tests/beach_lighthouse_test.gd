extends SceneTree
## Checks: a click on the Beach says it is not built yet; a click on the Lighthouse opens the
## lighthouse front; the front arrives from the map, and its gate goes back.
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
	check(map.enter_place(beach) == "unbuilt", "entering the Beach says it is not built yet")
	check(map.message_label.visible and map.message_label.text == "Beach is not built yet.", "and the map tells the player so")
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
	check(front.player.position.is_equal_approx(front.SPAWN_FROM_MAP), "arriving from the map appears just inside the gate")
	check(not front.transitioning, "arriving does not send the player straight back to the map")
	for i in 60:
		front.move_player(Vector2(0, -1), 0.0)
		await process_frame
	front._physics_process(0.0)
	check(front.transitioning, "walking north through the gate goes back to the map")
	front.get_parent().remove_child(front)
	front.free()
	await create_timer(0.5).timeout
	for child in root.get_children():
		if child.name == "WorldMap":
			root.remove_child(child)
			child.free()
	current_scene = null

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
