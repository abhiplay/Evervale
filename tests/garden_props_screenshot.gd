extends SceneTree
## Saves pictures of the flower patches and cottage garden props (prefix props_). Run without --headless.

const OUT_DIR := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/43977738-fe96-4667-aea5-d8a3b0d60c04/scratchpad/screenshots"


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	_state(save, {"garden_plot_watered": true, "garden_quest_given": true, "henry_shed_told": true, "garden_flowers_done": true, "garden_flowers": ["wildflower_bluebell", "wildflower_daisy", "wildflower_lavender"], "garden_sockets": ["1"]})
	var home = await _open("res://scenes/ExteriorHome.tscn", "from_map")
	await _shot("props_cottage_plot_first_socket")
	_free(home)

	_state(save, {"garden_plot_watered": true, "garden_quest_given": true, "henry_shed_told": true, "garden_flowers_done": true, "garden_sockets": ["1", "2", "3"], "garden_decorated": true})
	home = await _open("res://scenes/ExteriorHome.tscn", "from_map")
	await _shot("props_cottage_done")
	_crop("props_cottage_zoom_left", Rect2i(180, 220, 220, 190), 4)
	_crop("props_cottage_zoom_gate", Rect2i(360, 380, 240, 100), 4)
	_crop("props_cottage_zoom_porch", Rect2i(330, 180, 330, 120), 3)
	home.player.position = Vector2(753, 742)
	await _shot("props_cottage_done_player_under_lights")
	home.player.position = Vector2(420, 480)
	await _shot("props_cottage_done_player_behind_flower")
	_free(home)

	_state(save, {"garden_quest_given": true, "henry_shed_told": true, "garden_flowers": ["wildflower_daisy"]})
	var forest = await _open("res://scenes/Forest.tscn", "from_map")
	await _shot("props_forest_patches")
	_crop("props_forest_patches_zoom", Rect2i(220, 140, 200, 130), 4)
	_crop("props_forest_daisy_zoom", Rect2i(520, 150, 140, 90), 5)
	for c in forest.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("forest_flowers.gd"):
			for id in c._sprites:
				var s = c._sprites[id]
				print(id, " ", s.global_position, " ", s.scale, " ", s.visible, " ", s.is_visible_in_tree(), " ", s.texture.resource_path, " ", s.get_parent().name)
	forest.player.position = Vector2(560, 395)
	await _shot("props_forest_player_at_bluebell")
	_free(forest)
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


## Saves a region of the last view, enlarged, to look at details.
func _crop(name: String, region: Rect2i, factor: int) -> void:
	var image: Image = root.get_texture().get_image().get_region(region)
	image.resize(region.size.x * factor, region.size.y * factor, Image.INTERPOLATE_LANCZOS)
	image.save_png(OUT_DIR + "/" + name + ".png")
