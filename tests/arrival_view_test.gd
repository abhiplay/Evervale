extends SceneTree
## Coming into a place: Oliver stands in full view (his head is not above the picture), on ground he can walk on, and a forest path
## that he leaves at one side of the picture does not bring him in at the same side of the next.
## Run: Godot --headless --path . -s res://tests/arrival_view_test.gd

const MIDDLE := 0.16 # a way this far from every side is inside the picture (steps, a door) and has no side

var failures := 0


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	failures += 0 if condition else 1


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://arrival_view_test.json"
	for dir in ["res://scenes/", "res://scenes/woodland/"]:
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".tscn") or file.begins_with("_"):
				continue
			save.state = save.new_game_state()
			save.state.world_state["opening_stage"] = "done"
			for route in load("res://scripts/woodland.gd").ROUTES:
				save.state.world_state[route] = true
			var scene = load(dir + file).instantiate()
			if scene.get("SPAWNS") == null or scene.get("PLAYER_SCALE") == null:
				scene.free()
				continue
			root.add_child(scene)
			current_scene = scene
			for i in 3:
				await physics_frame
			var tall: float = scene.PLAYER_SCALE * PlayerCharacter.HEIGHT
			var cut: Array = scene.SPAWNS.keys().filter(func(id): return scene.SPAWNS[id].y < tall or not scene.click_walker.fits(scene.SPAWNS[id]))
			check(cut.is_empty(), "%s: in full view and on open ground at every entrance %s" % [file.get_basename(), cut])
			root.remove_child(scene)
			scene.free()
			current_scene = null

	var woods := {}
	for file in DirAccess.get_files_at("res://data/woodland"):
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/woodland/" + file))
		if data is Dictionary and data.has("exits"):
			woods[data.id] = data
	for id in woods:
		for exit in woods[id].exits:
			if not woods.has(exit.to):
				continue
			var back: Array = woods[exit.to].exits.filter(func(e): return e.to == id)
			if back.is_empty():
				continue
			var out := _side(exit.rect)
			check(out == "" or out != _side(back[0].rect), "%s to %s: out at the %s, in at the %s" % [id, exit.to, out, _side(back[0].rect)])
	print("ALL CHECKS PASSED" if failures == 0 else "%d CHECK(S) FAILED" % failures)
	quit(0 if failures == 0 else 1)


func _side(rect: Array) -> String:
	var at := Vector2(rect[0] + rect[2] / 2.0, rect[1] + rect[3] / 2.0)
	var far := {"left": at.x, "right": 1672.0 - at.x, "top": at.y, "bottom": 941.0 - at.y}
	var side := "left"
	for name in far:
		if far[name] < far[side]:
			side = name
	return side if far[side] < 941.0 * MIDDLE else ""
