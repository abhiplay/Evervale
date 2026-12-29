extends SceneTree
## The evidence on the cabin table (scripts/connection_board.gd, EV-MQ-011 step 1): the table is borrowed only while it is wanted, the three
## puzzles come in order, and the truth is understood once.
## Run: Godot --headless --path . -s res://tests/connection_board_test.gd

const BEFORE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010"]
const CABIN_FLAGS := ["cabin_door_opened", "cabin_study_seen", "cabin_clock_seen", "cabin_cabinet_seen", "cabin_photos_taken", "cabin_key_found",
	"cabinet_opened", "cabin_clock_opened", "cabin_reflection_seen", "cabin_hub_rewarded", "cabin_hub_open", "silas_hid_rewarded",
	"woodland_deep_open", "bridge_route_known", "storm_date_known", "creek_bridge_fixed", "memory_plants_done", "herbarium_seen", "garden_recess_opened"]
const PLANTS := ["plant_hearthroot", "plant_twinheart", "plant_emberveil", "plant_clearwort", "plant_lanternlily"]
const SOLVED := ["EV-PZ-002", "EV-PZ-003", "EV-PZ-004", "EV-PZ-005"]
const BOARD := [["EV-PZ-006-A", ["cloak", "fabric"]], ["EV-PZ-006-B", ["locket", "girl"]], ["EV-PZ-006-C", ["silas_papers", "she_lived"]]]
const CONNECTED := ["EV-PH-05", "EV-CL-002", "EV-CL-007", "EV-PH-04", "EV-CL-005", "EV-CL-006", "EV-CL-008"]
const CABIN := "res://scenes/HaleCabinInterior.tscn"
const W20 := "res://scenes/woodland/W20.tscn"
const TRUTH := "evflag_090_truth_understood"

var failures: Array[String] = []
var notes: Array[String] = []
var said: Array[String] = []
var save
var tracker
var P
var hud


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _setup(file: String) -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	hud = root.get_node("/root/Hud")
	save.save_path = "user://%s.json" % file
	root.get_node("/root/HudEvents").notification_requested.connect(func(text: String): notes.append(text))


## A save from the end of The Living Garden, with whatever flags and items come on top.
func _state(flags := [], items := [], completed := BEFORE) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	for flag in CABIN_FLAGS + flags:
		save.state.world_state[flag] = true
	save.state.completed_missions = completed.duplicate()
	for item in PLANTS + ["silas_notebook", "letter_unsent", "cabinet_key", "specimen_list"] + items:
		save.state.inventory[item] = 1
	save.state.opened_items["silas_notebook"] = true
	for id in ["EV-PH-01", "EV-PH-02", "EV-PH-03"] + CONNECTED:
		save.state.evidence[id] = {"status": "discovered", "points": [], "hints": 0}
		if id.begins_with("EV-CL"):
			save.state.collected_clues.append(id)
	for id in SOLVED:
		P.attempt(id, P.definition(id).answer)
	tracker.update()


func _open(path: String, spawn := ""):
	save.state.pending_spawn = spawn
	var scene = load(path).instantiate()
	scene.dry_run = true
	root.add_child(scene)
	await process_frame
	await physics_frame
	return scene


func _close(scene) -> void:
	scene.queue_free()
	await process_frame


## Out, saved, loaded, and in again.
func _reload(scene, path: String):
	await _close(scene)
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()
	return await _open(path)


func _node(scene, script: String):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/%s.gd" % script:
			return child
	return null


func _items(scene, id: String) -> Array:
	return scene.interactables.filter(func(item): return item.get("id", "") == id)


func _flag(id: String) -> bool:
	return save.state.world_state.get(id, false) == true


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


## Reads the talk to its end.
func _listen(scene) -> void:
	for i in 80:
		if not scene.scene_dialogue.is_open:
			return
		said.append(scene.scene_dialogue._text_label.text)
		scene.scene_dialogue.advance()


## Stands at a spot and uses what is nearest there, by the scene's own _do_action, as E does.
func _use(scene, id: String) -> bool:
	var there := _items(scene, id)
	if there.is_empty():
		return false
	scene.player.position = there[0].pos
	scene._update_nearby()
	var at: bool = scene.nearby.get("id", "") == id
	if at:
		scene._do_action(scene.nearby.action)
	return at


## The puzzle on the screen is solved there, tile by tile.
func _solve(answer: Array) -> void:
	for id in answer:
		hud.puzzle_screen._choose(id)
	hud.puzzle_screen._on_try()
	if hud.puzzle_screen.visible:
		hud.puzzle_screen.hide_puzzle()
	await process_frame


func _done() -> void:
	save.state = save.new_game_state()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## Without the last letter The Living Garden is still the mission.
func _back_to_the_living_garden() -> void:
	save.state.collected_clues.erase("EV-CL-008")
	save.state.completed_missions = BEFORE.slice(0, 11)
	save.state.current_chapter = 5
	check(tracker.active_mission() == "EV-MQ-010", "The Living Garden is on")


func _initialize() -> void:
	await _setup("connection_board_test")

	print("Outside the mission")
	_state([], [], BEFORE.slice(0, 11))
	_back_to_the_living_garden()
	var cabin = await _open(CABIN)
	var board = _node(cabin, "connection_board")
	check(board != null and _items(cabin, "cabin_table")[0].action == "cabin:study", "before the mission the table is the cabin's own")
	check(board.act("board:lay") == "nothing" and not hud.puzzle_screen.visible, "and there is nothing to lay out")
	await _close(cabin)

	print("In order")
	_state()
	check(tracker.active_mission() == "EV-MQ-011" and _step() == "Put it all together", "the mission is on")
	cabin = await _open(CABIN)
	board = _node(cabin, "connection_board")
	check(board.act("cabin:clock") == "", "other actions are not the board's")
	for i in 3:
		var tables := _items(cabin, "cabin_table")
		check(tables.size() == 1 and tables[0].action == "board:lay" and tables[0].label == "Lay out the evidence", "one table, for the evidence")
		check(_use(cabin, "cabin_table") and hud.puzzle_screen.visible and hud.puzzle_screen.puzzle_id == BOARD[i][0], "it opens %s" % BOARD[i][0])
		check(not _flag(TRUTH), "not understood yet")
		cabin.scripted = i == 2
		await _solve(BOARD[i][1])
		check(P.solved(BOARD[i][0]), "%s is solved" % BOARD[i][0])
		if i == 1:
			cabin = await _reload(cabin, CABIN)
			board = _node(cabin, "connection_board")
		if i < 2:
			board._tick()
			check(not _flag(TRUTH), "%d of 3 is not enough" % (i + 1))
	board._tick()
	check(not _flag(TRUTH), "it waits while something else is going on")
	cabin.scripted = false
	board._tick()
	check(_flag(TRUTH) and cabin.scene_dialogue.is_open, "then the truth is understood, and Amelia says it")
	check(CONNECTED.all(func(id): return save.evidence_status(id) == "connected"), "the seven pieces are connected")
	check(save.evidence_status("EV-PH-02") == "discovered", "and no others")
	_listen(cabin)
	await process_frame
	board._tick()
	check(not cabin.scene_dialogue.is_open, "she says it once")
	check(_step() == "Take a light", "the lantern is next")

	print("The table is given back")
	cabin._tick()
	check(_items(cabin, "cabin_table")[0].action == "cabin:study" and _items(cabin, "cabin_table")[0].label == "Silas's notebook", "it holds the notebook again")
	check(_use(cabin, "cabin_mantel") and int(save.state.inventory.get("lantern", 0)) == 1, "the mantel gives the lantern")
	_listen(cabin)
	await _close(cabin)

	print("A save cut short")
	save.state.evidence["EV-CL-007"]["status"] = "discovered"
	save.state.evidence["EV-PH-04"]["status"] = "resolved"
	cabin = await _open(CABIN)
	check(save.evidence_status("EV-CL-007") == "connected" and save.evidence_status("EV-PH-04") == "resolved", "what was missed is connected, and nothing goes back")
	await _close(cabin)
	_done()
