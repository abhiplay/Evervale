extends SceneTree
## Checks the cut-out trees, rocks and furniture that Oliver can stand behind (data/scene_layers.json, scripts/scene_layers.gd): every
## picture is there and fits its outline, it is sorted by its foot with him, and the places closed off with it leave every
## spawn, exit and thing to use within reach. Run: Godot --headless --path . -s res://tests/scene_layers_test.gd

const Layers = preload("res://scripts/scene_layers.gd")
var failures := 0


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures += 1


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://scene_layers_test.json"
	print("Every cut-out is there and fits its outline")
	for picture in Layers.all():
		var wrong: Array[String] = []
		for layer in Layers.all()[picture].layers:
			var path := Layers.ART % [picture, layer.name]
			var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
			var box := Layers.cut_box(Layers.points(layer.outline))
			if texture == null or texture.get_size() != Vector2(box.size) or texture.get_image().is_invisible():
				wrong.append(layer.name)
			elif float(layer.base) < box.position.y + 10:
				wrong.append(layer.name + " (foot above its top)")
		check(wrong.is_empty(), "%s: %d cut-outs %s" % [picture, Layers.all()[picture].layers.size(), wrong])

	print("In each scene they are sorted with him, and nothing he needs is closed off")
	for picture in Layers.all():
		save.state = save.new_game_state()
		save.state.world_state["opening_stage"] = "done"
		save.state.completed_missions = ["M01", "M02", "M03"]
		save.state.world_state["library_restricted_open"] = true # the gate in the right wing
		var place: String = picture.trim_suffix("_settled").trim_suffix("_open")
		if picture.ends_with("_settled"):
			save.state.cutscenes_viewed.append(load("res://scripts/home_pets.gd").CUTSCENE)
		load("res://scripts/woodland.gd").open_all_routes()
		if Layers.all().has(picture + "_open"): # this picture shows while its obstacle still stands
			for flag in {"W05": ["woodland_passage_open"], "W16": ["woodland_thorns_cleared", "woodland_hidden_trail_open"]}[picture]:
				load("res://scripts/woodland.gd").close_route(flag)
		var path := "res://scenes/%s.tscn" % place
		if not ResourceLoader.exists(path):
			path = "res://scenes/woodland/%s.tscn" % place
		var scene = load(path).instantiate()
		root.add_child(scene)
		current_scene = scene
		scene.set_physics_process(false)
		for i in 3:
			await physics_frame
		var names := {}
		var sorted := true
		for piece in scene._depth_root.get_children():
			if piece.is_in_group(Layers.GROUP) and not piece.is_queued_for_deletion():
				names[piece.name.trim_prefix("Layer_").rsplit("_", true, 1)[0]] = true
				sorted = sorted and piece.z_index == scene.player.z_index
		sorted = sorted and scene.player.get_parent() == scene._depth_root and scene._depth_root.y_sort_enabled
		check(sorted and names.size() == Layers.all()[picture].layers.size(), "%s: all %d are sorted by their foot with him" % [picture, names.size()])
		_check_ways(scene, picture)
		scene.queue_free()
		await process_frame

	print("CHECK(S) FAILED: %d" % failures if failures > 0 else "All scene layer checks passed.")
	quit(1 if failures > 0 else 0)


## From the first spawn he can still get to the others, to the exits and to the things to use.
func _check_ways(scene, picture: String) -> void:
	var walker = scene.click_walker
	walker.invalidate()
	walker._ensure_grid()
	var grid: AStarGrid2D = walker._grid
	var from: Vector2i = walker._nearest_free(walker._cell_of(scene.SPAWN_DEFAULT))
	var seen := {from: true}
	var edge := [from]
	while not edge.is_empty():
		var c: Vector2i = edge.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if grid.is_in_boundsv(n) and not grid.is_point_solid(n) and not seen.has(n):
				seen[n] = true
				edge.append(n)
	var lost: Array[String] = []
	# Behind an obstacle that still stands: the way out, and the spawn of who comes from there.
	var shut: Array = scene.EXITS.filter(func(e): return e is Dictionary and e.has("to") and e.has("requires") and not load("res://scripts/woodland.gd").is_open(e.requires))
	for spawn in scene.SPAWNS:
		if shut.any(func(e): return spawn == "from_" + e.to):
			continue
		if not _near(walker, seen, Rect2(scene.SPAWNS[spawn], Vector2.ZERO), 14.0):
			lost.append("spawn " + spawn)
	for exit in scene.EXITS:
		if exit is Dictionary and exit.has("rect") and not shut.has(exit) and not _near(walker, seen, exit.rect, 40.0):
			lost.append("exit to " + str(exit.get("scene", "")))
	for thing in scene.interactables:
		if not _near(walker, seen, Rect2(thing.pos, Vector2.ZERO), 60.0):
			lost.append(str(thing.id))
	check(lost.is_empty(), "%s: every spawn, exit and thing to use can be reached %s" % [picture, lost])
	if picture == "Forest":
		check(not _near(walker, seen, Rect2(200, 0, 400, 6), 4.0), "Forest: no walking over the tree tops at the top of the picture")
	if picture == "Cafe":
		check(not _near(walker, seen, Rect2(520, 120, 400, 90), 4.0), "Cafe: no walking on the back wall")


func _near(walker, seen: Dictionary, area: Rect2, far: float) -> bool:
	for c in seen:
		var p: Vector2 = walker._centre(c)
		if p.distance_to(p.clamp(area.position, area.end)) <= far:
			return true
	return false
