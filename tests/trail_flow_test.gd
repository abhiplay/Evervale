extends SceneTree
## Plays Signs on the Trail (EV-MQ-005) from start to finish on one save, across the real Woodland scenes W03, W04 and W05
## (scenes/woodland/Wxx.tscn): the mission becomes active, the marks are inert before it, three marks in a shuffled order set
## their flags and move the {symbols_seen} counter, the cache puzzle (EV-PZ-001: wrong order harmless, hints at 2/4/6, soft reset,
## the right order solves), taking the contents once, the single completion with both items, the flags and Amelia +5, re-entry
## without duplicates, a reload that keeps it all, and nothing that names Mara. The parts have their own tests; this one proves
## they fit together. Run: Godot --headless --path . -s res://tests/trail_flow_test.gd

var failures: Array[String] = []
var save
var tracker
var P
var notes: Array[String] = []
var puzzle_requests: Array[String] = []
var last_objective := "?"


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	var hud = root.get_node("/root/HudEvents")
	hud.notification_requested.connect(func(text: String): notes.append(text))
	hud.objective_changed.connect(func(title: String, _d: String, _c: bool): last_objective = title)
	hud.objective_cleared.connect(func(): last_objective = "")
	hud.connect("puzzle_requested", func(id: String): puzzle_requests.append(id))

	print("Before the mission: EV-MQ-004 not done")
	save.state = save.new_game_state()
	var world: Dictionary = save.state.world_state
	world["opening_stage"] = "done"
	tracker.update()
	check(tracker.active_mission() != "EV-MQ-005", "EV-MQ-005 is not on at the start of the game")

	print("The start: EV-MQ-004 done, clues 001 to 003 collected")
	_ready_state()
	world = save.state.world_state
	check(tracker.active_mission() == "EV-MQ-005", "Signs on the Trail is the active mission")
	check(_step() == "Find the carved marks along the trail", "the objective is the marks (%s)" % _step())
	check(_desc().contains("0 of 3"), "the counter starts at 0 of 3 (%s)" % _desc())

	print("The marks are inert before the mission (a save with only EV-MQ-004 done and a clue missing)")
	var held_clue: String = save.state.collected_clues.pop_back()
	tracker.update()
	check(tracker.active_mission() != "EV-MQ-005", "with a clue missing the mission is not on")
	var w3 = await _open("W03")
	check(w3._item_by_id("W03_trail_leaf").is_empty(), "the leaf mark is not offered yet")
	check(w3._item_by_id("W05_trail_cache").is_empty(), "no cache in W03 either")
	await _close(w3)
	var w5 = await _open("W05")
	check(w5._item_by_id("W05_trail_lens").is_empty() and w5._item_by_id("W05_trail_cache").is_empty(), "the lens mark and the cache are not offered yet")
	check(not world.get("trail_symbol_lens_seen", false), "no flag is set early")
	await _close(w5)
	save.state.collected_clues.append(held_clue)
	tracker.update()
	check(tracker.active_mission() == "EV-MQ-005", "with the clue back the mission is on")

	print("Three marks in a shuffled order: lens (W05), leaf (W03), fence (W04)")
	w5 = await _open("W05")
	check(w5._item_by_id("W05_trail_cache").is_empty(), "the little door is behind its leaves, and nothing points to it yet")
	var node5 = _signs(w5)
	_look(w5, "W05_trail_lens")
	check(world.get("trail_symbol_lens_seen", false) == true, "the lens mark sets its flag first")
	check(_desc().contains("1 of 3"), "the counter says 1 of 3 (%s)" % _desc())
	await _close(w5)
	w3 = await _open("W03")
	_look(w3, "W03_trail_leaf")
	check(world.get("trail_symbol_leaf_seen", false) == true, "the leaf mark sets its flag")
	check(_desc().contains("2 of 3"), "the counter says 2 of 3 (%s)" % _desc())
	check(_step() == "Find the carved marks along the trail", "still looking for the marks")
	await _close(w3)
	var w4 = await _open("W04")
	_look(w4, "W04_trail_fence")
	check(world.get("trail_symbol_fence_seen", false) == true, "the fence mark sets its flag")
	_signs(w4)._tick()
	check(_step() == "Find a saw", "all three seen: the trunk is next (%s)" % _step())
	await _close(w4)

	print("The saw and the trunk")
	w3 = await _open("W03")
	w3._do_action("trail:saw")
	_dismiss(w3)
	check(int(save.state.inventory.get("clearing_tool", 0)) == 1 and _step() == "Cut through the fallen trunk", "he has the saw (%s)" % _step())
	await _close(w3)
	w4 = await _open("W04")
	w4._do_action("unlock:woodland_west_open")
	for i in 900:
		if w4.scene_dialogue.is_open:
			w4.scene_dialogue.advance()
		if world.get("woodland_west_open", false) and not w4.scripted:
			break
		await create_timer(0.02).timeout
	check(_step() == "Open the trail cache", "the trunk is through: the objective is the cache (%s)" % _step())
	await _close(w4)

	print("The cache: the puzzle is requested, wrong input is harmless")
	w5 = await _open("W05")
	node5 = _signs(w5)
	check(node5.use_cache() == "found" and puzzle_requests.is_empty(), "first the leaves come off")
	_dismiss(w5)
	check(node5.use_cache() == "puzzle" and puzzle_requests == ["EV-PZ-001"], "with all three marks the cache asks for EV-PZ-001")
	var id := "EV-PZ-001"
	var inv_before: Dictionary = save.state.inventory.duplicate()
	var trust_before := int(save.state.character_trust.get("amelia_bennett", 0))
	P.attempt(id, ["lens", "fence", "leaf"])
	check(P.attempts(id) == 1 and P.hint_level(id) == -1, "one wrong order: counted, no hint yet")
	P.attempt(id, ["fence", "leaf", "lens"])
	check(P.attempts(id) == 2 and P.hint_level(id) == 0, "two wrong: hint level 0")
	P.attempt(id, ["lens", "leaf", "fence"])
	P.attempt(id, ["leaf", "lens", "fence"])
	check(P.hint_level(id) == 1, "four wrong: hint level 1")
	P.attempt(id, ["lens", "fence", "leaf"])
	P.attempt(id, ["fence", "lens", "leaf"])
	check(P.hint_level(id) == 2, "six wrong: hint level 2")
	check(not world.get("puzzle_pz001_solved", false) and not P.solved(id), "wrong orders never solve the lock")
	check(save.state.inventory == inv_before and int(save.state.character_trust.get("amelia_bennett", 0)) == trust_before, "nothing was lost or given")
	check(_step() == "Open the trail cache", "the objective is unchanged")
	check(node5.use_cache() == "puzzle", "the cache can still be tried")
	P.set_arrangement(id, ["lens", "", ""])
	P.soft_reset(id)
	check(P.arrangement(id).is_empty() and P.attempts(id) == 6 and P.hint_level(id) == 2, "soft reset clears the lock but keeps attempts and hints")
	check(P.reveal_alternative(id).size() == 5 and not "\n".join(PackedStringArray(P.reveal_alternative(id))).contains("1.") and not P.solved(id), "the text alternative lists the seen marks (no order) and does not solve it")

	print("The right order")
	var result: Dictionary = P.attempt(id, ["leaf", "fence", "lens"])
	check(result.ok and result.correct_positions == 3, "leaf, fence, lens solves it")
	check(world.get("puzzle_pz001_solved", false) == true, "puzzle_pz001_solved is set")
	node5._tick()
	tracker.update()
	check(_step() == "Take what the cache holds", "the objective is to take what the cache holds (%s)" % _step())
	check(not world.get("trail_cache_opened", false) and not world.get("trail_signs_rewarded", false), "nothing is taken before the player takes it")
	check(w5._item_by_id("W05_trail_cache").label == "Take what is inside", "the cache offers to take the contents")

	print("Take the contents: once")
	notes.clear()
	check(node5.use_cache() == "taken", "using the cache takes the contents")
	_dismiss(w5)
	check(world.get("trail_cache_opened", false) == true and world.get("trail_signs_rewarded", false) == true, "trail_cache_opened and trail_signs_rewarded are set")
	check(int(save.state.inventory.get("trail_cache_key", 0)) == 1 and int(save.state.inventory.get("cabin_map_partial", 0)) == 1, "the Trail Cache Key and the Partial cabin map are in the inventory")
	check(world.get("north_trail_open", false) == true and world.get("cabin_route_known", false) == true, "north_trail_open and cabin_route_known are set")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == trust_before + 5, "Amelia is +5")
	check(save.state.completed_missions.has("EV-MQ-005"), "the mission is complete")
	check(notes.count("Completed: Signs on the Trail") == 1, "the Completed notice came exactly once")
	var added := notes.filter(func(t): return t.begins_with("Added to your inventory:"))
	check(added.size() == 1 and added[0].contains("Trail Cache Key") and added[0].contains("Partial cabin map"), "one inventory notice names both items (%s)" % str(added))
	check(notes.has("Map note: the cabin route is marked"), "the map note shows")
	check(tracker.active_mission() != "EV-MQ-005", "it is no longer the active mission")
	await create_timer(0.5).timeout
	check(last_objective == "Open the Hale cabin", "the HUD objective moves on to EV-MQ-006 when the mission completes (last signal: '%s')" % last_objective)
	check(node5.use_cache() == "again" and not node5.grant_reward(), "using the cache again gives nothing more")
	_dismiss(w5)
	node5._tick()
	tracker.update()
	check(int(save.state.inventory.get("trail_cache_key", 0)) == 1 and int(save.state.inventory.get("cabin_map_partial", 0)) == 1, "no duplicate items")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == trust_before + 5, "the affinity is not repeated")
	check(notes.count("Completed: Signs on the Trail") == 1, "still one Completed notice")
	check(P.attempt(id, ["lens", "fence", "leaf"]).ok and P.solved(id), "the solved lock stays solved")
	var gated := false
	for e in w5.EXITS:
		if e.id == "W05_to_W06" and e.has("requires"):
			gated = true
	check(not gated, "W05 to W06 (the Hale Cabin) is not gated")
	await _close(w5)

	print("Re-entry: no duplicates, marks and cache stay inspectable")
	notes.clear()
	for wid in ["W03", "W04", "W05"]:
		var scene = await _open(wid)
		await create_timer(0.3).timeout
		var mark: String = {"W03": "W03_trail_leaf", "W04": "W04_trail_fence", "W05": "W05_trail_lens"}[wid]
		check(not scene._item_by_id(mark).is_empty(), "%s: the mark is still there" % wid)
		_look(scene, mark)
		_dismiss(scene)
		if wid == "W05":
			check(not scene._item_by_id("W05_trail_cache").is_empty(), "W05: the empty cache is still there")
			check(_signs(scene).use_cache() == "again", "W05: it only re-views")
			_dismiss(scene)
		await _close(scene)
	check(int(save.state.inventory.get("trail_cache_key", 0)) == 1 and int(save.state.inventory.get("cabin_map_partial", 0)) == 1, "still one of each item")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == trust_before + 5, "still +5 only")
	check(notes.filter(func(t): return t.begins_with("Added to your inventory:") or t.begins_with("Completed:") or t.begins_with("Map note:")).is_empty(), "no repeated notices")

	print("Reload keeps the state")
	save.save_game()
	save.state = save.new_game_state()
	check(save.load_game(), "the save loads")
	world = save.state.world_state
	check(P.solved(id) and world.get("puzzle_pz001_solved", false) == true, "the puzzle is still solved")
	check(world.get("trail_cache_opened", false) == true and world.get("trail_signs_rewarded", false) == true, "the cache flags persist")
	check(world.get("trail_symbol_leaf_seen", false) == true and world.get("trail_symbol_fence_seen", false) == true and world.get("trail_symbol_lens_seen", false) == true, "the three seen flags persist")
	check(save.state.completed_missions.has("EV-MQ-005") and tracker.active_mission() != "EV-MQ-005", "the mission is still complete")
	check(int(save.state.inventory.get("trail_cache_key", 0)) == 1 and int(save.state.inventory.get("cabin_map_partial", 0)) == 1, "the items persist")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == trust_before + 5, "the affinity persists")
	notes.clear()
	w5 = await _open("W05")
	await create_timer(0.4).timeout
	check(int(save.state.inventory.get("trail_cache_key", 0)) == 1 and notes.is_empty(), "reopening after the reload gives and says nothing")
	await _close(w5)

	print("Nothing names Mara")
	var blob := ""
	for file in ["res://data/missions.json", "res://data/items.json", "res://data/puzzles.json", "res://data/destinations.json", "res://scripts/trail_signs.gd", "res://scripts/puzzle.gd", "res://scripts/ui/symbol_puzzle.gd", "res://data/woodland/W03.json", "res://data/woodland/W04.json", "res://data/woodland/W05.json"]:
		var text := FileAccess.get_file_as_string(file)
		if file.ends_with("missions.json"):
			var at := text.find("EV-MQ-005")
			text = text.substr(at) if at >= 0 else text
		blob += text
	for item_id in ["trail_cache_key", "cabin_map_partial"]:
		blob += JSON.stringify(load("res://scripts/ui/ui_data.gd").item(item_id)) if ResourceLoader.exists("res://scripts/ui/ui_data.gd") else ""
	check(not blob.to_lower().contains("mara"), "no Mara in the mission, items, puzzle or trail text")
	var shown := " ".join(PackedStringArray(notes))
	check(not shown.to_lower().contains("mara"), "no Mara in the notices")

	save.state = save.new_game_state()
	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## A new game with the opening done, every main mission before EV-MQ-005 complete, and clues 001 to 003.
func _ready_state() -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	for mid in tracker.main_mission_ids():
		if mid == "EV-MQ-005":
			break
		save.state.completed_missions.append(mid)
	for clue in ["EV-CL-001", "EV-CL-002", "EV-CL-003"]:
		if not save.state.collected_clues.has(clue):
			save.state.collected_clues.append(clue)
	tracker.update()


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


func _desc() -> String:
	return tracker._fill(str(tracker.current_step().get("description", "")))


func _open(woodland_id: String):
	var scene = load("res://scenes/woodland/%s.tscn" % woodland_id).instantiate()
	scene.dry_run = true
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame
	return scene


func _close(scene) -> void:
	if is_instance_valid(scene):
		_dismiss(scene)
		scene.get_parent().remove_child(scene)
		scene.free()
	current_scene = null
	await process_frame


func _dismiss(scene) -> void:
	if "scene_dialogue" in scene and scene.scene_dialogue != null:
		scene.scene_dialogue.is_open = false


func _signs(scene):
	for child in scene.get_children():
		var script = child.get_script()
		if script != null and String(script.resource_path).ends_with("trail_signs.gd"):
			return child
	return null


func _vec(a) -> Vector2:
	return a if a is Vector2 else Vector2(float(a[0]), float(a[1]))


func _look(scene, id: String) -> void:
	var item: Dictionary = scene._item_by_id(id)
	scene.player.position = _vec(item.pos) + Vector2(0, 20)
	scene._update_nearby()
	_dismiss(scene)
	scene._do_action(item.action)
	_signs(scene)._tick()
	tracker.update()
