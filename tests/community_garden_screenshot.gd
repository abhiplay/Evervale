extends SceneTree
## Saves pictures of the Community Garden: arrival, the mud event with its three things, and the opened shed. Run without
## --headless: Godot --path . -s res://tests/community_garden_screenshot.gd

const OUT_DIR := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/43977738-fe96-4667-aea5-d8a3b0d60c04/scratchpad/screenshots"


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	_state(save, {"garden_quest_given": true, "henry_shed_told": true})
	var wood = await _open("res://scenes/CommunityGarden.tscn")
	await _shot("garden_a_arrival")
	var mud = null
	for child in wood.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("mud_event.gd"):
			mud = child
	wood.player.position = mud.ZONE.get_center()
	mud._physics_process(0.0)
	for i in 8:
		if wood.scene_dialogue.is_open:
			wood.scene_dialogue.advance()
		await process_frame
	for i in 60:
		await process_frame
	await _shot("garden_b_mud_event")
	wood.player.position = Vector2(1380, 352)
	await _shot("garden_c_at_tree")
	wood.player.position = Vector2(1090, 358)
	await _shot("garden_d_at_fabric")
	wood.player.position = Vector2(1130, 440)
	await _shot("garden_e_in_footprints")
	_free(wood)

	_state(save, {"garden_quest_given": true, "henry_shed_told": true, "shed_opened": true, "mud_started": true, "mud_seen": ["footprints", "fabric", "tree"], "mud_event_done": true})
	wood = await _open("res://scenes/CommunityGarden.tscn")
	wood.player.position = wood.SHED_USE
	await _shot("garden_f_shed_open")
	wood.player.position = Vector2(1230, 285)
	await _shot("garden_g_player_behind_shed_base")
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


func _open(path: String):
	root.get_node("/root/SaveSystem").state.pending_spawn = "from_map"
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
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(OUT_DIR + "/" + name + ".png")
