extends SceneTree
## Plays A Garden of Our Own (EV-MQ-002) and then The Forgotten Shed (EV-MQ-003) in order, across the real scenes, on one save,
## from a settled house: plot, sleep, Henry, flowers, the shed and the mud event, decorating, and then back at the Community
## Garden the can, the journal, the photograph and the pressed flower. Each step checks the objective and the map marker; at the
## end the mission, the reward and the evidence. Run: Godot --headless --path . -s res://tests/shed_quest_flow_test.gd

var failures: Array[String] = []
var save
var tracker
var notes: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	root.get_node("/root/HudEvents").notification_requested.connect(func(text: String): notes.append(text))
	var objectives: Array[String] = []
	root.get_node("/root/HudEvents").objective_changed.connect(func(title: String, _d: String, _c: bool): objectives.append(title))

	print("The start: the house is settled and M01 to M03 are done")
	_settled()
	var world: Dictionary = save.state.world_state
	check(tracker.active_mission() == "EV-MQ-002" and _step() == "Water the garden plot", "A Garden of Our Own is on (%s)" % _step())

	print("Water the plot, sleep, Henry")
	save.state.pending_spawn = "from_map"
	var home = await _open("res://scenes/ExteriorHome.tscn")
	_child(home, "garden_quest.gd").interact_plot()
	await _pump(home, func(): return world.get("garden_plot_watered", false) == true and not home.scene_dialogue.is_open)
	_close(home)
	var room = await _open("res://scenes/BedroomUpstairs.tscn")
	room.sleep()
	await _pump(room, func(): return world.get("garden_quest_given", false) == true and not room.scripted, 1500)
	check(world.get("garden_quest_given", false) == true, "Amelia has asked for the wildflowers and the can")
	_close(room)
	var town = await _open("res://scenes/TownSquare.tscn")
	var henry: Dictionary = {}
	for item in town.interactables:
		if item.get("flag", "") == "henry_shed_told":
			henry = item
	town.player.position = henry.pos + Vector2(0, 30)
	town._update_nearby()
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	town._unhandled_input(press)
	await _pump(town, func(): return world.get("henry_shed_told", false) == true and not town.scene_dialogue.is_open)
	check(world.get("henry_shed_told", false) == true, "Henry has told Oliver about the shed")
	_close(town)

	print("Three wildflowers, the shed and the mud event")
	var forest = await _open("res://scenes/Forest.tscn")
	var flowers = _child(forest, "forest_flowers.gd")
	for patch in flowers.PATCHES:
		flowers.pick(patch.id)
	check(world.get("garden_flowers_done", false) == true, "the flowers are picked")
	_close(forest)
	save.state.pending_spawn = "from_map"
	var wood = await _open("res://scenes/CommunityGarden.tscn")
	var mud = _child(wood, "mud_event.gd")
	wood.player.position = mud.ZONE.get_center()
	mud._physics_process(0.0)
	await _pump(wood, func(): return not wood.scene_dialogue.is_open, 20)
	for thing in mud.THINGS:
		mud.inspect(thing.id)
		await _pump(wood, func(): return not wood.scene_dialogue.is_open, 20)
	wood._use_shed()
	await _pump(wood, func(): return int(save.state.inventory.get("watering_can", 0)) == 1 and not wood.scene_dialogue.is_open, 40)
	check(int(save.state.inventory.get("watering_can", 0)) == 1, "Oliver has the can")
	wood._update_nearby()
	check(not wood.shed_things_available(), "the shed things wait: EV-MQ-002 is not finished")
	check(tracker.active_mission() == "EV-MQ-002" and _step() == "Decorate the garden with Amelia", "the objective is to decorate (%s)" % _step())
	wood._look_in_shed("journal")
	await _pump(wood, func(): return false, 5)
	check(not world.get("shed_journal_read", false), "the journal cannot be read yet")
	_close(wood)

	print("Decorate with Amelia: EV-MQ-002 ends and EV-MQ-003 starts")
	save.state.pending_spawn = "from_map"
	home = await _open("res://scenes/ExteriorHome.tscn")
	var garden = _child(home, "garden_quest.gd")
	garden.notice_gap = 0.05
	for socket in garden.SOCKETS:
		garden.interact_socket(socket.id)
		await _pump(home, func(): return world.get("garden_sockets", []).has(socket.id) and not home.scene_dialogue.is_open, 80)
	await _pump(home, func(): return save.state.completed_missions.has("EV-MQ-002"), 80)
	check(save.state.completed_missions.has("EV-MQ-002"), "A Garden of Our Own is complete")
	check(tracker.active_mission() == "EV-MQ-003", "The Forgotten Shed is now the main mission")
	check(_step() == "Return the old watering can", "the objective is to return the can (%s)" % _step())
	check(objectives.has("Return the old watering can"), "the HUD was told the new objective")
	check(int(save.state.inventory.get("watering_can", 0)) == 1, "the can is still in hand")
	_close(home)

	print("The map marks the Community Garden")
	var map = await _open("res://scenes/WorldMap.tscn")
	check(map.marked == ["greenhouse"], "the Community Garden carries the marker (%s)" % str(map.marked))
	_close(map)

	print("Back at the shed")
	save.state.pending_spawn = "from_map"
	wood = await _open("res://scenes/CommunityGarden.tscn")
	wood._update_nearby()
	check(wood.shed_things_available(), "the shed things are there")
	var stranger = wood.get_node("ShedStranger")
	check(stranger.woman != null, "and somebody in a hood stands over them")
	await _pump(wood, func(): return world.get("shed_woman_seen", false) == true and not stranger._busy, 4000)
	check(world.get("shed_woman_seen", false) == true and stranger.woman == null, "she sees Oliver and runs")
	wood.player.position = wood.SHED_USE
	wood._update_nearby()
	check(wood.nearby.get("id", "") == "shed" and wood.nearby.label == "Put the watering can back", "at the shed the prompt is to put the can back (%s)" % str(wood.nearby.get("label", "")))
	wood._use_shed()
	await _pump(wood, func(): return world.get("shed_can_returned", false) == true and not wood._shed_busy)
	check(int(save.state.inventory.get("watering_can", 0)) == 0, "the can left the inventory")
	check(_step() == "Tell Amelia what you saw", "the objective is to tell Amelia (%s)" % _step())
	_close(wood)

	print("The evening, and the morning after")
	home = await _open("res://scenes/HomeFloor1.tscn")
	home.get_node("ShedStranger").tell()
	await _pump(home, func(): return world.get("shed_woman_told", false) == true and not home.scripted, 900)
	check(_step() == "Get some sleep", "Amelia knows, and it is time for bed (%s)" % _step())
	_close(home)
	room = await _open("res://scenes/BedroomUpstairs.tscn")
	room.sleep()
	await _pump(room, func(): return world.get("shed_night_over", false) == true and not room.scripted, 1500)
	_close(room)
	save.state.pending_spawn = "from_map"
	wood = await _open("res://scenes/CommunityGarden.tscn")
	check(_step() == "Look through the old gardening things", "the objective is the gardening things (%s)" % _step())
	for spot in wood.SHED_SPOTS:
		wood.player.position = spot.pos
		wood._update_nearby()
		check(wood.nearby.get("id", "") == spot.id, "standing at %s offers %s (%s)" % [spot.id, spot.label, str(wood.nearby.get("id", ""))])
		wood._do_action(wood.nearby.action)
		await _pump(wood, func(): return world.get(spot.flag, false) == true and not wood._shed_busy)
	await _pump(wood, func(): return save.state.completed_missions.has("EV-MQ-003"), 20)
	check(save.state.completed_missions.has("EV-MQ-003"), "The Forgotten Shed is complete")
	check(JSON.stringify(wood.SHED_DONE_TALK).contains("Elder Ashby") and _step() == "Ask the elder about the Hales", "the last words in the shed and the next objective send him to the elder (%s)" % _step())
	check(save.state.collected_clues.has("EV-CL-004"), "EV-CL-004 is in the journal")
	check(save.evidence_status("EV-PH-01") != "", "EV-PH-01 is unlocked")
	check(int(save.state.inventory.get("seed_packet_old", 0)) == 1 and world.get("recipe_garden_tonic", false) == true, "the seed packet and the recipe came once")
	check(tracker.active_mission() != "EV-MQ-003", "The Forgotten Shed is no longer the active mission after it (A Name from the Past follows)")
	_close(wood)

	print("It all stays done")
	wood = await _open("res://scenes/CommunityGarden.tscn")
	wood._update_nearby()
	wood._look_in_shed("photo")
	await _pump(wood, func(): return not wood._shed_busy)
	check(int(save.state.inventory.get("seed_packet_old", 0)) == 1 and save.state.completed_missions.count("EV-MQ-003") == 1, "a revisit duplicates nothing")
	_close(wood)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _settled() -> void:
	save.state = save.new_game_state()
	var world: Dictionary = save.state.world_state
	world["opening_stage"] = "done"
	world["house_task"] = "done"
	world["talked_to"] = ["coco", "charlie", "henry_collins"]
	world["visited_scenes"] = ["cafe"]
	world["cafe_welcome_done"] = true
	world["boxes_moved"] = true
	world["first_night_done"] = true
	world["garden_asked"] = true
	save.state.cutscenes_viewed = ["CS-003"]
	tracker.update()


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


func _open(path: String):
	var scene = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame
	return scene


func _close(scene) -> void:
	if is_instance_valid(scene):
		if "scene_dialogue" in scene and scene.scene_dialogue != null and scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		scene.get_parent().remove_child(scene)
		scene.free()
	current_scene = null


func _child(scene, file: String):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/" + file:
			return child
	return null


## The HUD's item viewer opens for the journal and the photo and waits for the player to close it: close it like the player.
func _close_viewer() -> void:
	for node in root.get_children():
		if "viewer" in node and node.viewer != null and node.viewer.visible:
			node.viewer.close()


func _pump(scene, until: Callable, frames: int = 60) -> bool:
	for i in frames:
		_close_viewer()
		if "scene_dialogue" in scene and scene.scene_dialogue != null and scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		await process_frame
		if until.call():
			return true
	return until.call()
