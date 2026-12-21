extends SceneTree
## Checks that townspeople are solid: each has feet collision the size of Amelia's; walking straight at one stops her at
## their feet instead of passing through; and she can still walk round them, and talk to them when she stands beside them.
## Run: Godot --headless --path . -s res://tests/npc_collision_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.completed_missions = ["M01"]
	save.state.pending_spawn = "from_map"
	var town = load("res://scenes/TownSquare.tscn").instantiate()
	root.add_child(town)
	current_scene = town
	for i in 5:
		await physics_frame

	var people_script = load("res://scripts/scene_people.gd")
	var cast = null
	for child in town.get_children():
		if child.get_script() == people_script:
			cast = child
	check(cast != null and not cast.feet.is_empty(), "the square's people have solid feet")
	var all_solid := true
	for id in cast.figures:
		var body: StaticBody2D = cast.feet.get(id)
		if body == null or body.position != cast.figures[id].position or not body.is_in_group("figures"):
			all_solid = false
	check(all_solid, "every person's feet stand where they are drawn")

	print("Walking into Henry")
	var henry: Node2D = cast.figures["henry_collins"]
	var start := henry.position + Vector2(-70, 0)
	town.player.position = start
	for i in 90:
		town.move_player(Vector2(1, 0), 1.0 / 60.0)
		await physics_frame
	check(town.player.position.x > start.x + 20, "she walks up to him")
	check(town.player.position.x < henry.position.x - 10, "and stops at his feet instead of walking through him (%.0f, he is at %.0f)" % [town.player.position.x, henry.position.x])
	town._update_nearby()
	check(town.nearby.get("id", "") == "henry_collins", "standing beside him, she can talk to him")

	print("Walking round him")
	var goals: Array[Vector2] = [henry.position + Vector2(70, 0)]
	var way: Array[Vector2] = town.click_walker.route(town.player.position, goals)
	var through := false
	for point in way:
		if point.distance_to(henry.position) < 8.0:
			through = true
	check(not way.is_empty() and not through, "a click beyond him finds a way round him, not through him")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
