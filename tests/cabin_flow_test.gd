extends SceneTree
## Plays the Hale cabin (EV-MQ-006 to 008) from the end of Act I to the open woods on one save, across the real scenes W06 and
## HaleCabinInterior: the door, every place in the objective's order, both puzzles, reloads after each puzzle and before its reward
## is taken, the chapters, one completion of each mission, and no word the story keeps back.
## Run: Godot --headless --path . -s res://tests/cabin_flow_test.gd

const BEFORE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005"]
const KEPT_BACK := "(?i)\\b(mara|witch\\w*|unremembered|hollow)\\b|arthur.s daughter"

var failures: Array[String] = []
var save
var tracker
var P
var Woodland
var notes: Array[String] = []
var said: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _open(path: String, spawn: String):
	save.state.pending_spawn = spawn
	var scene = load(path).instantiate()
	scene.dry_run = true
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await physics_frame
	return scene


func _close(scene) -> void:
	scene.queue_free()
	await process_frame


## Goes where the scene last sent the player.
func _follow(scene):
	var to: Dictionary = scene.last_go_to
	await _close(scene)
	return await _open(to.scene, to.spawn)


func _reload(scene):
	await _close(scene)
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()
	return await _open("res://scenes/HaleCabinInterior.tscn", "from_W06")


func _finish(scene) -> void:
	for i in 40:
		if not scene.scene_dialogue.is_open:
			break
		said.append(scene.scene_dialogue._text_label.text)
		scene.scene_dialogue.advance()


func _close_screens() -> void:
	var hud = root.get_node("/root/Hud")
	if hud.puzzle_screen.visible:
		hud.puzzle_screen.hide_puzzle()
	for i in 12:
		if not hud.viewer.visible:
			break
		hud.viewer.close()
		await process_frame
	await process_frame


## Stands at a place and uses it, as E does, then lets the talk finish.
func _use(scene, id: String) -> void:
	scene.player.position = scene.SPOTS[id].pos
	scene._tick()
	scene._update_nearby()
	check(scene.nearby.get("id", "") == id, "at %s" % id)
	scene._do_action(scene.nearby.action)
	_finish(scene)


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	Woodland = load("res://scripts/woodland.gd")
	root.get_node("/root/HudEvents").notification_requested.connect(func(text: String): notes.append(text))
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.completed_missions = BEFORE.duplicate()
	save.state.inventory["trail_cache_key"] = 1
	save.state.evidence["EV-PH-01"] = {"status": "examined", "points": [], "hints": 0}

	print("The Cabin on the Map")
	var w6 = await _open("res://scenes/woodland/W06.tscn", "from_W05")
	check(tracker.active_mission() == "EV-MQ-006" and int(save.state.current_chapter) == 2, "it is on, in chapter 2")
	check(_step() == "Open the Hale cabin", "the first objective is the door")
	check(not Woodland.is_open("woodland_deep_open"), "the deep woods are shut")
	w6._do_action(w6._item_by_id("W06_door").action)
	_finish(w6)
	check(_step() == "Go inside", "the door is unlocked")
	w6._do_action(w6._item_by_id("W06_door").action)
	var cabin = await _follow(w6)
	check(cabin.SCENE_ID == "hale_cabin_interior" and _step() == "Look around the cabin", "he is inside")
	_use(cabin, "cabin_table")
	_use(cabin, "cabin_clock")
	_use(cabin, "cabin_chest")
	check(_step() == "Look at the photographs", "then the photographs")
	_use(cabin, "cabin_mantel")
	check(_step() == "Something in the window", "then the window")
	cabin.player.position = Vector2(853, 365)
	cabin._tick()
	_finish(cabin)
	check(save.state.completed_missions.back() == "EV-MQ-006", "EV-MQ-006 is complete")

	print("Five Moments")
	check(tracker.active_mission() == "EV-MQ-007" and int(save.state.current_chapter) == 2, "it is on, still in chapter 2")
	_use(cabin, "cabin_mantel")
	check(not P.attempt("EV-PZ-002", ["ph05", "ph02", "ph03", "ph04", "ph01"]).ok, "a wrong order costs nothing")
	check(P.attempt("EV-PZ-002", ["ph01", "ph02", "ph03", "ph04", "ph05"]).ok, "the right order solves it")
	await _close_screens()
	cabin = await _reload(cabin)
	cabin._tick()
	_finish(cabin)
	check(int(save.state.inventory.get("cabinet_key", 0)) == 1, "a reload after the solve still finds the key, once")
	check(_step() == "Open the cabinet", "the cabinet is next")
	cabin = await _reload(cabin)
	cabin._tick()
	check(int(save.state.inventory.cabinet_key) == 1 and not cabin.scene_dialogue.is_open, "and a second reload changes nothing")
	_use(cabin, "cabin_chest")
	check(save.state.completed_missions.back() == "EV-MQ-007", "EV-MQ-007 is complete")

	print("What Silas Hid")
	check(tracker.active_mission() == "EV-MQ-008" and int(save.state.current_chapter) == 3, "it is on, in chapter 3")
	check(_step() == "Show the professor the photograph", "the professor is first")
	save.state.world_state["silas_confronted"] = true # the talk at the College: tests/silas_test.gd
	tracker.update()
	check(_step() == "Read the notebook", "the notebook is next")
	_use(cabin, "cabin_table")
	await _close_screens()
	cabin._tick()
	_finish(cabin)
	check(_step() == "Set the clock", "then the clock")
	_use(cabin, "cabin_clock")
	check(P.attempt("EV-PZ-003", ["h9", "m15"]).ok, "a quarter past nine")
	await _close_screens()
	cabin = await _reload(cabin)
	check(_step() == "Take what the clock hid" and not save.state.inventory.has("letter_unsent"), "a reload before the letter keeps it waiting")
	_use(cabin, "cabin_clock")
	check(save.state.completed_missions == BEFORE + ["EV-MQ-006", "EV-MQ-007", "EV-MQ-008"], "the three missions completed in order")
	check(tracker.active_mission() == "EV-MQ-009" and int(save.state.current_chapter) == 4, "Across the River is on, in chapter 4")
	check(Woodland.is_open("woodland_deep_open") and Woodland.is_open("woodland_passage_open"), "the deep woods and the passage are open")

	print("Outside again")
	cabin._go_to(cabin.EXITS[0].scene, cabin.EXITS[0].spawn)
	w6 = await _follow(cabin)
	check(w6.player.position == Vector2(715, 675), "he stands before the door")
	check(w6.active_blockers.is_empty(), "the trail north is clear")
	await _close(w6)
	cabin = await _open("res://scenes/HaleCabinInterior.tscn", "from_W06")
	cabin._tick()
	check(not cabin.scene_dialogue.is_open and cabin._rings.is_empty(), "coming back later, nothing repeats")
	await _close(cabin)

	print("What was given and said")
	for id in ["cabinet_key", "silas_notebook", "letter_unsent"]:
		check(int(save.state.inventory[id]) == 1, "one %s" % id)
	for id in ["EV-CL-005", "EV-CL-006"]:
		check(save.state.collected_clues.count(id) == 1, "%s once" % id)
	for title in ["The Cabin on the Map", "Five Moments", "What Silas Hid"]:
		check(notes.count("Completed: " + title) == 1, "one notice for %s" % title)
	var kept := RegEx.create_from_string(KEPT_BACK)
	check(said.size() > 15 and (said + notes).all(func(text): return kept.search(text) == null), "no line or notice gives the story away (%d lines)" % said.size())

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
