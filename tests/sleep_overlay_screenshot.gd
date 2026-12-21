extends SceneTree
## Saves frames of the sleep sequence (multiply overlays). Run without --headless:
## Godot --path . -s res://tests/sleep_overlay_screenshot.gd

const OUT_DIR := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/43977738-fe96-4667-aea5-d8a3b0d60c04/scratchpad/screenshots"


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	save.state = save.new_game_state()
	save.state.completed_missions = ["M01", "M02", "M03"]
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["house_task"] = "done"
	save.state.cutscenes_viewed = ["CS-003"]
	save.state.pending_spawn = "from_stairs"
	var room = load("res://scenes/BedroomUpstairs.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	for i in 30:
		await process_frame
	await _shot("sleep_0_before")
	room.sleep()
	await _wait(0.6)
	await _shot("sleep_1_night_tint")
	await _wait(1.3)
	await _shot("sleep_2_black")
	await _wait(1.6)
	await _shot("sleep_3_dawn_crossfade")
	await _wait(0.9)
	await _shot("sleep_4_morning_glow")
	await _wait(1.6)
	await _shot("sleep_5_dialogue")
	quit(0)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(OUT_DIR + "/" + name + ".png")
