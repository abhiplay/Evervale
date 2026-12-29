extends SceneTree
## Lantern evening in the Town square (EV-MQ-011 step 8): nothing before the promise, CS-016 once, night and lanterns until the ending.
## Run: Godot --headless --path . -s res://tests/lantern_evening_test.gd

const BEFORE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010"]
const FINALE := ["evflag_090_truth_understood", "finale_met", "finale_tone_chosen", "finale_voices_heard", "finale_voices_passed", "evflag_095_five_flowers"]
const PROMISE := ["evflag_094_new_pact", "evflag_093_garden_restored"]
const SQUARE := "res://scenes/TownSquare.tscn"
const COTTAGE := "res://scenes/ExteriorHome.tscn"

var failures: Array[String] = []
var said: Array[String] = []
var save
var tracker
var Ending


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _setup(file: String) -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	Ending = load("res://scripts/ending_sequence.gd")
	Ending.dry_run = true
	save.save_path = "user://%s.json" % file


func _state(flags := []) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	for flag in flags:
		save.state.world_state[flag] = true
	save.state.completed_missions = BEFORE.duplicate()
	save.state.inventory["lantern"] = 1
	tracker.update()


func _flag(key: String) -> bool:
	return save.state.world_state.get(key, false) == true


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


## Reads what is said, line after line, until nobody has spoken for a while (seconds).
func _listen(scene, quiet := 0.4) -> void:
	said = []
	var silent := 0.0
	while silent < quiet:
		if scene.scene_dialogue.is_open:
			silent = 0.0
			var line: String = scene.scene_dialogue._text_label.text
			if said.is_empty() or said[-1] != line:
				said.append(line)
			scene.scene_dialogue.advance()
		else:
			silent += root.get_process_delta_time()
		await process_frame


func _finish() -> void:
	print("PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _initialize() -> void:
	await _setup("lantern_evening_test")

	print("Before the promise")
	_state(FINALE)
	var square = await _open(SQUARE)
	check(square.get_node_or_null("LanternEvening") == null and square.get_node_or_null("NightTint") == null, "the square is as it always was")
	check(not square.scripted and not square.scene_dialogue.is_open and not _flag("lantern_evening_done"), "nothing plays")
	await _close(square)

	print("The evening")
	_state(FINALE + PROMISE)
	check(str(tracker.current_step().title) == "Join the lantern evening", "the objective leads to the square")
	square = await _open(SQUARE, "from_map")
	var evening = square.get_node_or_null("LanternEvening")
	check(evening != null and square.get_node_or_null("NightTint") is CanvasModulate, "night, and the lanterns are lit")
	check(evening.woman != null and evening.woman.position.distance_to(square.player.position) > 60.0, "the daughter stands apart from where Oliver arrives")
	check(square.scripted and square.scene_dialogue.is_open, "the talk begins by itself")
	check(_flag("lantern_evening_done"), "the flag is written first")
	await _listen(square)
	check(said.size() >= 3 and "Lanterns at every door" in said[0] and "I know your face" in " ".join(said) and said[-1] == "She's home.", "Ashby, Rose and Amelia speak")
	check(not square.scripted and save.state.cutscenes_viewed.has("CS-016"), "Oliver is free again, and CS-016 is noted")
	check(str(tracker.current_step().title) == "Go home", "the objective is now to go home")
	await _close(square)

	print("Looking in again")
	save.save_game()
	save.load_game()
	square = await _open(SQUARE, "from_map")
	await _frames(10)
	check(square.get_node_or_null("NightTint") != null and not square.scene_dialogue.is_open and not square.scripted, "still night, and nothing plays twice")
	await _close(square)

	print("After the ending")
	save.state.world_state["ending_seen"] = true
	square = await _open(SQUARE, "from_map")
	check(square.get_node_or_null("NightTint") == null and square.get_node_or_null("LanternEvening") == null, "day again")
	await _close(square)
	_finish()
