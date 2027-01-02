extends SceneTree
## Checks the Woodland engine (scripts/woodland_scene.gd, scripts/woodland.gd) against a small fixture
## (tests/fixtures/woodland_fixture.json): the walkable limit, paired exit transition, blocked exit inactive until its flag,
## blocker subtracting walkable, re-trigger guard, tool unlock interactable, story flags, graph, scenes and items.
## Pictures are read from disk when not imported. Run:
## Godot --headless --path . -s res://tests/woodland_engine_test.gd

var Woodland
const FIXTURE := "res://tests/fixtures/woodland_fixture.json"

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _fresh(spawn: String):
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.pending_spawn = spawn
	var scene = load("res://scripts/woodland_scene.gd").new()
	scene.set_meta("woodland_id", "T01")
	scene.data_path = FIXTURE
	scene.dry_run = true
	root.add_child(scene)
	for i in 3:
		await process_frame
	return scene


func _close(scene) -> void:
	scene.get_parent().remove_child(scene)
	scene.free()
	await process_frame


func _walk(scene, dir: Vector2, steps: int) -> void:
	for i in steps:
		scene.move_player(dir, 0.0)
		await physics_frame


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	Woodland = load("res://scripts/woodland.gd")

	print("Static helpers")
	check(Woodland.scene_path("W05") == "res://scenes/woodland/W05.tscn", "scene path of an id")
	check(Woodland.scene_path("nope") == "", "unknown id has no scene path")
	var graph: Dictionary = Woodland.graph()
	check(graph.size() == 21, "graph has 21 scenes")
	var symmetric := true
	for a in graph:
		for b in graph[a]:
			if b != "village" and not (a in graph[b]):
				symmetric = false
				print("    not symmetric: %s -> %s" % [a, b])
	check(symmetric, "adjacency is symmetric")
	check(Woodland.connected("W05", "W06") and not Woodland.connected("W01", "W05"), "connected() follows the list")
	check(Woodland.route_flags().size() == 7, "seven route flags (six routes plus the start-range gate)")
	check(Woodland.route_flag("W04", "W02") == "woodland_west_open" and Woodland.route_flag("W02", "W04") == "woodland_west_open", "W02-W04 route flag")
	check(Woodland.route_flag("W10", "W11") == "woodland_boulders_cleared", "W10-W11 route flag")
	check(Woodland.route_flag("W05", "W15") == "woodland_passage_open", "W05-W15 route flag")
	check(Woodland.route_flag("W16", "W17") == "woodland_thorns_cleared", "W16-W17 route flag")
	check(Woodland.route_flag("W17", "W19") == "woodland_hidden_trail_open", "W17-W19 route flag")
	check(Woodland.route_flag("W20", "W21") == "woodland_hollow_open", "W20-W21 route flag")
	check(Woodland.route_flag("W02", "W12") == "woodland_deep_open" and Woodland.route_flag("W07", "W05") == "woodland_deep_open" and Woodland.route_flag("W06", "W10") == "woodland_deep_open", "the three start-range boundary edges carry woodland_deep_open")
	check(Woodland.route_flag("W01", "W02") == "", "an open connection has no route flag")
	var tex: Texture2D = Woodland.load_picture("res://assets/environments/woodland/W01-woodland-entrance.png")
	check(tex != null and tex.get_size() == Vector2(1672, 941), "a picture loads (imported or from disk), 1672x941")

	print("Route flags and story")
	save.state = save.new_game_state()
	check(not Woodland.is_open("woodland_west_open"), "west route shut at the start")
	save.state.world_state["cabin_lead_known"] = true
	check(not Woodland.is_open("woodland_west_open"), "knowing where the cabin is does not cut the trunk")
	save.state.completed_missions.append("EV-MQ-005")
	check(Woodland.is_open("woodland_west_open"), "a game that is past the trail has it open")
	save.state.completed_missions.erase("EV-MQ-005")
	save.state = save.new_game_state()
	save.state.completed_missions.append("EV-MQ-008")
	check(Woodland.is_open("woodland_deep_open"), "completing EV-MQ-008 opens the deep gate (plan decision D1)")
	check(Woodland.is_open("woodland_passage_open"), "and so it opens the passage, which needs the deep gate too")
	save.state = save.new_game_state()
	save.state.world_state["ancient_tree_event_done"] = true
	check(Woodland.is_open("woodland_hidden_trail_open"), "ancient_tree_event_done opens the hidden trail")
	Woodland.open_route("woodland_hollow_open")
	check(Woodland.is_open("woodland_hollow_open"), "open_route sets the flag")
	Woodland.close_route("woodland_hollow_open")
	check(not Woodland.is_open("woodland_hollow_open"), "close_route clears it")

	print("The fixture scene")
	var scene = await _fresh("from_T02")
	check(scene.player.position.is_equal_approx(Vector2(1000, 650)), "arrives at the named spawn")
	check(scene.is_walkable(scene.player.position), "the spawn is walkable")
	check(not scene.EXITS[0].rect.has_point(scene.player.position), "the spawn is outside every exit rect")
	check(scene.get_node_or_null("Picture") != null, "the picture is on the scene")
	check(scene.get_node_or_null("CocoFollower") != null, "the Coco follower is a child")
	check(scene.IMAGE_SIZE == Vector2(1672, 941), "image size from the picture")

	print("Walkable limit")
	scene.player.position = Vector2(600, 650)
	await _walk(scene, Vector2(0, -1), 80)
	check(scene.player.position.y >= 589.0 and scene.player.position.y < 600.0, "cannot walk up off the path (y=%.1f)" % scene.player.position.y)
	await _walk(scene, Vector2(0, 1), 80)
	check(scene.player.position.y <= 700.0 and scene.player.position.y > 690.0, "cannot walk down off the path (y=%.1f)" % scene.player.position.y)
	scene.player.position = Vector2(920, 650)
	await _walk(scene, Vector2(0, -1), 150)
	check(scene.player.position.y < 260.0, "the side path leads north (y=%.1f)" % scene.player.position.y)
	scene.player.position = Vector2(900, 400)
	await _walk(scene, Vector2(-1, -1).normalized(), 40)
	check(scene.player.position.x >= 849.0, "diagonal into the edge slides along it (x=%.1f)" % scene.player.position.x)

	print("Click to walk stays on the polygons")
	scene.player.position = Vector2(1000, 650)
	var goals: Array[Vector2] = [Vector2(500, 650)]
	var route: Array[Vector2] = scene.click_walker.route(scene.player.position, goals)
	var all_walkable := not route.is_empty()
	for p in route:
		if not scene.is_walkable(p):
			all_walkable = false
	check(all_walkable, "a click route has points and every one is walkable")
	var goals2: Array[Vector2] = [Vector2(920, 300)]
	var route2: Array[Vector2] = scene.click_walker.route(scene.player.position, goals2)
	all_walkable = not route2.is_empty()
	for p in route2:
		if not scene.is_walkable(p):
			all_walkable = false
	check(all_walkable, "a click route round the corner into the side path stays walkable")

	print("Blocker and blocked exit (route shut)")
	check(not scene.is_walkable(Vector2(330, 645)), "the blocker is subtracted from the walkable area")
	check(scene.is_walkable(Vector2(250, 645)), "ground beyond the blocker is still walkable polygon")
	scene.player.position = Vector2(500, 650)
	scene.last_message = ""
	await _walk(scene, Vector2(-1, 0), 80)
	check(scene.player.position.x >= 360.0 and scene.player.position.x < 370.0, "the blocker stops the player (x=%.1f)" % scene.player.position.x)
	check(scene.last_message == "A trunk blocks the path.", "pressing the blocker shows its message")
	scene._guard = 0.0
	scene.player.position = Vector2(150, 650)
	scene.check_exits()
	scene.player.position = Vector2(110, 650)
	scene._message_cooldown = 0.0
	scene.last_message = ""
	scene.check_exits()
	check(not scene.transitioning, "the blocked exit stays inactive until its flag")
	check(scene.last_message == "The trunk is in the way.", "standing in the blocked exit shows its blocked message")

	print("Start-range gate (woodland_deep_open)")
	check(not Woodland.is_open("woodland_deep_open"), "the deep gate is shut in a new game")
	check(not scene.is_walkable(Vector2(1210, 645)) and scene.is_walkable(Vector2(1150, 645)) and scene.is_walkable(Vector2(1270, 645)), "the deep blocker is subtracted from the walkable area")
	scene._guard = 0.0
	scene.player.position = Vector2(-50, -50)
	scene.check_exits()
	scene.player.position = Vector2(1290, 650)
	scene._message_cooldown = 0.0
	scene.last_message = ""
	scene.transitioning = false
	scene.check_exits()
	check(not scene.transitioning and scene.last_message == "The way on is not clear yet.", "the deep exit stays shut and says why")
	Woodland.open_route("woodland_deep_open")
	scene.refresh_routes()
	check(scene.is_walkable(Vector2(1210, 645)), "the deep blocker lifts once woodland_deep_open is set")
	scene.player.position = Vector2(-50, -50)
	scene.check_exits()
	scene.player.position = Vector2(1290, 650)
	scene.check_exits()
	check(scene.transitioning and scene.last_go_to.scene == "res://scenes/woodland/W12.tscn", "the deep exit fires once woodland_deep_open is set")
	Woodland.close_route("woodland_deep_open")
	scene.transitioning = false
	check(not Woodland.is_open("woodland_passage_open"), "setting the deep gate alone does not open the passage")
	Woodland.open_route("woodland_passage_open")
	check(Woodland.is_open("woodland_passage_open") == false, "the passage needs the deep gate too (a route needs ALL its requirements)")
	Woodland.open_route("woodland_deep_open")
	check(Woodland.is_open("woodland_passage_open"), "passage flag plus deep gate open the passage")
	Woodland.close_route("woodland_deep_open")
	Woodland.close_route("woodland_passage_open")
	scene.refresh_routes()

	print("Paired exit and re-trigger guard")
	scene.player.position = Vector2(1000, 650)
	scene.check_exits()
	scene._guard = 0.3
	scene.player.position = Vector2(1090, 650)
	scene.check_exits()
	check(not scene.transitioning, "no exit fires inside the arrival guard time")
	scene._physics_process(0.5)  # the guard runs out; the player stands in the exit
	check(scene.transitioning, "the exit fires after the guard")
	check(scene.last_go_to.scene == "res://scenes/woodland/W02.tscn" and scene.last_go_to.spawn == "from_T01", "it goes to the paired scene's from_<source> spawn")
	await _close(scene)

	scene = await _fresh("inside_exit")
	scene._guard = 0.0
	scene.check_exits()
	check(not scene.transitioning, "a spawn inside an exit rect does not re-trigger it")
	scene.player.position = Vector2(1000, 650)
	scene.check_exits()
	scene.player.position = Vector2(1090, 650)
	scene.check_exits()
	check(scene.transitioning, "after walking out and back in, the exit fires")
	await _close(scene)

	print("Interactables and the tool unlock")
	scene = await _fresh("from_T02")
	var unlock := {}
	for item in scene.interactables:
		if item.get("action", "").begins_with("unlock:"):
			unlock = item
	check(not unlock.is_empty() and unlock.label == "Cut the trunk", "the blocked side offers 'Cut the trunk'")
	check(scene.is_walkable(unlock.pos) and unlock.pos.x > 360.0, "the unlock spot is walkable and on the near side")
	scene.player.position = unlock.pos
	scene._update_nearby()
	check(scene.nearby.get("id", "") == unlock.id, "standing there offers it")
	scene._do_action(unlock.action)
	check(not Woodland.is_open("woodland_west_open"), "without the tool the route stays shut")
	scene.scene_dialogue.advance()
	scene.scene_dialogue.advance()
	save.add_item("clearing_tool")
	scene._do_action(unlock.action)
	check(Woodland.is_open("woodland_west_open"), "with the tool the interactable sets the flag")
	check(int(save.state.inventory.get("clearing_tool", 0)) == 1, "the tool is not consumed")
	scene.refresh_routes()
	check(scene.is_walkable(Vector2(330, 645)), "the blocker is gone once the flag is set")
	check(scene._item_by_id(unlock.id).is_empty(), "the unlock spot goes away")
	scene.player.position = Vector2(500, 650)
	await _walk(scene, Vector2(-1, 0), 100)
	check(scene.player.position.x < 300.0, "the player can now walk through (x=%.1f)" % scene.player.position.x)
	scene._guard = 0.0
	scene.player.position = Vector2(150, 650)
	scene.check_exits()
	scene.player.position = Vector2(110, 650)
	scene.check_exits()
	check(scene.transitioning and scene.last_go_to.scene == "res://scenes/woodland/W03.tscn", "the exit is active after the flag")
	await _close(scene)

	scene = await _fresh("from_T02")
	scene.scene_dialogue.advance()
	scene.player.position = Vector2(600, 650)
	scene._update_nearby()
	check(scene.nearby.get("id", "") == "T01_sign", "the sign is offered")
	scene._do_action(scene.nearby.action)
	check(save.state.world_state.get("woodland_T01_sign_seen", false) == true, "looking sets woodland_<id>_<thing>_seen")
	check(scene.scene_dialogue.is_open, "and speaks its lines")
	scene.scene_dialogue.advance()
	scene.scene_dialogue.advance()
	scene._do_action("talk:T01_hollow")
	check(save.state.world_state.get("woodland_T01_hollow_seen", false) == true, "a gated interactable sets its flag too")
	await _close(scene)

	print("The 21 scenes, the tools and the pictures")
	var scenes_ok := true
	var pictures_ok := true
	for id in Woodland.IDS:
		var packed = load("res://scenes/woodland/%s.tscn" % id)
		if packed == null:
			scenes_ok = false
			continue
		var node = packed.instantiate()
		if node.get_meta("woodland_id", "") != id:
			scenes_ok = false
		node.free()
		var found := false
		for file in DirAccess.get_files_at("res://assets/environments/woodland"):
			if file.begins_with(id + "-") and file.ends_with(".png"):
				found = true
		if not found:
			pictures_ok = false
	check(scenes_ok, "21 scenes load with their woodland_id")
	check(pictures_ok, "21 pictures are in assets/environments/woodland")
	var items = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	for tool_id in ["clearing_tool", "miners_tool", "machete"]:
		check(typeof(items) == TYPE_DICTIONARY and items.has(tool_id) and items[tool_id].has("icon") and FileAccess.file_exists(items[tool_id].icon), "item %s exists with an icon" % tool_id)

	print("Data audit (informational, from data/woodland/*.json when present)")
	for id in Woodland.IDS:
		var path: String = Woodland.data_path(id)
		if not FileAccess.file_exists(path):
			continue
		var d = JSON.parse_string(FileAccess.get_file_as_string(path))
		if typeof(d) != TYPE_DICTIONARY:
			print("  note  %s: not valid JSON" % id)
			continue
		var polys: Array = d.get("walkable", [])
		for spawn_name in d.get("spawns", {}):
			var p: Array = d.spawns[spawn_name]
			var inside := false
			for poly in polys:
				var packed_poly := PackedVector2Array()
				for q in poly:
					packed_poly.append(Vector2(q[0], q[1]))
				if Geometry2D.is_point_in_polygon(Vector2(p[0], p[1]), packed_poly):
					inside = true
			if not inside:
				print("  note  %s: spawn %s is not inside a walkable polygon" % [id, spawn_name])

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
