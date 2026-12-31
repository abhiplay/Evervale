extends SceneTree
## Checks the map's gates: walking past a place's gate never goes in; a walk that ends on it goes in with no key to press; a click on the
## road beside a place only walks there.
## Run: Godot --headless --path . -s res://tests/home_entry_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func fresh_map() -> Node:
	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.current_location = "home"
	save.state.completed_missions = ["M01", "M02", "M03"]
	var map = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	return map


func _initialize() -> void:
	await process_frame
	var events = root.get_node("/root/HudEvents")
	var prompts: Array[String] = []
	events.interaction_changed.connect(func(text: String): prompts.append(text))
	var map = fresh_map()
	for i in 3:
		await physics_frame

	print("Walking past gates")
	var passed := {}
	var early := false
	map.zone_by_id("riverbank")["scene"] = "" # as if it had no scene, so the map stays open at the end of the walk
	map.walk_to_place(map.zone_by_id("riverbank"))
	var frames := 0
	while map.is_walking() and frames < 3000:
		await physics_frame
		frames += 1
		if map.here != "" and map.here != "riverbank" and map.here != "home":
			passed[map.here] = true
		if map.transitioning or (map.message_label.visible and map.is_walking()):
			early = true
	check(not passed.is_empty(), "the way from Home to the Riverbank passes other gates (%s)" % ", ".join(passed.keys()))
	check(not early, "and Oliver goes into none of them on the way")
	check(map.here == "riverbank", "he ends at the Riverbank's gate")
	check(map.message_label.visible and map.message_label.text.contains("not built"), "and on arriving he tries to go in (this place is not built yet, so it says so)")
	check(prompts.is_empty() or not prompts.has("Enter Riverbank"), "no 'press E' prompt is shown")
	map.get_parent().remove_child(map)
	map.free()
	print("A click on the road beside a place")
	map = fresh_map()
	for i in 3:
		await physics_frame
	var library: Dictionary = map.zone_by_id("library")
	var lz: Array = library.zone
	var beside := Vector2(lz[0] + lz[2] / 2.0 + 50, lz[1] + lz[3] / 2.0)
	check(map.click_at(Vector2(526, 262)) == "ignored" and not map.is_walking(), "a click on the Library building does nothing")
	check(map.click_at(beside) == "walking", "a click on the road beside it walks")
	frames = 0
	while map.is_walking() and frames < 3000:
		await physics_frame
		frames += 1
	var entrance := Vector2(lz[0] + lz[2] / 2.0, lz[1] + lz[3] / 2.0)
	check(map.player.position.distance_to(map.target_point) < 1.0 and map.target_point.distance_to(beside) < 25.0 and map.player.position.distance_to(entrance) > 30.0, "he walks to the road point beside the Library, not to the Library's entrance")
	check(not map.transitioning, "and does not go in anywhere")
	map.get_parent().remove_child(map)
	map.free()

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
