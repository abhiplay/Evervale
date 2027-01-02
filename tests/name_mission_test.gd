extends SceneTree
## Checks A Name from the Past (EV-MQ-004): the data, the availability after EV-MQ-003, the objective steps in order (any
## order of play), the {favours_done}/{memories_heard} counters, completion only when every condition holds, the reward node
## granting +10 once (flag-first, survives a reload), and GameData's checks of favours.json / rumours.json.
## Run: Godot --headless --path . -s res://tests/name_mission_test.gd

const ID := "EV-MQ-004"
const CONDITIONS := ["elder_spoken", "hale_path_done", "memories_heard", "memory_lapse_seen", "silas_asked", "board_read", "cabin_lead_known"]

var failures: Array[String] = []
var save
var tracker
var data
var notes: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	data = root.get_node("/root/GameData")
	tracker = load("res://scripts/mission_tracker.gd")
	root.get_node("/root/HudEvents").notification_requested.connect(func(text: String): notes.append(text))
	check(save.save_path == save.TEST_SAVE_PATH, "the test saves to the test file")

	print("Data")
	check(data.validate().is_empty(), "the story data validates: %s" % str(data.validate()))
	check(data.missions.has(ID) and data.missions[ID].category == "main", "EV-MQ-004 is a main mission")
	var mission: Dictionary = data.missions[ID]
	check(mission.title == "A Name from the Past", "its title")
	check(mission.availability_conditions == ["mission_complete:EV-MQ-003"], "it follows EV-MQ-003")
	var wanted: Array = []
	for c in CONDITIONS:
		wanted.append("flag:" + c)
	check(mission.completion_conditions == wanted, "its completion conditions are the seven flags")
	var untils: Array = []
	for step in mission.objective_steps:
		untils.append(str(step.until))
	check(untils.size() == 7 and untils[0] == "flag:elder_spoken" and untils[1] == "flag:hale_path_done" and untils[2] == "flag:memories_heard" \
		and untils[3] == "flag:memory_lapse_seen" and untils[4] == "flag:silas_asked" and untils[5] == "flag:board_read" and untils[6] == "flag:cabin_lead_known", "objective steps run in the contract order")
	check(data.missions.keys().find(ID) > data.missions.keys().find("EV-MQ-003"), "it is listed after EV-MQ-003")

	print("Not on before EV-MQ-003 is complete")
	_state(["M01", "M02", "M03", "EV-MQ-002"])
	tracker.update()
	check(tracker.active_mission() == "EV-MQ-003", "EV-MQ-003 is on")
	save.state.world_state["elder_spoken"] = true
	tracker.update()
	check(not save.state.completed_missions.has(ID), "early progress does not complete it")

	print("On after EV-MQ-003")
	_state(["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"])
	tracker.update()
	check(tracker.active_mission() == ID, "A Name from the Past is on")
	check(tracker.current_step().title == "Ask the elder about the Hales", "the first objective is the elder")
	var world: Dictionary = save.state.world_state

	print("Steps in order, counters filled")
	world["elder_spoken"] = true
	tracker.update()
	check(tracker.current_step().title == "Learn what the village remembers", "then the village's memory")
	check(tracker.current_step().description.contains("{") and not tracker._fill(tracker.current_step().description).contains("{"), "the counters fill in")
	check("(0 of 2)" in tracker._fill(tracker.current_step().description), "no favours yet: 0 of 2")
	world["favour_fav_message_done"] = true
	check("(1 of 2)" in tracker._fill(tracker.current_step().description), "one favour: 1 of 2")
	world["favour_fav_lamp_done"] = true
	check("(2 of 2)" in tracker._fill(tracker.current_step().description), "two favours: 2 of 2")
	world["hale_path_done"] = true
	tracker.update()
	check(tracker.current_step().title == "Hear what the residents remember", "then the residents' memories")
	check("(0 of 2" in tracker._fill(tracker.current_step().description), "no memories yet")
	world["memory_henry_heard"] = true
	world["memory_rose_heard"] = true
	check("(2 of 2" in tracker._fill(tracker.current_step().description), "two memories: 2 of 2")
	world["memories_heard"] = true
	tracker.update()
	check(tracker.current_step().title == "Hear what the residents remember" and "Barnaby" in tracker.current_step().description, "the Townsman is still to be heard")
	world["memory_lapse_seen"] = true
	tracker.update()
	check(tracker.current_step().title == "Ask at the College", "then the professor")
	world["silas_asked"] = true
	tracker.update()
	check(tracker.current_step().title == "Look at the village noticeboard", "then the noticeboard")
	world["board_read"] = true
	tracker.update()
	check(tracker.current_step().title == "Learn where Arthur's cabin was", "then the cabin lead")
	check(not save.state.completed_missions.has(ID), "not complete until the cabin lead is known")

	print("Completion")
	world["cabin_lead_known"] = true
	tracker.update()
	check(save.state.completed_missions.has(ID) and save.state.completed_missions.count(ID) == 1, "all seven flags complete it once")
	check(notes.count("Completed: A Name from the Past") == 1, "one completion notice")
	check(tracker.active_mission() == "", "no main mission is on after it")
	tracker.update()
	check(save.state.completed_missions.count(ID) == 1, "updating again lists it once")

	print("Any order, and each flag is needed")
	for missing in CONDITIONS:
		_state(["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"])
		for c in CONDITIONS:
			if c != missing:
				save.state.world_state[c] = true
		tracker.update()
		check(not save.state.completed_missions.has(ID), "without %s it is not complete" % missing)
		save.state.world_state[missing] = true
		tracker.update()
		check(save.state.completed_missions.has(ID), "with %s too it is complete" % missing)
	_state(["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"])
	for c in ["cabin_lead_known", "board_read", "silas_asked", "memory_lapse_seen", "memories_heard", "hale_path_done", "elder_spoken"]:
		save.state.world_state[c] = true
	tracker.update()
	check(save.state.completed_missions.has(ID), "the flags in reverse order complete it too")

	print("Reward node: once, flag-first")
	var node = load("res://scripts/name_from_past.gd").new()
	root.add_child(node)
	_state(["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"])
	check(not node.grant_reward(), "nothing before the mission is complete")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == 0 and not save.state.world_state.has("name_from_past_rewarded"), "no trust, no flag yet")
	for c in CONDITIONS:
		save.state.world_state[c] = true
	check(not node.grant_reward(), "all flags but the mission not yet updated: nothing")
	tracker.update()
	var before := int(save.state.character_trust.get("amelia_bennett", 0))
	check(node.grant_reward(), "once complete the reward is granted")
	check(save.state.world_state.get("name_from_past_rewarded", false) == true, "its flag is written")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == before + 10, "Amelia's trust is up by 10")
	check(not node.grant_reward() and int(save.state.character_trust.get("amelia_bennett", 0)) == before + 10, "a second call grants nothing")
	node.free()
	var again = load("res://scripts/name_from_past.gd").new()
	root.add_child(again)
	await process_frame
	await process_frame
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == before + 10, "a reloaded scene (a new node) grants nothing again")
	again.free()
	_state(["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"])
	for c in CONDITIONS:
		save.state.world_state[c] = true
	tracker.update()
	var late = load("res://scripts/name_from_past.gd").new()
	root.add_child(late)
	check(save.state.world_state.get("name_from_past_rewarded", false) == true, "completed elsewhere, the reward comes when the node enters a scene")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == 10, "exactly +10")
	late.free()

	print("Data file checks")
	for file_name in ["favours.json", "rumours.json"]:
		var path: String = "res://data/" + file_name
		if FileAccess.file_exists(path):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
			check(typeof(parsed) == TYPE_DICTIONARY, "%s parses to an object" % file_name)
		else:
			print("  note %s is not present yet; GameData skips it" % file_name)
	var errors: Array[String] = []
	data._validate_list_file("no_such_file.json", "x", errors)
	check(errors.is_empty(), "an absent file is skipped")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _state(done: Array) -> void:
	save.state = save.new_game_state()
	for id in done:
		save.state.completed_missions.append(id)
	save.state.world_state["opening_stage"] = "done"
	notes.clear()
