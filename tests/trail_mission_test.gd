extends SceneTree
## Checks Signs on the Trail (EV-MQ-005): the data, the availability gates (EV-MQ-004 and clues EV-CL-001..003), the steps in
## order, the {symbols_seen} counter, the three marks in any order, completion needing every flag, the items and destination.
## Run: Godot --headless --path . -s res://tests/trail_mission_test.gd

const ID := "EV-MQ-005"
const PRIOR := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004"]
const CLUES := ["EV-CL-001", "EV-CL-002", "EV-CL-003"]
const SYMBOLS := ["trail_symbol_leaf_seen", "trail_symbol_fence_seen", "trail_symbol_lens_seen"]
const FLAGS := ["trail_symbol_leaf_seen", "trail_symbol_fence_seen", "trail_symbol_lens_seen", "woodland_west_open", "puzzle_pz001_solved", "trail_cache_opened"]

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
	check(data.missions.has(ID) and data.missions[ID].category == "main", "EV-MQ-005 is a main mission")
	var mission: Dictionary = data.missions[ID]
	check(mission.title == "Signs on the Trail", "its title")
	check(mission.availability_conditions == ["mission_complete:EV-MQ-004", "clue:EV-CL-001", "clue:EV-CL-002", "clue:EV-CL-003"], "availability: EV-MQ-004 and the three clues")
	var wanted: Array = []
	for f in FLAGS:
		wanted.append("flag:" + f)
	check(mission.completion_conditions == wanted, "completion: three symbols, the trunk cut, puzzle solved, cache opened")
	var untils: Array = []
	for step in mission.objective_steps:
		untils.append(str(step.until))
		check(data_destination_ok(str(step.get("destination", ""))), "step destination '%s' exists" % step.get("destination", ""))
	check(untils.has("flag:puzzle_pz001_solved") and untils.has("flag:trail_cache_opened") and untils.find("flag:puzzle_pz001_solved") < untils.find("flag:trail_cache_opened"), "the cache steps run solve then take")
	check(untils.find("flag:trail_symbol_lens_seen") < untils.find("flag:puzzle_pz001_solved"), "the marks come before the cache")
	var keys: Array = data.missions.keys()
	check(keys.find(ID) == keys.find("EV-MQ-004") + 1, "it is listed right after EV-MQ-004")
	var items = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	for item_id in ["trail_cache_key", "cabin_map_partial"]:
		check(items.has(item_id) and str(items[item_id].get("name", "")) != "" and FileAccess.file_exists(str(items[item_id].icon)), "item %s exists with a name and an icon" % item_id)
	check(items.trail_cache_key.name == "Trail Cache Key" and items.cabin_map_partial.name == "Partial cabin map", "item names")
	check(items.cabin_map_partial.get("view", []).size() == 1 and FileAccess.file_exists(str(items.cabin_map_partial.view[0].image)), "the map has a viewer image")

	print("Availability gates")
	_state(PRIOR.slice(0, 5), CLUES)
	tracker.update()
	check(tracker.active_mission() == "EV-MQ-004", "EV-MQ-004 is still on before it is complete")
	_state(PRIOR, [])
	tracker.update()
	check(tracker.active_mission() == "" and tracker.current_step().is_empty(), "no clues: EV-MQ-005 is not on")
	for missing in CLUES:
		_state(PRIOR, CLUES.filter(func(c): return c != missing))
		tracker.update()
		check(tracker.active_mission() == "", "without %s it is not on" % missing)
		for f in FLAGS:
			save.state.world_state[f] = true
		tracker.update()
		check(not save.state.completed_missions.has(ID), "without %s even all flags do not complete it" % missing)
	_state(PRIOR, CLUES)
	tracker.update()
	check(tracker.active_mission() == ID, "with EV-MQ-004 and all clues it is on")
	check(tracker.current_step().title == "Find the carved marks along the trail", "the first objective is the marks")

	print("Steps and counter")
	var world: Dictionary = save.state.world_state
	check("(0 of 3" in tracker._fill(tracker.current_step().description), "no marks yet: 0 of 3")
	check(not tracker._fill(tracker.current_step().description).contains("{"), "the counter fills in")
	world["trail_symbol_lens_seen"] = true
	tracker.update()
	check("(1 of 3" in tracker._fill(tracker.current_step().description) and tracker.current_step().title == "Find the carved marks along the trail", "lens first: 1 of 3, still the marks")
	world["trail_symbol_leaf_seen"] = true
	tracker.update()
	check("(2 of 3" in tracker._fill(tracker.current_step().description) and tracker.current_step().title == "Find the carved marks along the trail", "then leaf: 2 of 3")
	world["trail_symbol_fence_seen"] = true
	tracker.update()
	check(tracker.current_step().title == "Find a saw", "all three marks: the trunk needs a saw")
	world["old_saw_found"] = true
	tracker.update()
	check(tracker.current_step().title == "Cut through the fallen trunk", "with the saw: cut the trunk")
	world["woodland_west_open"] = true
	tracker.update()
	check(tracker.current_step().title == "Open the trail cache", "all three marks: open the cache")
	check(tracker.current_step().destination == "woodland_w03", "the destination is the trail")
	world["puzzle_pz001_solved"] = true
	tracker.update()
	check(tracker.current_step().title == "Take what the cache holds", "solved: take what it holds")
	check(not save.state.completed_missions.has(ID), "not complete until the cache is emptied")
	world["trail_cache_opened"] = true
	tracker.update()
	check(save.state.completed_missions.has(ID) and save.state.completed_missions.count(ID) == 1, "complete once")
	check(notes.count("Completed: Signs on the Trail") == 1, "one completion notice")
	tracker.update()
	check(save.state.completed_missions.count(ID) == 1 and notes.count("Completed: Signs on the Trail") == 1, "updating again changes nothing")
	check(tracker.active_mission() == "EV-MQ-006", "The Cabin on the Map follows it")

	print("Each flag is needed, any order of symbols")
	for missing in FLAGS:
		_state(PRIOR, CLUES)
		for f in FLAGS:
			if f != missing:
				save.state.world_state[f] = true
		tracker.update()
		check(not save.state.completed_missions.has(ID), "without %s it is not complete" % missing)
		save.state.world_state[missing] = true
		tracker.update()
		check(save.state.completed_missions.has(ID), "with %s too it is complete" % missing)
	var orders := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
	for order in orders:
		_state(PRIOR, CLUES)
		for i in order:
			save.state.world_state[SYMBOLS[i]] = true
			save.state.world_state["old_saw_found"] = true
			save.state.world_state["woodland_west_open"] = true
			tracker.update()
		check(tracker.current_step().title == "Open the trail cache", "marks in order %s reach the cache step" % str(order))
		check(tracker._fill("{symbols_seen}") == "3", "and count 3")

	print("Counter ignores the other flags")
	_state(PRIOR, CLUES)
	save.state.world_state["puzzle_pz001_solved"] = true
	save.state.world_state["trail_cache_opened"] = true
	check(tracker._fill("{symbols_seen}") == "0", "no marks seen counts 0 whatever else is set")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func data_destination_ok(destination: String) -> bool:
	var destinations = JSON.parse_string(FileAccess.get_file_as_string("res://data/destinations.json"))
	return destination == "" or destinations.has(destination)


func _state(done: Array, clues: Array) -> void:
	save.state = save.new_game_state()
	for id in done:
		save.state.completed_missions.append(id)
	for clue in clues:
		save.state.collected_clues.append(clue)
	save.state.world_state["opening_stage"] = "done"
	notes.clear()
