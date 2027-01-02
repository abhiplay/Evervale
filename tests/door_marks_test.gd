extends SceneTree
## The mark over a door and the arrow before it (scripts/talk_marks.gd, exit_arrows.gd): when Henry is waiting in his café the town shows the way
## in, gold for the story and blue for a side quest, and nothing once he has been met or when nobody inside is wanted.
## Run: Godot --headless --path . -s res://tests/door_marks_test.gd

const EARLY := ["M01", "M02"]
var failures: Array[String] = []
var save
var tracker


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _open(path: String, done: Array, flags := []):
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	for flag in flags:
		save.state.world_state[flag] = true
	save.state.completed_missions = done.duplicate()
	tracker.update()
	var scene = load(path).instantiate()
	root.add_child(scene)
	for _i in 40:
		await physics_frame
		await process_frame
	return scene


func _doors(scene) -> Array:
	return scene.get_node("TalkMarks").marks.keys().filter(func(id): return id.begins_with("door:"))


func _arrows(scene) -> Array:
	return scene.get_node("ExitArrows").arrows.map(func(arrow): return arrow.to)


func _close(scene) -> void:
	scene.queue_free()
	await process_frame


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	var Marks = load("res://scripts/talk_marks.gd")

	print("Henry is in his café")
	var town = await _open("res://scenes/TownSquare.tscn", EARLY)
	check(tracker.current_step().get("destination", "") == "cafe", "the objective is at the café")
	check(town.find_child("Person_henry_collins", true, false) == null, "he is not in the square")
	check(_doors(town) == ["door:Cafe"] and town.get_node("TalkMarks").marks["door:Cafe"].colour == Marks.GOLD, "a gold mark hangs over the café door, and over no other")
	check(_arrows(town) == ["Cafe"], "one arrow lies on the floor, before the café (%s)" % [_arrows(town)])
	var arrow: Dictionary = town.get_node("ExitArrows").arrows[0]
	check(arrow.dir == Vector2.UP and arrow.pos.distance_to(Vector2(651, 482)) < 90.0, "it points in at the door")
	save.state.world_state["cafe_welcome_done"] = true
	save.state.completed_missions.append("M03")
	tracker.update()
	await create_timer(1.0).timeout
	check(_doors(town).is_empty() and _arrows(town).is_empty(), "both go once he has been met")
	await _close(town)

	print("In the café")
	var cafe = await _open("res://scenes/Cafe.tscn", EARLY)
	check(cafe.get_node("TalkMarks").marks.has("henry_collins") and _doors(cafe).is_empty(), "the mark is over Henry himself")
	await _close(cafe)

	print("When he is outside")
	town = await _open("res://scenes/TownSquare.tscn", EARLY + ["M03"], ["garden_asked", "garden_plot_watered", "garden_quest_given"])
	check(town.get_node("TalkMarks").marks.has("henry_collins") and _doors(town).is_empty() and _arrows(town).is_empty(), "the mark is over him, and the door has none")
	await _close(town)

	print("A side quest")
	save.state = save.new_game_state()
	town = await _open("res://scenes/TownSquare.tscn", EARLY + ["M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004"], ["side_test"])
	save.state.world_state["side_begun"] = ["S08"]
	await create_timer(1.0).timeout
	check(tracker.side_step("S08").get("destination", "") == "emporium" and _doors(town) == ["door:Emporium"], "the door George is behind has one")
	check(town.get_node("TalkMarks").marks.get("door:Emporium", {}).get("colour") == Marks.BLUE, "in blue")
	await _close(town)

	print("CHECKS FAILED: %d" % failures.size() if not failures.is_empty() else "ALL CHECKS PASSED")
	quit(mini(failures.size(), 1))
