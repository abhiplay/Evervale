extends SceneTree
## Saves a picture of the journal with two clues collected. Run without --headless:
## Godot --path . -s res://tests/journal_screenshot.gd

const OUT_DIR := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/43977738-fe96-4667-aea5-d8a3b0d60c04/scratchpad/screenshots"


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	var hud = root.get_node("/root/Hud")
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	save.start_new_game()
	var house = load("res://scenes/HomeFloor1.tscn").instantiate()
	root.add_child(house)
	current_scene = house
	for i in 3:
		await process_frame
	save.add_clue("EV-CL-001")
	save.add_clue("EV-CL-002")
	hud.journal.show_journal()
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_png(OUT_DIR + "/journal.png")
	print("saved journal picture")
	quit(0)
