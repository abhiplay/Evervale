extends SceneTree
## Plays Remember Evervale (EV-MQ-011) steps 1 to 7 on foot, from the end of The Living Garden: the cabin table and the lantern, then
## W06, W05, the passage to W15, W16, W18, W19 and the old garden at dusk. One click for each walk, and a save and a load between scenes.
## Run: Godot --headless --path . -s res://tests/finale_flow_test.gd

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


## Hears a scene out that looks away between its lines (the tall figure, forest_spirit.gd), until Oliver is free again.
func _hear_out(scene) -> void:
	var until := Time.get_ticks_msec() + 25000
	while (scene.scripted or scene.scene_dialogue.is_open) and Time.get_ticks_msec() < until:
		_listen(scene)
		await process_frame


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

const KEPT_BACK := "(?i)\\b(mara|witch\\w*|unremembered|hollow)\\b|arthur.s daughter"

var scene


## One click, and time passes until he stops, leaves, or somebody speaks.
func _walk(target: Vector2) -> void:
	scene.click_walker.go_to(target)
	for i in 2400:
		scene._physics_process(1.0 / 60.0)
		var phase_node = _node(scene, "finale")
		if phase_node != null:
			phase_node._physics_process(1.0 / 60.0)
		if scene.transitioning or scene.scene_dialogue.is_open or not scene.click_walker.is_walking():
			return


func _go(to: String) -> void:
	for exit in scene.EXITS:
		if String(exit.scene).ends_with("/%s.tscn" % to):
			_walk(exit.rect.get_center())
	var left: bool = String(scene.last_go_to.get("scene", "")).ends_with("/%s.tscn" % to)
	check(left, "walked from %s to %s" % [scene.SCENE_ID, to])
	if not left:
		return
	var next: Dictionary = scene.last_go_to
	await _close(scene)
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()
	scene = await _open(next.scene, next.spawn)


## Walks to a thing and uses it.
func _do(id: String) -> void:
	var there := _items(scene, id)
	check(there.size() == 1, "%s is there" % id)
	if there.is_empty():
		return
	_walk(there[0].pos)
	scene._update_nearby()
	check(scene.nearby.get("id", "") == id, "walked to %s" % id)
	scene._do_action(scene.nearby.get("action", ""))
	_listen(scene)
	await process_frame


func _initialize() -> void:
	await _setup("finale_flow_test")
	_state()
	scene = await _open(CABIN, "from_W06")
	check(tracker.active_mission() == "EV-MQ-011" and int(save.state.current_chapter) == 6 and _step() == "Put it all together", "the last mission is on, in chapter 6")
	for entry in BOARD:
		await _do("cabin_table")
		await _solve(entry[1])
	_node(scene, "connection_board")._tick()
	_listen(scene)
	check(_step() == "Take a light", "the evidence is connected")
	scene._tick()
	await _do("cabin_mantel")
	check(_step() == "Go to the old garden at dusk", "he has the lantern")
	for to in ["W06", "W05", "W15", "W16", "W18", "W19", "W20"]:
		await _go(to)
	check(_node(scene, "finale").dusk != null, "it is dusk in the old garden")
	await _do("finale_woman")
	check(_step() == "Speak to the hooded woman", "they have met")
	await _do("finale_gentle")
	check(_step() == "Stay together", "he spoke gently")
	_node(scene, "finale")._tick()
	_walk(_items(scene, "finale_path")[0].pos)
	check(scene.scene_dialogue.is_open and _flag("finale_voices_heard"), "a voice calls on the way to the beds")
	await _hear_out(scene)
	await process_frame
	await _do("finale_path")
	check(_step() == "Restore the five beds", "they did not follow it")
	await _do("finale_beds")
	await _solve(PLANTS.map(func(p): return p.trim_prefix("plant_")))
	_node(scene, "finale")._tick()
	_listen(scene)
	await process_frame
	check(_step() == "Make the promise", "the five beds are planted")
	_node(scene, "finale")._tick()
	await _do("finale_promise")
	await _hear_out(scene)
	check(_step() == "Join the lantern evening", "the promise is made, and the village is next")
	check(tracker.active_mission() == "EV-MQ-011" and save.state.completed_missions == BEFORE, "the mission goes on")
	var kept := RegEx.create_from_string(KEPT_BACK)
	check(said.size() >= 12 and (said + notes).all(func(text): return kept.search(text) == null), "nothing gives the story away (%d lines)" % said.size())
	await _go("W19")
	await _close(scene)
	_done()
