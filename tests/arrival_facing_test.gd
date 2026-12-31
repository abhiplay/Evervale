extends SceneTree
## Checks that Oliver faces into every scene he comes into, by every entrance: away from the gate, path or door he came through.
## Run: Godot --headless --path . -s res://tests/arrival_facing_test.gd

const DIRS := ["res://scenes/", "res://scenes/woodland/"]
## Arrivals looked at in the game: scene, entrance, and the way he must face.
const KNOWN := [
	["Forest", "from_map", Vector2.UP], ["ExteriorHome", "from_map", Vector2.UP], ["ExteriorHome", "from_home", Vector2.DOWN], ["TownSquare", "from_map", Vector2.UP],
	["TownSquare", "from_cafe", Vector2.DOWN], ["Cafe", "from_town", Vector2.UP], ["Viewpoint", "from_map", Vector2.RIGHT], ["Lake", "from_map", Vector2.LEFT],
	["HomeFloor1", "from_bedroom", Vector2.LEFT], ["CaveInterior", "from_entrance", Vector2.UP], ["TempleInterior", "from_courtyard", Vector2.UP],
	["Farm", "from_map", Vector2.RIGHT], ["Riverbank", "from_map", Vector2.RIGHT], ["College", "from_map", Vector2.UP], ["Neighbourhood", "from_map", Vector2.UP],
	["woodland/W01", "from_village", Vector2.UP], ["woodland/W06", "from_cabin", Vector2.DOWN], ["woodland/W03", "from_W04", Vector2(-1, 1)],
]

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _open(path: String, spawn: String) -> Node:
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done"}, true)
	save.state.completed_missions = ["M01", "M02", "M03"]
	save.state.pending_spawn = spawn
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await physics_frame
	return scene


func _close(scene: Node) -> void:
	root.remove_child(scene)
	scene.free()
	current_scene = null


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://arrival_facing_test.json"

	print("Arriving")
	for known in KNOWN:
		var scene = await _open("res://scenes/%s.tscn" % known[0], known[1])
		check(scene.sprite.facing.is_equal_approx(known[2].normalized()) and not scene.sprite.is_playing(), "%s, %s: he stands facing %s" % [known[0], known[1], known[2]])
		_close(scene)

	print("Every entrance of every scene")
	var entrances := 0
	for dir in DIRS:
		for file in DirAccess.get_files_at(dir):
			if file.get_extension() != "tscn" or file.begins_with("_"):
				continue
			var scene = load(dir + file).instantiate()
			if not "ARRIVES_FACING" in scene:
				scene.free()
				continue
			root.add_child(scene)
			current_scene = scene
			var wrong: Array[String] = []
			for id in scene.SPAWNS:
				entrances += 1
				var at: Vector2 = scene.SPAWNS[id]
				var facing: Vector2 = scene.ARRIVES_FACING.get(id, scene._facing_in(at))
				# He does not look at the edge of the picture right behind which he came from, nor at a way out just ahead.
				var ahead: Vector2 = at + facing.normalized() * 100.0
				var out: bool = not Rect2(Vector2.ZERO, scene.IMAGE_SIZE).has_point(ahead) or scene.GATE_RECT.has_point(ahead)
				for exit in scene.EXITS:
					out = out or exit.rect.has_point(ahead)
				if facing == Vector2.ZERO or out:
					wrong.append(id)
			check(wrong.is_empty(), "%s: into the scene from all %d %s" % [file.get_basename(), scene.SPAWNS.size(), ", ".join(wrong)])
			_close(scene)
	check(entrances > 80, "%d entrances looked at" % entrances)

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
