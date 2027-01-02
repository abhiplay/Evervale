extends SceneTree
## The hooded woman at the shed (scripts/shed_stranger.gd, EV-MQ-003): she is at the workbench when Oliver comes with the can, sees him and runs,
## night falls, the things on the bench wait, Amelia has waited up and is told, he cannot sleep before that, the morning sends them both to the
## garden, and the talk at the end sends him to the elder. And the marks over the people to talk to (scripts/talk_marks.gd).
## Run: Godot --headless --path . -s res://tests/shed_stranger_test.gd

var failures: Array[String] = []
var save
var tracker
var world: Dictionary


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	var evening = load("res://scripts/evening.gd")
	var stranger_script = load("res://scripts/shed_stranger.gd")

	print("She is there, sees him and runs")
	_state([])
	save.state.pending_spawn = "from_map"
	var garden = await _open("CommunityGarden")
	var stranger = garden.get_node("ShedStranger")
	check(stranger.woman != null and stranger.woman.position.distance_to(garden.SHED_SPOTS[1].pos) < 20.0, "a hooded woman stands at the photograph")
	check(not evening.is_night(), "it is still day")
	await _until(func(): return stranger._busy, 3.0)
	check(garden.scripted, "the scene has the character now")
	check(stranger.get_node_or_null("Suspense") != null and stranger.get_node("Suspense").stream.get_length() > stranger.TURN + 4.0, "the suspense sound plays, longer than the scene needs")
	check(root.get_node("/root/Music")._held > 8.0, "the music makes room for it")
	await create_timer(stranger.TURN + 0.5).timeout
	check(stranger.woman != null and stranger.woman.facing.y > 0.3 and stranger.woman.facing.x < 0.0, "she looks round at him")
	await _until(func(): return stranger.woman == null, 6.0)
	check(stranger.woman == null and world.get("shed_woman_seen", false) == true, "she is gone, and it is written down")
	await process_frame
	check(garden.find_child("ForestSpirit", true, false) != null, "something tall stands in the trees after her")
	await _talk_until(garden, func(): return not stranger._busy, 14.0)
	check(garden.find_child("ForestSpirit", true, false) == null, "and is gone")
	check(not garden.scripted and garden.camera.is_current(), "he has the scene and the view back")
	check(evening.is_night() and garden.has_node("NightTint"), "night has fallen")
	check(_step() == "Return the old watering can", "the can is still to return (%s)" % _step())

	print("The bench waits for tomorrow")
	garden._look_in_shed("photo")
	await _talk_until(garden, func(): return not garden._shed_busy, 3.0)
	check(not world.get("shed_photo_seen", false), "it is too dark to look at the photograph")
	garden._use_shed()
	await _talk_until(garden, func(): return not garden._shed_busy, 3.0)
	check(world.get("shed_can_returned", false) == true and _step() == "Tell Amelia what you saw", "the can is back, and Amelia is next (%s)" % _step())
	check(load("res://scripts/map_access.gd").marked_places() == ["home"], "the map marks home")
	_close(garden)
	garden = await _open("CommunityGarden")
	check(garden.get_node("ShedStranger").woman == null, "she is not there again")
	_close(garden)

	print("Amelia")
	var room = await _open("BedroomUpstairs")
	room._do_action("sleep")
	await _talk_until(room, func(): return not room.scene_dialogue.is_open, 3.0)
	check(not world.get("shed_night_over", false) and not room.scripted, "he cannot sleep before he has told her")
	_close(room)
	var home = await _open("HomeFloor1")
	await create_timer(0.5).timeout
	var at_home = home.get_node("AmeliaAtHome")
	check(at_home.doing == "waiting" and at_home.figure.visible, "she has waited up (%s)" % at_home.doing)
	check(home.get_node("TalkMarks").marks.has("amelia"), "with a mark over her")
	home.player.position = home.click_walker.nearest_open(at_home.figure.position + Vector2(0, 60)) if home.click_walker.has_method("nearest_open") else at_home.figure.position + Vector2(0, 60)
	home._do_action("shed_tell")
	await _talk_until(home, func(): return world.get("shed_woman_told", false) == true and not home.scripted, 10.0)
	check(_step() == "Get some sleep", "then to bed (%s)" % _step())
	await create_timer(0.5).timeout
	check(not at_home.figure.visible and not home.get_node("AmeliaCompanion").figure.visible and home.get_node("TalkMarks").marks.is_empty(), "she has gone up")
	_close(home)
	room = await _open("BedroomUpstairs")
	room._do_action("sleep")
	await _talk_until(room, func(): return world.get("shed_night_over", false) == true and not room.scripted, 20.0)
	check(world.get("shed_night_over", false) == true and not evening.is_night(), "morning")
	check(load("res://scripts/amelia_at_home.gd").activity({"order": ["mixing"]}) == "", "Amelia has gone ahead")
	_close(room)

	print("The two of them at the bench")
	garden = await _open("CommunityGarden")
	await create_timer(0.5).timeout
	check(garden.get_node("AmeliaCompanion").figure.visible, "Amelia is with him in the garden")
	check(_step() == "Look through the old gardening things", "the objective is the bench (%s)" % _step())
	for kind in ["journal", "photo", "flower"]:
		garden._look_in_shed(kind)
		await _talk_until(garden, func(): return not garden._shed_busy, 8.0)
	check(save.state.completed_missions.has("EV-MQ-003") and _step() == "Ask the elder about the Hales", "then the elder (%s)" % _step())
	var said := JSON.stringify(garden.SHED_DONE_TALK)
	check(said.contains("Who were the Hales?") and said.contains("woman in the hood") and said.contains("Elder Ashby"), "they wonder who the family and the woman are, and where to ask")
	_close(garden)

	print("The marks")
	var town = await _open("TownSquare")
	await create_timer(0.3).timeout
	var marks = town.get_node("TalkMarks")
	check(marks.marks.has("elder_ashby") and marks.marks.elder_ashby.colour == marks.GOLD, "a gold mark over the elder")
	check(marks.marks.has("daniel_foster") == (town.find_child("Person_daniel_foster", true, false) != null) , "and over whoever has a side quest to give (%s)" % [marks.marks.keys()])
	world["elder_spoken"] = true
	await create_timer(0.1).timeout
	check(not marks.marks.has("elder_ashby") and marks.marks.has("rose_west") and marks.marks.has("townsman_business"), "after him, over Rose and the Townsman (%s)" % [marks.marks.keys()])
	_close(town)
	var people: Dictionary = {}
	for person in JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json")).people:
		people[person.id] = true
	var missions: Dictionary = root.get_node("/root/GameData").missions
	var bad := []
	for id in missions:
		for step in missions[id].get("objective_steps", []):
			for who in step.get("talk", {}):
				if who != "amelia" and not people.has(who):
					bad.append(who)
	check(bad.is_empty(), "every person an objective marks is in the game (%s)" % [bad])

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _state(flags: Array) -> void:
	save.state = save.new_game_state()
	world = save.state.world_state
	for flag in ["house_task", "opening_stage"]:
		world[flag] = "done"
	for flag in ["boxes_moved", "our_new_home_done", "first_evening", "supper_done", "first_night_done", "garden_asked", "cafe_welcome_done", "garden_plot_watered", "garden_quest_given",
			"henry_shed_told", "garden_flowers_done", "mud_started", "mud_event_done", "shed_opened", "garden_decorated"] + flags:
		world[flag] = true
	save.state.cutscenes_viewed = ["CS-003"]
	save.state.completed_missions = ["M01", "M02", "M03", "EV-MQ-002"]
	save.state.inventory = {"watering_can": 1}
	tracker.update()


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


func _open(scene_name: String):
	var scene = load("res://scenes/%s.tscn" % scene_name).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame
	return scene


func _close(scene) -> void:
	root.remove_child(scene)
	scene.free()
	current_scene = null


func _until(done: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not done.call() and Time.get_ticks_msec() < end:
		await process_frame


## Clicks the talk and the viewers through until it is done.
func _talk_until(scene, done: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not done.call() and Time.get_ticks_msec() < end:
		for node in root.get_children():
			if "viewer" in node and node.viewer != null and node.viewer.visible:
				node.viewer.close()
		if scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		await process_frame
