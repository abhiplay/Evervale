extends SceneTree
## Checks Oliver on the town map (assets/map/town_map.webp, roads in data/road_graph.json): a click walks him along the
## shortest open road route, one frame at a time and never off the painted roads; a new click replaces the walk from where
## he stands; he stops at the point chosen and shows a prompt at a place without going in; locked roads and places refuse;
## his position is saved and restored; missions unlock places, a "!" marks the objective's place, and map events arrive once.
## Run: Godot --headless --path . -s res://tests/map_walk_test.gd

const SPEED_PER_FRAME := 180.0 / 60.0

var failures: Array[String] = []
var save
var roads: Image
var prompts: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	roads = Image.load_from_file(ProjectSettings.globalize_path("res://assets/map/town_map_roads.png"))
	root.get_node("/root/HudEvents").interaction_changed.connect(func(text: String): prompts.append(text))
	_fresh()
	var map = await _open()

	print("The map")
	check(map.has_node("Oliver") and map.has_node("RoadNavigation") and map.has_node("LocationTriggers") and map.has_node("WorldMapUI"), "Oliver, the road navigation, the location triggers and the UI are in the scene")
	var located := 0
	for location in root.get_node("/root/GameData").locations.values():
		if location.get("zone") != null and location.id != "forest_cabin":
			located += 1
	check(map.zones.size() == located and located >= 13, "every place with a zone is on the map, but for the cabin nobody has found (%d)" % located)
	check(map.get_node("LocationTriggers").get_child_count() == located, "and each has a gate trigger")
	check(map.click_at(Vector2(809, 500)) == "ignored" and map.click_at(Vector2(375, 723)) == "ignored" and map.click_at(Vector2(719, 81)) == "ignored", "a click on the plaza, a building or the forest does nothing: only roads are clickable")
	check(not map.is_walking(), "and he does not move")
	check(map.click_at(Vector2(934, 648)) == "walking", "a click on a road walks")
	for gone in [Vector2(530, 700), Vector2(739, 684), Vector2(1135, 318), Vector2(320, 569), Vector2(352, 490)]:
		check(map.click_at(gone) == "ignored", "where an old path ran is only grass now %s" % str(gone))
	map.route_points = PackedVector2Array()
	check(map.here == "home" and not map.transitioning, "a new game puts Oliver at Home's entrance, without going in")
	check(prompts.is_empty() or prompts.back() == "", "and no prompt asks for a key")
	check(_on_road(map.player.position), "he stands on a road")
	_close(map)

	print("Walking to a place")
	_fresh()
	save.state.completed_missions = ["M01"]
	map = await _open()
	var start: Vector2 = map.player.position
	prompts.clear()
	check(map.walk_to_place(map.zone_by_id("library")) == "walking" and map.is_walking(), "walking to the Library's gate starts a walk")
	var always_on_road := true
	var max_step := 0.0
	var last: Vector2 = map.player.position
	var frames := 0
	while map.is_walking() and frames < 2000:
		await physics_frame
		frames += 1
		max_step = maxf(max_step, map.player.position.distance_to(last))
		last = map.player.position
		if not _on_road(map.player.position):
			always_on_road = false
	check(not map.is_walking() and frames > 60, "he walks there over many frames (%d), not in one jump" % frames)
	check(always_on_road, "and every step of the way is on a painted road")
	check(max_step <= SPEED_PER_FRAME + 0.5, "never faster than his walking speed (%.1f px a frame)" % max_step)
	check(map.player.position.distance_to(start) > 300.0, "he is well away from where he started")
	check(map.here == "library", "he stopped at the Library's gate")
	check(map.transitioning and save.state.current_location == "library" and save.state.pending_spawn == "from_map", "and goes in by himself on arriving, with no key to press")
	check(save.state.map_position.is_empty(), "the map forgets where he stood, so he comes back at the gate")
	_close(map)

	print("Clicking terrain")
	_fresh()
	save.state.completed_missions = ["M01"]
	map = await _open()
	var forest_click := Vector2(719, 81)
	check(map.click_at(forest_click) == "ignored" and map.walk_to(forest_click) == "walking", "a click on the forest does nothing, but asked to, the map finds the nearest road point")
	check(map.target_point.distance_to(forest_click) > 20.0 and _on_road(map.target_point), "to a road point, not into the forest")
	frames = 0
	var stayed := true
	while map.is_walking() and frames < 3000:
		await physics_frame
		frames += 1
		if not _on_road(map.player.position):
			stayed = false
	check(stayed and not map.is_walking(), "he arrives and stayed on the roads")
	check(map.player.position.distance_to(map.target_point) < 1.0, "exactly at the point chosen")
	_close(map)

	print("Changing the route while walking")
	_fresh()
	save.state.completed_missions = ["M01", "M02", "M03"]
	map = await _open()
	map.walk_to_place(map.zone_by_id("lighthouse"))
	var first_target: Vector2 = map.target_point
	for i in 90:
		await physics_frame
	var mid: Vector2 = map.player.position
	check(map.is_walking() and mid.distance_to(start) > 50.0, "he is on his way to the Lighthouse")
	check(map.walk_to_place(map.zone_by_id("greenhouse")) == "walking" and map.target_point != first_target, "a new click chooses a new target while he walks")
	check(map.route_points[0].distance_to(mid) < 2.0, "the new route starts from where he stands, with no jump back")
	last = map.player.position
	max_step = 0.0
	frames = 0
	while map.is_walking() and frames < 3000:
		await physics_frame
		frames += 1
		max_step = maxf(max_step, map.player.position.distance_to(last))
		last = map.player.position
	check(map.here == "greenhouse" and max_step <= SPEED_PER_FRAME + 0.5, "he ends at the new place, never teleporting (%.1f px a frame at most)" % max_step)
	_close(map)

	print("Nothing is locked on the new map")
	_fresh()
	map = await _open()
	var any_locked := false
	for zone in map.zones:
		if not map.is_unlocked(zone.id):
			any_locked = true
	check(not any_locked, "every place is open from the start")
	var shut_roads := 0
	for i in map.road_graph.edges.size():
		if not map.road_graph.edge_open(i):
			shut_roads += 1
	check(shut_roads == 0, "and every road")
	for id in ["town_square", "library", "college", "lake", "lighthouse", "beach", "viewpoint", "farm", "greenhouse", "riverbank", "residential", "forest"]:
		check(map.walk_to_place(map.zone_by_id(id)) in ["walking", "here"], "walking to the gate of %s works" % id)
		map.route_points = PackedVector2Array()
	_close(map)

	print("What the forest keeps to itself")
	_fresh()
	save.state.completed_missions = ["M01", "M02", "M03", "EV-MQ-004"]
	map = await _open()
	check(map.zone_by_id("forest_cabin").is_empty() and not map.has_node("CabinClearing"), "the cabin is neither named nor drawn before Oliver has found it")
	check(map.zone_by_id("temple").is_empty() and map.zone_by_id("hollow_cave").is_empty(), "nor are the cave and the temple")
	check(map.click_at(Vector2(357, 175)) == "ignored" and map.click_at(Vector2(295, 134)) == "ignored" and not map.message_label.visible, "a click among the trees does nothing, and no message hints at a path")
	map.walk_to(Vector2(295, 134))
	check(map.target_point.distance_to(map._zone_centre(map.zone_by_id("forest"))) < 40.0, "asked to walk there, he gets no further than where the trail goes under the trees")
	var access = load("res://scripts/map_access.gd")
	check(access.shown_place("forest_cabin") == "forest" and access.shown_place("library") == "library", "an objective at the cabin points to the Forest")
	_close(map)
	_fresh()
	save.state.world_state["visited_scenes"] = ["woodland_W06"]
	map = await _open()
	check(map.has_node("CabinClearing") and access.shown_place("forest_cabin") == "forest_cabin", "once he has been there, its clearing is on the map")
	check(map.walk_to_place(map.zone_by_id("forest_cabin")) == "walking" and map.target_point.distance_to(map._zone_centre(map.zone_by_id("forest_cabin"))) < 20.0, "and he can walk to it")
	_close(map)

	print("Locks still work when the data asks for them")
	_fresh()
	map = await _open()
	map.zone_by_id("town_square").unlock_when = ["mission_complete:M01"]
	check(not map.is_unlocked("town_square"), "a place with unlock_when stays locked until the mission is done")
	check(map.enter_place(map.zone_by_id("town_square")) == "locked" and not map.transitioning, "it cannot be entered at its gate")
	check(map.message_label.visible and map.message_label.text.contains("not open"), "and says it is not open yet")
	save.state.completed_missions = ["M01"]
	check(map.is_unlocked("town_square"), "and it opens once the mission is done")
	map.road_graph._apply_lock({"id": "test_gate", "near": [1171, 107], "unlock_when": ["flag:test_gate_open"]})
	map.message_label.visible = false
	check(map.walk_to(Vector2(1171, 107)) == "locked" and not map.is_walking(), "a click on a locked road does not walk")
	check(map.message_label.visible and map.message_label.text == "This path is not accessible yet.", "and says the path is not accessible yet")
	save.state.world_state["test_gate_open"] = true
	check(map.walk_to(Vector2(1171, 107)) == "walking", "the road opens when its flag is set")
	_close(map)

	print("Places that cannot be entered")
	_fresh()
	map = await _open()
	var unbuilt: Dictionary = map.zone_by_id("riverbank").duplicate(true)
	unbuilt.scene = "" # every place on the map has a scene now, so one is taken away here
	check(map.enter_place(unbuilt) == "unbuilt" and not map.transitioning, "an open place with no scene says it is not built yet")
	check(map.enter_place(map.zone_by_id("forest")) == "went", "a built place goes (the Forest)")
	_close(map)
	print("Saving his place")
	_fresh()
	save.state.completed_missions = ["M01"]
	map = await _open()
	map.walk_to_place(map.zone_by_id("town_square"))
	var half := 0
	while map.is_walking() and half < 60:
		await physics_frame
		half += 1
	var stopped: Vector2 = map.player.position
	_close(map)
	check(save.state.map_position.size() == 2 and Vector2(save.state.map_position[0], save.state.map_position[1]).distance_to(stopped) < 0.2, "leaving the map in mid-walk saves where he was")
	map = await _open()
	check(map.player.position.distance_to(stopped) < 1.0 and not map.is_walking(), "reopening the map puts him back there, standing")
	_close(map)

	print("Story markers")
	_fresh()
	map = await _open()
	check(map.marked.is_empty(), "no objective names a place during the opening, so there is no marker")
	_close(map)
	_fresh()
	save.state.completed_missions = ["M01"]
	map = await _open()
	check(map.marked == ["town_square"], "Meet the neighbours puts a marker on the Town Square (%s)" % str(map.marked))
	_close(map)
	_fresh()
	save.state.completed_missions = ["M01", "M02"]
	map = await _open()
	check(map.marked == ["town_square"], "the Cafe objective marks the Town Square, where the cafe is (%s)" % str(map.marked))
	_close(map)

	print("Map events")
	_fresh()
	map = await _open()
	check(save.state.world_state.get("map_events_seen", []).is_empty(), "no message before the move-in is done")
	_close(map)
	_fresh()
	save.state.completed_missions = ["M01"]
	map = await _open()
	check(save.state.world_state.map_events_seen == ["evelyn_welcome"], "a message from Evelyn arrives once A New Beginning is done")
	check(save.state.world_state.messages.size() == 1, "and it is kept in the message log")
	_close(map)
	map = await _open()
	check(save.state.world_state.messages.size() == 1, "opening the map again does not repeat it")
	_close(map)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _fresh() -> void:
	save.state = save.new_game_state()
	save.state.current_location = "home"


func _open() -> Node:
	var map: Node = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	for i in 3:
		await physics_frame
	return map


## Frees the map before its fade finishes, so the test stays on the map instead of changing scene.
func _close(map) -> void:
	if is_instance_valid(map):
		map.get_parent().remove_child(map)
		map.free()
	current_scene = null


## True when the point is on a painted road (or within a few pixels of one: the painted stripes on crossings are black).
func _on_road(p: Vector2) -> bool:
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var x := int(p.x) + dx
			var y := int(p.y) + dy
			if x >= 0 and y >= 0 and x < roads.get_width() and y < roads.get_height() and roads.get_pixel(x, y).r > 0.5:
				return true
	return false
