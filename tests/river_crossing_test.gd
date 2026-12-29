extends SceneTree
## Across the River piece by piece (scripts/river_crossing.gd, EV-MQ-009): each thing is given once, the gap in the old bridge
## exists only while the mission is on and stops Oliver from every side at every pace, both ways to mend it, the voice on the
## bridge or by the stones, the stones' order of refusals, and the cache, whole again after a save that lost part of it.
## Run: Godot --headless --path . -s res://tests/river_crossing_test.gd

const BEFORE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008"]
const CACHED := ["locket", "child_drawing", "specimen_list"]

var failures: Array[String] = []
var save
var tracker
var events
var P
var asked: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _state(completed: Array, flags := [], items := []) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.completed_missions = completed.duplicate()
	for flag in flags:
		save.state.world_state[flag] = true
	for item in items:
		save.state.inventory[item] = 1
	tracker.update()


func _open(id: String, spawn := ""):
	save.state.pending_spawn = spawn
	var scene = load("res://scenes/woodland/%s.tscn" % id).instantiate()
	scene.dry_run = true
	root.add_child(scene)
	await process_frame
	await physics_frame
	return scene


func _close(scene) -> void:
	scene.queue_free()
	await process_frame


func _node(scene):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/river_crossing.gd":
			return child
	return null


func _flag(id: String) -> bool:
	return save.state.world_state.get(id, false) == true


func _dismiss(scene) -> void:
	while scene.scene_dialogue.is_open:
		scene.scene_dialogue.advance()


## Stands at a spot and uses what is nearest there, as E does. False when that is not `id`.
func _use(scene, id: String) -> bool:
	_node(scene)._tick()
	scene.player.position = scene._item_by_id(id).get("pos", Vector2.ZERO)
	_node(scene)._tick()
	scene._update_nearby()
	var at: bool = scene.nearby.get("id", "") == id and scene.is_walkable(scene.player.position)
	if at:
		scene._do_action(scene.nearby.action)
	return at


## Pushes one way from a point and returns where he ends.
func _push(scene, from: Vector2, way: Vector2) -> Vector2:
	scene.player.position = from
	for i in 200:
		scene.move_player(way, 1.0 / 60.0)
	return scene.player.position


func _held_everywhere(scene) -> bool:
	for pace in ["normal", "fast", "sonic"]:
		events.set_walk_speed(pace)
		for y in [396.0, 415.0, 430.0, 450.0, 466.0]:
			if _push(scene, Vector2(720, y), Vector2.RIGHT).x > 764.5 or _push(scene, Vector2(940, y), Vector2.LEFT).x < 891.5:
				return false
			if _push(scene, Vector2(740, y), Vector2(1, 1).normalized()).y > 500.0 or _push(scene, Vector2(910, y), Vector2(-1, 1).normalized()).y > 500.0:
				return false
		for x in [775.0, 800.0, 830.0, 860.0]:
			if _push(scene, Vector2(x, 600), Vector2.UP).y < 547.5:
				return false
	events.set_walk_speed("normal")
	return true


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	events = root.get_node("/root/HudEvents")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	save.save_path = "user://river_crossing_test.json"
	events.puzzle_requested.connect(func(id: String): asked.append(id))

	print("Things to pick up")
	for entry in [["W07", "W07_rope", "rope"], ["W08", "W08_stone", "stone"], ["W13", "W13_crate", "fishing_rod"], ["W13", "W13_boat", "miners_tool"]]:
		_state(BEFORE.slice(0, 9))
		var early = await _open(entry[0])
		_use(early, entry[1])
		check(not save.state.inventory.has(entry[2]), "%s: nothing before the mission" % entry[1])
		_dismiss(early)
		await _close(early)
		_state(BEFORE)
		var scene = await _open(entry[0])
		check(_use(scene, entry[1]) and int(save.state.inventory.get(entry[2], 0)) == 1, "%s gives the %s" % [entry[1], entry[2]])
		_dismiss(scene)
		_use(scene, entry[1])
		_dismiss(scene)
		check(int(save.state.inventory[entry[2]]) == 1, "and only once")
		await _close(scene)
		save.state.inventory.erase(entry[2])
		scene = await _open(entry[0])
		check(int(save.state.inventory.get(entry[2], 0)) == 1, "a save that lost it gets it back")
		await _close(scene)
	_state(BEFORE + ["EV-MQ-009"])
	var w = await _open("W13")
	check(_use(w, "W13_boat") and save.state.inventory.has("miners_tool"), "the pick can still be taken after the mission")
	_dismiss(w)
	check(w._item_by_id("W13_crate").action == "talk:W13_crate", "the crate is an ordinary crate again")
	await _close(w)

	print("The gap")
	for entry in [[[], [], "a fresh game"], [BEFORE.slice(0, 9), [], "What Silas Hid is on"], [BEFORE + ["EV-MQ-009"], ["creek_bridge_fixed"], "the mission is done"]]:
		_state(entry[0], entry[1])
		w = await _open("W12")
		check(w.blockers.is_empty() and w.is_walkable(Vector2(828, 430)), "no gap: %s" % entry[2])
		await _close(w)
	_state(BEFORE)
	w = await _open("W12")
	check(w.blockers.size() == 1 and w.active_blockers.size() == 1, "one gap while the mission is on")
	check(_held_everywhere(w), "he can not get over it from the west, east or south, at any pace")
	check(w.last_message == "The middle planks are gone.", "and is told why")
	w.refresh_routes()
	_node(w)._tick()
	check(w.blockers.size() == 1 and w.active_blockers.size() == 1, "it survives a refresh, still one")
	w.click_walker.go_to(Vector2(1000, 430))
	check(not FileAccess.get_file_as_string("res://data/woodland/W12.json").contains("bridge_gap"), "it is not in the scene's data")

	print("Without anything to mend it with")
	for side in [Vector2(700, 430), Vector2(930, 430), Vector2(820, 585)]:
		w.player.position = side
		_node(w)._tick()
		w._update_nearby()
		check(w.nearby.get("id", "") == "W12_bridge" and w.is_walkable(w.nearby.pos), "the bridge can be used from %s" % side)
	check(w.nearby.label == "Old plank bridge", "it is not offered to be mended")
	w._do_action(w.nearby.action)
	check(w.scene_dialogue.is_open and not _flag("creek_bridge_fixed"), "he only says what is wrong")
	_dismiss(w)
	check(_use(w, "W12_stones") and not asked.has("EV-PZ-004"), "the stones wait for the bridge")
	_dismiss(w)
	check(w._item_by_id("W12_cache").is_empty(), "no cache yet")
	await _close(w)
	for one in ["rope", "stone"]:
		_state(BEFORE, [], [one])
		w = await _open("W12")
		check(_node(w).act("river:W12_bridge") == "broken" and not _flag("creek_bridge_fixed"), "the %s alone is not enough" % one)
		_dismiss(w)
		await _close(w)

	print("Mending it")
	for way in [["fishing_rod"], ["rope", "stone"]]:
		_state(BEFORE, [], way)
		w = await _open("W12")
		w.player.position = Vector2(720, 430)
		_node(w)._tick()
		w._update_nearby()
		check(w.nearby.label == "Mend the bridge", "%s: it can be mended" % [way])
		w._do_action(w.nearby.action)
		_dismiss(w)
		check(_flag("creek_bridge_fixed") and way.all(func(id): return save.state.inventory[id] == 1), "it is mended and nothing is used up")
		_node(w)._tick()
		check(w.blockers.is_empty() and w.active_blockers.is_empty(), "the gap is gone")
		check(_push(w, Vector2(720, 430), Vector2.RIGHT).x > 1000.0, "he can cross")
		check(_push(w, Vector2(820, 600), Vector2.UP).y < 440.0, "and come up from the south path")
		check(w._item_by_id("W12_bridge").action == "talk:W12_bridge" and w._item_by_id("W12_bridge").pos == Vector2(840, 430), "the bridge has its own words again")
		await _close(w)

	print("The voice, on the bridge")
	_state(BEFORE, ["creek_bridge_fixed"])
	w = await _open("W12")
	w.player.position = Vector2(700, 430)
	_node(w)._tick()
	check(not _flag("river_voice_heard"), "not before he is on the mended part")
	w.player.position = Vector2(828, 430)
	_node(w)._tick()
	check(_flag("river_voice_heard") and w.scene_dialogue._speaker_label.text == "A familiar voice", "it calls there, without a name")
	_dismiss(w)
	_node(w)._tick()
	check(not w.scene_dialogue.is_open, "once")

	print("The stones")
	check(_use(w, "W12_stones") and asked.is_empty(), "the first look is for the marks")
	_dismiss(w)
	check(asked == ["EV-PZ-004"], "then the puzzle opens")
	root.get_node("/root/Hud").puzzle_screen.hide_puzzle()
	check(_use(w, "W12_stones") and asked.size() == 2 and not w.scene_dialogue.is_open, "after that it opens at once")
	root.get_node("/root/Hud").puzzle_screen.hide_puzzle()
	check(w._item_by_id("W12_cache").is_empty(), "the cache is shut")
	P.attempt("EV-PZ-004", ["moon", "leaf", "wave"])
	_node(w)._tick()
	check(str(tracker.current_step().title) == "Open the river cache", "solved: the cache is next")
	check(_use(w, "W12_stones") and asked.size() == 2, "the stones are done")
	_dismiss(w)
	await _close(w)

	print("The voice, by the stones")
	_state(BEFORE, ["creek_bridge_fixed"])
	w = await _open("W12", "from_W15")
	_node(w)._tick()
	check(not _flag("river_voice_heard"), "coming the long way it does not call at once")
	w.player.position = Vector2(815, 700)
	_node(w)._tick()
	check(_flag("river_voice_heard"), "it calls near the stones")
	_dismiss(w)
	await _close(w)

	print("The cache")
	_state(BEFORE, ["creek_bridge_fixed", "river_voice_heard"])
	P.attempt("EV-PZ-004", ["moon", "leaf", "wave"])
	w = await _open("W12")
	check(_use(w, "W12_cache") and CACHED.all(func(id): return save.state.inventory.get(id, 0) == 1), "it holds the locket, the drawing and the list")
	_dismiss(w)
	check(save.state.collected_clues.count("EV-CL-007") == 1 and save.state.completed_missions.has("EV-MQ-009"), "the clue is noted and the mission is complete")
	check(_use(w, "W12_cache") and CACHED.all(func(id): return save.state.inventory[id] == 1), "a second look gives nothing more")
	_dismiss(w)
	await _close(w)
	for lost in CACHED + ["EV-CL-007"]:
		_state(BEFORE, ["creek_bridge_fixed", "river_voice_heard", "river_cache_opened", "puzzle_pz004_solved"], CACHED)
		P.attempt("EV-PZ-004", ["moon", "leaf", "wave"])
		save.state.collected_clues.append("EV-CL-007")
		save.state.inventory.erase(lost)
		save.state.collected_clues.erase(lost)
		for i in 2:
			w = await _open("W12")
			await _close(w)
		check(CACHED.all(func(id): return save.state.inventory.get(id, 0) == 1) and save.state.collected_clues.count("EV-CL-007") == 1, "a save without %s is made whole, once" % lost)
		check(save.state.completed_missions.count("EV-MQ-009") == 1, "and the mission completes once")

	save.state = save.new_game_state()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
