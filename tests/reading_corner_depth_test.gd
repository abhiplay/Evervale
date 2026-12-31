extends SceneTree
## Checks: the bookstore's reading corner (armchair, lamp, table, plant and rug in one picture) is depth-sorted by its base line, so whoever stands
## before it is drawn over it, and nobody can walk into it. Run: Godot --headless --path . -s res://tests/reading_corner_depth_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	var shop = load("res://scenes/Bookstore.tscn").instantiate()
	root.add_child(shop)
	current_scene = shop
	for i in 3:
		await process_frame
	shop.set_physics_process(false)

	print("The corner is one piece, sorted by its base line")
	var corner: Sprite2D = shop.find_child("Reading_corner", true, false)
	check(corner != null, "the reading corner is there")
	if corner == null:
		quit(1)
		return
	check(corner.get_parent() == shop._depth_root, "it is depth-sorted with the character")
	check(corner.z_index == shop.player.z_index, "and nothing but the base line decides who is in front")

	print("From every side the character stops at its edge")
	# Where he starts, and the way he walks: from the front, from the right, and along the wall behind it.
	for walk in [[Vector2(320, 460), Vector2.UP], [Vector2(280, 460), Vector2.UP], [Vector2(360, 460), Vector2.UP], [Vector2(470, 335), Vector2.LEFT]]:
		shop.player.position = walk[0]
		var into := false
		for i in 150:
			shop.move_player(walk[1], 0.0)
			await physics_frame
			into = into or Rect2(234, 320, 172, 30).has_point(shop.player.position)
		check(shop.player.position != walk[0] and not into, "from %s he stops at %s, not in the furniture" % [walk[0], shop.player.position.round()])
		if walk[1] == Vector2.UP:
			check(shop.player.position.y > corner.position.y, "and is drawn in front of it")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
