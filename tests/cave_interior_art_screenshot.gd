extends SceneTree
## Saves screenshots of the cave interior: from the entrance spawn, then after click-walking to each given spot.
## Run without --headless, windowed 1600x900:
## Godot --path . --resolution 1600x900 -s res://tests/cave_interior_art_screenshot.gd -- <out dir> <x,y> <x,y> ...


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.pending_spawn = "from_entrance"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var cave = load("res://scenes/CaveInterior.tscn").instantiate()
	root.add_child(cave)
	current_scene = cave
	for i in 60:
		await process_frame
	root.get_texture().get_image().save_png(out_dir + "/spawn.png")
	print("spawn at ", cave.player.position)
	var n := 1
	for a in args.slice(1):
		var parts: PackedStringArray = a.split(",")
		var target := Vector2(float(parts[0]), float(parts[1]))
		var ok: bool = cave.click_walker.go_to(target, false)
		print("walk to ", target, " route ", ok)
		var frames := 0
		while cave.click_walker.is_walking() and frames < 1500:
			await physics_frame
			frames += 1
		for i in 20:
			await process_frame
		root.get_texture().get_image().save_png(out_dir + "/p%d.png" % n)
		print("p%d at %s after %d frames" % [n, cave.player.position, frames])
		n += 1
	quit(0)
