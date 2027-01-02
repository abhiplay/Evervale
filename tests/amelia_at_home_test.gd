extends SceneTree
## Checks Amelia at home (scripts/amelia_at_home.gd, data/amelia_home.json) and the evening (scripts/evening.gd): she is busy with one thing in
## one place, on open floor, and can be talked to; she has moved on when Oliver comes back from elsewhere; when he is asked to rest night falls
## in every scene and she is upstairs in her night dress; after sleeping it is day again; and there are never two of her.
## Run: Godot --headless --path . -s res://tests/amelia_at_home_test.gd

const HOME := ["ExteriorHome", "HomeFloor1", "BedroomUpstairs"]
const EARLY := ["M01", "M02", "M03"]

var failures: Array[String] = []
var save
var data: Dictionary


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _fresh(done: Array = EARLY, world: Dictionary = {}) -> void:
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done", "our_new_home_done": true, "garden_asked": true}, true)
	save.state.world_state.merge(world, true)
	save.state.completed_missions = done.duplicate()
	save.state.cutscenes_viewed = ["CS-001", "CS-002", "CS-003"]


func _open(place: String) -> Node:
	var scene: Node = load("res://scenes/%s.tscn" % place).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 4:
		await physics_frame
	return scene


func _close(scene: Node) -> void:
	root.remove_child(scene)
	scene.free()
	current_scene = null


func _her(scene: Node) -> Node2D:
	return scene.get_node("AmeliaAtHome").figure


func _talks(scene: Node) -> Array:
	return scene.interactables.filter(func(item): return item.id == "amelia_home")


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://test_amelia_home.json"
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/amelia_home.json"))

	print("One thing at a time")
	for n in data.order.size():
		var activity: Dictionary = data.activities[data.order[n]]
		var seen := 0
		for place in HOME:
			_fresh(EARLY, {"amelia_home_now": n})
			var scene = await _open(place)
			var here: bool = _her(scene).visible
			seen += 1 if here else 0
			if here:
				check(scene.SCENE_ID == activity.scene and scene.get_node("AmeliaAtHome").doing == data.order[n], "%s: she is in %s" % [data.order[n], place])
				check(_talks(scene).size() == 1 and _talks(scene)[0].speaker == "Amelia", "and he can talk to her")
				check(_reached(scene, _her(scene).position), "and walk up to her")
				check(not scene.get_node("AmeliaCompanion").figure.visible, "and there is only one of her")
			_close(scene)
		check(seen == 1, "%s: she is in one place" % data.order[n])

	print("Moving on")
	_fresh()
	var home = await _open("HomeFloor1")
	check(home.get_node("AmeliaAtHome").doing == data.order[0], "she begins with %s" % data.order[0])
	_close(home)
	home = await _open("HomeFloor1")
	check(home.get_node("AmeliaAtHome").doing == data.order[0], "going from room to room changes nothing")
	_close(home)
	_close(await _open("TownSquare"))
	home = await _open("ExteriorHome")
	check(home.get_node("AmeliaAtHome").doing == "planting", "when he comes back from town she is in the garden")
	_close(home)
	_fresh(EARLY, {"garden_quest_given": true, "garden_flowers_done": true})
	home = await _open("ExteriorHome")
	check(_her(home).visible, "she is in the garden when there are flowers to plant")
	_close(home)
	_fresh([], {"our_new_home_done": false})
	home = await _open("HomeFloor1")
	check(not _her(home).visible, "before they have settled in she is not there")
	_close(home)

	print("Evening")
	for place in ["ExteriorHome", "HomeFloor1", "TownSquare", "Neighbourhood", "WorldMap"]:
		_fresh()
		var scene = await _open(place)
		check(not scene.has_node("NightTint"), "%s: by day" % place)
		_close(scene)
		_fresh(EARLY, {"garden_plot_watered": true})
		scene = await _open(place)
		check(scene.has_node("NightTint"), "%s: night once he is asked to rest" % place)
		if scene.has_node("AmeliaAtHome") and scene.SCENE_ID in ["exterior_home", "home_floor1"]:
			check(not _her(scene).visible, "and she has gone upstairs")
		_close(scene)
	_fresh()
	home = await _open("ExteriorHome")
	save.state.world_state["garden_plot_watered"] = true
	await create_timer(0.6).timeout
	check(home.has_node("NightTint"), "it falls where he is, as soon as he is asked")
	_close(home)
	_fresh(EARLY + ["EV-MQ-002", "EV-MQ-003"])
	save.state.world_state["plot_watered_day"] = save.state.day
	check(not load("res://scripts/evening.gd").is_night(), "the lane's beds bring no night unless he is seeing to them")
	load("res://scripts/mission_tracker.gd").begin_side("S02")
	if load("res://scripts/mission_tracker.gd").active_side().has("S02"):
		check(load("res://scripts/evening.gd").is_night(), "while he waits for the lane's beds it is night")
		save.state.day += 1
		check(not load("res://scripts/evening.gd").is_night(), "and day after he has slept")
	else:
		check(false, "Forgotten Garden can be begun")

	print("Bedtime")
	_fresh(EARLY, {"garden_plot_watered": true})
	var room = await _open("BedroomUpstairs")
	check(room.get_node("AmeliaAtHome").doing == "bedtime" and _her(room).visible, "she is upstairs in her night dress")
	check(_reached(room, _her(room).position), "and he can walk up to her")
	check(room.click_walker.fits(room.BED_POSITION), "and to the bed")
	room.sleep()
	var asleep := false
	for i in 900:
		await physics_frame
		if room.fade.modulate.a < 0.05 and room.get_children().any(func(n): return n is Sprite2D and n.texture != null and n.texture.resource_path.ends_with("bedroom_asleep.png")):
			asleep = asleep or (room.player.modulate.a == 0.0 and _her(room).modulate.a == 0.0)
		if room.scene_dialogue.is_open:
			break
	check(asleep, "the two of them are seen asleep in the bed")
	check(room.scene_dialogue.is_open and not room.has_node("NightTint"), "in the morning it is day")
	check(room.player.modulate.a == 1.0 and room.player.visible, "and he is up")
	for i in 20:
		await physics_frame
	check(not _her(room).visible and room.get_node("AmeliaCompanion").figure.visible, "and so is she, dressed, beside him")
	_close(room)

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## Whether he can come near enough to use her.
func _reached(scene: Node, spot: Vector2) -> bool:
	var goals: Array[Vector2] = [spot]
	var way: Array[Vector2] = scene.click_walker.route(scene.player.position, goals)
	return not way.is_empty() and way[-1].distance_to(spot) < scene.INTERACT_RADIUS
