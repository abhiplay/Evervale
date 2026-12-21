extends SceneTree
## Checks: a save from before the opening scene plays the opening once, a finished opening stays
## finished, and a test run saves to its own file rather than the player's.
## Run: Godot --headless --path . -s res://tests/save_migration_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")

	print("Old saves")
	var old_save := {"current_location": "home", "world_state": {}}
	var migrated: Dictionary = save._migrate(old_save)
	check(migrated.world_state.get("opening_stage", "") == "pending", "a save with no opening stage plays the opening")
	var finished: Dictionary = save._migrate({"world_state": {"opening_stage": "done"}})
	check(finished.world_state.get("opening_stage", "") == "done", "a finished opening stays finished")
	var finished_before_look: Dictionary = save._migrate({"world_state": {"opening_stage": "done"}})
	check(finished_before_look.world_state.get("house_task", "") == "active", "a finished opening from before the look-around starts it")

	print("Version 1 saves from the retired storyline")
	var v1: Dictionary = save._migrate({
		"version": 1,
		"completed_missions": ["M01", "M02", "M03", "M04", "M05"],
		"active_missions": ["M06"],
		"collected_clues": ["CLUE-PHOTO-01", "CLUE-KEY-01"],
		"cutscenes_viewed": ["CS-001", "CS-003", "CS-004"],
		"opened_items": {"hidden_box": true},
		"world_state": {"opening_stage": "done", "house_task": "done", "house_plank_found": true, "box_talk_done": true, "radio_217_heard": true},
	})
	check(v1.completed_missions == ["M01", "M02", "M03"], "missions M04 and later are dropped, M01 to M03 kept")
	check(v1.active_missions.is_empty(), "an active retired mission is dropped")
	check(v1.collected_clues.is_empty(), "CLUE-* clues are dropped")
	check(v1.cutscenes_viewed == ["CS-001", "CS-003"], "CS-004 is dropped, CS-001 and CS-003 kept")
	check(not v1.world_state.has("house_plank_found") and not v1.world_state.has("box_talk_done") and not v1.world_state.has("radio_217_heard"), "the retired flags are dropped")
	check(v1.world_state.get("house_task", "") == "done", "the look-around progress is kept")
	check(not v1.opened_items.has("hidden_box"), "the opened-box record is dropped")
	check(v1.version == 3 and v1.evidence.is_empty(), "the save is now version 3, with an empty evidence dict")
	var v2: Dictionary = save._migrate({"version": 2, "completed_missions": ["M04"]})
	check(v2.completed_missions == ["M04"] and v2.version == 3, "a version 2 save keeps its missions and becomes version 3")
	var v2c: Dictionary = save._migrate({"version": 2, "collected_clues": ["EV-CL-001"]})
	check(v2c.evidence.get("EV-CL-001", {}).get("status", "") == "discovered", "a v2 collected clue becomes a discovered record")
	var v3: Dictionary = save._migrate({"version": 3, "evidence": {"EV-PH-01": {"status": "examined", "points": ["can"], "hints": 0}}})
	check(v3.evidence["EV-PH-01"].status == "examined", "a version 3 save keeps its evidence")

	print("Test saves")
	check(save.save_path == "user://evervale_test_save.json", "a test run saves to its own file")
	check(save.save_path != "user://evervale_save.json", "a test run never saves to the player's file")
	var absolute_test := ProjectSettings.globalize_path("res://tests/save_migration_test.gd")
	check(ProjectSettings.localize_path(absolute_test) == "res://tests/save_migration_test.gd", "a test given by absolute path is recognised as a test")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
