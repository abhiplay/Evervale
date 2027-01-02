extends SceneTree
## Plays the whole of A Garden of Our Own (EV-MQ-002) and Something in the Mud (EV-EVT-010) in order, across the real scenes,
## on one save: water the plot, sleep, Henry's tip, the three flowers, the shed and the mud event, then the decorating and
## the finale. Each step checks that the objective moves on to the next. The parts have their own tests; this one proves they
## fit together. Run: Godot --headless --path . -s res://tests/garden_quest_flow_test.gd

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

	print("Sleeping too early does not stall the quest")
	_settled()
	var early_room = await _open("res://scenes/BedroomUpstairs.tscn")
	early_room.sleep()
	await _pump(early_room, func(): return int(save.state.day) == 2 and not early_room.scripted, 1500)
	check(int(save.state.day) == 2 and not save.state.world_state.get("garden_quest_given", false), "a night slept before the plot is watered passes without the request")
	_close(early_room)
	var early_home = await _open("res://scenes/ExteriorHome.tscn")
	_child(early_home, "garden_quest.gd").interact_plot()
	await _pump(early_home, func(): return save.state.world_state.get("garden_plot_watered", false) == true and not early_home.scene_dialogue.is_open)
	check(_step() == "Get some rest", "with the plot watered, the objective still says to rest (not Henry, who is not in the square yet): %s" % _step())
	_close(early_home)
	early_room = await _open("res://scenes/BedroomUpstairs.tscn")
	early_room.sleep()
	await _pump(early_room, func(): return save.state.world_state.get("garden_quest_given", false) == true and not early_room.scripted, 1500)
	check(save.state.world_state.get("garden_quest_given", false) == true and _step() == "Ask around in town", "the next night Amelia makes the request and the objective moves on (%s)" % _step())
	_close(early_room)
	print("The start: the house is settled and M01 to M03 are done")
	_settled()
	var world: Dictionary = save.state.world_state
	check(save.state.completed_missions == ["M01", "M02", "M03"], "the first three missions are complete")
	check(tracker.active_mission() == "EV-MQ-002" and _step() == "Water the garden plot", "A Garden of Our Own is on, starting with the plot (%s)" % _step())

	print("Water the plot")
	save.state.pending_spawn = "from_map"
	var home = await _open("res://scenes/ExteriorHome.tscn")
	var garden = _child(home, "garden_quest.gd")
	check(garden != null, "the cottage garden has its quest node")
	garden.interact_plot()
	await _pump(home, func(): return world.get("garden_plot_watered", false) == true and not home.scene_dialogue.is_open)
	check(world.get("garden_plot_watered", false) == true, "watering the plot sets garden_plot_watered")
	check(_step() == "Get some rest", "the objective is now to rest (%s)" % _step())
	_close(home)

	print("Sleep: the first night save, and Amelia's request")
	var room = await _open("res://scenes/BedroomUpstairs.tscn")
	room.sleep()
	await _pump(room, func(): return world.get("garden_quest_given", false) == true and not room.scripted, 1500)
	check(int(save.state.day) == 2, "the day is 2")
	check(world.get("garden_quest_given", false) == true, "Amelia has asked for the wildflowers and the watering can")
	check(_step() == "Ask around in town", "the objective is now Henry (%s)" % _step())
	_close(room)

	print("Henry's tip")
	var town = await _open("res://scenes/TownSquare.tscn")
	var henry: Dictionary = {}
	for item in town.interactables:
		if item.get("flag", "") == "henry_shed_told":
			henry = item
	check(not henry.is_empty(), "Henry has the quest conversation in the square")
	town.player.position = henry.pos + Vector2(0, 30)
	town._update_nearby()
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	town._unhandled_input(press)
	await _pump(town, func(): return world.get("henry_shed_told", false) == true and not town.scene_dialogue.is_open)
	check(world.get("henry_shed_told", false) == true, "talking to Henry sets henry_shed_told")
	await _pump(town, func(): return notes.has("Map pin added: Community Garden"), 30)
	check(notes.has("Map pin added: Community Garden"), "and the map pin notice shows once he has finished")
	check(_step() == "Gather wildflowers", "the objective is now the flowers (%s)" % _step())
	_close(town)

	print("The map shows where the garden is")
	var map = await _open("res://scenes/WorldMap.tscn")
	check(map.marked == ["forest", "greenhouse"], "the map marks the Forest and the Community Garden once Henry has told them (%s)" % str(map.marked))
	_close(map)

	print("Three wildflowers in the Forest")
	var forest = await _open("res://scenes/Forest.tscn")
	var flowers = _child(forest, "forest_flowers.gd")
	check(flowers != null and flowers.active(), "the patches are there")
	for patch in flowers.PATCHES:
		flowers.pick(patch.id)
	check(world.get("garden_flowers_done", false) == true, "picking all three sets garden_flowers_done")
	check(int(save.state.inventory.get("wildflower_bluebell", 0)) == 1 and int(save.state.inventory.get("wildflower_daisy", 0)) == 1 and int(save.state.inventory.get("wildflower_lavender", 0)) == 1, "one of each is in the inventory")
	check(_step() == "Fetch the old watering can", "the objective is now the can (%s)" % _step())
	_close(forest)

	print("The map marks the Community Garden")
	map = await _open("res://scenes/WorldMap.tscn")
	check(map.marked == ["greenhouse"], "the Community Garden carries the marker (%s)" % str(map.marked))
	var place: Dictionary = map.zone_by_id("greenhouse")
	check(place.scene == "res://scenes/CommunityGarden.tscn" and map.enter_place(place) == "went", "its gate leads to the Community Garden scene")
	_close(map)

	print("The Community Garden: the mud event and the shed")
	save.state.pending_spawn = "from_map"
	var wood = await _open("res://scenes/CommunityGarden.tscn")
	var mud = _child(wood, "mud_event.gd")
	check(mud != null and mud.eligible(), "the mud event is waiting")
	wood.player.position = mud.ZONE.get_center()
	mud._physics_process(0.0)
	await _pump(wood, func(): return not wood.scene_dialogue.is_open, 20)
	for thing in mud.THINGS:
		mud.inspect(thing.id)
		await _pump(wood, func(): return not wood.scene_dialogue.is_open, 20)
	check(save.state.collected_clues.has("EV-CL-001") and save.state.collected_clues.has("EV-CL-002") and save.state.collected_clues.has("EV-CL-003"), "the three clue cards are in the journal")
	check(world.get("mud_event_done", false) == true, "the event is done")
	check(not world.get("mud_scent_seen", false), "the optional scent was never needed: the event finished without it")
	check(mud.SCENT.line.contains("crushed flowers") and mud.THINGS[0].line.contains("Human-sized") and mud.THINGS[1].line.contains("stitched, repeating trim") and mud.THINGS[2].line.contains("repeat along a route"), "the canon clue lines are in place")
	wood._use_shed()
	await _pump(wood, func(): return int(save.state.inventory.get("watering_can", 0)) == 1 and not wood.scene_dialogue.is_open, 40)
	check(int(save.state.inventory.get("watering_can", 0)) == 1, "the shed gives the watering can")
	check(_step() == "Decorate the garden with Amelia", "the objective is now to decorate (%s)" % _step())
	_close(wood)

	print("Decorate with Amelia, and the finale")
	save.state.pending_spawn = "from_map"
	home = await _open("res://scenes/ExteriorHome.tscn")
	garden = _child(home, "garden_quest.gd")
	garden.notice_gap = 0.05  # the two finale notices are normally 2.6 s apart
	for socket in garden.SOCKETS:
		garden.interact_socket(socket.id)
		await _pump(home, func(): return world.get("garden_sockets", []).has(socket.id) and not home.scene_dialogue.is_open, 80)
	await _pump(home, func(): return world.get("garden_decorated", false) == true and not home.scene_dialogue.is_open, 80)
	await _pump(home, func(): return save.state.completed_missions.has("EV-MQ-002"), 60)
	check(world.get("garden_sockets", []).size() == 3, "all three places are planted")
	check(world.get("garden_decorated", false) == true, "the garden is decorated")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == 15, "Amelia's affinity is +15")
	check(save.state.discovered_locations.has("greenhouse"), "the Community Garden is discovered")
	check(world.get("evt010_ready", false) == true, "EV-EVT-010 is marked eligible")
	check(save.state.completed_missions.has("EV-MQ-002"), "A Garden of Our Own is complete")
	check(tracker.active_mission() != "EV-MQ-002", "A Garden of Our Own is no longer the active mission")
	check(int(save.state.inventory.get("wildflower_bluebell", 0)) == 0 and int(save.state.inventory.get("watering_can", 0)) == 1, "the flowers were used and the can is kept")
	_close(home)

	print("It all stays done")
	home = await _open("res://scenes/ExteriorHome.tscn")
	await _pump(home, func(): return false, 6)
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == 15, "re-entering the garden does not add the affinity again")
	check(world.get("garden_sockets", []).size() == 3, "the planted places are kept")
	_close(home)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## A new game with the house settled and the first three missions done.
func _settled() -> void:
	save.state = save.new_game_state()
	var world: Dictionary = save.state.world_state
	world["opening_stage"] = "done"
	world["house_task"] = "done"
	world["talked_to"] = ["coco", "charlie", "henry_collins"]
	world["visited_scenes"] = ["cafe"]
	world["cafe_welcome_done"] = true
	world["boxes_moved"] = true
	world["garden_asked"] = true
	world["first_night_done"] = true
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


## Closes any open line and lets frames pass until the condition holds (or the frames run out).
func _pump(scene, until: Callable, frames: int = 60) -> bool:
	for i in frames:
		if "scene_dialogue" in scene and scene.scene_dialogue != null and scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		await process_frame
		if until.call():
			return true
	return until.call()
