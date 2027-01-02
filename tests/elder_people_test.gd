extends SceneTree
## A Name from the Past, the people (data/people.json lines_when, ScenePeople): Elder Ashby sits in the Town Square once The
## Forgotten Shed is done, her first talk sets elder_spoken and points at both roads, her second talk after hale_path_done
## gives the cabin lead (and so does the board-and-Rose road, without a second notice), the Townsman's conversation carries
## the first memory lapse, Rose's Hale garden talk (the journal road) sets hale_path_done, two voices set memories_heard,
## nothing repeats a flag or notice, and the player-facing words keep the reveal order (no Mara, no Witch, no Hollow).
## Run: Godot --headless --path . -s res://tests/elder_people_test.gd

var failures: Array[String] = []
var save
var notes: Array = []
var last_lines: Array = []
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

	print("Data")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))
	var elder: Dictionary = {}
	var all_text := ""
	for person in data.people:
		if person.id == "elder_ashby" and person.scene == "town_square": # she is also at the gathering of S13
			elder = person
		if person.has("lines_when") or person.id == "elder_ashby":
			all_text += JSON.stringify(person.get("lines", [])) + JSON.stringify(person.get("lines_when", []))
	check(not elder.is_empty() and elder.scene == "town_square", "Elder Ashby is in the Town Square")
	check(str(elder.get("sprite", "")) == "res://assets/characters/npcs/ashby" and FileAccess.file_exists(str(elder.sprite) + "_idle.png"), "her sprite is her own art, assets/characters/npcs/ashby")
	var lowered := all_text.to_lower()
	for word in ["mara", "witch", "hollow", "unremembered"]:
		check(not lowered.contains(word), "the resident words never say '%s' (reveal order)" % word)
	var florist_text := ""
	for person in data.people:
		if person.id == "evelyn_hale":
			florist_text = JSON.stringify(person)
	check(not florist_text.contains("lines_when"), "Evelyn the florist is not touched")

	print("Before the elder's time")
	_new_state(["M01", "M02", "M03", "EV-MQ-002"])
	var town = await _open("res://scenes/TownSquare.tscn")
	check(town.find_child("Person_elder_ashby", true, false) == null, "no Elder Ashby before The Forgotten Shed is done")
	var townsman_lines := await _talk(town, "townsman_business")
	check(not save.state.world_state.get("memory_townsman_heard", false), "the Townsman has nothing to say about the Hales before the elder")
	check(not save.state.world_state.get("memory_lapse_seen", false), "no memory lapse yet")
	check(townsman_lines.size() == 1, "he only tips his hat")
	_close(town)

	print("The elder")
	_new_state(["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"])
	save.state.world_state["shed_journal_read"] = true
	town = await _open("res://scenes/TownSquare.tscn")
	check(town.find_child("Person_elder_ashby", true, false) != null, "Elder Ashby sits in the square")
	_check_on_floor(town, "elder_ashby")
	var world: Dictionary = save.state.world_state
	check(not world.get("elder_spoken", false), "not spoken to yet")
	# Rose does not give the journal road before the elder has spoken, even with the journal read.
	await _talk(town, "rose_west")
	check(not world.get("rose_hale_told", false) and not world.get("hale_path_done", false), "Rose gives no Hale garden road before the elder, journal read or not")
	# A click on a person's body picks that person, not a nearer foot point of something else.
	var spots := {}
	for item in town.interactables:
		spots[item.id] = item.pos
	var rose_click: Dictionary = town.click_target(spots.rose_west + Vector2(0, -80))
	check(rose_click.interact and rose_click.pos == spots.rose_west, "a click on Rose's upper body targets Rose, not the Emporium behind her")
	var elder_click: Dictionary = town.click_target(spots.elder_ashby + Vector2(0, -120))
	check(elder_click.interact and elder_click.pos == spots.elder_ashby, "a click on the elder's head targets the elder")
	var door_click: Dictionary = town.click_target(Vector2(651, 478))
	check(not door_click.interact and Rect2(622, 466, 58, 16).has_point(door_click.pos) and door_click.pos.y < 476.0, "a click on the Cafe door aims inside its exit rect")
	notes.clear()
	var first := await _talk(town, "elder_ashby")
	check(world.get("elder_spoken", false) == true, "the first talk sets elder_spoken")
	var text := JSON.stringify(first).to_lower()
	check(text.contains("favours") and text.contains("journal") and text.contains("rose"), "she points at both roads: favours, and the journal with Rose")
	check(text.contains("we found an old journal") and text.find("we found an old journal") < text.find("the hales.") and not text.contains("you have been asking"), "Oliver asks about the Hales before the elder speaks of them")
	check(text.contains("names matter"), "names matter in Evervale")
	check(not world.get("hale_path_done", false), "she does not refuse, and she does not hand it over either")
	var again := await _talk(town, "elder_ashby")
	check(again != first and again.size() == 1, "the second talk is a short reminder")
	check(load("res://scripts/mission_tracker.gd").active_mission() == "EV-MQ-004", "EV-MQ-004 is the active mission")

	print("Resident memories")
	var heard_before := int(world.get("memories_heard_count", 0))
	check(heard_before == 0 and not world.get("memories_heard", false), "no voices heard yet")
	var lamp_lines := await _talk(town, "townsman_business")
	check(world.get("memory_townsman_heard", false) == true and world.get("memory_lapse_seen", false) == true, "the Townsman's talk sets memory_townsman_heard and memory_lapse_seen")
	var lamp_text := JSON.stringify(lamp_lines).to_lower()
	check(lamp_text.contains("never a daughter") and lamp_text.contains("what was i saying"), "he insists there was no daughter and loses the thought mid-sentence")
	check(not world.get("memories_heard", false), "one voice is not a contradiction yet")
	check(world.get("fav_lamp_given", false) == true, "he asks Oliver to look at the lamp")
	var rose_talk := await _talk(town, "rose_west")
	check(world.get("rose_hale_told", false) == true and world.get("hale_path_done", false) == true, "Rose's Hale garden talk (journal road) sets rose_hale_told and hale_path_done")
	check(JSON.stringify(rose_talk).to_lower().contains("garden"), "she speaks of the Hale garden")
	check(not world.get("memory_rose_heard", false), "that talk is not yet her memory of the family")
	var rose_memory := await _talk(town, "rose_west")
	var memory_text := JSON.stringify(rose_memory).to_lower()
	check(world.get("memory_rose_heard", false) == true, "her next talk is the Hale memory")
	check(memory_text.contains("arthur") and memory_text.contains("little girl") and memory_text.contains("no children"), "Rose remembers Arthur, his wife's garden and the little girl, against Henry's no children")
	check(world.get("memories_heard", false) == true and int(world.get("memories_heard_count", 0)) == 2, "two voices set memories_heard")
	check(world.get("fav_poster_given", false) == true, "Rose also asks about the lost-cat poster")
	var rose_third := await _talk(town, "rose_west")
	check(rose_third.size() == 1, "after that Rose only reminds him of the poster")

	print("The cabin lead, two roads")
	check(not world.get("cabin_lead_known", false), "no cabin lead yet")
	notes.clear()
	var lead := await _talk(town, "elder_ashby")
	check(world.get("elder_cabin_told", false) == true and world.get("cabin_lead_known", false) == true, "the elder's second talk (hale_path_done) gives the cabin lead")
	check(notes.count("Map note: Arthur Hale's cabin, north of the old fence") == 1, "the map note comes once")
	check(JSON.stringify(lead).to_lower().contains("north trail"), "she names the north trail")
	notes.clear()
	var after := await _talk(town, "elder_ashby")
	check(after.size() == 1, "a further talk is her plain words")
	check(notes.is_empty(), "no second map note")
	_close(town)

	print("Cabin already worked out from the board")
	_new_state(["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"])
	world = save.state.world_state
	world["elder_spoken"] = true
	world["hale_path_done"] = true
	world["cabin_lead_known"] = true
	town = await _open("res://scenes/TownSquare.tscn")
	notes.clear()
	var known := await _talk(town, "elder_ashby")
	check(world.get("elder_cabin_told", false) == true and notes.is_empty(), "she acknowledges it, with no second notice")
	check(JSON.stringify(known).to_lower().contains("worked out"), "she says Oliver worked it out himself")
	_close(town)

	print("Without the journal")
	_new_state(["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"])
	world = save.state.world_state
	world["elder_spoken"] = true
	town = await _open("res://scenes/TownSquare.tscn")
	var plain := await _talk(town, "rose_west")
	check(world.get("memory_rose_heard", false) == true and not world.get("hale_path_done", false), "with no journal read, Rose gives only her memory (no shortcut)")
	check(plain.size() > 0, "and she speaks")
	_close(town)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## Walks to the person (or thing) and presses E, clicks through the conversation, and returns the lines that were said.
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


func _check_on_floor(scene, id: String) -> void:
	var figure: Node2D = scene.find_child("Person_" + id, true, false)
	var space = scene.get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.position = figure.position
	query.collide_with_bodies = true
	var skip: Array[RID] = [scene.player.get_rid()]
	for body in scene.get_tree().get_nodes_in_group("figures"):
		if body is CollisionObject2D:
			skip.append(body.get_rid())
	query.exclude = skip
	check(space.intersect_point(query).is_empty(), "%s stands on open floor" % id)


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
