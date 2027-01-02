extends SceneTree
## Professor Silas Wren (scripts/silas.gd, data/people.json): the three talks at the College, the choice about the notebook and what it changes,
## the photograph in the cabin, the window, the far bank and lantern evening. Run: Godot --headless --path . -s res://tests/silas_test.gd

const ALL := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010"]
const COLLEGE := "res://scenes/College.tscn"

var failures: Array[String] = []
var said: Array[String] = []
var save
var tracker
var events
var Silas


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


## A save with every main mission before this one done.
func _state(mission: String, flags := [], clues := []) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	for flag in flags:
		save.state.world_state[flag] = true
	save.state.completed_missions = ALL.slice(0, ALL.find(mission)) if mission in ALL else ALL.duplicate()
	save.state.collected_clues = clues.duplicate()
	if save.state.completed_missions.has("EV-MQ-007"):
		save.state.inventory["silas_notebook"] = 1
	tracker.update()


func _flag(key: String) -> bool:
	return save.state.world_state.get(key, false) == true


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


func _open(path: String, spawn := ""):
	save.state.pending_spawn = spawn
	var scene = load(path).instantiate()
	if "dry_run" in scene:
		scene.dry_run = true
	root.add_child(scene)
	await _frames(4)
	return scene


func _close(scene) -> void:
	scene.queue_free()
	await _frames(2)


func _frames(count: int) -> void:
	for _i in count:
		await physics_frame
		await process_frame


func _man(scene) -> Node2D:
	return scene.find_child("Person_silas_wren", true, false)


func _item(scene, id: String) -> Dictionary:
	for item in scene.interactables:
		if item.id == id:
			return item
	return {}


func _box(scene):
	return scene.scene_dialogue.get_parent().get_node_or_null("ChoiceBox")


## Reads what is said, line after line, until nobody has spoken for a while, or a question is asked.
func _listen(scene, quiet := 0.5) -> String:
	said = []
	var silent := 0.0
	while silent < quiet and _box(scene) == null:
		if scene.scene_dialogue.is_open:
			silent = 0.0
			said.append("%s: %s" % [scene.scene_dialogue._speaker_label.text, scene.scene_dialogue._text_label.text])
			scene.scene_dialogue.advance()
		else:
			silent += root.get_process_delta_time()
		await process_frame
	return "\n".join(said)


## Stands beside somebody and presses E, like the player.
func _talk(scene, id: String) -> String:
	var item := _item(scene, id)
	check(not item.is_empty(), "%s can be spoken to" % id)
	scene.player.position = item.pos + Vector2(0, 46)
	await _frames(3)
	check(scene.nearby.get("id", "") == id, "E is for %s" % id)
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(2)
	press = press.duplicate()
	press.pressed = false
	Input.parse_input_event(press)
	return await _listen(scene)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	events = root.get_node("/root/HudEvents")
	tracker = load("res://scripts/mission_tracker.gd")
	Silas = load("res://scripts/silas.gd")
	save.save_path = "user://silas_test.json"

	print("Before the Hales")
	_state("EV-MQ-003")
	var college = await _open(COLLEGE)
	check(_man(college) == null, "he is not in the courtyard before they ask about the Hales")
	await _close(college)

	print("A Name from the Past")
	_state("EV-MQ-004", ["elder_spoken", "hale_path_done", "memories_heard", "memory_lapse_seen"])
	check(_step() == "Ask at the College", "the objective sends him to the College (%s)" % _step())
	college = await _open(COLLEGE)
	check(_man(college) != null and college.get_node("Silas").at_window == 0.0, "he is there, and nobody is at the window")
	var words := await _talk(college, "silas_wren")
	check(words.contains("Silas: Before my time") and words.contains("red roof") and words.contains("Oliver: Strange."), "he denies it, and knows their house")
	check(_flag("silas_asked") and _step() == "Look at the village noticeboard", "the objective moves on (%s)" % _step())
	check(not (await _talk(college, "silas_wren")).contains("Before my time"), "he says it once")
	check(_box(college) == null, "no question yet")
	await _close(college)
	save.state.world_state["cabin_lead_known"] = true
	save.state.world_state["elder_cabin_told"] = true
	var square = await _open("res://scenes/TownSquare.tscn")
	check(str(_item(square, "elder_ashby").lines).contains("looked at the door"), "the elder wonders about him")
	await _close(square)

	print("The photograph")
	var Cabin = load("res://scenes/HaleCabinInterior.tscn")
	for asked in [true, false]:
		_state("EV-MQ-007", ["cabin_photos_taken", "cabin_door_opened"] + (["silas_asked"] if asked else []))
		var cabin = Cabin.instantiate()
		root.add_child(cabin)
		await _frames(3)
		load("res://scripts/puzzle.gd").attempt("EV-PZ-002", ["ph01", "ph02", "ph03", "ph04", "ph05"])
		words = await _listen(cabin)
		check(words.contains("professor") and words.contains("He told you he never knew them.") == asked, "they know him in it (asked before: %s)" % asked)
		check(words.find("scratched out") < words.find("small brass key") and words.contains("scratched out"), "then the back of it, and then the key")
		await _close(cabin)
	check(not JSON.stringify(load("res://scripts/hale_cabin_interior.gd").BEATS.chest_open).contains("Silas"), "the notebook names nobody")

	for answer in ["shown", "hidden"]:
		print("What Silas Hid: the notebook is %s" % answer)
		_state("EV-MQ-008", ["silas_asked"])
		check(_step() == "Show the professor the photograph", "the objective is the professor")
		college = await _open(COLLEGE)
		words = await _talk(college, "silas_wren")
		check(words.contains("before your time") and words.contains("That river took a great deal that night."), "he gives himself away")
		check(_flag("silas_confronted") and _step() == "Read the notebook", "the step is done")
		var box = _box(college)
		check(box != null and events.screen_open and college.scripted, "the question is asked, and nothing else can be used")
		if answer == "shown":
			await _frames(2)
			var key := InputEventAction.new()
			key.action = "interact"
			key.pressed = true
			Input.parse_input_event(key) # E takes the answer that is lit, the first
			await _frames(2)
			key = key.duplicate()
			key.pressed = false
			Input.parse_input_event(key)
		else:
			box.choose(answer)
		await _frames(1)
		check(save.state.story_choices.get("silas_notebook", "") == answer and _flag("silas_notebook_shown") == (answer == "shown"), "the choice is kept")
		words = await _listen(college)
		check(words.contains("old bridge") and words.contains("Keep it.") == (answer == "shown"), "his answer fits it, and he warns them off the bridge")
		check(not college.scripted and not events.screen_open and _box(college) == null, "he can walk again")
		check((await _talk(college, "silas_wren")).contains("last page") == (answer == "shown"), "and so does what he says afterwards")
		await _close(college)
		college = await _open(COLLEGE)
		college.player.position = Vector2(800, 760)
		await _frames(60)
		check(_man(college) == null and college.get_node("Silas").at_window == 1.0, "next time the courtyard is empty, and somebody is at the window")
		check(_item(college, "door").get("action", "") == "study", "the door is open a crack")
		college.player.position = Vector2(810, 420)
		await _frames(60)
		check(college.get_node("Silas").at_window == 0.0, "he steps back when Oliver comes to the door")
		check(_box(college) == null, "the question is not asked again")
		await _close(college)

		print("Across the River")
		save.state.completed_missions.append("EV-MQ-008")
		save.state.world_state["woodland_deep_open"] = true
		tracker.update()
		var river = await _open("res://scenes/woodland/W12.tscn", "from_W02")
		var node = river.get_node("Silas")
		check(node.figure != null and node.figure.position.x > 1000.0, "he stands on the far bank")
		await _frames(60)
		check(not _flag("river_silas_seen"), "nothing happens from far off")
		river.player.position = Vector2(470, 410)
		words = ""
		var began := Time.get_ticks_msec()
		while node.figure != null and Time.get_ticks_msec() - began < 20000:
			if river.scene_dialogue.is_open:
				river.scene_dialogue.advance()
			await process_frame
		var tall := 0.0
		while river.find_child("ForestSpirit", true, false) != null and Time.get_ticks_msec() - began < 30000:
			tall = maxf(tall, river.find_child("ForestSpirit", true, false).modulate.a)
			await process_frame
		check(tall > 0.9, "something tall stands for a moment where he stood")
		words = await _listen(river, 1.6)
		check(_flag("river_silas_seen") and node.figure == null, "he sees them and walks away")
		check(words.contains("why does he come here") == (answer == "shown") and words.contains("believed you") == (answer == "hidden"), "Amelia remembers the choice")
		check(river.camera.follow == river.player and not river.scripted, "the view is back with Oliver")
		await _close(river)
		river = await _open("res://scenes/woodland/W12.tscn", "from_W08")
		check(river.get_node("Silas").figure == null, "once only")
		await _close(river)

		print("The Living Garden")
		_state("EV-MQ-010", ["silas_asked", "silas_confronted", "memory_plants_done", "puzzle_pz005_solved"] + (["silas_notebook_shown"] if answer == "shown" else []), ["EV-CL-008"])
		save.state.story_choices["silas_notebook"] = answer
		check(_step() == "Take the letter to the professor", "the letter goes to him")
		college = await _open(COLLEGE)
		words = await _talk(college, "silas_wren")
		check(words.contains("one sentence") and words.contains("showed me the notebook") == (answer == "shown") and words.contains("all along") == (answer == "hidden"), "he tells the truth, and it fits the choice")
		check(save.state.completed_missions.has("EV-MQ-010") and tracker.active_mission() == "EV-MQ-011", "the mission is complete")
		await _close(college)

	print("The cabin first, the professor last")
	_state("EV-MQ-008", ["silas_asked", "puzzle_pz003_solved", "cabin_clock_opened"], ["EV-CL-006"])
	save.state.opened_items["silas_notebook"] = true
	tracker.update()
	check(tracker.active_mission() == "EV-MQ-008" and not _flag("woodland_deep_open"), "the mission waits for him")
	college = await _open(COLLEGE)
	await _talk(college, "silas_wren")
	_box(college).choose("shown")
	await _listen(college)
	check(save.state.completed_missions.has("EV-MQ-008") and _flag("woodland_deep_open") and _flag("silas_hid_rewarded"), "it ends at the College, and the old trails open")
	await _close(college)

	print("The game is closed while the question stands")
	_state("EV-MQ-008", ["silas_asked", "silas_confronted"])
	college = await _open(COLLEGE)
	await _frames(70)
	check(_box(college) != null, "it is asked again")
	await _close(college)
	check(not events.screen_open, "leaving the scene locks nothing")

	print("Older saves")
	_state("EV-MQ-009", ["woodland_deep_open"])
	var old = await _open("res://scenes/woodland/W12.tscn", "from_W02")
	check(old.get_node("Silas").figure == null, "who never spoke to him does not see him at the river")
	await _close(old)
	_state("EV-MQ-011")
	save.state.collected_clues.append("EV-CL-008")
	tracker.update()
	check(tracker.active_mission() == "EV-MQ-011", "a finished mission stays finished")
	college = await _open(COLLEGE)
	check(_man(college) != null and _box(college) == null, "he can still be asked")
	await _close(college)

	print("Lantern evening and after")
	var Lantern = load("res://scripts/lantern_evening.gd")
	_state("end", ["evflag_094_new_pact", "silas_confessed"], ["EV-CL-008"])
	square = await _open("res://scenes/TownSquare.tscn")
	check(square.find_child("SilasAtTheLanterns", true, false) != null, "he comes to the square")
	words = await _listen(square, 1.0)
	check(words.contains("I am sorry.") and words.ends_with("Amelia: She's home."), "he faces her, and Amelia has the last word")
	await _close(square)
	college = await _open(COLLEGE)
	check(_man(college) == null, "he is not at the College meanwhile")
	await _close(college)
	_state("end", ["evflag_094_new_pact"])
	check(Lantern.says() == Lantern.SAYS, "without the confession the evening is as it was")
	_state("end", ["evflag_094_new_pact", "silas_confessed", "lantern_evening_done", "ending_seen"], ["EV-CL-008"])
	college = await _open(COLLEGE)
	check((await _talk(college, "silas_wren")).contains("Arthur's name back"), "afterwards he is at peace")
	await _close(college)

	print("PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
