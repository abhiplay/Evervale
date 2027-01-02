extends SceneTree
## The fallen trunk is Oliver's to cut (scripts/trail_signs.gd, EV-MQ-005): it lies whole until he has found the old saw and used it, and the
## little door in the Mossy Clearing stays behind its leaves until the drawing from the trunk has shown it to him.
## Run: Godot --headless --path . -s res://tests/fallen_trunk_test.gd

var failures := 0
var save
var tracker
var world: Dictionary


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	failures += 0 if condition else 1


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://fallen_trunk_test.json"
	tracker = load("res://scripts/mission_tracker.gd")
	var woodland = load("res://scripts/woodland.gd")

	print("Before the mission")
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["cabin_lead_known"] = true
	var scene = await _open("W03")
	check(not scene._item_by_id("W03_old_saw").is_empty(), "the saw lies there from the start")
	check(scene._item_by_id("W03_old_saw").action == "trail:saw", "E picks it up")
	scene._do_action("trail:saw")
	_dismiss(scene)
	check(not save.state.inventory.has("clearing_tool"), "but he leaves it: he has no use for it")
	scene = await _open("W04")
	check(not woodland.is_open("woodland_west_open") and not scene.active_blockers.is_empty(), "the trunk is whole, though he knows where the cabin is")

	print("The trail")
	save.state = load("res://tools/act1_end_save.gd").before_trail(save.new_game_state())
	world = save.state.world_state
	tracker.update()
	scene = await _open("W05")
	check(scene._item_by_id("W05_trail_cache").is_empty() and not _signs(scene).hollow_found(), "no little door to be seen in the Mossy Clearing")
	check(not scene._item_by_id("W05_old_chest").is_empty(), "the old chest says what it is")
	scene = await _open("W04")
	check(not scene.active_blockers.is_empty(), "the trunk is whole")
	scene._do_action("unlock:woodland_west_open")
	check(scene.scene_dialogue.is_open and not scene.scripted and not world.get("woodland_west_open", false), "without a saw he only says so")
	_dismiss(scene)
	scene._talk("W04_trail_fence")
	_dismiss(scene)
	world["trail_symbol_leaf_seen"] = true
	tracker.update()
	check(_step() == "Find a saw", "the mark sends him for a saw (%s)" % _step())
	scene = await _open("W03")
	scene._do_action("trail:saw")
	_dismiss(scene)
	_signs(scene)._tick()
	check(int(save.state.inventory.get("clearing_tool", 0)) == 1 and scene._item_by_id("W03_old_saw").is_empty(), "he takes it, and it lies there no more")
	check(_step() == "Cut through the fallen trunk", "now the trunk (%s)" % _step())
	scene = await _open("W04")
	var near := false
	for item in scene.interactables:
		near = near or (item.get("action", "") == "unlock:woodland_west_open" and item.label == "Cut the trunk")
	check(near, "the trunk offers itself")
	scene._do_action("unlock:woodland_west_open")
	check(scene.scripted, "he sets to work")
	scene._do_action("unlock:woodland_west_open")
	check(not world.get("woodland_west_open", false), "it takes a while")
	await create_timer(0.8).timeout
	var saw: Array = _signs(scene).get_children().filter(func(n): return n is AudioStreamPlayer)
	check(saw.size() == 1 and saw[0].stream.resource_path.ends_with("saw.wav") and saw[0].stream.get_length() > _signs(scene).SAWING, "the saw is heard, once")
	var said := await _play_out(scene)
	check(world.get("woodland_west_open", false) == true and scene.active_blockers.is_empty() and not scene.scripted, "the track is open and he can walk again")
	check(said.contains("little door"), "the drawing tells of the little door")
	world["trail_symbol_lens_seen"] = true
	tracker.update()
	check(_step() == "Open the trail cache", "that is next (%s)" % _step())

	print("The little door")
	scene = await _open("W05")
	var item: Dictionary = scene._item_by_id("W05_trail_cache")
	check(not item.is_empty() and item.label == "Leaves over the roots", "there are leaves to look behind")
	check(_signs(scene).use_cache() == "found" and _signs(scene).hollow_found(), "he pulls them away")
	check(item.label == "Hollow in the roots", "and there it is")
	_dismiss(scene)
	check(_signs(scene).use_cache() == "puzzle", "its lock can be tried")
	scene = await _open("W05")
	check(_signs(scene).hollow_found(), "it stays uncovered")

	print("An older game")
	save.state = load("res://tools/act1_end_save.gd").at_end(save.new_game_state())
	for flag in ["old_saw_found", "woodland_west_open", "trail_hollow_found"]:
		save.state.world_state.erase(flag)
	check(woodland.is_open("woodland_west_open"), "past the trail the track stays open")
	scene = await _open("W05")
	check(_signs(scene).hollow_found() and _signs(scene).use_cache() == "again", "and the empty hollow stays open")

	print("ALL CHECKS PASSED" if failures == 0 else "%d CHECK(S) FAILED" % failures)
	quit(0 if failures == 0 else 1)


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


func _signs(scene):
	for child in scene.get_children():
		if child.has_method("use_cache"):
			return child
	return null


func _dismiss(scene) -> void:
	for i in 40:
		if not scene.scene_dialogue.is_open:
			return
		scene.scene_dialogue.advance()


func _play_out(scene) -> String:
	var said := ""
	var end := Time.get_ticks_msec() + 20000
	while (scene.scripted or scene.scene_dialogue.is_open) and Time.get_ticks_msec() < end:
		await process_frame
		if scene.scene_dialogue.is_open:
			for label in root.find_children("*", "", true, false):
				if (label is Label or label is RichTextLabel) and label.is_visible_in_tree():
					said += " " + label.text
			scene.scene_dialogue.advance()
	return said


func _open(id: String):
	if current_scene != null:
		var old := current_scene
		root.remove_child(old)
		old.free()
	var scene = load("res://scenes/woodland/%s.tscn" % id).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 4:
		await physics_frame
	return scene
