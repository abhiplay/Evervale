extends SceneTree
## Checks the birds (scripts/birds.gd): swallows cross the town map and gulls circle its coast without getting in the way of a click, and in the Beach and
## Viewpoint scenes the gulls on the ground fly up when Oliver comes near and land again when he has gone.
## Run: Godot --headless --path . -s res://tests/birds_test.gd

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _open(path: String) -> Node:
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 4:
		await physics_frame
	return scene


func _close(scene: Node) -> void:
	scene.get_parent().remove_child(scene)
	scene.free()
	current_scene = null


## Lets the birds live for some seconds at once.
func _pass(birds, seconds: float) -> void:
	for i in int(seconds * 20.0):
		birds._process(0.05)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://birds_test.json"
	save.state = save.new_game_state()
	save.state.completed_missions = ["M01", "M02", "M03"]
	save.state.world_state["opening_stage"] = "done"

	print("Over the town map")
	var map = await _open("res://scenes/WorldMap.tscn")
	var birds = map.get_node_or_null("Birds")
	check(birds != null, "the map has birds")
	var gulls: Array = birds.birds.filter(func(b): return b.kind == "circle")
	check(gulls.size() == 5, "five gulls circle the coast (%d)" % gulls.size())
	var before: Vector2 = gulls[0].at
	var on_coast := true
	var most := 0
	var ahead := true
	for i in 600:
		var last: Vector2 = gulls[0].at
		birds._process(0.05)
		most = maxi(most, birds.birds.filter(func(b): return b.kind == "flock").size())
		for gull in gulls:
			on_coast = on_coast and Rect2(1050, -60, 640, 480).has_point(gull.at)
		if i > 40 and absf(angle_difference(gulls[0].sprite.rotation - PI / 2.0, (gulls[0].at - last).angle())) > 0.5:
			ahead = false
	check(gulls[0].at.distance_to(before) > 1.0 and on_coast, "they fly, and stay by the sea")
	check(ahead, "beak first")
	check(most >= 3, "swallows cross the map in flocks (%d at once)" % most)
	birds.place = birds.place.duplicate()
	birds.place.flocks = false
	_pass(birds, 20.0)
	await process_frame
	await process_frame
	check(birds.birds.size() == 5 and birds.get_child_count() == 5 * 2, "and are gone when they have crossed")
	check(birds.z_index > map.player.z_index and birds.z_index < map.overlay.z_index, "drawn over Oliver and under the names")
	check(map.click_at(Vector2(934, 648)) == "walking", "a click on a road walks as before")
	_close(map)

	for id in ["Beach", "Viewpoint"]:
		print("At the " + id)
		var scene = await _open("res://scenes/%s.tscn" % id)
		birds = scene.get_node_or_null("Birds")
		check(birds != null and birds.birds.filter(func(b): return b.kind == "circle").size() == 4, "four gulls circle over the water and the land")
		var down: Array = birds.birds.filter(func(b): return b.kind == "ground")
		check(down.size() >= 3 and down.all(func(b): return b.state == "down" and b.sprite.visible), "and others stand on the ground (%d)" % down.size())
		var on_foot := true
		for spot in birds.place.ground:
			on_foot = on_foot and (spot.size() > 2 or scene.click_walker.fits(spot[0]))
		check(on_foot, "where one can stand, not in the water or on a rock")
		var away: Vector2 = scene.player.position
		var gull: Dictionary = down[0]
		_pass(birds, 6.0)
		check(gull.state == "down", "they stay while Oliver is far off")
		scene.player.position = gull.home + Vector2(60, 20)
		_pass(birds, 0.3)
		check(gull.state == "up" and not gull.sprite.visible, "one flies up when he comes near")
		_pass(birds, 30.0)
		check(gull.state == "away", "and stays in the air while he is there")
		scene.player.position = away
		_pass(birds, 25.0)
		check(gull.state == "down" and gull.sprite.visible and gull.flier.is_empty(), "it lands again when he has gone")
		_close(scene)

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
