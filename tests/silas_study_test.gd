extends SceneTree
## The professor's study (scripts/silas_study.gd): the door that opens once he keeps out of their way, the floor of the room, what they find in
## it, the steps outside the door, the note, and the calm room afterwards. Run: Godot --headless --path . -s res://tests/silas_study_test.gd

const DONE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007"]
const STUDY := "res://scenes/SilasStudy.tscn"
const COLLEGE := "res://scenes/College.tscn"
const OPEN_FLOOR := [[800, 380], [556, 340], [312, 340], [760, 690], [950, 690], [1075, 660], [1390, 440], [1420, 660], [1135, 340], [605, 690], [246, 600], [800, 800], [800, 860], [640, 470], [100, 790]]
const CLOSED := [[800, 310], [790, 460], [780, 580], [1052, 600], [1460, 430], [1520, 640], [100, 500], [300, 860], [1200, 860], [1135, 250]]

var failures: Array[String] = []
var save
var tracker


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _state(flags := [], clues := []) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["chapter_shown"] = 9
	for flag in flags:
		save.state.world_state[flag] = true
	save.state.completed_missions = DONE.duplicate()
	save.state.collected_clues = clues.duplicate()
	save.state.story_choices["silas_notebook"] = "hidden"
	tracker.update()


func _flag(key: String) -> bool:
	return save.state.world_state.get(key, false) == true


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _open(path: String, spawn := ""):
	save.state.pending_spawn = spawn
	var scene = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(4)
	return scene


func _close(scene) -> void:
	scene.queue_free()
	await _frames(2)


func _listen(scene, quiet := 0.4) -> String:
	var said: Array[String] = []
	var silent := 0.0
	while silent < quiet or (scene.get("_busy") == true):
		if scene.scene_dialogue.is_open:
			silent = 0.0
			said.append("%s: %s" % [scene.scene_dialogue._speaker_label.text, scene.scene_dialogue._text_label.text])
			scene.scene_dialogue.advance()
		else:
			silent += root.get_process_delta_time()
		await process_frame
	return "\n".join(said)


func _item(scene, id: String) -> Dictionary:
	for item in scene.interactables:
		if item.id == id:
			return item
	return {}


func _blocked(scene, at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.exclude = [scene.player.get_rid()]
	return not scene.get_world_2d().direct_space_state.intersect_point(query).is_empty()


func _use(scene, id: String) -> String:
	scene.player.position = _item(scene, id).pos
	await _frames(2)
	check(scene.nearby.get("id", "") == id, "E is for %s" % id)
	scene._do_action(scene.nearby.action)
	return await _listen(scene)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	save.save_path = "user://silas_study_test.json"

	print("The door")
	_state()
	var college = await _open(COLLEGE)
	college.player.position = Vector2(810, 394)
	await _frames(3)
	check(college.nearby.get("id", "") == "door" and not college.nearby.has("action"), "shut before the photograph")
	await _close(college)
	_state(["silas_asked", "silas_confronted"])
	college = await _open(COLLEGE)
	await create_timer(1.0).timeout
	var words := await _listen(college)
	check(words.contains("standing at that window") and words.contains("hasn't shut the door") and _flag("study_door_seen"), "they see the door once he has gone in")
	check(college.find_child("AmeliaCompanion", true, false).figure.visible, "Amelia is with him")
	college.player.position = Vector2(810, 394)
	await _frames(3)
	check(college.nearby.get("action", "") == "study" and college.nearby.label == "Go up to the study", "the door can be used")
	await _close(college)
	college = await _open(COLLEGE, "from_study")
	check(college.player.position.distance_to(Vector2(810, 400)) < 30.0 and not college.transitioning, "the way back ends at the door")
	check((await _listen(college, 1.4)) == "", "and it is said once")
	await _close(college)

	print("The room")
	var study = await _open(STUDY, "from_college")
	study.hurry = 0.05
	check(study.sprite.facing.y < 0.0, "he faces into the room")
	for p in OPEN_FLOOR:
		check(not _blocked(study, Vector2(p[0], p[1])), "%s is floor" % [p])
	for p in CLOSED:
		check(_blocked(study, Vector2(p[0], p[1])), "%s is not" % [p])
	await create_timer(1.0).timeout
	check((await _listen(study)).contains("Two minutes"), "they come in")
	check(study.find_child("AmeliaCompanion", true, false).figure.visible, "both of them")
	check(study._glints.size() == study.SPOTS.size(), "everything to look at has its glint")

	print("The search")
	check((await _use(study, "trunk")).contains("Locked") and not _flag("study_trunk"), "the trunk is locked")
	for row in [["armchair", "Still warm"], ["map", "our house"], ["book", "bread and candles"], ["frame", "Forgive me"], ["basket", "They all stop there"], ["coat", "from the river"], ["drawer", "small key"]]:
		check((await _use(study, row[0])).contains(row[1]) and _flag("study_" + row[0]), "%s tells its part" % row[0])
		check(not study._glints.has(row[0]), "and its glint is gone")
	check((await _use(study, "map")).contains("our house"), "it can be looked at again")
	check(not study.note_lies_there(), "no note yet")
	words = await _use(study, "trunk")
	if not _flag("study_steps"):
		words += await _listen(study, 1.5)
	check(words.contains("isn't for him") and words.contains("on the stairs") and words.contains("went away again"), "the trunk, and the steps outside")
	check(_flag("study_steps") and study.note_lies_there() and study._shadow < 0.1, "he has gone, and a note lies there")
	await _close(study)
	study = await _open(STUDY, "from_college")
	check(study.note_lies_there(), "it still does when they come back")
	check((await _use(study, "note")).contains("You should have asked me") and _flag("study_searched"), "the note")
	check(_item(study, "note").is_empty(), "is taken up")
	check((await _listen(study, 1.5)) == "", "the steps come once")
	await _close(study)

	print("Left in the middle")
	_state(["silas_asked", "silas_confronted", "study_door_seen", "study_entered", "study_drawer", "study_trunk"])
	study = await _open(STUDY, "from_college")
	study.hurry = 0.05
	await create_timer(1.0).timeout
	await _listen(study, 1.2)
	check(_flag("study_steps"), "a save from between the trunk and the steps goes on with the steps")
	await _close(study)

	print("Afterwards")
	_state(["silas_asked", "silas_confronted", "study_searched"], ["EV-CL-008"])
	var Study = load("res://scripts/silas_study.gd")
	check(not Study.is_open(), "shut again while he is back in the courtyard")
	save.state.world_state["silas_confessed"] = true
	check(Study.is_open() and not Study.searching(), "open for good once he has told them")
	study = await _open(STUDY, "from_college")
	check(study._glints.is_empty() and study._item_by_id("note").is_empty(), "nothing left to search for")
	check((await _use(study, "trunk")).contains("Not locked"), "a calm look")
	await _close(study)

	print("FAILED: %d" % failures.size() if not failures.is_empty() else "All good.")
	quit(1 if not failures.is_empty() else 0)
