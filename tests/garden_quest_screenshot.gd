extends SceneTree
## Saves pictures of the garden quest's scenes (placeholder art): the cottage plot, the finished garden, the Forest flower
## patches and the Community Garden with the mud event. Run without --headless:
## Godot --path . -s res://tests/garden_quest_screenshot.gd

const OUT_DIR := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/43977738-fe96-4667-aea5-d8a3b0d60c04/scratchpad/screenshots"


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	_state(save, {"garden_plot_watered": true, "garden_quest_given": true, "henry_shed_told": true, "garden_flowers_done": true, "garden_flowers": ["wildflower_bluebell", "wildflower_daisy", "wildflower_lavender"], "garden_sockets": ["1"]})
	save.state.inventory["watering_can"] = 1
	save.state.inventory["wildflower_daisy"] = 1
	save.state.inventory["wildflower_lavender"] = 1
	var home = await _open("res://scenes/ExteriorHome.tscn", "from_map")
	await _shot("cottage_plot_and_first_socket")
	_free(home)

	_state(save, {"garden_plot_watered": true, "garden_quest_given": true, "henry_shed_told": true, "garden_flowers_done": true, "garden_sockets": ["1", "2", "3"], "garden_decorated": true})
	home = await _open("res://scenes/ExteriorHome.tscn", "from_map")
	await _shot("cottage_garden_done")
	_free(home)

	_state(save, {"garden_quest_given": true, "henry_shed_told": true})
	var forest = await _open("res://scenes/Forest.tscn", "from_map")
	await _shot("forest_flower_patches")
	_free(forest)

	_state(save, {"garden_quest_given": true, "henry_shed_told": true})
	var wood = await _open("res://scenes/CommunityGarden.tscn", "from_map")
	await _shot("community_garden_arrival")
	for child in wood.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("mud_event.gd"):
			wood.player.position = child.ZONE.get_center()
			child._physics_process(0.0)
	for i in 8:
		if wood.scene_dialogue.is_open:
			wood.scene_dialogue.advance()
		await process_frame
	await _shot("community_garden_mud_event")
	print("saved")
	quit(0)


func _state(save, world: Dictionary) -> void:
	save.state = save.new_game_state()
	save.state.completed_missions = ["M01", "M02", "M03"]
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["house_task"] = "done"
	save.state.cutscenes_viewed = ["CS-003"]
	for key in world:
		save.state.world_state[key] = world[key]


func _open(path: String, spawn: String):
	root.get_node("/root/SaveSystem").state.pending_spawn = spawn
	var scene = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 30:
		await process_frame
	return scene


func _free(scene) -> void:
	scene.get_parent().remove_child(scene)
	scene.free()
	current_scene = null


func _shot(name: String) -> void:
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png(OUT_DIR + "/" + name + ".png")
