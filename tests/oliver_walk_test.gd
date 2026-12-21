extends SceneTree
## Checks: Oliver's walk has all eight directions, each with eight frames of 300 x 667 and a standing pose, and his sprite plays the
## right direction. Run: Godot --headless --path . -s res://tests/oliver_walk_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var sprite := CharacterSprite.new()
	sprite.animations_path = "res://data/oliver_animations.json"
	root.add_child(sprite)
	for i in 3:
		await process_frame

	print("Oliver")
	var names := ["walk_south", "walk_north", "walk_east", "walk_south_east", "walk_south_west",
		"walk_north_east", "walk_north_west", "walk_west"]
	for n in names:
		check(sprite.sprite_frames.has_animation(n), "%s exists" % n)
		if sprite.sprite_frames.has_animation(n):
			check(sprite.sprite_frames.get_frame_count(n) == 8, "%s has eight frames" % n)
			check(sprite.sprite_frames.get_frame_texture(n, 0).get_size() == Vector2(300, 667), "%s frames are 300 x 667" % n)
			check(sprite.sprite_frames.has_animation(n + "_idle") and sprite.sprite_frames.get_frame_count(n + "_idle") == 1, "%s has a one-frame standing pose" % n)
	sprite.update_movement(Vector2(0, 1))
	check(sprite.animation == "walk_south", "walking down plays walk_south")
	sprite.update_movement(Vector2(-1, -1).normalized())
	check(sprite.animation == "walk_north_west", "walking up-left plays walk_north_west")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
