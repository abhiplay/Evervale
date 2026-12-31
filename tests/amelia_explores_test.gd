extends SceneTree
## Checks Amelia's own look round the new house (scripts/amelia_explores.gd): she goes from thing to thing by herself and does not follow
## Oliver, comes to him only for a real find, says her words and goes on; upstairs she comes only when called; and it ends with the talk.
## Run: Godot --headless --path . -s res://tests/amelia_explores_test.gd



var failures := 0
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures += 1


func _initialize() -> void:
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 32
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://amelia_explores_test.json"
	var events: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/home_events.json"))
	var area := {}
	for item in events.areas:
		area[item.id] = item

	print("The spots")
	for place in ["HomeFloor1", "BedroomUpstairs"]:
		var scene = await _open(place, [])
		var her = scene.get_node("AmeliaExplores")
		var from: Vector2 = scene.player.position
		var bad := []
		for i in her._data.spots.size():
			if not scene.click_walker.fits(her._at(i)) or scene.click_walker.route(from, [her._at(i)] as Array[Vector2]).is_empty():
				bad.append(her._at(i))
		check(bad.is_empty(), "%s: she can stand at each and walk there %s" % [place, bad])
		_close(scene)

	print("By herself")
	var house = await _open("HomeFloor1", events.areas.map(func(a): return a.id).filter(func(id): return id != "rune_wall"))
	var node = house.get_node("AmeliaExplores")
	check(node.figure.visible and not house.get_node("AmeliaCompanion").figure.visible, "she is in the house, once")
	house.get_node("AmeliaCompanion")._spoke = true # she has spoken in the opening
	house.player.position = Vector2(725, 880)
	var spots := {}
	var near := 0
	var ticks := 0
	var inside := true
	var last: Vector2 = node.figure.position
	var jump := 0.0
	while ticks < 60 * 40:
		await physics_frame
		ticks += 1
		spots[node._spot] = true
		inside = inside and house.click_walker.fits(node.figure.position)
		jump = maxf(jump, last.distance_to(node.figure.position))
		last = node.figure.position
		if node.figure.position.distance_to(house.player.position) < node._height() * 0.6:
			near += 1
	check(spots.size() >= 4, "in 40 seconds she looks at several things (%d)" % spots.size())
	check(near < ticks * 0.12, "and does not keep to him (%d%% of the time near him)" % (near * 100 / ticks))
	check(inside, "always on open floor")
	check(jump < 5.0, "without a jump (%.1f)" % jump)
	check(not house.get_node("AmeliaCompanion").figure.visible, "there is still one of her")
	# He walks up to her: she goes on to something else.
	node._path = [] as Array[Vector2]
	node._wait = 30.0
	house.player.position = node.figure.position + Vector2(20, 0)
	await _ticks(60 * 2)
	check(node.figure.position.distance_to(house.player.position) > 40.0, "she moves on when he is in her way")

	print("He finds something")
	node.figure.position = Vector2(310, 480)
	node._path = [] as Array[Vector2]
	house.player.position = Vector2(1180, 610)
	await _until(func(): return house.scene_dialogue.is_open, 60)
	check(house.scene_dialogue._speaker == "Oliver" and node.called.get("id", "") == "rune_wall", "he says what he sees, and she sets off")
	await _ticks(60)
	house.scene_dialogue.advance()
	house.scene_dialogue.advance()
	check(await _until(func(): return house.scene_dialogue.is_open and house.scene_dialogue._speaker == "Amelia", 60 * 14), "she comes and says her words")
	var gap: float = node.figure.position.distance_to(house.player.position)
	check(gap < node._height() * 0.95 and gap > node._height() * 0.3, "beside him, not in him (%d)" % gap)
	house.scene_dialogue._skip_talk()
	await _ticks(60 * 9)
	check(node.called.is_empty() and node.figure.position.distance_to(house.player.position) > 90.0, "then she goes on with her own look round (%d away)" % node.figure.position.distance_to(house.player.position))
	_close(house)

	print("An ordinary corner")
	house = await _open("HomeFloor1", ["living_room"])
	node = house.get_node("AmeliaExplores")
	house.player.position = Vector2(1120, 760)
	await _until(func(): return house.scene_dialogue.is_open, 60)
	check(house.scene_dialogue.is_open and node.called.is_empty(), "does not bring her")
	house.scene_dialogue._skip_talk()
	check(await _until(func(): return not house.scene_dialogue.is_open and not house.transitioning, 120), "his words are over")
	# A find, but he walks off before she is there.
	node.figure.position = Vector2(1285, 735)
	node._path = [] as Array[Vector2]
	node.come(area.cabinet)
	node._found_at = Vector2(310, 500)
	await _ticks(20)
	check(node.called.is_empty(), "nor does a find he has walked away from")
	check(not house.scene_dialogue.is_open, "and she says nothing")
	_close(house)

	print("Upstairs")
	var bedroom = await _open("BedroomUpstairs", [])
	node = bedroom.get_node("AmeliaExplores")
	bedroom.player.position = Vector2(800, 500)
	await _ticks(20)
	check(not node.figure.visible, "he is alone there")
	bedroom.player.position = Vector2(725, 800)
	await _until(func(): return node.figure.visible, 60)
	check(node.figure.visible and node.figure.position.distance_to(Vector2(300, 860)) < 60.0, "until he finds something: she comes up the stairs")
	await _until(func(): return bedroom.scene_dialogue.is_open, 60)
	bedroom.scene_dialogue._skip_talk()
	check(await _until(func(): return bedroom.scene_dialogue.is_open and bedroom.scene_dialogue._speaker == "Amelia", 60 * 12), "and says her words")
	_close(bedroom)

	print("When it ends")
	save.state.cutscenes_viewed = ["CS-003"]
	check(not load("res://scripts/amelia_explores.gd").is_on(), "after the talk it is over")

	print("CHECK(S) FAILED: %d" % failures if failures > 0 else "ALL CHECKS PASSED")
	quit(1 if failures > 0 else 0)


func _open(place: String, seen: Array) -> Node:
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "active", "house_seen": seen.duplicate()}, true)
	var scene: Node = load("res://scenes/%s.tscn" % place).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _ticks(6)
	return scene


func _close(scene: Node) -> void:
	root.remove_child(scene)
	scene.free()
	current_scene = null


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _until(condition: Callable, ticks: int) -> bool:
	for i in ticks:
		if condition.call():
			return true
		await physics_frame
	return condition.call()
