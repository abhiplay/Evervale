extends SceneTree
## Henry's quest talk: a '?' over him while the conversation is on offer, the map-pin notice and objective change wait for
## the dialogue to close, and a second talk in the same visit is a short reminder.
## Run: Godot --headless --path . -s res://tests/fix_henry_test.gd

var failures: Array[String] = []
var save
var notes: Array = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	root.get_node("/root/HudEvents").notification_requested.connect(func(t): notes.append(t))
	var objectives: Array = []
	root.get_node("/root/HudEvents").objective_changed.connect(func(t, _d, _x): objectives.append(t))

	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.completed_missions = ["M01", "M02", "M03"]
	var town = await _open("res://scenes/TownSquare.tscn")
	check(not town.get_node("TalkMarks").marks.has("henry_collins"), "no marker before the quest is given")
	_close(town)

	for flag in ["garden_asked", "garden_plot_watered"]:
		save.state.world_state[flag] = true
	save.state.world_state["garden_quest_given"] = true
	town = await _open("res://scenes/TownSquare.tscn")
	check(town.get_node("TalkMarks").marks.has("henry_collins"), "a marker floats over Henry while his quest talk is on offer")
	var henry: Dictionary = {}
	for item in town.interactables:
		if item.id == "henry_collins":
			henry = item
	var first_lines: Array = henry.lines.duplicate()
	town.player.position = henry.pos + Vector2(0, 30)
	town._update_nearby()
	objectives.clear()
	notes.clear()
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	town._unhandled_input(press)
	for i in 4:
		await process_frame
	check(town.scene_dialogue.is_open, "the conversation is on screen")
	check(save.state.world_state.get("henry_shed_told", false) == true, "the flag is written at once (it is saved)")
	check(notes.count("Map pin added: Community Garden") == 0, "no map-pin notice while the dialogue is open")
	var before := objectives.size()
	for i in 4:
		await process_frame
	check(objectives.size() == before, "no objective change while the dialogue is open")
	check(not town.get_node("TalkMarks").marks.has("henry_collins"), "the marker is gone once he has told them")
	var guard := 0
	while town.scene_dialogue.is_open and guard < 60:
		town._unhandled_input(press)
		await process_frame
		guard += 1
	for i in 4:
		await process_frame
	check(notes.count("Map pin added: Community Garden") == 1, "the notice comes after the dialogue closes, once")
	check(objectives.size() > before, "the objective changes after the dialogue closes")

	town._unhandled_input(press)
	await process_frame
	check(town.scene_dialogue.is_open, "talking again opens a conversation")
	check(henry.lines != first_lines and henry.lines.size() == 1, "the second talk is the short reminder, not the whole tip")
	guard = 0
	while town.scene_dialogue.is_open and guard < 60:
		town._unhandled_input(press)
		await process_frame
		guard += 1
	for i in 3:
		await process_frame
	check(notes.count("Map pin added: Community Garden") == 1, "the reminder does not repeat the notice")
	_close(town)

	town = await _open("res://scenes/TownSquare.tscn")
	check(town.find_child("Person_henry_collins", true, false) == null, "on the next visit Henry is back in his café")
	_close(town)

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _open(path: String) -> Node:
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	return scene


func _close(scene: Node) -> void:
	scene.get_parent().remove_child(scene)
	scene.free()
