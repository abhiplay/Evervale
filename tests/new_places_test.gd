extends SceneTree
## Checks the Farm, the Riverbank, the College and the Neighbourhood: a click on the map opens each; Oliver arrives inside the gate and faces
## into the place; what matters can be walked to and the rest cannot; every look spot and villager answers; tall things are depth-sorted;
## and the gate goes back to the map.
## Run: Godot --headless --path . -s res://tests/new_places_test.gd

const SECRET := ["mara", "witch", "unremembered", "hollow", "daughter"]
## Scene, its id on the map, the way out, who lives there, places to reach, places that are closed.
const PLACES := [
	["Farm", "farm", Vector2.LEFT, "samuel_carter", [[590, 372], [670, 430], [940, 400], [750, 690], [1300, 690], [330, 560]], [[590, 250], [1000, 300], [1400, 450], [670, 510], [950, 460], [930, 640], [780, 780], [1530, 60], [350, 670]]],
	["Riverbank", "riverbank", Vector2.LEFT, "", [[260, 205], [600, 240], [870, 230], [1050, 380], [1110, 540], [1470, 400], [1300, 470]], [[600, 600], [260, 300], [1240, 660], [870, 310], [1190, 360], [1050, 484], [1490, 460], [800, 60], [730, 480]]],
	["College", "college", Vector2.DOWN, "nora_ellis", [[810, 390], [300, 480], [480, 530], [1130, 530], [1130, 480], [1350, 640]], [[810, 300], [810, 550], [490, 595], [1130, 600], [180, 520], [300, 760], [1130, 430], [1400, 550], [690, 780]]],
	["Neighbourhood", "residential", Vector2.DOWN, "eleanor_finch", [[830, 330], [860, 250], [580, 300], [1070, 330], [330, 570], [1330, 560], [300, 700], [1300, 780], [1420, 690]], [[250, 480], [1380, 450], [480, 170], [1180, 160], [830, 400], [860, 280], [1090, 730], [1230, 700], [700, 430], [520, 760], [540, 460]]],
]

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _show(scene: Node) -> void:
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame


func _close(scene: Node) -> void:
	root.remove_child(scene)
	scene.free()
	current_scene = null


func _fresh() -> void:
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done"}, true)
	save.state.completed_missions = ["M01", "M02", "M03"]


func _item(place: Node, id: String) -> Dictionary:
	for item in place.interactables:
		if item.id == id:
			return item
	return {}


func _way(place: Node, goal: Vector2) -> bool:
	var goals: Array[Vector2] = [goal]
	return place.click_walker.fits(goal) and not place.click_walker.route(place.SPAWN_FROM_MAP, goals).is_empty()


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://test_new_places.json"
	for row in PLACES:
		print(row[0])
		_fresh()
		var map = load("res://scenes/WorldMap.tscn").instantiate()
		await _show(map)
		check(map.enter_place(map.zone_by_id(row[1])) == "went" and save.state.current_location == row[1], "entering it on the map opens it")
		_close(map)

		_fresh()
		save.state.pending_spawn = "from_map"
		var place = load("res://scenes/%s.tscn" % row[0]).instantiate()
		await _show(place)
		place.set_physics_process(false)
		await physics_frame
		place._physics_process(0.0)
		check(place.player.position.is_equal_approx(place.SPAWN_FROM_MAP) and not place.transitioning, "he arrives just inside the gate, and stays")
		for p in row[4]:
			check(_way(place, Vector2(p[0], p[1])), "there is a way from the gate to %s" % [p])
		for p in row[5]:
			check(not place.click_walker.fits(Vector2(p[0], p[1])), "%s is closed" % [p])
		check(place.TALL.size() >= 3, "it has tall things")
		for thing in place.TALL:
			var node: Node2D = place.find_child(thing.name, true, false)
			check(node != null and node.get_parent() == place.player.get_parent() and node.position.y > 0.0, "%s is depth-sorted with Oliver" % thing.name)
		check(place.LOOKS.size() >= 4, "it has things to look at (%d)" % place.LOOKS.size())
		for look in place.LOOKS:
			check(_way(place, look.pos) and not _item(place, look.id).is_empty(), "%s can be walked to" % look.id)
			for line in look.lines:
				check(not SECRET.any(func(word): return line.to_lower().contains(word)), "%s gives nothing away" % look.id)
		if row[3] != "":
			var person := _item(place, row[3])
			check(not person.is_empty() and person.get("label", "") == "Talk", "%s is there to talk to" % row[3])
			if not person.is_empty():
				var near := false
				for angle in 12:
					near = near or _way(place, person.pos + Vector2.from_angle(TAU * angle / 12.0) * 45.0)
				check(near, "and can be walked up to")
		for i in 90:
			place.move_player(row[2], 0.0)
			await process_frame
		place._physics_process(0.0)
		check(place.transitioning, "walking back out of the gate goes to the map")
		await create_timer(0.4).timeout
		if current_scene != null:
			_close(current_scene)
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
