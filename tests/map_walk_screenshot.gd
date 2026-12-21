extends SceneTree
## Saves pictures of the walking map: the start (locks, "!" marker, hover), and the debug view (F3) in the middle of a walk.
## Run without --headless: Godot --path . -s res://tests/map_walk_screenshot.gd

const OUT_DIR := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/43977738-fe96-4667-aea5-d8a3b0d60c04/scratchpad/screenshots"


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	save.state = save.new_game_state()
	save.state.completed_missions = ["M01"]
	save.state.current_location = "home"
	var map = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	for i in 40:
		await process_frame
	await process_frame
	root.get_texture().get_image().save_png(OUT_DIR + "/map_start.png")
	map.get_parent().remove_child(map)
	map.free()

	save.state = save.new_game_state()
	save.state.completed_missions = ["M01", "M02", "M03"]
	save.state.current_location = "home"
	map = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	for i in 10:
		await process_frame
	map.debug_draw = true
	map.walk_to_place(map.zone_by_id("lighthouse"))
	for i in 150:
		await physics_frame
	root.get_texture().get_image().save_png(OUT_DIR + "/map_debug_walk.png")
	print("saved")
	quit(0)
