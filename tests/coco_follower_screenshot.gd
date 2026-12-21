extends SceneTree
## Saves pictures of Coco following Oliver in the Forest and the Community Garden. Run without --headless:
## Godot --path . -s res://tests/coco_follower_screenshot.gd

const OUT_DIR := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/43977738-fe96-4667-aea5-d8a3b0d60c04/scratchpad/screenshots"


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	for entry in [["res://scenes/Forest.tscn", "coco_forest", Vector2(790, 850)], ["res://scenes/CommunityGarden.tscn", "coco_garden", Vector2(798, 770)]]:
		save.state = save.new_game_state()
		save.state.completed_missions = ["M01", "M02", "M03"]
		save.state.world_state["opening_stage"] = "done"
		save.state.world_state["house_task"] = "done"
		save.state.world_state["garden_quest_given"] = true
		save.state.cutscenes_viewed = ["CS-003"]
		save.state.pending_spawn = "from_map"
		var scene = load(entry[0]).instantiate()
		root.add_child(scene)
		current_scene = scene
		for i in 30:
			await process_frame
		await _shot(entry[1] + "_start")
		# Walk up the path (straight up from the spawn), then look.
		for i in 70:
			scene.player.position += Vector2(0, -3)
			await physics_frame
		await _shot(entry[1] + "_walk_up")
		for i in 60:
			scene.player.position += Vector2(3, 0)
			await physics_frame
		await _shot(entry[1] + "_walk_right")
		scene.get_parent().remove_child(scene)
		scene.free()
		current_scene = null
	print("saved")
	quit(0)


func _shot(name: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(OUT_DIR + "/" + name + ".png")
