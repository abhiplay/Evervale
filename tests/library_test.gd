extends SceneTree
## Checks the Evervale Library (data/library.json, LibraryRoom): every door leads to a real room and one of its arrival
## points; every arrival point has room for Amelia's feet and is clear of the doors; every door can be walked to from
## every arrival point of its room; walking through each door lands at the matching arrival point; the gold gate to the
## Restricted Section stays shut (and says so) until its flag is set, then shows the open picture and lets her through;
## the town map's Library leads into Reception; and the furniture is drawn with her. Frame limits only.
## Run: Godot --headless --path . -s res://tests/library_test.gd [-- <room id>,<room id>,gate]   (only those rooms, to check several at once)

const DATA := "res://data/library.json"

var failures: Array[String] = []
var save
var data: Dictionary


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_fresh()

	print("Town map")
	var library: Dictionary = root.get_node("/root/GameData").locations.get("library", {})
	check(library.get("scene", "") == "res://scenes/LibraryReception.tscn", "the town map's Library leads into Reception")

	print("Doors and arrival points")
	var scene_ids := {}
	for room_id in data.rooms:
		scene_ids["res://scenes/%s.tscn" % _scene_name(room_id)] = room_id
	for room_id in data.rooms:
		var room: Dictionary = data.rooms[room_id]
		check(ResourceLoader.exists("res://scenes/%s.tscn" % _scene_name(room_id)), "%s has its scene" % room_id)
		for exit in room.exits:
			var target_id: String = scene_ids.get(exit.scene, "")
			check(target_id != "" and data.rooms[target_id].spawns.has(exit.spawn), "%s: the door to %s lands at %s" % [room_id, target_id, exit.spawn])
			for spawn_name in room.spawns:
				var p: Array = room.spawns[spawn_name]
				var r: Array = exit.rect
				check(not Rect2(r[0], r[1], r[2], r[3]).grow(10).has_point(Vector2(p[0], p[1])), "%s: arriving at %s is clear of the door to %s" % [room_id, spawn_name, target_id])

	var only := OS.get_cmdline_user_args()[0].split(",") if not OS.get_cmdline_user_args().is_empty() else PackedStringArray()
	var rooms: Array = data.rooms.keys().filter(func(id): return only.is_empty() or id in only)
	print("Walking in each room")
	for room_id in rooms:
		var room: Dictionary = data.rooms[room_id]
		var scene = await _open("res://scenes/%s.tscn" % _scene_name(room_id))
		check(scene.has_node("WalkMaskSolids"), "%s: its collision comes from its walk mask" % room_id)
		check(is_equal_approx(scene.PLAYER_SCALE * PlayerCharacter.HEIGHT * scene.camera.zoom.y, PlayerCharacter.SCREEN_HEIGHT * scene.get_viewport_rect().size.y / 540.0) or not is_equal_approx(scene.get_viewport_rect().size.aspect(), 960.0 / 540.0), "%s: the player (Oliver) is his usual size on screen" % room_id)
		check(scene._depth_root.get_child_count() >= 1 + room.get("furniture", []).size(), "%s: its furniture is drawn with her" % room_id)
		for spawn_name in room.spawns:
			var p: Array = room.spawns[spawn_name]
			var at := Vector2(p[0], p[1])
			check(scene.click_walker.fits(at), "%s: there is room for her feet at %s" % [room_id, spawn_name])
			for exit in room.exits:
				if exit.has("requires"):
					continue
				var r: Array = exit.rect
				var door := Rect2(r[0], r[1], r[2], r[3])
				var goals: Array[Vector2] = [door.get_center()]
				var way: Array[Vector2] = scene.click_walker.route(at, goals)
				var end: Vector2 = way[-1] if not way.is_empty() else at
				check(door.grow(16).has_point(end), "%s: from %s she can walk to the door to %s" % [room_id, spawn_name, exit.scene.get_file().get_basename()])
		_close(scene)

	print("Walking into each door from each arrival point")
	for room_id in rooms:
		var room: Dictionary = data.rooms[room_id]
		for spawn_name in room.spawns:
			for exit in room.exits:
				if exit.has("requires"):
					continue
				_fresh()
				save.state.pending_spawn = spawn_name
				var scene = await _open("res://scenes/%s.tscn" % _scene_name(room_id))
				var r: Array = exit.rect
				scene.click_walker.go_to(Rect2(r[0], r[1], r[2], r[3]).get_center())
				var walked_in = await _arrival(scene, 1200)
				check(walked_in != null, "%s: walking from %s, she goes through the door to %s" % [room_id, spawn_name, exit.scene.get_file().get_basename()])
				_close(scene)
				if walked_in != null:
					_close(walked_in)

	print("Through each door")
	for room_id in rooms:
		var room: Dictionary = data.rooms[room_id]
		for exit in room.exits:
			if exit.has("requires"):
				continue
			_fresh()
			var scene = await _open("res://scenes/%s.tscn" % _scene_name(room_id))
			var r: Array = exit.rect
			scene.player.position = Rect2(r[0], r[1], r[2], r[3]).get_center()
			var arrived = await _arrival(scene)
			var target_id: String = scene_ids.get(exit.scene, "")
			var ok: bool = arrived != null and arrived.get("SCENE_ID") == target_id
			if ok:
				var s: Array = data.rooms[target_id].spawns[exit.spawn]
				ok = arrived.player.position.distance_to(Vector2(s[0], s[1])) < 2.0
			check(ok, "%s: through the door to %s, she arrives at %s" % [room_id, target_id, exit.spawn])
			if arrived != null:
				_close(arrived)

	if only.is_empty() or "gate" in only:
		await _gate()

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _gate() -> void:
	print("The Restricted Section's gate")
	_fresh()
	var wing = await _open("res://scenes/LibraryRightWing.tscn")
	check(not wing.unlocked, "the gate is shut to begin with")
	var gate_note := false
	for item in wing.interactables:
		if item.id == "restricted_gate":
			gate_note = true
	check(gate_note, "the locked gate can be looked at")
	wing.player.position = Vector2(805, 180)
	await _frames(20)
	check(current_scene == wing and not wing.transitioning, "walking at the shut gate goes nowhere")
	check(wing.player.position.y > 235, "the shut gate is solid")
	_close(wing)
	save.state.world_state["library_restricted_open"] = true
	wing = await _open("res://scenes/LibraryRightWing.tscn")
	check(wing.unlocked and wing.PICTURE_PATH.ends_with("right_wing_open.webp"), "once open, the room shows the open gate")
	var still_note := false
	for item in wing.interactables:
		if item.id == "restricted_gate":
			still_note = true
	check(not still_note, "and the locked note is gone")
	wing.click_walker.go_to(Vector2(805, 180))
	var inside = await _arrival(wing, 1200)
	check(inside != null and inside.get("SCENE_ID") == "library_restricted", "and she can walk through into the Restricted Section")
	if inside != null:
		_close(inside)


func _scene_name(room_id: String) -> String:
	var name := ""
	for part in room_id.split("_"):
		name += part.capitalize()
	return name


func _fresh() -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["house_task"] = "done"


func _open(path: String) -> Node:
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(3)
	return scene


## Waits for the scene to change after she walks into a door, and returns the room she arrives in, or null.
func _arrival(from: Node, frames: int = 300) -> Node:
	for i in frames:
		if current_scene != null and current_scene != from and is_instance_valid(current_scene):
			await _frames(3)
			return current_scene
		await physics_frame
	return null


## Frees a room, if the scene change has not freed it already.
func _close(scene) -> void:
	if is_instance_valid(scene):
		if scene.get_parent():
			scene.get_parent().remove_child(scene)
		scene.free()
	current_scene = null


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
