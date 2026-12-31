extends SceneTree
## Checks the Evervale Emporium: Oliver walks in from the Town Square past Rose, every thing to look at and George can be reached on foot,
## George is spoken to across his counter, and the front door leads back to the square, from where he can walk on.
## Run: Godot --headless --path . -s res://tests/emporium_test.gd

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _open(id: String, spawn: String) -> Node:
	save.state.pending_spawn = spawn
	var scene: Node = load("res://scenes/%s.tscn" % id).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await physics_frame
	return scene


func _close(scene: Node) -> void:
	root.remove_child(scene)
	scene.free()
	current_scene = null


func _reaches(scene: Node, spot: Vector2, near: float) -> bool:
	for reach in [0.0, near * 0.4, near * 0.7, near * 0.95]:
		for turn in 16:
			var at: Vector2 = spot + Vector2.from_angle(TAU * turn / 16.0) * reach
			var goals: Array[Vector2] = [at]
			if scene.click_walker.fits(at) and not scene.click_walker.route(scene.player.position, goals).is_empty():
				return true
	return false


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://emporium_test.json"
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done", "our_new_home_done": true}, true)
	save.state.completed_missions = ["M01", "M02", "M03"]

	print("The way in")
	var town = await _open("TownSquare", "from_map")
	check(_reaches(town, Vector2(1312, 508), 20.0), "the door can be walked to, past Rose")
	check(not town.interactables.any(func(i): return i.id == "emporium_door"), "no more notice at the door")
	town.player.position = Vector2(1312, 494)
	for i in 3:
		await physics_frame
	check(town.transitioning and save.state.pending_spawn == "from_town", "walking into the door goes inside")
	_close(town)

	print("The shop")
	var shop = await _open("Emporium", "from_town")
	check(shop.player.position.distance_to(Vector2(835, 740)) < 2.0 and shop.click_walker.fits(shop.player.position), "he stands inside the front door")
	for item in shop.interactables:
		check(_reaches(shop, item.pos, shop.INTERACT_RADIUS), "%s can be reached" % item.id)
	var start: Vector2 = shop.player.position
	for spot in [Vector2(210, 650), Vector2(210, 400), Vector2(600, 640), Vector2(1080, 330), Vector2(1100, 640), Vector2(1470, 660), Vector2(1470, 410)]:
		check(_reaches(shop, spot, 12.0), "the floor is open at %s" % spot)
	for spot in [Vector2(1290, 300), Vector2(835, 560), Vector2(380, 620), Vector2(1330, 600), Vector2(250, 300), Vector2(400, 780)]:
		check(not _reaches(shop, spot, 4.0), "nobody walks at %s" % spot)
	check(shop.player.position == start, "he has not been moved by looking")

	print("George")
	var george: Node = shop.find_child("Person_george_miller", true, false)
	check(george != null, "George is behind his counter")
	shop.player.position = Vector2(1268, 392)
	for i in 3:
		await physics_frame
	check(shop.nearby.get("character", "") == "george_miller", "he is the one spoken to across the counter")
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	Input.parse_input_event(press)
	for i in 3:
		await process_frame
	check(shop.scene_dialogue.is_open and save.state.world_state.get("met_george_miller", false) == true, "he introduces himself")
	_close(shop)

	print("The way out")
	shop = await _open("Emporium", "from_town")
	Input.action_press("move_down")
	for i in 120:
		if shop.transitioning:
			break
		await physics_frame
	Input.action_release("move_down")
	check(shop.transitioning and save.state.pending_spawn == "from_emporium", "walking out of the front door goes back to the square")
	_close(shop)
	town = await _open("TownSquare", "from_emporium")
	check(not town.transitioning and town.click_walker.fits(town.player.position), "he stands clear of the door and of Rose")
	check(_reaches(town, Vector2(760, 640), 12.0), "and can walk on across the square")
	_close(town)
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
