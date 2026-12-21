extends SceneTree
## QA driver (windowed): saves a picture of each Woodland scene that has blocker art, blocked and open.
## Godot_v4.7.2-stable_win64.exe --path . -s res://tests/tour_woodland_blockers.gd -- shots=<absolute dir> [debug]
## Uses the TEST save (the script lives in res://tests/). Not an automated test.

var Woodland
## scene, flag that opens the blocker art, spawn name
const STOPS := [
	["W02", "woodland_deep_open", "from_W01"], ["W05", "woodland_deep_open", "from_W04"], ["W06", "woodland_deep_open", "from_W05"],
	["W10", "woodland_boulders_cleared", "from_W06"], ["W17", "woodland_hidden_trail_open", "from_W16"], ["W19", "woodland_hidden_trail_open", "from_W17"],
]


func _initialize() -> void:
	await process_frame
	Woodland = load("res://scripts/woodland.gd")
	var shots := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			shots = arg.substr(6)
	root.size = Vector2i(1600, 900)
	var save = root.get_node("/root/SaveSystem")
	DirAccess.make_dir_recursive_absolute(shots)
	for stop in STOPS:
		for state in ["blocked", "open"]:
			save.state = save.new_game_state()
			save.state.completed_missions = ["M01", "M02", "M03"]
			save.state.world_state["opening_stage"] = "done"
			save.state.world_state["house_task"] = "done"
			save.state.cutscenes_viewed = ["CS-003"]
			save.state.pending_spawn = stop[2]
			if state == "open":
				Woodland.open_route(stop[1])
			var scene = load("res://scenes/woodland/%s.tscn" % stop[0]).instantiate()
			scene.dry_run = true
			root.add_child(scene)
			current_scene = scene
			for i in 40:
				await process_frame
			var image := root.get_viewport().get_texture().get_image()
			image.save_png("%s/%s_%s.png" % [shots, stop[0], state])
			print("%s %s art=%s active_blockers=%d" % [stop[0], state, str(scene.blocker_art.keys()), scene.active_blockers.size()])
			scene.get_parent().remove_child(scene)
			scene.free()
			current_scene = null
	quit(0)
