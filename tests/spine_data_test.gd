extends SceneTree
## Checks the data spine of P4 to P8 (docs/FULL_GAME_BUILD_PLAN.md sections 3.3 and 4): the missions EV-MQ-006 to 011 follow each
## other to the end on the conditions their phases will set, the chapter follows the mission, everything a mission names exists
## (destinations, clues, items, flags), the evidence, puzzles and places are complete, and SaveSystem.set_evidence_status only
## ever raises a status. Run: Godot --headless --path . -s res://tests/spine_data_test.gd

const ACT_ONE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005"]
const SPINE := ["EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010", "EV-MQ-011"]
## The chapter while each mission is on (EV-MQ-007 stays in chapter 2).
const CHAPTERS := {"EV-MQ-006": 2, "EV-MQ-007": 2, "EV-MQ-008": 3, "EV-MQ-009": 4, "EV-MQ-010": 5, "EV-MQ-011": 6}
const PLANTS := ["plant_hearthroot", "plant_twinheart", "plant_emberveil", "plant_clearwort", "plant_lanternlily"]
const ITEMS := ["cabinet_key", "silas_notebook", "letter_unsent", "lantern", "rope", "stone", "fishing_rod", "locket", "child_drawing", "specimen_list", "apple", "honey_jar"]
const PUZZLES := {
	"EV-PZ-002": ["ph01", "ph02", "ph03", "ph04", "ph05"],
	"EV-PZ-003": ["h9", "m15"],
	"EV-PZ-004": ["moon", "leaf", "wave"],
	"EV-PZ-005": ["clearwort", "twinheart", "hearthroot", "emberveil", "lanternlily"],
	"EV-PZ-006-A": ["cloak", "fabric"],
	"EV-PZ-006-B": ["locket", "girl"],
	"EV-PZ-006-C": ["silas_papers", "she_lived"],
	"EV-PZ-007": ["hearthroot", "twinheart", "emberveil", "clearwort", "lanternlily"],
}

var failures: Array[String] = []
var save
var data
var tracker
var P
var notes: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## A save at the end of Act I.
func _act_one_done() -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.completed_missions = ACT_ONE.duplicate()


## Makes a condition hold the way its phase will: a flag, an item, a clue, an opened item or a visit.
func _meet(condition: String) -> void:
	var kind := condition.get_slice(":", 0)
	var value := condition.substr(kind.length() + 1)
	match kind:
		"flag":
			save.state.world_state[value] = true
		"item":
			save.state.inventory[value] = 1
		"clue":
			save.add_clue(value)
		"opened":
			save.state.opened_items[value] = true
		"visited":
			tracker.note_visit(value)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	data = root.get_node("/root/GameData")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	var events = root.get_node("/root/HudEvents")
	events.notification_requested.connect(func(text: String): notes.append(text))
	var changed: Array[String] = []
	events.evidence_changed.connect(func(id): changed.append(id))

	print("The data validates")
	check(data.validate().is_empty(), "GameData.validate() finds no problem %s" % str(data.validate()))
	check(tracker.main_mission_ids() == ACT_ONE + SPINE, "the main missions run M01 to EV-MQ-011 in order")
	if tracker.main_mission_ids() != ACT_ONE + SPINE:
		_finish()
		return

	print("What the missions name exists")
	var destinations := _json("res://data/destinations.json")
	var items := _json("res://data/items.json")
	var clue_ok := true
	for id in SPINE:
		var mission: Dictionary = data.missions[id]
		var until: Array = mission.objective_steps.map(func(s): return s.until)
		var missing: Array = mission.completion_conditions.filter(func(c): return not until.has(c))
		check(missing.is_empty() and until.size() == mission.completion_conditions.size(), "%s: its steps and its completion are the same conditions %s" % [id, missing])
		check(mission.objective_steps.all(func(s): return destinations.has(s.get("destination", "")) and s.title != "" and s.description != ""), "%s: every step has words and a known destination" % id)
		for condition in until:
			var value: String = condition.substr(condition.find(":") + 1)
			if condition.begins_with("clue:"):
				clue_ok = clue_ok and data.clues.has(value) and data.evidence.has(value)
			elif condition.begins_with("item:") or condition.begins_with("opened:"):
				clue_ok = clue_ok and items.has(value)
		check(str(mission.journal_update) != "" and str(mission.short_description) != "", "%s: journal and short description" % id)
	check(clue_ok, "every clue and item a step waits for is defined")

	print("The chain, from a save at the end of Act I")
	_act_one_done()
	tracker.update()
	check(tracker.active_mission() == "EV-MQ-006" and save.state.version == 3, "it picks up EV-MQ-006 with no migration")
	check(tracker.current_step().title == "Open the Hale cabin", "its first objective shows")
	for id in SPINE:
		check(tracker.active_mission() == id and int(save.state.current_chapter) == CHAPTERS[id], "%s is on, in chapter %d" % [id, CHAPTERS[id]])
		for step in data.missions[id].objective_steps:
			if tracker.current_step().get("until", "") != step.until:
				check(false, "%s: the step '%s' comes in its turn" % [id, step.title])
			_meet(step.until)
			tracker.update()
		check(save.state.completed_missions.has(id), "%s completes on its last step, not before" % id)
	check(tracker.active_mission() == "", "nothing follows EV-MQ-011")
	check(notes.filter(func(n): return n.begins_with("Completed: ")).size() == SPINE.size(), "one Completed notice each")

	print("The chapter")
	save.state = save.new_game_state()
	tracker.update()
	check(int(save.state.current_chapter) == 1, "Act I stays in chapter 1")
	_act_one_done()
	save.state.current_chapter = 5
	tracker.update()
	check(int(save.state.current_chapter) == 5, "the chapter never goes back")
	_act_one_done()
	tracker.update()
	save.state = save.new_game_state()
	save.load_game()
	check(int(save.state.current_chapter) == 2, "the new chapter is saved")
	var chapters: Dictionary = _json("res://data/hud.json").chapters
	for number in range(1, 7):
		check(str(chapters.get(str(number), "")) != "", "chapter %d has a title" % number)

	print("{plants_found}")
	save.state = save.new_game_state()
	check(tracker._fill("{plants_found}") == "0", "none at first")
	save.state.inventory[PLANTS[0]] = 1
	save.state.inventory[PLANTS[3]] = 2
	save.state.inventory["rope"] = 1
	check(tracker._fill("({plants_found} of 5)") == "(2 of 5)", "it counts kinds of plant, not other items")
	for plant in PLANTS:
		save.state.inventory[plant] = 1
	check(tracker._fill("{plants_found}") == "5", "all five")

	print("Items")
	for id in ITEMS + PLANTS:
		var item: Dictionary = items.get(id, {})
		check(str(item.get("name", "")) != "" and str(item.get("description", "")) != "" and ResourceLoader.exists(str(item.get("icon", ""))), "%s has a name, a description and an icon" % id)
		for view in item.get("view", []):
			check((view.type == "letter" and str(view.text) != "") or (view.type == "image" and ResourceLoader.exists(view.image)), "%s: its view has something to show" % id)
	check(items.get("silas_notebook", {}).get("view", []).size() == 5, "the notebook has five pages")
	check(items.get("specimen_list", {}).get("view", []).size() > 0 and ["Clearwort", "Twinheart", "Hearthroot", "Emberveil", "Lantern lily"].all(func(n): return JSON.stringify(items.specimen_list.view).contains(n)), "the specimen list names the five plants")

	print("Evidence")
	for id in ["EV-PH-02", "EV-PH-03", "EV-PH-04", "EV-PH-05"]:
		var photo: Dictionary = data.evidence.get(id, {})
		check(photo.get("kind", "") == "photo" and ResourceLoader.exists(str(photo.get("front", ""))) and ResourceLoader.exists(str(photo.get("back", ""))), "%s has both faces" % id)
		check(photo.get("zoom_points", []).size() == (4 if id == "EV-PH-03" else 2) and str(photo.get("back_note", "")) != "" and photo.get("facts", []).size() > 0, "%s has facts, a back note and its zoom points" % id)
	check(str(data.evidence.get("EV-PH-04", {}).get("back_note", "")).contains("moon, leaf, wave"), "EV-PH-04's back carries the clue to the river stones")
	for id in ["EV-CL-005", "EV-CL-006", "EV-CL-007", "EV-CL-008"]:
		check(data.clues.has(id) and data.evidence.get(id, {}).get("kind", "") == "clue" and data.clues[id].title == data.evidence[id].title, "%s has a card and a record with the same title" % id)

	print("Puzzles")
	# Act I's own trail flags must not leak into the later locks (they share the ids leaf and fence).
	save.state = save.new_game_state()
	for mark in ["leaf", "fence", "lens"]:
		save.state.world_state["trail_symbol_%s_seen" % mark] = true
	for id in PUZZLES:
		var def: Dictionary = P.definition(id)
		check(def.get("answer", []) == PUZZLES[id], "%s has its answer" % id)
		if def.is_empty():
			continue
		check(def.symbols != def.answer, "%s: the symbols are not shown in the answer's order" % id)
		check(def.symbols.all(func(s): return str(def.names.get(s, "")) != "" and str(def.places.get(s, "")) != ""), "%s: every symbol has a name and a place" % id)
		check(def.hints.size() == 3 and ["title", "prompt", "accessibility_text", "solved_text", "solved_notice", "alt_tail", "solved_flag"].all(func(k): return str(def.get(k, "")) != ""), "%s: three hints and all its texts" % id)
		check(P.reveal_alternative(id).size() == 2, "%s: Act I's trail marks do not appear in its description" % id)
		check(P.attempt(id, def.answer).ok and save.state.world_state.get(def.solved_flag, false) == true, "%s: the answer sets %s" % [id, def.solved_flag])
	check(P.definition("EV-PZ-001").answer == ["leaf", "fence", "lens"], "EV-PZ-001 is unchanged")

	print("Places and cutscenes")
	for id in ["hale_cabin", "old_bridge", "woodland_deep", "hidden_garden", "ancient_garden"]:
		check(destinations.has(id) and data.locations.has(destinations[id].world) and destinations[id].reached_in.size() > 0, "destination %s is on the map" % id)
	var cabin: Dictionary = data.locations.forest_cabin
	check(cabin.name == "Hale Cabin" and cabin.scene == "res://scenes/woodland/W06.tscn" and not cabin.has("unlock_when"), "the map's cabin is the Hale Cabin, open, at W06")
	check(_json("res://data/woodland/W06.json").spawns.has(cabin.get("spawn", "")), "and its spawn exists there")
	for number in range(11, 18):
		check(data.cutscenes.has("CS-0%d" % number), "CS-0%d is registered" % number)

	print("set_evidence_status")
	save.state = save.new_game_state()
	changed.clear()
	check(not save.set_evidence_status("EV-PH-01", "connected") and save.state.evidence.is_empty(), "undiscovered evidence is left alone")
	save.discover_evidence("EV-PH-01")
	changed.clear()
	check(save.set_evidence_status("EV-PH-01", "connected") and save.evidence_status("EV-PH-01") == "connected" and changed == ["EV-PH-01"], "it raises the status and says so once")
	check(not save.set_evidence_status("EV-PH-01", "connected") and not save.set_evidence_status("EV-PH-01", "examined"), "the same or a lower status changes nothing")
	check(not save.set_evidence_status("EV-PH-01", "nonsense") and save.evidence_status("EV-PH-01") == "connected" and changed.size() == 1, "an unknown status is refused")
	save.state = save.new_game_state()
	save.load_game()
	check(save.evidence_status("EV-PH-01") == "connected", "the status is saved")
	_finish()


func _finish() -> void:
	save.state = save.new_game_state()
	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
