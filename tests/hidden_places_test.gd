extends SceneTree
## Checks the five places that are reached from the scene beside them, and not from the town map: the Old Mill, the Town Hall, the Mountain
## Trail, the School Garden and the Campground. The way in can be walked to and opens the place; Oliver arrives inside it and stays, facing in;
## what matters can be walked to and the rest cannot; every look spot answers; tall things are depth-sorted; every way out leads back, to a
## clear spot from which the map can still be reached.
## Run: Godot --headless --path . -s res://tests/hidden_places_test.gd

const SECRET := ["mara", "witch", "unremembered", "hollow", "daughter"]
## Scene, its id, the scene beside it, the spawn there on the way back, which way he faces on arriving, places to reach, places that are closed.
const PLACES := [
	["OldMill", "old_mill", "Riverbank", "from_mill", Vector2.RIGHT, [[874, 425], [300, 425], [700, 600], [620, 840], [1130, 520], [950, 740]], [[874, 380], [300, 480], [930, 675], [1088, 690], [1300, 500], [1230, 480], [300, 800]]],
	["TownHall", "town_hall", "TownSquare", "from_town_hall", Vector2.RIGHT, [[800, 376], [300, 430], [470, 440], [470, 660], [1100, 430], [1300, 640], [770, 820]], [[800, 330], [625, 400], [470, 540], [1112, 475], [420, 695], [1130, 690], [670, 800], [300, 780], [1450, 500]]],
	["MountainTrail", "mountain_trail", "Viewpoint", "from_trail", Vector2.UP, [[820, 400], [1245, 200], [1400, 200], [430, 430], [300, 660], [950, 700]], [[420, 340], [700, 380], [1000, 420], [1300, 400], [475, 630], [300, 560], [960, 625], [1240, 150], [1450, 600]]],
	["SchoolGarden", "school_garden", "College", "from_garden", Vector2.RIGHT, [[800, 345], [800, 610], [480, 330], [480, 720], [1150, 520], [1130, 725], [800, 860], [310, 620]], [[800, 512], [480, 420], [1130, 420], [480, 640], [1130, 640], [240, 474], [240, 650], [800, 250], [300, 820], [90, 300]]],
	["Campground", "campground", "LakeSE", "from_camp", Vector2.RIGHT, [[500, 370], [830, 250], [830, 590], [830, 400], [1200, 540], [600, 700], [330, 575]], [[830, 460], [830, 550], [710, 410], [950, 410], [1320, 460], [350, 740], [450, 250], [1270, 260], [1450, 620]]],
]

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _open(scene_name: String, spawn: String) -> Node:
	if current_scene != null:
		var old := current_scene
		root.remove_child(old)
		old.free()
	save.state.pending_spawn = spawn
	var scene = load("res://scenes/%s.tscn" % scene_name).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	await physics_frame
	return scene


func _way(place: Node, from: Vector2, goal: Vector2) -> bool:
	var goals: Array[Vector2] = [goal]
	return place.click_walker.fits(goal) and not place.click_walker.route(from, goals).is_empty()


## The part of a way out that Oliver can stand in, reached from a point.
func _reaches(place: Node, from: Vector2, rect: Rect2) -> bool:
	for x in range(int(rect.position.x) + 2, int(rect.end.x), 6):
		for y in range(int(rect.position.y) + 2, int(rect.end.y), 6):
			if _way(place, from, Vector2(x, y)):
				return true
	return false


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://test_hidden_places.json"
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done"}, true)
	save.state.completed_missions = ["M01", "M02", "M03"]
	for row in PLACES:
		print(row[0])
		var path := "res://scenes/%s.tscn" % row[0]
		check(root.get_node("/root/GameData").locations[row[1]].scene == path, "data/locations.json knows its scene")
		var beside = await _open(row[2], "from_map" if row[2] != "LakeSE" else "from_ne")
		var ways: Array = beside.EXITS.filter(func(e): return e.scene == path)
		check(ways.size() == 1 and _reaches(beside, beside.player.position, ways[0].rect), "the way in can be walked to in %s" % row[2])
		var back: Vector2 = beside.SPAWNS[row[3]]
		check(beside.click_walker.fits(back) and not beside.EXITS.any(func(e): return e.rect.grow(8).has_point(back)), "the spot he comes back to is clear")
		check(_reaches(beside, back, beside.GATE_RECT if beside.GATE_RECT.has_area() else beside.EXITS[0].rect), "and he can go on from there")

		var place = await _open(row[0], ways[0].spawn)
		check(place.SPAWNS.has(ways[0].spawn), "it knows the way he came in by")
		var start: Vector2 = place.player.position
		place._physics_process(0.0)
		check(start.is_equal_approx(place.SPAWNS[ways[0].spawn]) and place.click_walker.fits(start) and not place.transitioning, "he arrives inside, and stays")
		check(place._facing_in(start) == row[4], "he faces into it")
		check(save.state.current_location == row[1], "it is where he is now")
		for p in row[5]:
			check(_way(place, start, Vector2(p[0], p[1])), "there is a way to %s" % [p])
		for p in row[6]:
			check(not _way(place, start, Vector2(p[0], p[1])), "%s is closed" % [p])
		check(place.TALL.size() >= 3, "it has tall things")
		for thing in place.TALL:
			var node: Node2D = place.find_child(thing.name, true, false)
			check(node != null and node.get_parent() == place.player.get_parent() and node.position.y > 0.0, "%s is depth-sorted with Oliver" % thing.name)
		check(place.LOOKS.size() >= 4, "it has things to look at (%d)" % place.LOOKS.size())
		for look in place.LOOKS:
			check(_way(place, start, look.pos), "%s can be walked to" % look.id)
			for line in look.lines:
				check(not SECRET.any(func(word): return line.to_lower().contains(word)), "%s gives nothing away" % look.id)
		for exit in place.EXITS:
			check(exit.scene == "res://scenes/%s.tscn" % row[2] and exit.spawn == row[3], "the way out at %s leads back" % exit.rect)
			check(_reaches(place, start, exit.rect), "and can be walked to")
		for i in 120:
			place.move_player(-row[4], 0.0)
			await process_frame
		place._physics_process(0.0)
		check(place.transitioning, "walking back the way he came leaves")
		await create_timer(0.6).timeout
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
