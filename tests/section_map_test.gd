extends SceneTree
## Checks the section maps: every place a player can stand in is on exactly one section, with a picture; every door on a map is a way the
## scenes really have, with the same lock, and the other way round; a blocked way is red until its flag is set; secrets of the
## forest stay off the map; the Map button opens and closes it, and a click on the mini map opens it.
## Run: Godot --headless --path . -s res://tests/section_map_test.gd

var failures: Array[String] = []
var save: Node
var Maps


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _new_state() -> void:
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done", "our_new_home_done": true, "box_talk_done": true}, true)
	save.state.completed_missions = ["M01", "M02"]


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://section_map_test.json"
	Maps = load("res://scripts/section_map.gd")
	var sections: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/section_maps.json")).sections
	var paths: Dictionary = load("res://tools/section_map_pictures.gd").scene_paths()
	var ids := {} # a scene file -> its SCENE_ID
	for id in paths:
		ids[paths[id]] = id
	_new_state()

	print("Every place is on one map")
	var placed := {}
	for key in sections:
		for room in sections[key].rooms:
			check(paths.has(room.scene) and not placed.has(room.scene), "%s: %s" % [sections[key].name, room.name])
			placed[room.scene] = key
			check(ResourceLoader.exists("res://assets/ui/section_map/%s.webp" % room.scene), "%s has its picture" % room.scene)
	for id in paths:
		if not placed.has(id):
			check(false, "%s is on no map" % id)

	print("The rooms do not lie over each other")
	for key in sections:
		var rooms: Array = sections[key].rooms
		for i in rooms.size():
			for j in range(i + 1, rooms.size()):
				if Maps._box(rooms[i]).grow(-0.6).intersects(Maps._box(rooms[j])):
					check(false, "%s and %s overlap" % [rooms[i].name, rooms[j].name])
		for link in sections[key].links:
			if link.has("side") or link.has("path"):
				continue
			var a: Rect2 = Maps._box(rooms.filter(func(r): return r.id == link.from)[0])
			var b: Rect2 = Maps._box(rooms.filter(func(r): return r.id == link.to)[0])
			var shared := a.grow(0.6).intersection(b.grow(0.6))
			check(maxf(shared.size.x, shared.size.y) > 30.0, "%s and %s share a wall" % [link.from, link.to])

	print("The forest's ways leave each place where its picture does")
	_forest_sides(sections.forest)

	print("The doors are the scenes' own")
	for key in sections:
		await _compare(key, sections[key], paths, ids)

	print("Red and green")
	_new_state()
	check(not _link("library_main_hall", "library_right_wing", "library_restricted").open, "the Restricted Section is blocked at first")
	save.state.world_state["library_restricted_open"] = true
	check(_link("library_main_hall", "library_right_wing", "library_restricted").open, "and open once the gate is")
	_new_state()
	check(not _link("woodland_W04", "W02", "W04").open and _link("woodland_W04", "W04", "W05").open, "the fallen trunk blocks the old track; the way on is open")
	save.state.world_state["woodland_west_open"] = true
	check(_link("woodland_W04", "W02", "W04").open, "cleared, it is green")

	print("Secrets of the forest")
	_new_state()
	save.state.world_state["visited_scenes"] = ["woodland_W01"]
	var forest: Dictionary = Maps.for_scene("woodland_W01")
	var by := {}
	for room in forest.rooms:
		by[room.id] = room
	check(by.W01.named and not by.W02.named and by.W02.shown, "only the place he is in has its name; the others are question marks")
	check(not by.cabin.shown and not by.W19.shown and not by.W20.shown and not by.W21.shown, "the secret places are not drawn")
	check(not _link("woodland_W01", "W17", "W19").shown and not _link("woodland_W01", "W04", "W05").shown, "nor ways he has not come to")
	save.state.world_state["visited_scenes"] = ["woodland_W01", "woodland_W17"]
	check(not _link("woodland_W17", "W17", "W19").shown, "the hidden trail is not given away beside it")
	save.state.world_state["woodland_hidden_trail_open"] = true
	check(_link("woodland_W17", "W17", "W19").shown, "it is on the map once it is open")
	save.state.world_state["visited_scenes"] = ["temple_courtyard"]
	var temple: Dictionary = Maps.for_scene("temple_courtyard")
	check(temple.rooms.filter(func(r): return r.scene == "cave_interior" and r.shown).is_empty(), "the temple's map does not show the cave")

	print("The Map button")
	_new_state()
	var events = root.get_node("/root/HudEvents")
	var hud = root.get_node("/root/Hud")
	var scene = load("res://scenes/TownSquare.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 4:
		await process_frame
	events.screen_requested.emit("map")
	await process_frame
	check(hud.floor_map.visible and events.screen_open and hud.floor_map._section.get("id", "") == "town", "it opens the town's section outdoors")
	events.screen_requested.emit("map")
	await process_frame
	check(not hud.floor_map.visible and not events.screen_open, "again closes it")

	print("The mini map")
	var mini = hud.mini_map
	var view := root.get_visible_rect()
	var box: Rect2 = mini.get_global_rect()
	check(mini.is_visible_in_tree() and box.end.x > view.end.x - 30.0 and box.position.y < 30.0 and view.encloses(box), "it is in the top right corner %s" % box)
	var stood: Vector2 = scene.player.position
	await _click(box.get_center())
	check(hud.floor_map.visible and hud.floor_map._section.id == "town", "a click on it opens the section map")
	check(not mini.visible, "and it is not drawn under the map")
	hud.floor_map.close()
	for i in 5:
		await physics_frame
	check(mini.visible and scene.player.position.distance_to(stood) < 1.0 and not scene.click_walker.is_walking(), "the click does not send Oliver walking")
	var shown: Transform2D = scene.player.get_global_transform_with_canvas()
	var under: Vector2 = shown.affine_inverse() * (box.get_center() + Vector2(0, 40))
	mini._set_near(true)
	check(mini.mouse_filter == Control.MOUSE_FILTER_IGNORE, "when it fades, a click goes through to the ground under it")
	mini._set_near(false)
	check(not mini._covers(scene), "far from the corner, Oliver is not under it")
	scene.player.position = scene.player.get_parent().get_global_transform_with_canvas().affine_inverse() * (shown * under)
	check(mini._covers(scene), "in the corner, he is")
	scene.player.position = stood
	scene.scene_dialogue.say("Rose", ["Good morning."])
	for i in 2:
		await process_frame
	check(not mini.is_visible_in_tree(), "not there while someone talks")
	root.remove_child(scene)
	scene.free()
	scene = load("res://scenes/TempleInterior.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await process_frame
	check(mini.is_visible_in_tree() and mini._section.get("here", "") == "temple_interior", "it is there inside the temple too")
	root.remove_child(scene)
	scene.free()

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = down
		root.push_input(event, true) # in the view's own pixels, whatever size the window has
		await process_frame
		await process_frame


func _link(scene_id: String, from: String, to: String) -> Dictionary:
	return Maps.for_scene(scene_id).links.filter(func(l): return l.from == from and l.to == to)[0]


## A section's links against the exits, gate and door of its scenes, both ways, with the flag each needs.
func _compare(key: String, section: Dictionary, paths: Dictionary, ids: Dictionary) -> void:
	var room_of := {}
	for room in section.rooms:
		room_of[room.scene] = room.id
	var real := {} # "a|b" -> flag
	var sides := {}
	for room in section.rooms:
		var node: Node = load(paths[room.scene]).instantiate()
		root.add_child(node)
		current_scene = node
		await physics_frame
		await physics_frame
		var ways: Array = []
		if node.get("EXITS") is Array:
			for exit in node.EXITS:
				ways.append([exit.scene, exit.get("requires", "")])
			if str(node.get("ENTER_HOME_SCENE")) != "" and node.interactables.any(func(i): return i.id == "enter"):
				ways.append([node.ENTER_HOME_SCENE, ""])
			if node.GATE_RECT.has_area():
				var at: Vector2 = node.GATE_RECT.get_center() / node.IMAGE_SIZE
				var far := {"left": at.x, "right": 1.0 - at.x, "top": at.y, "bottom": 1.0 - at.y}
				var side := "left"
				for name in far:
					if far[name] < far[side]:
						side = name
				sides[room.id] = side
		else:
			for opening in JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/temple_interior.json")).exits:
				ways.append([node.ROOM_SCENES[opening.to_room], opening.get("requires", "")])
		for way in ways:
			var to: String = room_of.get(ids.get(way[0], ""), "")
			if to == "":
				check(false, "%s: a way from %s to %s is not on the map" % [key, room.id, way[0]])
				continue
			real[_pair(room.id, to)] = str(way[1])
		root.remove_child(node)
		node.free()
	# Doors that are used with E, not walked into: the cabin's, and the cave's mouth.
	if key == "forest":
		real[_pair("W06", "cabin")] = "cabin_door_opened"
	var drawn := {}
	for link in section.links:
		if link.to == "world":
			check(sides.get(link.from, "") == link.side, "%s: the way to the town map from %s is on its %s (%s)" % [key, link.from, link.side, sides.get(link.from, "none")])
			sides.erase(link.from)
		elif link.to != "elsewhere":
			drawn[_pair(link.from, link.to)] = link.get("requires", "")
	check(sides.is_empty(), "%s: no way to the town map is left out %s" % [key, sides])
	check(drawn == real, "%s: the %d ways and their locks are the scenes' own%s" % [key, real.size(), "" if drawn == real else " drawn %s real %s" % [drawn, real]])


## Both ends of every lane lie on the wall, and about the place along it, where the scene's exit is; no lane runs under a room.
func _forest_sides(forest: Dictionary) -> void:
	var boxes := {}
	for room in forest.rooms:
		boxes[room.id] = Rect2(room.box[0], room.box[1], room.box[2], room.box[3])
	for link in forest.links:
		if not boxes.has(link.to):
			continue
		var points: Array = link.get("path", []).map(func(p): return Vector2(p[0], p[1]))
		check(points.size() >= 2, "%s and %s have a lane" % [link.from, link.to])
		for i in points.size() - 1:
			for id in boxes:
				if Rect2(points[i], Vector2.ZERO).expand(points[i + 1]).grow(0.001).intersects(boxes[id].grow(-0.02)):
					check(false, "the lane from %s to %s runs under %s" % [link.from, link.to, id])
		for end in [[link.from, link.to, points[0]], [link.to, link.from, points[-1]]]:
			if "cabin" in [link.from, link.to]:
				continue # a door in the middle of the picture
			var scene: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/woodland/%s.json" % end[0]))
			var rect: Array = scene.exits.filter(func(e): return e.to == end[1])[0].rect
			var real := Vector2(rect[0] + rect[2] / 2.0, rect[1] + rect[3] / 2.0) / Vector2(1672, 941)
			var drawn: Vector2 = (end[2] - boxes[end[0]].position) / boxes[end[0]].size
			var wall := _wall(real)
			var along := absf(real.y - drawn.y) if wall in ["left", "right"] else absf(real.x - drawn.x)
			check(_wall(drawn) == wall and along < 0.3, "%s to %s: %s (%s)" % [end[0], end[1], wall, drawn.snapped(Vector2(0.01, 0.01))])


func _wall(at: Vector2) -> String:
	# As far as it is in the picture, which is wider than high.
	var far := {"left": at.x * 1672.0, "right": (1.0 - at.x) * 1672.0, "top": at.y * 941.0, "bottom": (1.0 - at.y) * 941.0}
	var side := "left"
	for name in far:
		if far[name] < far[side]:
			side = name
	return side


func _pair(a: String, b: String) -> String:
	return "%s|%s" % ([a, b] if a < b else [b, a])
