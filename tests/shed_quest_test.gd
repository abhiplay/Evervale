extends SceneTree
## Checks The Forgotten Shed (EV-MQ-003) in the Community Garden: nothing of it is there before EV-MQ-002 is complete, the can goes
## back once (and leaves the inventory), the journal, the photograph and the pressed flower can be looked at in any order, each
## sets its flag and discovers its evidence once, the mission completes once with the reward once, a revisit shows things again
## and duplicates nothing, and the state survives a save and a reload. The evidence checks that need the evidence system
## (SaveSystem.discover_evidence, photo_view_requested) run when it is present and say so when it is not.
## Run: Godot --headless --path . -s res://tests/shed_quest_test.gd

var failures: Array[String] = []
var save
var tracker
var notes: Array[String] = []
var photo_views: Array = []
var item_views: Array = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	var events = root.get_node("/root/HudEvents")
	events.notification_requested.connect(func(text: String): notes.append(text))
	events.item_view_requested.connect(func(id: String): item_views.append(id))
	if events.has_signal("photo_view_requested"):
		events.connect("photo_view_requested", func(id: String): photo_views.append(id))
	var has_evidence: bool = save.has_method("discover_evidence")
	print("evidence system present: %s" % has_evidence)

	print("Before EV-MQ-002 is complete the shed things are not there")
	_state(false)
	var scene = await _open()
	scene._update_nearby()
	check(not scene.shed_things_available(), "the shed things are not available")
	check(not _has_spot(scene), "no workbench spot is offered")
	check(not scene._bench.visible, "and there is no workbench yet")
	scene._look_in_shed("journal")
	await _pump(scene, func(): return false, 5)
	check(not save.state.world_state.get("shed_journal_read", false), "looking does nothing")
	check(tracker.active_mission() != "EV-MQ-003", "EV-MQ-003 is not on")
	_close(scene)

	print("EV-MQ-002 complete: the mission is on and the objective is right")
	_state(true)
	scene = await _open()
	check(tracker.active_mission() == "EV-MQ-003", "EV-MQ-003 follows EV-MQ-002 in the main order")
	check(_step() == "Return the old watering can", "first objective: return the can (%s)" % _step())
	check(str(tracker.current_step().get("destination", "")) == "community_garden", "its destination is the Community Garden")
	check(MapAccessScript().marked_places() == ["greenhouse"], "the map marks the Community Garden")
	scene._update_nearby()
	check(scene.shed_things_available() and _has_spot(scene), "the workbench spots are offered")
	check(_label(scene, "shed") == "Put the watering can back", "the shed prompt offers to put the can back (%s)" % _label(scene, "shed"))
	await physics_frame
	check(scene._bench.visible and not scene._bench_shape.disabled, "the workbench with the three things stands there, and is solid")
	var on_bench := Rect2(scene.BENCH_AT - Vector2(scene.BENCH_WIDE / 2.0, 90), Vector2(scene.BENCH_WIDE, 90))
	var bar = load("res://scripts/ui/interaction_prompt.gd").new()
	root.add_child(bar)
	for spot in scene.SHED_SPOTS:
		check(spot.pos.x > on_bench.position.x and spot.pos.x < on_bench.end.x and spot.pos.y - on_bench.end.y < 70.0, "spot %s is in front of the workbench" % spot.id)
		bar.prompt_text = spot.label
		check(bar._label.get_minimum_size().x + 172.0 <= bar.custom_minimum_size.x, "the bar is long enough for \"%s\"" % spot.label)
		bar.prompt_text = ""
		var blocked := false
		for solid in JSON.parse_string(FileAccess.get_file_as_string("res://data/community_garden_collision.json")).solids:
			var r: Array = solid.rect
			if Rect2(r[0], r[1], r[2], r[3]).grow(18.0).has_point(spot.pos):
				blocked = true
		check(not blocked, "spot %s stands on walkable ground" % spot.id)
	bar.free()

	print("Looking before the can is back works, and does not complete anything")
	scene._look_in_shed("flower")
	await _pump(scene, func(): return not scene._shed_busy)
	var world: Dictionary = save.state.world_state
	check(world.get("shed_flower_seen", false) == true, "the pressed flower sets its flag")
	check(not save.state.completed_missions.has("EV-MQ-003"), "the mission is not complete")
	check(_step() == "Return the old watering can", "the objective is still the can")

	print("The can goes back, once")
	scene._use_shed()
	await _pump(scene, func(): return world.get("shed_can_returned", false) == true and not scene._shed_busy)
	check(world.get("shed_can_returned", false) == true, "shed_can_returned is set")
	check(int(save.state.inventory.get("watering_can", 0)) == 0, "the can left the inventory")
	check(_step() == "Look through the old gardening things", "the objective moves to the gardening things (%s)" % _step())
	scene._use_shed()
	await _pump(scene, func(): return not scene._shed_busy)
	check(int(save.state.inventory.get("watering_can", 0)) == 0, "using the shed again does not return a can again")
	check(int(save.state.inventory.get("seed_packet_old", 0)) == 0, "no reward yet")

	print("The journal and the photograph")
	scene._look_in_shed("journal")
	await _pump(scene, func(): return not scene._shed_busy)
	check(world.get("shed_journal_read", false) == true, "the journal sets its flag")
	check(save.state.collected_clues.has("EV-CL-004"), "EV-CL-004 is in the journal")
	check(item_views == ["journal_hale_pages"], "the journal pages open in the item viewer")
	if has_evidence:
		check(save.evidence_status("EV-CL-004") != "", "the evidence record for EV-CL-004 exists")
	check(not save.state.completed_missions.has("EV-MQ-003"), "still not complete")
	check(_step() == "Look through the old gardening things", "the objective names the photograph now (%s)" % str(tracker.current_step().get("description", "")))
	scene._look_in_shed("photo")
	await _pump(scene, func(): return world.get("recipe_garden_tonic", false) == true and not scene._shed_busy)
	check(world.get("shed_photo_seen", false) == true, "the photograph sets its flag")
	if has_evidence:
		check(save.evidence_status("EV-PH-01") != "", "EV-PH-01 is unlocked")
		check(photo_views == ["EV-PH-01"], "the photo viewer was asked for EV-PH-01 (%s)" % str(photo_views))

	print("Done: one completion, one reward")
	check(save.state.completed_missions.has("EV-MQ-003"), "The Forgotten Shed is complete")
	check(save.state.completed_missions.count("EV-MQ-003") == 1, "it is listed once")
	check(int(save.state.inventory.get("seed_packet_old", 0)) == 1, "the old seed packet is in the inventory once")
	check(world.get("recipe_garden_tonic", false) == true, "the garden recipe flag is set")
	check(tracker.active_mission() != "EV-MQ-003", "The Forgotten Shed is no longer the active mission after it (A Name from the Past follows)")
	check(notes.count("Added to your inventory: Old seed packet") == 1, "one notice for the packet")

	print("Revisit: everything can be looked at again, nothing is duplicated")
	scene._update_nearby()
	check(_has_spot(scene), "the spots are still there")
	for kind in ["journal", "photo", "flower"]:
		scene._look_in_shed(kind)
		await _pump(scene, func(): return not scene._shed_busy)
	scene._use_shed()
	await _pump(scene, func(): return not scene._shed_busy)
	check(int(save.state.inventory.get("seed_packet_old", 0)) == 1, "the packet is still one")
	check(save.state.completed_missions.count("EV-MQ-003") == 1, "the mission is still listed once")
	check(save.state.collected_clues.count("EV-CL-004") == 1, "the clue is still once")
	check(notes.count("Journal: Gardening journal") <= 1, "one journal notice")
	_close(scene)

	print("Reload: the state is kept")
	save.save_game()
	var before: Dictionary = save.state.duplicate(true)
	save.load_game()
	world = save.state.world_state
	check(world.get("shed_can_returned", false) == true and world.get("shed_journal_read", false) == true and world.get("shed_photo_seen", false) == true and world.get("shed_flower_seen", false) == true and world.get("recipe_garden_tonic", false) == true, "all five flags came back")
	check(int(save.state.inventory.get("seed_packet_old", 0)) == 1 and save.state.completed_missions.has("EV-MQ-003"), "the packet and the completion came back")
	scene = await _open()
	scene._update_nearby()
	check(_has_spot(scene), "the spots are there after a reload")
	check(int(save.state.inventory.get("seed_packet_old", 0)) == 1 and save.state.completed_missions.count("EV-MQ-003") == 1, "entering again duplicates nothing")
	_close(scene)
	check(before.completed_missions == save.state.completed_missions, "the save round trip kept the missions")

	print("Order independence: photo, flower, journal, then the can last")
	_state(true)
	scene = await _open()
	world = save.state.world_state
	for kind in ["photo", "flower", "journal"]:
		scene._look_in_shed(kind)
		await _pump(scene, func(): return not scene._shed_busy)
	check(not save.state.completed_missions.has("EV-MQ-003") and int(save.state.inventory.get("seed_packet_old", 0)) == 0, "with the can still to return, nothing is complete or rewarded")
	check(_step() == "Return the old watering can", "the objective is the can")
	scene._use_shed()
	await _pump(scene, func(): return world.get("recipe_garden_tonic", false) == true and not scene._shed_busy)
	check(save.state.completed_missions.has("EV-MQ-003") and int(save.state.inventory.get("seed_packet_old", 0)) == 1, "returning the can last completes it, with one packet")
	_close(scene)

	print("A reward the last visit missed is granted once on entering")
	_state(true)
	for flag in ["shed_can_returned", "shed_journal_read", "shed_photo_seen", "shed_flower_seen"]:
		save.state.world_state[flag] = true
	save.state.inventory.erase("watering_can")
	scene = await _open()
	check(int(save.state.inventory.get("seed_packet_old", 0)) == 1, "the packet was granted")
	_close(scene)
	scene = await _open()
	check(int(save.state.inventory.get("seed_packet_old", 0)) == 1, "and not again")
	_close(scene)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func MapAccessScript():
	return load("res://scripts/map_access.gd")


## A new game, the house settled, M01 to M03 done. With the garden mission done too when `garden_done`, the shed open, the can in hand.
func _state(garden_done: bool) -> void:
	save.state = save.new_game_state()
	var world: Dictionary = save.state.world_state
	world["opening_stage"] = "done"
	world["house_task"] = "done"
	world["talked_to"] = ["coco", "charlie", "henry_collins"]
	world["visited_scenes"] = ["cafe"]
	world["cafe_welcome_done"] = true
	save.state.cutscenes_viewed = ["CS-003"]
	save.state.completed_missions = ["M01", "M02", "M03"]
	world["garden_quest_given"] = true
	world["henry_shed_told"] = true
	world["mud_event_done"] = true
	world["mud_started"] = true
	world["shed_opened"] = true
	save.state.collected_clues = ["EV-CL-001", "EV-CL-002", "EV-CL-003"]
	save.state.inventory["watering_can"] = 1
	if garden_done:
		save.state.completed_missions.append("EV-MQ-002")
		for flag in ["shed_woman_seen", "shed_woman_told", "shed_night_over"]: # the day after (tests/shed_stranger_test.gd plays the evening)
			world[flag] = true
		world["garden_decorated"] = true
	notes.clear()
	photo_views.clear()
	item_views.clear()
	tracker.update()


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


func _has_spot(scene) -> bool:
	for item in scene.interactables:
		if String(item.get("id", "")).begins_with("shed_"):
			return true
	return false


func _label(scene, id: String) -> String:
	for item in scene.interactables:
		if item.id == id:
			return item.label
	return ""


func _open():
	save.state.pending_spawn = "from_map"
	var scene = load("res://scenes/CommunityGarden.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	return scene


## The HUD's item viewer opens for the journal and the photo and waits for the player to close it: close it like the player.
func _close_viewer() -> void:
	for node in root.get_children():
		if "viewer" in node and node.viewer != null and node.viewer.visible:
			node.viewer.close()


func _close(scene) -> void:
	if scene.scene_dialogue.is_open:
		scene.scene_dialogue.advance()
	scene.get_parent().remove_child(scene)
	scene.free()


func _pump(scene, until: Callable, frames: int = 60) -> bool:
	for i in frames:
		_close_viewer()
		if scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		await process_frame
		if until.call():
			return true
	return until.call()
