extends SceneTree
## A Name from the Past, the favours (data/favours.json, scripts/favours.gd, data/people.json lines_when): three small
## favours across the Cafe and the Town Square; each is asked once, finished once, pays +5 trust once (flag first), and two of
## them set hale_path_done; the third stays available and pays only its kindness; reloading never repeats anything; the
## node does nothing before The Forgotten Shed is done.
## Run: Godot --headless --path . -s res://tests/favours_test.gd

var failures: Array[String] = []
var save
var notes: Array = []
var press := InputEventAction.new()


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	root.get_node("/root/HudEvents").notification_requested.connect(func(t): notes.append(t))
	press.action = "interact"
	press.pressed = true
	var favours = load("res://scripts/favours.gd")

	print("Data")
	var data: Dictionary = favours.load_data()
	check(data.get("favours", []).size() == 3 and int(data.get("favours_needed", 0)) == 2, "three favours, two needed")
	var people: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))
	var setters := {}
	for person in people.people:
		for entry in person.get("lines_when", []):
			for key in [entry.get("flag", "")] + entry.get("also", []):
				if key != "":
					setters[key] = setters.get(key, 0) + 1
	var wired := true
	for favour in data.favours:
		if setters.get(favour.given_flag, 0) != 1 or setters.get(favour.done_flag, 0) != 1:
			wired = false
		if favour.done_flag != "favour_" + favour.id + "_done" or int(favour.trust) != 5:
			wired = false
	check(wired, "every favour is asked and finished by exactly one people.json entry, with the contract's flag names and +5 trust")
	var scenes := {}
	for person in people.people:
		for entry in person.get("lines_when", []):
			for favour in data.favours:
				if entry.get("flag", "") == favour.done_flag or favour.given_flag in entry.get("also", []):
					scenes[person.scene] = true
	check(scenes.keys().all(func(s): return s in ["town_square", "cafe", "florist", "bookstore"]), "favours are done only in the Town Square, Cafe, Florist or Bookstore")

	print("Before The Forgotten Shed is done")
	_new_state(["M01", "M02", "M03", "EV-MQ-002"])
	var world: Dictionary = save.state.world_state
	world["favour_fav_lamp_done"] = true
	check(favours.sync() == false and not world.has("favours_done") and not world.has("hale_path_done"), "sync does nothing before EV-MQ-004 is on")

	print("The favours")
	_new_state(["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"])
	world = save.state.world_state
	world["elder_spoken"] = true
	var cafe = await _open("res://scenes/Cafe.tscn")
	notes.clear()
	await _talk(cafe, "henry_collins")
	check(world.get("fav_message_given", false) == true and world.get("memory_henry_heard", false) == true, "Henry in the Cafe asks for the note, and tells his Hale memory")
	check(int(world.get("favours_done", 0)) == 0, "nothing is done yet")
	var reminder: Array = await _talk(cafe, "henry_collins")
	check(reminder.size() == 1, "he reminds Oliver of the note")
	_close(cafe)

	var town = await _open("res://scenes/TownSquare.tscn")
	await _talk(town, "rose_west")
	check(world.get("favour_fav_message_done", false) == true, "Rose receives the note")
	check(notes.count("Favour done: a note for Rose") == 1, "one favour notice")
	check(int(save.state.character_trust.get("henry_collins", 0)) == 5, "Henry's trust is +5")
	check(int(world.get("favours_done", 0)) == 1 and not world.get("hale_path_done", false), "one favour is not yet the proof")
	check(favours.sync() == false and int(save.state.character_trust.get("henry_collins", 0)) == 5, "sync again pays nothing twice")

	await _talk(town, "rose_west")
	check(world.get("fav_poster_given", false) == true and world.get("memory_rose_heard", false) == true, "Rose then asks about the poster and tells her memory")
	await _talk(town, "townswoman_shorts")
	check(world.get("favour_fav_poster_done", false) == true, "the Townswoman owns the poster")
	check(int(save.state.character_trust.get("rose_west", 0)) == 5, "Rose's trust is +5")
	check(int(world.get("favours_done", 0)) == 2 and world.get("hale_path_done", false) == true, "two favours set hale_path_done")
	check(not world.get("rose_hale_told", false), "the journal road was not used")

	print("The third favour is optional")
	var lamp_before: Array = await _talk(town, "square_lamp")
	check(not world.get("favour_fav_lamp_done", false), "the lamp is only a lamp until the Townsman has asked")
	check(lamp_before.size() == 1, "its plain words")
	await _talk(town, "townsman_business")
	check(world.get("fav_lamp_given", false) == true and world.get("memory_lapse_seen", false) == true, "the Townsman asks, after his lapse")
	check(world.get("memories_heard", false) == true, "three voices heard")
	notes.clear()
	await _talk(town, "square_lamp")
	check(world.get("favour_fav_lamp_done", false) == true and notes.count("Favour done: the square's lamp") == 1, "checking the lamp finishes the favour")
	check(int(save.state.character_trust.get("townsman_business", 0)) == 5 and int(world.get("favours_done", 0)) == 3, "its trust is paid, three done")
	var after: Array = await _talk(town, "square_lamp")
	check(notes.count("Favour done: the square's lamp") == 1 and int(save.state.character_trust.get("townsman_business", 0)) == 5, "a second look repeats nothing")
	check(after.size() == 1, "the lamp is plain again")
	_close(town)

	print("Saved and reloaded")
	save.save_game()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save.save_path))
	check(saved.world_state.get("favours_paid", []).size() == 3 and int(saved.world_state.get("favours_done", 0)) == 3, "the paid favours are saved")
	town = await _open("res://scenes/TownSquare.tscn")
	notes.clear()
	await _talk(town, "townswoman_shorts")
	await _talk(town, "rose_west")
	check(not notes.any(func(note): return "avour" in str(note)), "reloading and talking again shows no favour notice")
	check(int(save.state.character_trust.get("henry_collins", 0)) == 5 and int(save.state.character_trust.get("rose_west", 0)) == 5, "and pays no trust twice")
	_close(town)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## Walks to the person (or thing), presses E, clicks through the conversation, and returns the lines that were said.
func _talk(scene, id: String) -> Array:
	for i in 3:
		await process_frame
	var item: Dictionary = {}
	for candidate in scene.interactables:
		if candidate.id == id:
			item = candidate
	if item.is_empty():
		check(false, "%s can be talked to" % id)
		return []
	scene.player.position = item.pos
	scene._update_nearby()
	var said: Array = item.lines.duplicate()
	scene._unhandled_input(press)
	var guard := 0
	while scene.scene_dialogue.is_open and guard < 80:
		scene._unhandled_input(press)
		await process_frame
		guard += 1
	for i in 4:
		await process_frame
	return said


func _new_state(completed: Array) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.completed_missions = completed.duplicate()


func _open(path: String) -> Node:
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	return scene


func _close(scene: Node) -> void:
	scene.get_parent().remove_child(scene)
	scene.free()
