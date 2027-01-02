extends SceneTree
## The first evening: it gets dark once all four neighbours are met (not before), Oliver says it is time to go home, Amelia is at the stove,
## they eat, he sleeps, the birds sing in the morning, and the garden mission begins with Amelia asking. Then Amelia names nobody who could
## help, and the neighbours point to Henry. With "-- <folder>" (and a window) it also saves pictures.

const MET := {"opening_stage": "done", "house_task": "done", "boxes_moved": true, "our_new_home_done": true}

var _failed := 0
var _save
var _tracker
var _evening
var _sounds
var _out := ""
var _said: Array[String] = []


func check(good: bool, what: String) -> void:
	print("  ok   " if good else "  FAIL ", what)
	if not good:
		_failed += 1


func _initialize() -> void:
	await process_frame
	_save = root.get_node("SaveSystem")
	_sounds = root.get_node("SceneSounds")
	_tracker = load("res://scripts/mission_tracker.gd")
	_evening = load("res://scripts/first_evening.gd")
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	Engine.time_scale = 3.0
	_save.state = _save.new_game_state()
	_save.state.world_state.merge(MET, true)
	_save.state.world_state["talked_to"] = ["coco", "charlie"]
	_save.state.cutscenes_viewed.append("CS-003")
	_save.state.completed_missions = ["M01"]
	_tracker.update()
	await _square()
	await _supper()
	await _night()
	await _garden()
	await _asking()
	print("%d CHECK(S) FAILED" % _failed if _failed else "all good")
	quit(1 if _failed else 0)


func _open(path: String) -> Node:
	if current_scene != null:
		current_scene.free()
	var scene = load("res://scenes/%s.tscn" % path).instantiate()
	root.add_child(scene)
	current_scene = scene
	if _out != "":
		root.size = Vector2i(1280, 720)
	for i in 10:
		await physics_frame
	return scene


func _title() -> String:
	return str(_tracker.current_step().get("title", ""))


func _item(scene, id: String) -> Dictionary:
	for item in scene.interactables:
		if item.get("id", "") == id:
			return item
	return {}


func _press(scene, id: String) -> void:
	scene.nearby = _item(scene, id)
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	scene._unhandled_input(event)


## Lets time pass, reading what is said, until the condition holds.
func _until(scene, holds: Callable, seconds := 60.0) -> bool:
	var left := seconds * 60.0
	while left > 0.0:
		if scene.scene_dialogue.is_open:
			_said.append("%s: %s" % [scene.scene_dialogue._speaker, scene.scene_dialogue._text_label.text])
			scene.scene_dialogue.advance()
		if holds.call():
			return true
		await physics_frame
		left -= 1.0
	return holds.call()


func _was_said(words: String) -> bool:
	return _said.any(func(line): return line.contains(words))


func _shoot(name: String) -> void:
	if _out == "":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, name], 0.93)


func _square() -> void:
	print("The neighbours")
	check(_title() == "Meet the neighbours", "the objective is the neighbours")
	var town = await _open("TownSquare")
	var people := ["henry_collins", "rose_west", "townsman_business", "townswoman_shorts"]
	for i in people.size():
		_press(town, people[i])
		check(town.scene_dialogue.is_open, "%s has something to say" % people[i])
		await _until(town, func(): return not town.scene_dialogue.is_open)
		check(_evening.met() == i + 1, "%d of 4 met" % (i + 1))
		if i < 3:
			for f in 90:
				await physics_frame
			check(not town.has_node("NightTint") and not town.scripted, "it is still day")
	check(await _until(town, func(): return town.has_node("NightTint"), 10), "after the last one it gets dark")
	check(not _save.state.completed_missions.has("M02"), "First Steps goes on")
	for i in 300:
		if town.scene_dialogue.is_open:
			break
		await physics_frame
	await _shoot("dusk")
	check(await _until(town, func(): return not town.scripted, 20) and _was_said("head home"), "Oliver says it is time to head home")
	check(_sounds.loops.has("night") and not _sounds.loops.has("forest"), "and the evening is heard")
	check(_title() == "Head home for supper", "the objective is supper")


func _supper() -> void:
	print("Supper")
	var room = await _open("BedroomUpstairs")
	_press(room, "bed")
	check(room.scene_dialogue.is_open and not room.scripted, "no sleep before supper")
	check(not room.get_node("AmeliaAtHome").figure.visible, "Amelia is not in bed yet")
	var house = await _open("HomeFloor1")
	var home = house.get_node("AmeliaAtHome")
	check(home.doing == "cooking" and home.figure.visible, "Amelia is at the stove")
	check(house.has_node("StewPot") and house.has_node("NightTint"), "with a pot on it, in the evening")
	await _shoot("cooking")
	house.click_walker.go_to(home.figure.position, true)
	for i in 1500:
		await physics_frame
		if house.scene_dialogue.is_open:
			break
	check(house.scene_dialogue.is_open and house.scripted, "he walks up to her and supper begins")
	await _shoot("stove")
	check(await _until(house, func(): return house.has_node("Supper"), 20), "the two of them sit down")
	for i in 55:
		await physics_frame
	check(not house.scene_dialogue.stage.visible, "with nothing in front of the table")
	check(house.player.modulate.a == 0.0 and house.get_node("AmeliaCompanion").figure.visible == false, "once each")
	await _shoot("supper")
	check(_sounds.last == "cutlery", "spoons are heard")
	check(await _until(house, func(): return not house.scripted, 40), "supper ends")
	for i in 60:
		await physics_frame
	check(house.camera.is_current(), "the view is the room again")
	check(house.player.modulate.a == 1.0 and not house.has_node("Supper") and not house.has_node("StewPot"), "the table is cleared")
	check(not house.get_node("AmeliaCompanion").figure.visible and not home.figure.visible, "Amelia has gone up")
	check(house.click_walker.fits(house.player.position), "he stands on free floor")
	check(_title() == "Get some sleep", "the objective is bed")
	await _shoot("after")


func _night() -> void:
	print("The night")
	var room = await _open("BedroomUpstairs")
	check(room.get_node("AmeliaAtHome").doing == "bedtime", "she is upstairs")
	_said.clear()
	_press(room, "bed")
	check(room.scripted, "now he can sleep")
	check(await _until(room, func(): return _was_said("Listen to those birds"), 60), "she says good morning")
	check(is_equal_approx(_sounds.loops.get("forest", 0.0), _sounds.MORNING), "birds are heard in the bedroom")
	check(await _until(room, func(): return not room.scripted, 20), "the morning ends")
	check(_save.state.completed_missions.has("M02") and _tracker.active_mission() == "M03", "First Steps is done and the café is next")
	check(int(_save.state.day) == 2 and not room.has_node("NightTint"), "it is day two")
	await _open("HomeFloor1")
	for i in 5:
		await process_frame
	check(_sounds.loops.has("forest"), "the birds are heard downstairs too")
	await _open("Cafe")
	for i in 5:
		await process_frame
	check(not _sounds.loops.has("forest"), "but not in the café")


func _garden() -> void:
	print("The garden")
	_save.state.world_state["cafe_welcome_done"] = true
	_tracker.update()
	check(_title() == "See what Amelia has planned", "after the café the objective leads home")
	_said.clear()
	_save.state.pending_spawn = "from_map"
	var yard = await _open("ExteriorHome")
	check(yard.get_node("AmeliaAtHome").figure.visible, "she is in the front garden")
	check(await _until(yard, func(): return _save.state.world_state.get("garden_asked", false) == true, 40), "she comes and asks")
	check(_was_said("Would you water it"), "him to water the plot")
	await _until(yard, func(): return not yard.scripted, 10)
	check(_title() == "Water the garden plot" and not _item(yard, "garden_plot").is_empty(), "and only now that is the objective")
	await _shoot("garden")
	yard.get_children().filter(func(n): return n.has_method("interact_plot"))[0].interact_plot.call_deferred()
	await _until(yard, func(): return _was_said("Time for bed") and not yard.scene_dialogue.is_open, 20)
	check(_title() == "Get some rest" and yard.has_node("NightTint"), "the day ends with it")
	_save.state.world_state["garden_asked"] = false
	check(_title() == "Get some rest" and not _evening.ask_due(), "a save from before this, with the plot watered, goes on from there")
	_save.state.world_state["garden_asked"] = true


func _asking() -> void:
	print("Asking around")
	_said.clear()
	var room = await _open("BedroomUpstairs")
	_press(room, "bed")
	await _until(room, func(): return _save.state.world_state.get("garden_quest_given", false) == true and not room.scripted, 60)
	check(_was_said("someone in town who knows where to find these") and not _said.any(func(line): return line.begins_with("Amelia") and line.contains("Henry")), "Amelia names nobody")
	check(_title() == "Ask around in town", "the objective is to ask around")
	var town = await _open("TownSquare")
	for id in ["rose_west", "townsman_business", "townswoman_shorts"]:
		_said.clear()
		_press(town, id)
		await _until(town, func(): return not town.scene_dialogue.is_open)
		check(_was_said("Henry"), "%s sends him to Henry" % id)
	_press(town, "henry_collins")
	await _until(town, func(): return not town.scene_dialogue.is_open)
	for i in 20:
		await physics_frame
	check(_title() == "Gather wildflowers", "and Henry knows")
