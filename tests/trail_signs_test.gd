extends SceneTree
## Checks the trail integration of Signs on the Trail (EV-MQ-005): the carved marks in W03/W04/W05 and the cache in W05
## (scripts/trail_signs.gd, data/woodland/W03..W05.json). Reachability (flood fill on the walkable polygons from the spawn),
## inactive until the mission is on, seen flags and re-inspection, the cache (locked, puzzle request, take contents), the
## once-only flag-first reward, reload safety, no gating of W05 to W06, and no reveals in the text.
## Run: Godot --headless --path . -s res://tests/trail_signs_test.gd

var failures: Array[String] = []
var save
var tracker
var notes: Array[String] = []
var puzzle_requests: Array[String] = []
var seen_text := ""


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	var hud = root.get_node("/root/HudEvents")
	hud.notification_requested.connect(func(text: String): notes.append(text))
	if hud.has_signal("puzzle_requested"):
		hud.connect("puzzle_requested", func(id: String): puzzle_requests.append(id))

	_fresh_state(false)
	await _reachability()
	await _inactive_then_active()
	await _marks()
	await _cache_and_reward()
	await _reload()
	await _lane_priority()
	_texts()

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## A new game with the missions before EV-MQ-005 done (and its availability clues), or not.
func _fresh_state(mission_on: bool) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	if mission_on:
		for id in tracker.main_mission_ids():
			if id == "EV-MQ-005":
				break
			save.state.completed_missions.append(id)
		for clue in ["EV-CL-001", "EV-CL-002", "EV-CL-003"]:
			if not save.state.collected_clues.has(clue):
				save.state.collected_clues.append(clue)


func _open(woodland_id: String, spawn: String = ""):
	if spawn != "":
		save.state.pending_spawn = spawn
	var scene = load("res://scripts/woodland_scene.gd").new()
	scene.set_meta("woodland_id", woodland_id)
	scene.dry_run = true
	root.add_child(scene)
	for i in 3:
		await process_frame
	return scene


func _close(scene) -> void:
	scene.get_parent().remove_child(scene)
	scene.free()
	await process_frame


func _signs(scene):
	for child in scene.get_children():
		var script = child.get_script()
		if script != null and String(script.resource_path).ends_with("trail_signs.gd"):
			return child
	return null


## Cells (step 8 px) reachable from the spawn over the walkable polygons.
func _reachable(scene) -> Dictionary:
	var step := 8
	var start := Vector2i(roundi(scene.player.position.x / step), roundi(scene.player.position.y / step))
	var seen := {start: true}
	var queue := [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cell + d
			if seen.has(n) or n.x < 0 or n.y < 0 or n.x * step > 1672 or n.y * step > 941:
				continue
			if scene.is_walkable(Vector2(n.x * step, n.y * step)):
				seen[n] = true
				queue.append(n)
	return seen


## True when a reachable standing point lies within the interaction radius of the spot.
func _reachable_near(scene, cells: Dictionary, spot: Vector2) -> bool:
	for cell in cells:
		if Vector2(cell.x * 8, cell.y * 8).distance_to(spot) <= scene.INTERACT_RADIUS - 6.0:
			return true
	return false


func _reachability() -> void:
	print("=== Every mark and the cache can be reached from the way in ===")
	var spots := {"W03": ["W03_trail_leaf"], "W04": ["W04_trail_fence"], "W05": ["W05_trail_lens", "W05_trail_cache"]}
	for wid in spots:
		var scene = await _open(wid)
		var cells := _reachable(scene)
		for id in spots[wid]:
			var item: Dictionary = scene._item_by_id(id) if not scene._item_by_id(id).is_empty() else _raw(scene, id)
			check(not item.is_empty(), "%s is in the data" % id)
			check(_reachable_near(scene, cells, _vec(item.pos)), "%s has reachable ground within reach (%s)" % [id, str(item.pos)])
		for e in scene.EXITS:
			if e.has("requires"):
				continue
			check(cells.has(Vector2i(roundi(e.rect.get_center().x / 8.0), roundi(e.rect.get_center().y / 8.0))) or _reachable_near(scene, cells, e.rect.get_center()), "exit %s is still reachable" % e.id)
		await _close(scene)


func _raw(scene, id: String) -> Dictionary:
	for raw in scene.data.get("interactables", []):
		if raw.get("id", "") == id:
			return raw
	return {}


func _vec(a) -> Vector2:
	return a if a is Vector2 else Vector2(float(a[0]), float(a[1]))


func _inactive_then_active() -> void:
	print("=== Inactive until EV-MQ-005 is the active mission ===")
	_fresh_state(false)
	var scene = await _open("W03")
	var node = _signs(scene)
	check(node != null, "the trail node is attached in W03")
	check(scene._item_by_id("W03_trail_leaf").is_empty(), "no mark is offered before the mission is on")
	check(tracker.active_mission() != "EV-MQ-005", "the mission is not active yet")
	await _close(scene)
	_fresh_state(true)
	check(tracker.active_mission() == "EV-MQ-005", "the mission is active once the earlier missions and clues hold")
	scene = await _open("W03")
	check(not scene._item_by_id("W03_trail_leaf").is_empty(), "the mark is offered once the mission is on")
	check(save.state.world_state.get("trail_symbol_leaf_seen", false) != true, "nothing set early")
	await _close(scene)
	var other = await _open("W02")
	check(_signs(other) == null, "other woodland scenes have no trail node")
	await _close(other)


func _look(scene, id: String) -> void:
	var item: Dictionary = scene._item_by_id(id)
	scene.player.position = _vec(item.pos) + Vector2(0, 20)
	scene._update_nearby()
	scene.scene_dialogue.is_open = false
	scene._do_action(item.action)


func _marks() -> void:
	print("=== The marks set their flags in any order and stay inspectable ===")
	_fresh_state(true)
	var world: Dictionary = save.state.world_state
	var step: String = tracker.current_step().get("title", "")
	check(step == "Find the carved marks along the trail", "objective is the marks (%s)" % step)
	var w5 = await _open("W05")
	_look(w5, "W05_trail_lens")
	check(world.get("trail_symbol_lens_seen", false) == true, "the lens mark sets its flag first (any order)")
	check(world.get("trail_symbol_leaf_seen", false) != true, "the others are untouched")
	var lens: Dictionary = w5._item_by_id("W05_trail_lens")
	_signs(w5)._tick()
	check(lens.lines == _raw(w5, "W05_trail_lens").lines_again, "a seen mark gives its re-view lines")
	_look(w5, "W05_trail_lens")
	check(world.get("trail_symbol_lens_seen", false) == true, "re-inspecting is harmless")
	await _close(w5)
	var w4 = await _open("W04")
	_look(w4, "W04_trail_fence")
	check(world.get("trail_symbol_fence_seen", false) == true, "the fence mark sets its flag")
	await _close(w4)
	var w3 = await _open("W03")
	_look(w3, "W03_trail_leaf")
	check(world.get("trail_symbol_leaf_seen", false) == true, "the leaf mark sets its flag")
	_signs(w3)._tick()
	world["old_saw_found"] = true # the saw and the trunk: tests/fallen_trunk_test.gd
	world["woodland_west_open"] = true
	check(tracker.current_step().get("title", "") == "Open the trail cache", "all three seen and the trunk cut: the objective is the cache (%s)" % tracker.current_step().get("title", ""))
	check(tracker.current_step().get("description", "") != "", "the step has a description")
	await _close(w3)


func _cache_and_reward() -> void:
	print("=== The cache: locked, puzzle, take, reward once ===")
	var world: Dictionary = save.state.world_state
	# First a cache with marks missing.
	var keep := {}
	for flag in ["trail_symbol_leaf_seen", "trail_symbol_fence_seen", "trail_symbol_lens_seen"]:
		keep[flag] = world.get(flag, false)
	world["trail_symbol_fence_seen"] = false
	world["woodland_west_open"] = true
	world["old_saw_found"] = true
	world["trail_hollow_found"] = true
	var scene = await _open("W05")
	var node = _signs(scene)
	var cache_item: Dictionary = scene._item_by_id("W05_trail_cache")
	check(not cache_item.is_empty() and cache_item.action == "trail:cache", "the cache is offered with its own action")
	check(node.use_cache() == "locked", "with a mark missing the cache stays shut")
	check(puzzle_requests.is_empty(), "no puzzle is opened with a mark missing")
	world["trail_symbol_fence_seen"] = true
	var result: String = node.use_cache()
	var has_signal: bool = root.get_node("/root/HudEvents").has_signal("puzzle_requested")
	check(result == ("puzzle" if has_signal else "no_puzzle"), "with all marks the cache asks for the puzzle (%s, signal %s)" % [result, str(has_signal)])
	if has_signal:
		check(puzzle_requests == ["EV-PZ-001"], "the request names EV-PZ-001")
	check(world.get("trail_cache_opened", false) != true, "nothing is taken before the puzzle is solved")
	check(world.get("trail_signs_rewarded", false) != true, "no reward yet")

	# Solve it the way the puzzle base records it.
	if not world.has("puzzles"):
		world["puzzles"] = {}
	world["puzzles"]["EV-PZ-001"] = {"solved": true, "attempts": 1, "hints": 0, "state": ["leaf", "fence", "lens"]}
	node._tick()
	check(world.get("puzzle_pz001_solved", false) == true, "a solved puzzle sets puzzle_pz001_solved")
	check(cache_item.label == "Take what is inside", "the cache now offers to take the contents")
	check(tracker.current_step().get("title", "") == "Take what the cache holds", "objective: take what the cache holds (%s)" % tracker.current_step().get("title", ""))
	notes.clear()
	var affinity_before := int(save.state.character_trust.get("amelia_bennett", 0))
	check(node.use_cache() == "taken", "using it takes the contents")
	check(world.get("trail_cache_opened", false) == true, "trail_cache_opened is set")
	check(world.get("trail_signs_rewarded", false) == true, "trail_signs_rewarded is set (flag first)")
	check(int(save.state.inventory.get("trail_cache_key", 0)) == 1, "Trail Cache Key given")
	check(int(save.state.inventory.get("cabin_map_partial", 0)) == 1, "Partial cabin map given")
	check(world.get("north_trail_open", false) == true and world.get("cabin_route_known", false) == true, "north_trail_open and cabin_route_known set")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == affinity_before + 5, "Amelia affinity +5")
	var added := notes.filter(func(t): return t.begins_with("Added to your inventory:"))
	var map_note := notes.find("Map note: the cabin route is marked")
	check(added.size() == 1 and added[0].contains("Trail Cache Key") and added[0].contains("Partial cabin map"), "inventory notice names both items (%s)" % str(added))
	check(map_note > notes.find(added[0]) if not added.is_empty() else false, "the map note comes after the inventory notice")
	check(save.state.completed_missions.has("EV-MQ-005"), "the mission is complete")
	check(notes.count("Completed: Signs on the Trail") == 1, "the Completed notice came once")

	print("  -- once only")
	check(node.use_cache() == "again", "a second use only re-views the empty cache")
	check(not node.grant_reward(), "the reward is not granted twice")
	node._tick()
	check(int(save.state.inventory.get("trail_cache_key", 0)) == 1 and int(save.state.inventory.get("cabin_map_partial", 0)) == 1, "items not duplicated")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == affinity_before + 5, "affinity not repeated")
	check(not scene._item_by_id("W05_trail_cache").is_empty() and not scene._item_by_id("W05_trail_lens").is_empty(), "the cache and the mark stay inspectable after the mission")
	check(tracker.active_mission() != "EV-MQ-005", "the mission is no longer active")
	# No gating of the way to the cabin.
	var gated := false
	for e in scene.EXITS:
		if e.id == "W05_to_W06" and e.has("requires"):
			gated = true
	check(not gated, "W05 to W06 is not gated")
	var blocker_ids: Array = scene.blockers.map(func(b): return b.id)
	blocker_ids.sort()
	check(blocker_ids == ["W05_W07_overgrowth", "W05_W15_ring"], "no trail blockers: only the ring and the start-range overgrowth east (%s)" % str(blocker_ids))
	await _close(scene)


func _reload() -> void:
	print("=== Reload safe ===")
	save.save_game()
	var world: Dictionary = save.state.world_state
	var before := notes.size()
	var scene = await _open("W05")
	await create_timer(0.5).timeout
	check(int(save.state.inventory.get("trail_cache_key", 0)) == 1, "still one key after reopening")
	check(notes.size() == before, "no repeated notices on reopening (%d new)" % (notes.size() - before))
	check(world.get("trail_signs_rewarded", false) == true, "rewarded flag persists")
	await _close(scene)
	# A save with the cache opened but the reward missing (a crash between) rewards on the next visit, once.
	world["trail_signs_rewarded"] = false
	save.state.inventory.erase("trail_cache_key")
	save.state.inventory.erase("cabin_map_partial")
	scene = await _open("W05")
	await create_timer(0.5).timeout
	check(int(save.state.inventory.get("trail_cache_key", 0)) == 1, "a missed reward is granted on the next visit")
	await _close(scene)

	print("=== Drawing ===")
	var script = load("res://scripts/trail_signs.gd")
	for symbol in ["leaf", "fence", "lens"]:
		check(script.SIGNS.keys().any(func(id): return script.SIGNS[id] == symbol and script.CARVED.has(id)), "the %s carving has its place in the picture" % symbol)


func _texts() -> void:
	print("=== Text ===")
	var blob := ""
	for wid in ["W03", "W04", "W05"]:
		blob += FileAccess.get_file_as_string("res://data/woodland/%s.json" % wid)
	blob += FileAccess.get_file_as_string("res://scripts/trail_signs.gd")
	for word in ["Mara", "Witch", "Unremembered", "hooded"]:
		check(not blob.contains(word), "no \"%s\" in the trail text" % word)


## At the north end of the W04 lane the carved mark must win the prompt (nearest interactable within the interact radius,
## exterior_home.gd _update_nearby) from every walkable point within 60 px of it, so the "Clear the trunk" prompt does not hide it.
func _lane_priority() -> void:
	print("=== W04: the carved mark wins the prompt anywhere near it in the lane ===")
	_fresh_state(true)
	var w4 = await _open("W04")
	_signs(w4)._tick()
	var mark: Dictionary = w4._item_by_id("W04_trail_fence")
	check(not mark.is_empty(), "the mark is in the scene while the mission is on")
	var mark_pos: Vector2 = mark.pos
	var tested := 0
	var losses: Array[String] = []
	for y in range(int(mark_pos.y) - 60, int(mark_pos.y) + 61, 2):
		for x in range(int(mark_pos.x) - 60, int(mark_pos.x) + 61, 2):
			var p := Vector2(x, y)
			if p.distance_to(mark_pos) > 60.0 or not w4.is_walkable(p):
				continue
			tested += 1
			var best: float = w4.INTERACT_RADIUS
			var winner := ""
			for item in w4.interactables:
				var d: float = p.distance_to(item.pos)
				if d < best:
					best = d
					winner = String(item.id)
			if winner != "W04_trail_fence":
				losses.append("%s -> %s" % [str(p), winner])
	check(tested > 20, "walkable points within 60 px of the mark were tested (%d)" % tested)
	check(losses.is_empty(), "the mark is the nearest interactable at all of them (%d losses, e.g. %s)" % [losses.size(), str(losses.slice(0, 4))])
	for item in w4.interactables:
		print("    interactable %s at %s" % [item.id, str(item.pos)])
	await _close(w4)
