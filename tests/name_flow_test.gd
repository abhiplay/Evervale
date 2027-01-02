extends SceneTree
## Plays the whole of A Name from the Past (EV-MQ-004) across the real scenes (Town Square, Café), once through each way
## of earning the village's trust, each on its own save: the favours road (Townsman's lamp, Henry's note to Rose) and the
## journal road (Arthur's wife's journal, then Rose). Each step checks the objective moves on; the memories, the first memory
## lapse, the noticeboard and the cabin lead are all reached; the mission completes exactly once with +10 on Amelia's
## affinity; going back into the scenes repeats nothing; and no player-facing text names Mara, the Witch, the Hollow or the
## Unremembered. The parts have their own tests; this one proves they fit together.
## Run: Godot --headless --path . -s res://tests/name_flow_test.gd

const LEAD_NOTICE := "Map note: Arthur Hale's cabin, north of the old fence"
const DONE_NOTICE := "Completed: A Name from the Past"

var failures: Array[String] = []
var save
var tracker
var notes: Array[String] = []
var seen_text := ""
var press := InputEventAction.new()


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	root.get_node("/root/HudEvents").notification_requested.connect(func(text: String): notes.append(text))
	press.action = "interact"
	press.pressed = true

	await _favours_road()
	await _journal_road()
	_reveal_rules()

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## Path A: two favours (the lamp and Henry's note), no journal.
func _favours_road() -> void:
	print("=== Road one: two favours ===")
	_settled()
	var world: Dictionary = save.state.world_state
	var amelia_before := int(save.state.character_trust.get("amelia_bennett", 0))
	check(tracker.active_mission() == "EV-MQ-004", "A Name from the Past is on")
	check(_step() == "Ask the elder about the Hales", "the objective is the elder (%s)" % _step())
	check(not world.get("shed_journal_read", false), "the journal is not read on this road")

	var town = await _open("res://scenes/TownSquare.tscn")
	await _talk(town, "elder_ashby")
	check(world.get("elder_spoken", false) == true, "the elder's first talk sets elder_spoken")
	check(_step() == "Learn what the village remembers" and _desc().contains("0 of 2"), "the objective is the favours or the journal, 0 of 2 (%s)" % _desc())

	print("The Townsman: the first memory lapse")
	await _talk(town, "townsman_business")
	check(world.get("memory_townsman_heard", false) == true and world.get("memory_lapse_seen", false) == true, "the Townsman's talk sets his memory and the memory lapse")
	check(not world.get("memories_heard", false), "one voice is not a contradiction yet")
	check(world.get("fav_lamp_given", false) == true, "he asks for the lamp to be looked at")
	check(_step() == "Learn what the village remembers", "the objective is still the favours (%s)" % _step())

	print("Favour one: the lamp")
	await _talk(town, "square_lamp")
	check(world.get("favour_fav_lamp_done", false) == true, "looking at the lamp finishes the lamp favour")
	check(int(world.get("favours_done", 0)) == 1 and _desc().contains("1 of 2"), "one favour done, 1 of 2 (%s)" % _desc())
	check(int(save.state.character_trust.get("townsman_business", 0)) == 5, "the Townsman's trust is +5")
	check(not world.get("hale_path_done", false), "one favour is not enough")
	_close(town)

	print("Henry in the Café: his memory and the note")
	var cafe = await _open("res://scenes/Cafe.tscn", "from_town")
	await _talk(cafe, "henry_collins")
	check(world.get("memory_henry_heard", false) == true and world.get("fav_message_given", false) == true, "Henry's Hale memory is heard and he gives the note")
	check(world.get("memories_heard", false) == true and int(world.get("memories_heard_count", 0)) == 2, "two voices set memories_heard")
	check(not world.get("hale_path_done", false), "the note is not yet delivered")
	check(_step() == "Learn what the village remembers", "the objective is still the favours (%s)" % _step())
	_close(cafe)

	print("Favour two: the note to Rose")
	town = await _open("res://scenes/TownSquare.tscn", "from_cafe")
	await _talk(town, "rose_west")
	check(world.get("favour_fav_message_done", false) == true, "Rose takes the note")
	check(int(world.get("favours_done", 0)) == 2 and world.get("hale_path_done", false) == true, "two favours set hale_path_done")
	check(int(save.state.character_trust.get("henry_collins", 0)) == 5, "Henry's trust is +5")
	check(not world.get("rose_hale_told", false), "the journal talk was not used")
	check(_step() == "Ask at the College", "the objective is now the professor (%s)" % _step())
	_close(town)

	print("The professor at the College")
	var college = await _open("res://scenes/College.tscn")
	await _talk(college, "silas_wren")
	check(world.get("silas_asked", false) == true, "he says the Hales were before his time")
	_close(college)
	town = await _open("res://scenes/TownSquare.tscn")
	check(_step() == "Look at the village noticeboard", "the objective is now the noticeboard (%s)" % _step())

	print("The noticeboard")
	await _talk(town, "noticeboard")
	await _pump(town, func(): return world.get("board_read", false) == true)
	check(world.get("board_read", false) == true and world.get("northern_trail_rumour", false) == true, "reading the board sets board_read and northern_trail_rumour")
	check(not world.get("cabin_lead_known", false), "the board alone gives no cabin lead (Rose's Hale talk was not had)")
	check(_step() == "Learn where Arthur's cabin was", "the objective is the cabin (%s)" % _step())
	check(not save.state.completed_missions.has("EV-MQ-004"), "the mission is not complete yet")

	print("The cabin lead: the elder, a second talk")
	notes.clear()
	await _talk(town, "elder_ashby")
	await _pump(town, func(): return save.state.completed_missions.has("EV-MQ-004") and world.get("name_from_past_rewarded", false) == true, 120)
	check(world.get("elder_cabin_told", false) == true and world.get("cabin_lead_known", false) == true, "the elder gives the cabin lead")
	check(notes.count(LEAD_NOTICE) == 1, "the map note comes once")
	await _finish_checks(town, amelia_before, "favours road")


## Path B: the journal, then Rose; the cabin from the board and Rose.
func _journal_road() -> void:
	print("=== Road two: the journal and Rose ===")
	_settled()
	var world: Dictionary = save.state.world_state
	world["shed_journal_read"] = true
	var amelia_before := int(save.state.character_trust.get("amelia_bennett", 0))
	check(tracker.active_mission() == "EV-MQ-004" and _step() == "Ask the elder about the Hales", "the mission is on, at the elder (%s)" % _step())

	var town = await _open("res://scenes/TownSquare.tscn")
	await _talk(town, "elder_ashby")
	check(world.get("elder_spoken", false) == true, "the elder's first talk sets elder_spoken")
	check(_step() == "Learn what the village remembers", "the objective is the favours or the journal (%s)" % _step())

	print("Rose: the Hale garden (the journal road)")
	await _talk(town, "rose_west")
	check(world.get("rose_hale_told", false) == true and world.get("hale_path_done", false) == true, "Rose's Hale garden talk sets rose_hale_told and hale_path_done")
	check(int(world.get("favours_done", 0)) == 0, "no favour was needed")
	check(_step() == "Hear what the residents remember", "the objective is now the memories (%s)" % _step())
	check(not world.get("cabin_lead_known", false), "no cabin lead yet (the board is unread)")

	print("The memories: Rose, then the Townsman")
	await _talk(town, "rose_west")
	check(world.get("memory_rose_heard", false) == true and not world.get("memories_heard", false), "Rose's memory is one voice")
	check(_step() == "Hear what the residents remember", "still the memories (%s)" % _step())
	await _talk(town, "townsman_business")
	check(world.get("memory_townsman_heard", false) == true and world.get("memory_lapse_seen", false) == true, "the Townsman's talk adds the memory lapse")
	check(world.get("memories_heard", false) == true, "two voices set memories_heard")
	check(_step() == "Ask at the College", "the objective is now the professor (%s)" % _step())
	_close(town)

	print("The professor at the College")
	var college = await _open("res://scenes/College.tscn")
	await _talk(college, "silas_wren")
	check(world.get("silas_asked", false) == true, "he says the Hales were before his time")
	_close(college)
	town = await _open("res://scenes/TownSquare.tscn")
	check(_step() == "Look at the village noticeboard", "the objective is now the noticeboard (%s)" % _step())

	print("The noticeboard, with Rose's Hale talk heard: Oliver works out the cabin")
	notes.clear()
	await _talk(town, "noticeboard")
	await _pump(town, func(): return save.state.completed_missions.has("EV-MQ-004") and world.get("name_from_past_rewarded", false) == true, 300)
	check(world.get("board_read", false) == true and world.get("northern_trail_rumour", false) == true, "board_read and northern_trail_rumour are set")
	check(world.get("cabin_lead_known", false) == true and not world.get("elder_cabin_told", false), "the board and Rose give the cabin lead, not the elder")
	check(notes.count(LEAD_NOTICE) == 1, "the map note comes once")

	print("The elder afterwards: no second lead")
	await _talk(town, "elder_ashby")
	check(notes.count(LEAD_NOTICE) == 1, "her cabin talk adds no second map note")
	await _finish_checks(town, amelia_before, "journal road")


## What both roads end with: complete once, +10 once, nothing repeats on re-entry.
func _finish_checks(town, amelia_before: int, road: String) -> void:
	var world: Dictionary = save.state.world_state
	check(save.state.completed_missions.has("EV-MQ-004"), "[%s] A Name from the Past is complete" % road)
	check(save.state.completed_missions.count("EV-MQ-004") == 1, "[%s] it is in completed_missions once" % road)
	check(tracker.active_mission() != "EV-MQ-004", "[%s] it is no longer the active mission" % road)
	check(notes.count(DONE_NOTICE) == 1, "[%s] 'Completed: A Name from the Past' is shown once (%d)" % [road, notes.count(DONE_NOTICE)])
	var gained := int(save.state.character_trust.get("amelia_bennett", 0)) - amelia_before
	check(gained == 10 and world.get("name_from_past_rewarded", false) == true, "[%s] Amelia's affinity is +10 exactly (%d)" % [road, gained])
	for flag in ["elder_spoken", "hale_path_done", "memories_heard", "memory_lapse_seen", "silas_asked", "board_read", "cabin_lead_known", "northern_trail_rumour"]:
		check(world.get(flag, false) == true, "[%s] %s is set" % [road, flag])

	print("Going back in repeats nothing")
	var trust_snapshot: Dictionary = save.state.character_trust.duplicate()
	var paid_before: Array = world.get("favours_paid", []).duplicate()
	notes.clear()
	_close(town)
	for pass_number in 2:
		var again = await _open("res://scenes/TownSquare.tscn")
		await _pump(again, func(): return false, 12)
		if pass_number == 1:
			await _talk(again, "elder_ashby")
			await _talk(again, "rose_west")
			await _talk(again, "noticeboard")
			await _pump(again, func(): return false, 12)
		_close(again)
	var cafe = await _open("res://scenes/Cafe.tscn", "from_town")
	await _talk(cafe, "henry_collins")
	_close(cafe)
	check(int(save.state.character_trust.get("amelia_bennett", 0)) - amelia_before == 10, "[%s] re-entering adds no second +10" % road)
	check(save.state.character_trust == trust_snapshot, "[%s] no other trust changed on re-entry" % road)
	check(world.get("favours_paid", []) == paid_before, "[%s] no favour is paid twice" % road)
	check(notes.count(DONE_NOTICE) == 0 and notes.count(LEAD_NOTICE) == 0, "[%s] no completion or map notice again (%s)" % [road, str(notes)])
	check(save.state.completed_missions.count("EV-MQ-004") == 1, "[%s] still complete once" % road)


## No player-facing words of this mission give the reveal away.
func _reveal_rules() -> void:
	print("=== The reveal rules ===")
	check(seen_text.length() > 500, "the dialogue and objective text were collected (%d characters)" % seen_text.length())
	var lowered := seen_text.to_lower()
	for word in ["mara", "witch", "hollow", "unremembered"]:
		check(not lowered.contains(word), "nothing said or shown names '%s'" % word)
	check(lowered.contains("the daughter") or lowered.contains("little girl"), "the daughter is only 'the little girl'")


## A new game with the house settled and the first four missions done (the next is A Name from the Past).
func _settled() -> void:
	save.state = save.new_game_state()
	var w: Dictionary = save.state.world_state
	w["opening_stage"] = "done"
	w["house_task"] = "done"
	w["talked_to"] = ["coco", "charlie", "henry_collins"]
	w["visited_scenes"] = ["cafe"]
	w["cafe_welcome_done"] = true
	save.state.cutscenes_viewed = ["CS-003"]
	save.state.completed_missions = ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"]
	notes.clear()
	tracker.update()


func _step() -> String:
	var step: Dictionary = tracker.current_step()
	seen_text += " " + str(step.get("title", "")) + " " + str(step.get("description", ""))
	return str(step.get("title", ""))


func _desc() -> String:
	return str(tracker._fill(str(tracker.current_step().get("description", ""))))


func _open(path: String, spawn: String = "from_map"):
	save.state.pending_spawn = spawn
	var scene = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame
	return scene


func _close(scene) -> void:
	if is_instance_valid(scene):
		if "scene_dialogue" in scene and scene.scene_dialogue != null and scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		scene.get_parent().remove_child(scene)
		scene.free()
	current_scene = null


## Walks to the person (or thing), presses E, clicks through the conversation, and collects every line that was shown.
func _talk(scene, id: String) -> void:
	for i in 3:
		await process_frame
	var item: Dictionary = {}
	for candidate in scene.interactables:
		if candidate.id == id:
			item = candidate
	if item.is_empty():
		check(false, "%s can be talked to here" % id)
		return
	scene.player.position = item.pos
	scene._update_nearby()
	seen_text += " " + JSON.stringify(item.get("lines", []))
	scene._unhandled_input(press)
	var guard := 0
	while scene.scene_dialogue.is_open and guard < 200:
		seen_text += " " + str(scene.scene_dialogue._text_label.text)
		scene._unhandled_input(press)
		await process_frame
		guard += 1
	for i in 4:
		await process_frame


## Lets frames pass, closing any open line, until the condition holds (or the frames run out).
func _pump(scene, until: Callable, frames: int = 60) -> bool:
	for i in frames:
		if "scene_dialogue" in scene and scene.scene_dialogue != null and scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		await process_frame
		if until.call():
			return true
	return until.call()
