extends SceneTree
## Marks on the picture of a scene the ground that Oliver can really get to, to find tall things he would be drawn on top of.
## godot --headless --path . -s res://tools/reach_map.gd -- <folder for the pictures> <scene.tscn> ...
## "HomeFloor1.tscn+settled" is the house after the move-in (its own picture).
## Writes <scene>.png (the picture, with the reachable ground tinted and a bar as tall as he is) <scene>_raw.png (the picture alone) and <scene>_mask.png (white: reachable).


func _initialize() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://reach_map.json"
	for entry in a.slice(1):
		var path: String = entry.trim_suffix("+settled")
		save.state = save.new_game_state()
		save.state.world_state["opening_stage"] = "done"
		save.state.completed_missions = ["M01", "M02", "M03"]
		if path != entry:
			save.state.cutscenes_viewed.append(load("res://scripts/home_pets.gd").CUTSCENE)
		load("res://scripts/woodland.gd").open_all_routes()
		var scene = load(path).instantiate()
		if "dry_run" in scene:
			scene.dry_run = true
		root.add_child(scene)
		current_scene = scene
		for i in 6:
			await physics_frame
		_map(scene, a[0] + "/" + path.get_file().get_basename() + ("_settled" if path != entry else ""))
		root.remove_child(scene)
		scene.free()
		await process_frame
	quit()


func _map(scene, out: String) -> void:
	var walker = scene.click_walker
	walker.invalidate()
	walker._ensure_grid()
	var grid: AStarGrid2D = walker._grid
	var seen := {}
	var edge := []
	for spot in scene.SPAWNS.values() + [scene.SPAWN_DEFAULT]:
		var c: Vector2i = walker._cell_of(spot)
		if grid.is_point_solid(c):
			c = walker._nearest_free(c)
		if c.x >= 0 and not seen.has(c):
			seen[c] = true
			edge.append(c)
	while not edge.is_empty():
		var c: Vector2i = edge.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if grid.is_in_boundsv(n) and not grid.is_point_solid(n) and not seen.has(n):
				seen[n] = true
				edge.append(n)
	var picture := _ground(scene).get_image() as Image
	if picture.is_compressed():
		picture.decompress()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png(out + "_raw.png")
	var mask := Image.create(picture.get_width(), picture.get_height(), false, Image.FORMAT_L8)
	var k: float = picture.get_width() / scene.IMAGE_SIZE.x
	var side := ceili(walker.cell * k)
	for c in seen:
		mask.fill_rect(Rect2i(Vector2i(Vector2(c) * walker.cell * k), Vector2i(side, side)), Color.WHITE)
	for y in picture.get_height():
		for x in picture.get_width():
			if mask.get_pixel(x, y).r > 0.5:
				picture.set_pixel(x, y, picture.get_pixel(x, y).lerp(Color(1, 0, 0.9), 0.3))
	var tall := int(scene.PLAYER_SCALE * 648.75 * k)
	picture.fill_rect(Rect2i(8, 8, 8, tall), Color.CYAN)
	mask.save_png(out + "_mask.png")
	picture.save_png(out + ".png")
	print("%s %s tall %d sorted %s occluders %d picture %s" % [out.get_file(), picture.get_size(), tall, scene.DEPTH_SORTED, scene.OCCLUDERS.size(), _ground(scene).resource_path])


## The picture on the ground: a scene made by hand holds it as a node of its own, the others name it in PICTURE_PATH.
func _ground(scene) -> Texture2D:
	for child in scene.get_children():
		if child is Sprite2D and child.z_index == -10:
			return child.texture
	return load("res://scripts/woodland.gd").load_picture(scene.PICTURE_PATH)
