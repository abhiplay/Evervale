extends SceneTree
## Plays the 3D sample of the opening film once in a window, and closes it.
## godot --path . -s res://tools/show_opening_3d.gd
## As a video: add --write-movie <file.avi> --fixed-fps 30 --resolution 1920x1080 before -s

func _initialize() -> void:
	await process_frame
	root.get_node("Hud").visible = false
	var film = load("res://scripts/cutscenes/opening_3d.gd").new()
	root.add_child(film)
	while film.time < film.LENGTH:
		await process_frame
	quit()
