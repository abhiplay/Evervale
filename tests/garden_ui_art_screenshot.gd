extends SceneTree
## Saves pictures of the journal (with clue cards), Henry speaking, and the destination marker's map pin.
## Run without --headless: Godot --path . -s res://tests/garden_ui_art_screenshot.gd

const OUT_DIR := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/43977738-fe96-4667-aea5-d8a3b0d60c04/scratchpad/screenshots"


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	var hud = root.get_node("/root/Hud")
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	save.start_new_game()
	save.state.completed_missions = ["M01", "M02", "M03"]
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["house_task"] = "done"
	save.state.world_state["garden_quest_given"] = true
	save.state.cutscenes_viewed = ["CS-003"]
	save.state.pending_spawn = "from_map"
	var town = load("res://scenes/TownSquare.tscn").instantiate()
	root.add_child(town)
	current_scene = town
	for i in 40:
		await process_frame
	await _shot("ui_marker_town")
	town.scene_dialogue.say("Henry", [{"text": "Wildflowers grow all along the forest path. For the watering can, you want the community garden shed, beyond the south road.", "emotion": "thinking"}])
	for i in 10:
		await process_frame
	await _shot("ui_henry_thinking")
	town.scene_dialogue.advance()
	for i in 5:
		await process_frame
	town.scene_dialogue.advance()
	for i in 5:
		await process_frame
	town.scene_dialogue.say("Henry", [{"text": "I have put it on your map. Mind the mud on the path, it never quite dries.", "emotion": "smile"}])
	for i in 100:
		await process_frame
	await _shot("ui_henry_smile")
	town.scene_dialogue.advance()
	for i in 20:
		await process_frame
	save.add_clue("EV-CL-001")
	save.add_clue("EV-CL-002")
	save.add_clue("EV-CL-003")
	hud.journal.show_journal()
	await _shot("ui_journal_1")
	hud.journal._on_card("EV-CL-002")
	await _shot("ui_journal_2")
	print("saved")
	quit(0)


func _shot(name: String) -> void:
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png(OUT_DIR + "/" + name + ".png")
