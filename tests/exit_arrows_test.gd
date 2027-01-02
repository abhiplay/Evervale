extends SceneTree
## Arrows on the floor (exit_arrows.gd): in the forest, on the trail and in the cave every open way has one, on ground he can stand on; a shut
## way has none until it opens; elsewhere only a way that was hidden or locked has one, and doors, gates and stairs have none.
## Run: godot --headless --path . -s tests/exit_arrows_test.gd   (all, 100 s; or half of the scenes each with -- 1 and -- 2, at the same time)

const NO_ARROWS := ["WorldMap", "StartScreen", "Home"]
const OPEN_FLAGS := {"opening_stage": "done", "house_task": "done", "our_new_home_done": true, "cabin_door_opened": true, "library_restricted_open": true, "temple_stairs_open": true}

var failures := 0
var save


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://test_exit_arrows.json"
	var scenes: Array[String] = []
	for folder in ["res://scenes/", "res://scenes/woodland/"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".tscn") and not file.begins_with("_"):
				scenes.append(folder + file)
	check("the scenes are found", scenes.size() > 55)
	var args := OS.get_cmdline_user_args()
	var half := int(args[0]) if not args.is_empty() else 0
	for i in scenes.size():
		if half == 0 or i % 2 == half - 1:
			await _check_scene(scenes[i])
	await _check_shut()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_exit_arrows.json"))
	print("exit_arrows_test: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
	quit(0 if failures == 0 else 1)


func check(what: String, passed: bool) -> void:
	print(("  ok    " if passed else "  FAIL  ") + what)
	if not passed:
		failures += 1


func _open(path: String, everything_open: bool) -> Node:
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done"}, true)
	if everything_open:
		save.state.world_state.merge(OPEN_FLAGS, true)
		load("res://scripts/woodland.gd").open_all_routes()
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 6:
		await physics_frame
	return scene


func _check_scene(path: String) -> void:
	var id := path.get_file().get_basename()
	var scene := await _open(path, true)
	var node = scene.get_node_or_null("ExitArrows")
	if id in NO_ARROWS:
		check("%s has no arrows" % id, node == null)
	else:
		var problems: Array[String] = []
		var wild: bool = scene.get("SCENE_ID") != null and (scene.SCENE_ID in node.WILD or scene.SCENE_ID.begins_with("woodland_"))
		if wild and node.arrows.is_empty():
			problems.append("no arrows")
		elif not wild and node._ways.any(func(way): return way.always and way.requires == ""):
			problems.append("an arrow at a way that shows what it is")
		else:
			for way in node._ways.filter(func(w): return w.always):
				var near := false
				for arrow in node.arrows:
					near = near or (way.has("arrow") and arrow.dir == way.arrow.dir and arrow.pos.distance_to(way.arrow.pos) < node._tall * node.SHARED)
				if not near:
					problems.append("none for the way to %s" % way.to)
				elif way.has("rect"):
					var gap: float = way.arrow.pos.distance_to(way.arrow.pos.clamp(way.rect.position, way.rect.end))
					if gap > node._tall * (3.0 if node.PLACED.values().any(func(p): return p.pos == way.arrow.pos) else 1.5):
						problems.append("the arrow to %s is %d px from its way" % [way.to, gap])
			for arrow in node.arrows:
				if not node._fits(arrow.pos):
					problems.append("the arrow to %s is on something solid" % arrow.to)
		check("%s: %s%s" % [id, "%d arrows, where they should be" % node.arrows.size() if node != null else "", "" if problems.is_empty() else " - " + ", ".join(problems)], problems.is_empty())
	scene.free()


## A shut way keeps its secret, and gets its arrow while he is in the scene.
func _check_shut() -> void:
	var scene := await _open("res://scenes/CaveInterior.tscn", false)
	var node = scene.get_node("ExitArrows")
	check("no arrow to the hidden stairs", not _leads(node, "TempleInterior"))
	check("an arrow to the open way", _leads(node, "CaveEntrance"))
	save.state.world_state["temple_stairs_open"] = true
	for i in 40:
		await physics_frame
	check("the stairs get their arrow once they are open", _leads(node, "TempleInterior"))
	scene.scripted = true
	await physics_frame
	await physics_frame
	check("the arrows hide during a scripted scene", not node.visible)
	scene.free()
	scene = await _open("res://scenes/woodland/W06.tscn", false)
	check("no arrow at the locked cabin door", not _leads(scene.get_node("ExitArrows"), "door"))
	scene.free()


func _leads(node, to: String) -> bool:
	return node.arrows.any(func(arrow): return arrow.to == to)
