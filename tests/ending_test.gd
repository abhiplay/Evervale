extends SceneTree
## The ending at the cottage (EV-MQ-011 step 9): only when it is due, its order, its flags, and the credits it asks for.
## Run: Godot --headless --path . -s res://tests/ending_test.gd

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
	await _setup("ending_test")

	print("Not due")
	for case in [["before the promise", FINALE], ["before lantern evening", FINALE + PROMISE], ["already seen", FINALE + PROMISE + ["lantern_evening_done", "ending_seen"]]]:
		_state(case[1])
		var early = await _open(COTTAGE)
		check(early.get_node_or_null("EndingSequence") == null and not early.scripted and early.get_node_or_null("NightTint") == null, "%s: the cottage is as it always was" % case[0])
		await _close(early)

	print("Left half-way")
	_state(FINALE + PROMISE + ["lantern_evening_done"])
	check(str(tracker.current_step().title) == "Go home", "the objective is to go home")
	var home = await _open(COTTAGE, "from_map")
	check(home.get_node_or_null("EndingSequence") != null and home.scripted, "the ending takes over")
	check(home.player.position.distance_to(Ending.AMELIA_STANDS) < 150.0, "Oliver is beside Amelia, not at the gate")
	await _close(home)
	check(not _flag("ending_seen") and Ending.requested == "" and Ending.is_due(), "left before the end, it is still due")

	print("The ending")
	home = await _open(COTTAGE, "from_map")
	var ending = home.get_node("EndingSequence")
	var seen := [0.0]
	process_frame.connect(func():
		if is_instance_valid(ending) and not home.scene_dialogue.stage.visible:
			seen[0] = maxf(seen[0], ending.shape.modulate.a))
	await _listen(home, 5.0)
	var all := " ".join(said)
	check("Amelia sets a flower beside Oliver" in all and "sits with her hood down" in all, "the evening, and the daughter under the tree")
	check(seen[0] > 0.95 and ending.shape.modulate.a < 0.01, "the shape is in plain sight between the talks, and is gone afterwards")
	check("there is only the tree" in all and all.ends_with("Others are forgotten because they are waiting."), "the last line is the last thing said")
	check(_flag("ending_seen") and _flag("game_completed") and save.state.cutscenes_viewed.has("CS-017"), "the ending is recorded")
	check(save.state.completed_missions.has("EV-MQ-011") and tracker.active_mission() == "", "Remember Evervale is complete, and no mission is left")
	check(load("res://scripts/woodland.gd").is_open("woodland_hollow_open"), "the way to the cave mouth is open")
	check(Ending.requested == "res://scenes/StartScreen.tscn" and str(Engine.get_meta("evervale_open_panel", "")) == "credits", "the title screen is asked for, with the credits")
	await _close(home)
	save.state = save.new_game_state()
	save.load_game()
	check(_flag("ending_seen") and save.state.completed_missions.has("EV-MQ-011"), "all of it is in the save file")

	print("The credits")
	var title = load("res://scenes/StartScreen.tscn").instantiate()
	root.add_child(title)
	await _frames(4)
	check(title._panel.visible and title._panel_key == "credits", "the title screen opens on the Credits page")
	check(not Engine.has_meta("evervale_open_panel"), "once only")
	check(title._body.find_children("*", "Label", true, false).any(func(l): return l.text == "Act II placeholder art and text"), "the Act II line is there")
	title._close_panel()
	check(title._buttons["continue"].visible and not title._buttons["continue"].disabled, "Continue can be chosen")
	await _close(title)
	title = load("res://scenes/StartScreen.tscn").instantiate()
	root.add_child(title)
	await _frames(4)
	check(not title._panel.visible, "the next time, the title screen opens as usual")
	await _close(title)
	_finish()
