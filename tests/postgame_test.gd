extends SceneTree
## After the ending: the cave mouth (W21) leads into the cave, the cave leads back to the map, and the townspeople remember.
## Run: Godot --headless --path . -s res://tests/postgame_test.gd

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


const CAVE := "res://scenes/CaveInterior.tscn"


## What this person of a scene says now, talked to as the player would.
func _ask(scene, id: String) -> String:
	for item in scene.interactables:
		if item.get("character", "") == id:
			await _frames(2)
			var line := " ".join(item.lines)
			load("res://scripts/scene_people.gd").talked_to(item)
			return line
	return ""


func _initialize() -> void:
	await _setup("postgame_test")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/woodland/W21.json"))
	check(data.exits.size() == 1 and data.exits[0].to == "W20", "W21 has no new exit")

	print("The cave mouth before the ending")
	_state(FINALE + PROMISE)
	var w21 = await _open("res://scenes/woodland/W21.tscn", "from_W20")
	var mouth: Dictionary = w21._item_by_id("W21_hollow_mouth")
	check(mouth.action == "cave:enter" and mouth.label == "The cave mouth", "it is there to look at")
	w21._do_action(mouth.action)
	check(w21.scene_dialogue.is_open and w21.last_go_to.is_empty(), "it shows its closed lines and leads nowhere")
	await _listen(w21)
	check("It will not open for Oliver yet." in said, "the closed words are said")
	await _close(w21)

	print("And after it")
	_state(FINALE + PROMISE + ["lantern_evening_done", "ending_seen", "game_completed"])
	check(tracker.active_mission() == "" and tracker.current_step().is_empty(), "no mission and no objective")
	w21 = await _open("res://scenes/woodland/W21.tscn", "from_W20")
	mouth = w21._item_by_id("W21_hollow_mouth")
	check(mouth.label == "Enter the cave", "the prompt says so")
	w21.click_walker.go_to(mouth.pos)
	var steps := 0
	while w21.click_walker.is_walking() and steps < 900:
		await physics_frame
		steps += 1
	await _frames(1)
	check(w21.nearby.get("id", "") == "W21_hollow_mouth", "Oliver can walk up to it")
	w21._do_action(mouth.action)
	check(w21.last_go_to == {"scene": CAVE, "spawn": "from_entrance"}, "it leads into the cave, at its entrance")
	await _close(w21)

	print("The old garden")
	var w20 = await _open("res://scenes/woodland/W20.tscn", "from_W21")
	var finale = w20.get_children().filter(func(c): return c.has_method("phase"))[0]
	check(finale.phase() == "off" and finale.woman == null and finale.dusk == null, "the evening is over there")
	check(finale.beds_shown(), "the five planted beds are still there")
	await _close(w20)

	print("The way back")
	var at := CAVE
	var spawn := "from_entrance"
	for next in ["res://scenes/CaveEntrance.tscn", "res://scenes/Forest.tscn"]:
		var place = await _open(at, spawn)
		check(place.player.position == place.SPAWNS[spawn], "%s: arrives at %s" % [at.get_file(), spawn])
		var out: Array = place.EXITS.filter(func(e): return e.scene == next and not e.has("requires"))
		check(out.size() == 1, "%s leads on to %s" % [at.get_file(), next.get_file()])
		at = next
		spawn = out[0].spawn
		await _close(place)
	var forest = await _open(at, spawn)
	forest.click_walker.go_to(forest.GATE_RECT.get_center())
	steps = 0
	while not forest.transitioning and forest.click_walker.is_walking() and steps < 1500:
		await physics_frame
		steps += 1
	check(forest.transitioning, "on foot through the old Forest to the gate, and so to the town map")
	await _close(forest)

	print("The townspeople")
	for case in [[SQUARE, "rose_west", "I do know her"], [SQUARE, "elder_ashby", "comes back each day"], ["res://scenes/Cafe.tscn", "henry_collins", "asked it again"]]:
		_state(FINALE + PROMISE + ["lantern_evening_done", "elder_spoken"])
		var place = await _open(case[0])
		var early: String = await _ask(place, case[1])
		check(early != "" and not "old garden" in early and not case[2] in early, "%s: neither is said between the evening and the ending" % case[1])
		await _close(place)
		save.state.world_state["ending_seen"] = true
		place = await _open(case[0])
		check("a woman at the old garden I feel I should know" in await _ask(place, case[1]), "%s: the festival first, after the ending" % case[1])
		await _frames(2)
		check(case[2] in await _ask(place, case[1]), "%s: then she is remembered" % case[1])
		await _frames(2)
		var later: String = await _ask(place, case[1])
		check(later != "" and not "old garden" in later and not case[2] in later, "%s: each is said once" % case[1])
		await _close(place)
	_state(FINALE)
	var square = await _open(SQUARE)
	check(not "old garden" in await _ask(square, "rose_west"), "none of it before the promise")
	await _close(square)
	_finish()
