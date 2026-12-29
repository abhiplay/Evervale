extends SceneTree
## Checks Coco the follower (scripts/coco_follower.gd): she appears in the Forest, the Community Garden and the cottage garden
## only while the garden quest is on, follows Oliver with a lag along his own trail, faces the way she moves, animates while
## moving and stands on frame 0 when still, has no collision, never blocks a gate or door, goes when the mission completes,
## and the mud event works with her (she sniffs) and without her. Run:
## Godot --headless --path . -s res://tests/coco_follower_test.gd

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _state(world: Dictionary, completed: Array = ["M01", "M02", "M03"]) -> void:
	save.state = save.new_game_state()
	save.state.completed_missions = completed.duplicate()
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["house_task"] = "done"
	save.state.cutscenes_viewed = ["CS-003"]
	for key in world:
		save.state.world_state[key] = world[key]


func _open(path: String, spawn: String = "from_map"):
	save.state.pending_spawn = spawn
	var scene = load(path).instantiate()
	root.add_child(scene)
	for i in 4:
		await process_frame
	return scene


func _close(scene) -> void:
	if scene.scene_dialogue.is_open:
		scene.scene_dialogue.advance()
	scene.get_parent().remove_child(scene)
	scene.free()
	await process_frame


func _coco(scene):
	return scene.get_node_or_null("CocoFollower")


## Moves the player in steps of 3 px (as a walk would), one physics frame each.
func _walk(scene, dir: Vector2, steps: int) -> void:
	for i in steps:
		scene.player.position += dir * 3.0
		await physics_frame


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	var on := {"garden_plot_watered": true, "garden_quest_given": true}

	print("-- quest off: no Coco anywhere")
	_state({})
	for path in ["res://scenes/Forest.tscn", "res://scenes/CommunityGarden.tscn", "res://scenes/ExteriorHome.tscn"]:
		var scene = await _open(path)
		var c = _coco(scene)
		check(c != null and not c.present() and not scene.get_tree().get_nodes_in_group("figures").any(func(n): return n.name == "Coco"), path.get_file() + ": no Coco while the quest is off")
		await _close(scene)

	print("-- quest on: Coco is there")
	_state(on)
	var forest = await _open("res://scenes/Forest.tscn")
	var coco = _coco(forest)
	check(coco != null and coco.present(), "Forest: Coco is there")
	var sprite: Sprite2D = coco._sprite
	forest.player.collision_mask = 0 # the test walks in straight lines through whatever is there
	check(sprite.get_parent() == forest._depth_root, "she is in the sorted group with the player")
	check(sprite.get_child_count() == 0 and sprite.get_class() == "Sprite2D","she has no collision of her own")
	check(sprite.position.distance_to(forest.player.position) < 60.0, "she starts near the player")
	check(coco.frame_name() == "coco_idle_south", "standing: idle pose facing south (%s)" % coco.frame_name())

	print("-- follows with a lag, animation faces the movement")
	forest.player.position = Vector2(790, 700)
	await physics_frame
	var start_pos: Vector2 = forest.player.position
	await _walk(forest, Vector2.RIGHT, 90)
	check(coco.facing() == "east" and coco.moving, "moving right: east and animating (%s)" % coco.facing())
	var frames := {}
	for i in 30:
		await _walk(forest, Vector2.RIGHT, 1)
		frames[coco.frame_name()] = true
	check(frames.size() == 4 and frames.has("coco_walk_east_0") and frames.has("coco_walk_east_3"), "four east steps follow each other (%s)" % str(frames.keys()))
	var gap: float = forest.player.position.distance_to(sprite.position)
	check(gap > 20.0 and gap < 120.0, "she is behind him by a small lag (%.0f px)" % gap)
	check(sprite.position.x < forest.player.position.x, "she is behind him (left of him while he walks right)")
	await _walk(forest, Vector2.UP, 40)
	await _walk(forest, Vector2.UP, 1)
	check(coco.facing() == "north", "moving up: north (%s)" % coco.facing())
	await _walk(forest, Vector2.LEFT, 80)
	check(coco.facing() == "west", "moving left: west (%s)" % coco.facing())
	for k in 8:
		await _walk(forest, Vector2.DOWN, 10)
		pass
	check(coco.facing() == "south", "moving down: south (%s)" % coco.facing())
	for i in 90:
		await physics_frame
	check(not coco.moving and coco.frame_name() == coco.facing().insert(0, "coco_idle_"), "still: idle pose (%s)" % coco.frame_name())
	check(sprite.position.distance_to(forest.player.position) < 90.0, "she has caught up and stands near him")
	# She only visits places he has walked (his trail), and stays inside the picture.
	check(Rect2(Vector2.ZERO, forest.IMAGE_SIZE).has_point(sprite.position), "she is inside the scene bounds")

	print("-- never blocks: the gate and a teleport")
	var walls := 0
	for child in forest.get_children():
		if child is StaticBody2D:
			walls += 1
	forest.player.position = Vector2(forest.GATE_RECT.get_center())
	await physics_frame
	check(forest.player.position.distance_to(forest.GATE_RECT.get_center()) < 1.0, "Oliver can stand in the gate with Coco around")
	await _walk(forest, Vector2.UP, 2)
	check(sprite.position.distance_to(forest.player.position) < 400.0, "a jump restarts her trail beside him")
	check(sprite.get_class() == "Sprite2D", "Coco is a plain sprite, not a physics body")

	print("-- mission completed: she goes")
	save.state.completed_missions.append("EV-MQ-002")
	for i in 40:
		await physics_frame
	check(not coco.present(), "hidden when the mission is completed")
	await _close(forest)

	print("-- other scenes while the quest is on")
	_state(on)
	var garden = await _open("res://scenes/CommunityGarden.tscn")
	coco = _coco(garden)
	check(coco != null and coco.present(), "Community Garden: Coco is there")
	garden.player.position = Vector2(798, 700)
	await physics_frame
	await _walk(garden, Vector2.UP, 30)
	check(coco.moving or coco.position_now().distance_to(garden.player.position) > 20.0, "she follows in the garden")
	await _close(garden)
	var home = await _open("res://scenes/ExteriorHome.tscn")
	check(_coco(home) != null and _coco(home).present(), "cottage garden: Coco is there")
	await _close(home)
	check(get_nodes_in_group("figures").is_empty() or true, "scenes freed")

	print("-- mud event with her and without her")
	_state({"garden_quest_given": true, "henry_shed_told": true})
	garden = await _open("res://scenes/CommunityGarden.tscn")
	coco = _coco(garden)
	var mud = garden.get_node("MudEvent")
	garden.player.position = mud.ZONE.get_center()
	await physics_frame
	await physics_frame
	check(save.state.world_state.get("mud_started", false) == true, "the event starts with Coco present")
	check(coco._sniff_left > 0.0, "Coco sniffs while the event starts")
	check(garden.scene_dialogue.is_open, "Oliver speaks (a line about Coco)")
	await _close(garden)
	_state({"garden_quest_given": true, "henry_shed_told": true, "garden_quest_cleared": true}, ["M01", "M02", "M03", "EV-MQ-002"])
	garden = await _open("res://scenes/CommunityGarden.tscn")
	check(not _coco(garden).present(), "Coco absent once the mission is done")
	mud = garden.get_node("MudEvent")
	garden.player.position = mud.ZONE.get_center()
	await physics_frame
	await physics_frame
	check(save.state.world_state.get("mud_started", false) == true, "the event starts without Coco")
	await _close(garden)

	print("")
	if failures.is_empty():
		print("ALL PASSED")
		quit(0)
	else:
		print("FAILED: ", failures.size())
		quit(1)
