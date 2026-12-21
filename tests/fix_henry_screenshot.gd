extends SceneTree
## Picture of Henry's '?' marker in the Town Square. Run without --headless.
const OUT := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/43977738-fe96-4667-aea5-d8a3b0d60c04/scratchpad/screenshots/fix_henry_marker.png"
func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	DirAccess.make_dir_recursive_absolute(OUT.get_base_dir())
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["garden_quest_given"] = true
	save.state.completed_missions = ["M01", "M02", "M03"]
	var town = load("res://scenes/TownSquare.tscn").instantiate()
	root.add_child(town)
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(OUT)
	quit(0)
