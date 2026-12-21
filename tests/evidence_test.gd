extends SceneTree
## Checks the evidence system: data/evidence.json loads and validates, discover_evidence / examine_evidence /
## evidence_status are idempotent, clues keep working through add_clue, the evidence: and examined: mission conditions
## follow the status, signals fire once, and an old version 2 save with collected clues migrates to version 3.
## Run: Godot --headless --path . -s res://tests/evidence_test.gd

var failures: Array[String] = []
var changed_ids: Array = []
var notices: Array = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	var events = root.get_node("/root/HudEvents")
	var data = root.get_node("/root/GameData")
	var tracker = load("res://scripts/mission_tracker.gd")
	events.evidence_changed.connect(func(id): changed_ids.append(id))
	events.notification_requested.connect(func(text): notices.append(text))

	print("Data")
	check(data.evidence.has("EV-CL-004") and data.evidence.has("EV-PH-01"), "evidence.json has EV-CL-004 and EV-PH-01")
	var photo: Dictionary = data.evidence["EV-PH-01"]
	check(photo.kind == "photo" and photo.title == "The Hale family in the garden", "EV-PH-01 is the Hale family photograph")
	check(photo.back_symbol == "LEAF", "its back symbol is LEAF")
	check(photo.zoom_points.size() == 3, "it has three zoom points")
	var ids: Array = []
	for point in photo.zoom_points:
		ids.append(point.id)
		check(point.rect.size() == 4 and point.rect[0] + point.rect[2] <= 1.0 and point.rect[1] + point.rect[3] <= 1.0, "zoom point %s lies inside the picture" % point.id)
	check(ids == ["flower", "can", "girl"], "the zoom points are the flower, the can and the little girl")
	check(data.evidence["EV-CL-004"].kind == "clue" and data.evidence["EV-CL-004"].title == "Gardening journal", "EV-CL-004 is the gardening journal")
	for id in data.evidence:
		check(str(data.evidence[id].text_alternative) != "", "%s has a text alternative" % id)
	var errors: Array = data.validate()
	check(errors.is_empty(), "GameData.validate finds no problems " + str(errors))
	for id in data.evidence:
		var text := JSON.stringify(data.evidence[id])
		check(not text.contains("Mara") and not text.to_lower().contains("witch"), "%s names no one not yet earned" % id)

	print("Validator catches mistakes")
	var saved_evidence: Dictionary = data.evidence.duplicate(true)
	data.evidence["EV-BAD"] = {"id": "EV-BAD", "kind": "photo", "title": "x", "facts": [], "text_alternative": ""}
	data.missions["EV-TEST"] = {"starting_character": "", "completion_conditions": ["evidence:NOPE", "examined:EV-PH-01"]}
	var bad: Array = data.validate()
	check(_mentions(bad, "EV-BAD: evidence has no text alternative"), "a record without a text alternative is reported")
	check(_mentions(bad, "refers to unknown evidence") and not _mentions(bad, "examined:EV-PH-01' refers"), "a condition on an unknown evidence id is reported, a known one is not")
	data.evidence["EV-NOTE"] = {"id": "EV-NOTE", "kind": "photo", "title": "y", "text_alternative": "z"}
	data.clues["EV-NOTE"] = {"id": "EV-NOTE"}
	check(_mentions(data.validate(), "EV-NOTE: id is used by both a photo and a clue"), "an id shared by a photo and a clue is reported")
	data.evidence = saved_evidence
	data.clues.erase("EV-NOTE")
	data.missions.erase("EV-TEST")
	check(data.validate().is_empty(), "the data is clean again after the mistakes are removed")

	print("Discover")
	save.start_new_game()
	check(save.state.version == 3 and save.state.evidence.is_empty(), "a new game is version 3 with no evidence")
	check(save.evidence_status("EV-PH-01") == "", "unknown evidence has the empty status")
	changed_ids.clear()
	notices.clear()
	check(save.discover_evidence("EV-PH-01") == true, "discovering a photo is new")
	check(save.evidence_status("EV-PH-01") == "discovered", "its status is discovered")
	check(notices == ["Journal: The Hale family in the garden"], "the player is told: " + str(notices))
	check(changed_ids == ["EV-PH-01"], "evidence_changed fires once")
	check(not save.state.collected_clues.has("EV-PH-01"), "a photo does not go to collected_clues")
	check(save.discover_evidence("EV-PH-01") == false and notices.size() == 1 and changed_ids.size() == 1, "discovering again does nothing: no second notice or signal")
	check(save.discover_evidence("EV-NOPE") == false, "unknown evidence is refused")
	check(save.discover_evidence("EV-CL-004") == true and save.state.collected_clues.has("EV-CL-004"), "a clue also goes to collected_clues")
	check(notices.back() == "Journal: Gardening journal", "and is announced by its title")
	check(save.add_clue("EV-CL-004") == false and save.state.collected_clues.count("EV-CL-004") == 1, "add_clue after discover_evidence adds no duplicate")

	print("add_clue still works")
	check(save.add_clue("EV-CL-001") == true, "add_clue returns true when new")
	check(save.add_clue("EV-CL-001") == false and save.state.collected_clues.count("EV-CL-001") == 1, "and false the second time")
	check(save.evidence_status("EV-CL-001") == "discovered", "a clue from data/clues.json also gets an evidence record")
	check(notices.back() == "Journal: Strange footprints", "its notice is unchanged")

	print("Examine")
	check(save.examine_evidence("EV-NEVER") == false, "examining unknown evidence does nothing")
	changed_ids.clear()
	check(save.examine_evidence("EV-PH-01", "flower") == true, "examining a zoom point changes things")
	check(save.evidence_status("EV-PH-01") == "examined", "the photo is examined")
	check(save.evidence_points("EV-PH-01") == ["flower"], "the point is recorded")
	check(save.examine_evidence("EV-PH-01", "flower") == false, "the same point again changes nothing")
	check(save.examine_evidence("EV-PH-01") == false, "examining the examined photo changes nothing")
	check(save.examine_evidence("EV-PH-01", "can") == true and save.evidence_points("EV-PH-01") == ["flower", "can"], "a second point is added")
	check(changed_ids == ["EV-PH-01", "EV-PH-01"], "evidence_changed fires for each change only")
	save.state.evidence["EV-PH-01"].status = "connected"
	save.examine_evidence("EV-PH-01", "girl")
	check(save.evidence_status("EV-PH-01") == "connected", "examining never lowers a status")
	save.state.evidence["EV-PH-01"].status = "examined"

	print("Mission conditions")
	save.state.evidence.erase("EV-CL-004")
	check(not tracker.condition_met("evidence:EV-CL-004") and not tracker.condition_met("examined:EV-CL-004"), "undiscovered evidence meets neither condition")
	save.discover_evidence("EV-CL-004")
	check(tracker.condition_met("evidence:EV-CL-004") and not tracker.condition_met("examined:EV-CL-004"), "discovered meets evidence: but not examined:")
	check(tracker.condition_met("evidence:EV-PH-01") and tracker.condition_met("examined:EV-PH-01"), "examined meets both")
	save.examine_evidence("EV-CL-004")
	check(tracker.condition_met("examined:EV-CL-004"), "a clue becomes examined too")
	check("evidence" in data.CONDITION_KINDS and "examined" in data.CONDITION_KINDS, "both are known condition kinds")

	print("Saved and reloaded")
	save.save_game()
	save.load_game()
	check(save.evidence_status("EV-PH-01") == "examined" and save.evidence_points("EV-PH-01").has("can"), "evidence survives a reload")

	print("Migration of a version 2 save")
	var v2: Dictionary = save._migrate({"version": 2, "collected_clues": ["EV-CL-001", "EV-CL-002"], "world_state": {"opening_stage": "done"}})
	check(v2.version == 3, "it becomes version 3")
	check(v2.evidence.keys().size() == 2 and v2.evidence["EV-CL-001"].status == "discovered" and v2.evidence["EV-CL-002"].status == "discovered", "each collected clue is a discovered record")
	check(v2.evidence["EV-CL-001"].points == [] and v2.evidence["EV-CL-001"].hints == 0, "with no points and no hints")
	check(v2.collected_clues == ["EV-CL-001", "EV-CL-002"], "the collected clues are kept")
	var again: Dictionary = save._migrate(v2)
	check(again.evidence.size() == 2 and again.collected_clues.size() == 2, "migrating twice changes nothing")
	var v3: Dictionary = save._migrate({"version": 3, "collected_clues": ["EV-CL-001"], "evidence": {"EV-PH-01": {"status": "examined", "points": ["girl"], "hints": 1}}})
	check(v3.evidence.size() == 1 and v3.evidence["EV-PH-01"].points == ["girl"], "a version 3 save keeps its evidence and adds none")
	var bare: Dictionary = save._migrate({"version": 1})
	check(bare.evidence.is_empty() and bare.version == 3, "a bare old save gets an empty evidence dict")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _mentions(list: Array, text: String) -> bool:
	for entry in list:
		if str(entry).contains(text):
			return true
	return false
