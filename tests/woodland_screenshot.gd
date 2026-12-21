extends SceneTree
## Saves a picture of every Woodland scene W01 to W21 with Oliver at the default spawn. Run without --headless, with
## WOODLAND_DEBUG=1 to draw the walkable polygons, exits, spawns and blockers:
## $env:WOODLAND_DEBUG=1; Godot --path . -s res://tests/woodland_screenshot.gd
## Pictures go to OUT_DIR (override with the WOODLAND_SHOT_DIR environment variable).

const OUT_DIR := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/5c0d8a19-04a3-4824-ab6a-f585f99e70ec/scratchpad/woodland"


func _initialize() -> void:
	await process_frame
	var out_dir := OS.get_environment("WOODLAND_SHOT_DIR") if OS.has_environment("WOODLAND_SHOT_DIR") else OUT_DIR
	var save = root.get_node("/root/SaveSystem")
	DirAccess.make_dir_recursive_absolute(out_dir)
	if not OS.has_environment("WOODLAND_DEBUG"):
		print("[warn] WOODLAND_DEBUG is not set: the overlay will not be drawn")
	for n in range(1, 22):
		var id := "W%02d" % n
		save.state = save.new_game_state()
		save.state.completed_missions = ["M01", "M02", "M03"]
		save.state.world_state["opening_stage"] = "done"
		save.state.world_state["house_task"] = "done"
		save.state.world_state["henry_shed_told"] = true
		save.state.cutscenes_viewed = ["CS-003"]
		save.state.pending_spawn = ""  # default spawn of the scene
		var scene = load("res://scenes/woodland/%s.tscn" % id).instantiate()
		scene.dry_run = true
		root.add_child(scene)
		current_scene = scene
		for i in 30:
			await process_frame
		var image := root.get_viewport().get_texture().get_image()
		var err := image.save_png("%s/%s.png" % [out_dir, id])
		print("%s saved (err %d) %dx%d" % [id, err, image.get_width(), image.get_height()])
		scene.get_parent().remove_child(scene)
		scene.free()
		current_scene = null
	print("saved")
	quit(0)
