extends SceneTree
## Makes the little pictures of the section maps (assets/ui/section_map/<scene>.webp): each place as it looks by day, without its people.
## Run in a window, after a scene's picture has changed: Godot --path . -s res://tools/section_map_pictures.gd [-- scene_id ...]

const OUT := "res://assets/ui/section_map"
const LONG_SIDE := 512.0


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://section_map_pictures.json"
	root.get_node("/root/Hud").visible = false
	DirAccess.make_dir_recursive_absolute(OUT)
	var paths := scene_paths()
	var only := OS.get_cmdline_user_args()
	var sections: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/section_maps.json")).sections
	for id in sections:
		for room in sections[id].rooms:
			if only.is_empty() or room.scene in only:
				await _take(save, room.scene, paths.get(room.scene, ""))
	quit()


## Every scene's file by its SCENE_ID.
static func scene_paths() -> Dictionary:
	var paths := {}
	for folder in ["res://scenes/", "res://scenes/woodland/"]:
		for file in DirAccess.get_files_at(folder):
			# The modular cave shares the cave's id.
			if not file.ends_with(".tscn") or file.begins_with("_") or file in ["CaveInterior_modular.tscn", "StartScreen.tscn", "WorldMap.tscn", "Home.tscn"]:
				continue
			if folder.ends_with("woodland/"):
				paths["woodland_" + file.get_basename()] = folder + file
				continue
			var node: Node = load(folder + file).instantiate()
			var id = node.get("room_id") if node.get("room_id") else node.get("SCENE_ID")
			if id != null:
				paths[str(id)] = folder + file
			node.free()
	return paths


func _take(save: Node, id: String, path: String) -> void:
	if path == "":
		push_error("no scene for " + id)
		return
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done", "our_new_home_done": true}, true)
	save.state.completed_missions = ["M01", "M02"]
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 12:
		await physics_frame
	for node in scene.find_children("*", "", true, false):
		if node is CanvasLayer or (node is CanvasItem and (str(node.name).begins_with("Person_") or str(node.name) == "NameTags" or node.is_in_group("figures"))):
			node.visible = false
	if scene.has_node("ExitArrows"): # the map has its own marks for the doors
		scene.get_node("ExitArrows").free()
	if scene.get("player") != null:
		scene.player.visible = false
	var picture := Vector2(1600, 900)
	if scene.get("IMAGE_SIZE") is Vector2:
		picture = scene.IMAGE_SIZE
	elif id == "temple_interior":
		var size: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/temple_interior.json")).size
		picture = Vector2(size[0], size[1])
	var camera := Camera2D.new()
	scene.add_child(camera)
	camera.position = picture / 2.0
	var view := Vector2(root.get_visible_rect().size)
	camera.zoom = Vector2.ONE * minf(view.x / picture.x, view.y / picture.y)
	camera.make_current()
	for i in 4:
		camera.make_current()
		await process_frame
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	# Only the picture itself, without the bars beside it.
	var part := Vector2i(picture * camera.zoom * Vector2(image.get_size()) / view)
	image = image.get_region(Rect2i((image.get_size() - part) / 2, part))
	var small := Vector2i(Vector2(part) * LONG_SIDE / maxi(part.x, part.y))
	image.resize(small.x, small.y, Image.INTERPOLATE_LANCZOS)
	image.save_webp("%s/%s.webp" % [OUT, id], true, 0.88)
	print("took ", id)
	root.remove_child(scene)
	scene.free()
