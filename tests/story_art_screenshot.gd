extends SceneTree
## Windowed screenshots of the story art in the real item viewer: EV-PH-01 (wired back) and, for a look only, the unsent
## letter and one notebook page. Run: Godot --path . --resolution 1600x900 -s res://tests/story_art_screenshot.gd
const OUT_DIR := "C:/Users/IT/AppData/Local/Temp/claude/s/366981846124/scratchpad/shots"


func _snap(name: String) -> void:
	for i in 70:
		await process_frame
	root.get_texture().get_image().save_png(OUT_DIR + "/" + name + ".png")
	print("saved " + name)


func _initialize() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var save = root.get_node("/root/SaveSystem")
	save.start_new_game()
	var house = load("res://scenes/HomeFloor1.tscn").instantiate()
	root.add_child(house)
	current_scene = house
	for i in 5:
		await process_frame
	var viewer = root.get_node("/root/Hud").viewer
	var photo: Dictionary = root.get_node("/root/GameData").evidence["EV-PH-01"]
	viewer.show_item({"type": "photo", "title": photo.title, "front": photo.front, "back": photo.back})
	await _snap("story_ph01_front")
	viewer.turn_over()
	await _snap("story_ph01_back")
	viewer.hide()
	viewer.show_item({"type": "image", "image": "res://assets/items/letter_unsent.png"})
	await _snap("story_letter_unsent_lookonly")
	viewer.hide()
	viewer.show_item({"type": "image", "image": "res://assets/items/notebook/silas_page_2.png"})
	await _snap("story_notebook2_lookonly")
	quit(0)
