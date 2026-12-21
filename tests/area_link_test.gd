extends SceneTree
## Checks: the forest's left path leads to the cave entrance, and the cave's right path leads
## back to the forest. Run: Godot --headless --path . -s res://tests/area_link_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.pending_spawn = "from_map"
	var forest = load("res://scenes/Forest.tscn").instantiate()
	root.add_child(forest)
	for i in 3:
		await process_frame

	print("Forest to the cave")
	forest.set_physics_process(false)  # the test drives the steps itself
	forest.player.position = Vector2(60, 405)
	for i in 60:
		forest.move_player(Vector2(-1, 0), 0.0)
		forest._physics_process(0.0)  # the game checks the exits every step
		await physics_frame
		if forest.transitioning:
			break
	check(forest.transitioning, "walking left out of the forest starts the move to the cave")
	check(forest.EXITS[0].scene == "res://scenes/CaveEntrance.tscn", "the left path leads to the cave entrance")
	forest.get_parent().remove_child(forest)
	forest.free()
	save.state.pending_spawn = "from_forest"

	var cave = load("res://scenes/CaveEntrance.tscn").instantiate()
	root.add_child(cave)
	for i in 3:
		await process_frame
	check(cave.player.position.is_equal_approx(cave.SPAWN_DEFAULT), "arriving from the forest appears at the right-hand path")
	check(not cave.transitioning, "arriving does not send the player straight back")
	check(cave.GATE_RECT.size == Vector2.ZERO, "the cave has no gate to the map")
	check(save.state.current_location == "forest", "the cave counts as near the forest on the map")

	print("Cave back to the forest")
	cave.player.position = Vector2(1640, 425)
	cave._physics_process(0.0)
	check(not cave.transitioning, "the path just before the right edge does not leave the cave")
	cave.player.position = Vector2(1660, 425)
	cave._physics_process(0.0)
	check(cave.transitioning, "walking off the right-hand path starts the move back to the forest")
	cave.get_parent().remove_child(cave)
	cave.free()

	print("Into the Hollow Cave")
	var mouth = load("res://scenes/CaveEntrance.tscn").instantiate()
	root.add_child(mouth)
	for i in 3:
		await process_frame
	mouth.set_physics_process(false)
	mouth.player.position = Vector2(220, 420)
	for i in 60:
		mouth.move_player(Vector2(0, -1), 0.0)
		await physics_frame
	mouth._physics_process(0.0)
	check(mouth.transitioning, "walking into the cave mouth goes inside")
	check(mouth.EXITS[1].scene == "res://scenes/CaveInterior.tscn", "the mouth leads to the cave interior")
	mouth.get_parent().remove_child(mouth)
	mouth.free()
	save.state.pending_spawn = "from_entrance"

	var inside = load("res://scenes/CaveInterior.tscn").instantiate()
	root.add_child(inside)
	for i in 3:
		await process_frame
	inside.set_physics_process(false)
	check(inside.player.position.is_equal_approx(inside.SPAWNS["from_entrance"]) and inside.player.position.is_equal_approx(Vector2(1070, 858)), "arriving from the entrance appears at the forest arrival (1070, 858)")
	inside._physics_process(0.0)
	check(not inside.transitioning, "arriving does not send the player straight back out")
	check(not inside.EXITS[0].rect.has_point(inside.player.position) and inside.EXITS[0].scene == "res://scenes/CaveEntrance.tscn", "the arrival point lies outside the way out, which leads to the entrance")
	inside.player.position = Vector2(999, 889)
	inside._physics_process(0.0)
	check(inside.transitioning, "the way out of the cave interior leads back to the entrance")
	check(save.state.pending_spawn == "from_interior", "leaving the cave asks for the entrance's from_interior spawn")
	inside.get_parent().remove_child(inside)
	inside.free()
	var back = load("res://scenes/CaveEntrance.tscn").instantiate()
	root.add_child(back)
	for i in 3:
		await process_frame
	back.set_physics_process(false)
	check(back.player.position.is_equal_approx(back.SPAWNS["from_interior"]), "coming out of the cave appears at the cave mouth")
	back._physics_process(0.0)
	check(not back.transitioning, "coming out does not send the player straight back in")
	back.get_parent().remove_child(back)
	back.free()

	print("Temple door round trip (cave <-> temple)")
	save.state.world_state.erase("temple_stairs_open")
	save.state.pending_spawn = "from_entrance"
	var cave_a = load("res://scenes/CaveInterior.tscn").instantiate()
	root.add_child(cave_a)
	for i in 3:
		await process_frame
	cave_a.set_physics_process(false)
	var door_a: Dictionary = cave_a.EXITS[1]
	check(door_a.scene == "res://scenes/TempleInterior.tscn" and door_a.spawn == "from_cave_stairs" and door_a.requires == "temple_stairs_open", "the cave's second door leads to the temple's from_cave_stairs spawn, behind temple_stairs_open")
	cave_a.player.position = door_a.rect.get_center()
	cave_a._physics_process(0.0)
	check(not cave_a.transitioning, "the temple door stays shut while temple_stairs_open is not set")
	save.state.world_state["temple_stairs_open"] = true
	cave_a._physics_process(0.0)
	check(cave_a.transitioning and save.state.pending_spawn == "from_cave_stairs", "with the flag set, standing in the door's trigger goes to the temple (spawn from_cave_stairs)")
	cave_a.get_parent().remove_child(cave_a)
	cave_a.free()
	var temple_a = load("res://scenes/TempleInterior.tscn").instantiate()
	root.add_child(temple_a)
	for i in 3:
		await process_frame
	var cave_link := {}
	for opening in temple_a.exits:
		if opening.get("to_room", "") == "cave_interior":
			cave_link = opening
	check(not cave_link.is_empty() and temple_a.player.position.is_equal_approx(Vector2(temple_a.data.spawns["from_cave_stairs"][0], temple_a.data.spawns["from_cave_stairs"][1])), "the temple has its stairs once the flag is set, and the player arrived on from_cave_stairs")
	temple_a.get_parent().remove_child(temple_a)
	temple_a.free()
	save.state.pending_spawn = cave_link.get("to_spawn", "")
	var cave_b = load("res://scenes/CaveInterior.tscn").instantiate()
	root.add_child(cave_b)
	for i in 3:
		await process_frame
	cave_b.set_physics_process(false)
	check(cave_link.get("to_spawn", "") == "from_temple_stairs" and cave_b.player.position.is_equal_approx(cave_b.SPAWNS["from_temple_stairs"]), "coming down from the temple the player stands on the cave's temple arrival (600, 248)")
	cave_b._physics_process(0.0)
	check(not cave_b.transitioning, "arriving from the temple does not send the player straight back up")
	cave_b.player.position = cave_b.EXITS[0].rect.get_center()
	cave_b._physics_process(0.0)
	check(cave_b.transitioning and save.state.pending_spawn == "from_interior", "from the temple arrival the forest way is walkable to and leads out to the cave mouth")
	cave_b.get_parent().remove_child(cave_b)
	cave_b.free()
	save.state.world_state.erase("temple_stairs_open")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
