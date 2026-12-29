extends SceneTree
## Checks: Oliver is the same height on screen in every scene (PlayerCharacter.SCREEN_HEIGHT), everyone else drawn there is a person's
## size beside him, the view keeps him in the picture, and it never looks past the picture's edges.
## Run: Godot --headless --path . -s res://tests/people_size_test.gd

const NOT_WALKED := ["Home", "StartScreen", "WorldMap"]

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


## How tall a figure is drawn, in picture pixels: the art itself, without the empty space round it.
func _drawn(figure: AnimatedSprite2D) -> float:
	var image := figure.sprite_frames.get_frame_texture(figure.animation, figure.frame).get_image()
	if image.is_compressed():
		image.decompress()
	return image.get_used_rect().size.y * figure.global_scale.y


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://test_people_size.json"
	var paths: Array[String] = []
	for folder in ["res://scenes/", "res://scenes/woodland/"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".tscn") and not file.begins_with("_") and not NOT_WALKED.has(file.get_basename()):
				paths.append(folder + file)
	check(paths.size() >= 45, "%d scenes to look at" % paths.size())
	var screen := Vector2(root.get_visible_rect().size)
	for path in paths:
		save.state = save.new_game_state()
		save.state.world_state["opening_stage"] = "done"
		save.state.world_state["house_task"] = "done"
		save.state.completed_missions = ["M01", "M02", "M03", "EV-MQ-003"]
		var scene = load(path).instantiate()
		root.add_child(scene)
		for i in 3:
			await process_frame
		var place := path.get_file().get_basename()
		var zoom: float = scene.camera.zoom.y
		var fit := minf(screen.x / 960.0, screen.y / 540.0)
		var tall := _drawn(scene.sprite)
		check(absf(tall * zoom / fit - PlayerCharacter.SCREEN_HEIGHT) < 2.0, "%s: Oliver is %.0f pixels tall on screen" % [place, tall * zoom / fit])
		for person in scene.find_children("Person_*", "AnimatedSprite2D", true, false):
			var ratio := _drawn(person) / tall
			check(ratio > 0.86 and ratio < 1.06, "%s: %s is %d%% of his height" % [place, person.name.trim_prefix("Person_"), roundi(ratio * 100)])
		var size: Vector2 = scene.camera.picture_size
		var inside := true
		for corner in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size, size / 2.0]:
			scene.player.position = corner
			scene.camera._look()
			var half: Vector2 = screen / scene.camera.zoom / 2.0
			for axis in 2:
				var low: float = scene.camera.position[axis] - half[axis]
				var high: float = scene.camera.position[axis] + half[axis]
				if half[axis] * 2.0 < size[axis] and (low < -0.5 or high > size[axis] + 0.5):
					inside = false
				if corner[axis] < low - 0.5 or corner[axis] > high + 0.5:
					inside = false
		check(inside, "%s: he stays in view, and the view inside the picture" % place)
		root.remove_child(scene)
		scene.free()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
