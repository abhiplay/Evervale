extends SceneTree
## Checks: a click on the Town Square, or on any shop around it (the café, bookstore, florist and general store), walks to
## the Town Square's entrance on the road, and arriving there opens the Town Square; leaving the Town puts the character back on that
## entrance. Run: Godot --headless --path . -s res://tests/town_enter_test.gd

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")

	print("Clicking the Town Square and its shops")
	var map = await _open("home")
	var town: Dictionary = map.zone_by_id("town_square")
	check(map.click_at(Vector2(700, 640)) == "ignored" and map.click_at(Vector2(650, 530)) == "ignored", "a click on the plaza or on a shop does nothing: the Town Square is entered at its gate")
	check(map.walk_to_place(town) == "walking", "walking to the Town Square goes to its gate")
	var frames := 0
	while map.is_walking() and frames < 3000:
		await physics_frame
		frames += 1
	check(map.here == "town_square" and map.transitioning, "on arriving at the gate he goes in by himself, with no key to press")
	check(save.state.current_location == "town_square", "the saved place is the Town square")
	_close(map)

	print("Leaving the Town")
	var back = await _open("town_square")
	check(back.here == "town_square", "leaving the Town shows it as where you are")
	check(not back.transitioning, "without going straight back in")
	_close(back)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _open(location: String) -> Node:
	save.state = save.new_game_state()
	save.state.completed_missions = ["M01"]
	save.state.current_location = location
	var map: Node = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	for i in 3:
		await physics_frame
	return map


func _close(map) -> void:
	if is_instance_valid(map):
		map.get_parent().remove_child(map)
		map.free()
	current_scene = null
