extends SceneTree
## Checks Amelia beside Oliver (scripts/amelia_companion.gd): she is there in every scene where the story has them together and nowhere
## else; she follows him, never blocks him and steps to his side when he stops; she is there whenever she speaks; and there are never two of her.
## Run: Godot --headless --path . -s res://tests/amelia_companion_test.gd

const EARLY := ["M01", "M02", "M03"]
const SHED := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004"]
const ALL := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010", "EV-MQ-011"]
## Scene, spawn, completed missions, settled in at home, whether she is there.
const PLACES := [
	["HomeFloor1", "from_bedroom", EARLY, true, false], ["HomeFloor1", "from_bedroom", EARLY, false, false], ["BedroomUpstairs", "from_home", EARLY, true, false],
	["ExteriorHome", "from_home", SHED, true, false], ["woodland/W01", "from_village", SHED, true, true], ["woodland/W09", "", SHED, true, true],
	["HaleCabinInterior", "", SHED, true, true], ["Forest", "from_map", SHED, true, true], ["Forest", "from_map", EARLY, true, false],
	["CommunityGarden", "", EARLY, true, false], ["TownSquare", "from_map", EARLY, true, false], ["Beach", "from_map", EARLY, true, false], ["Farm", "from_map", EARLY, true, false],
	["Cafe", "from_town", EARLY, true, false], ["woodland/W01", "from_village", EARLY, true, false], ["woodland/W01", "from_village", ALL, true, false],
]

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _open(place: String, spawn: String, done: Array, settled: bool) -> Node:
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done", "our_new_home_done": settled, "garden_asked": true}, true)
	save.state.completed_missions = done.duplicate()
	save.state.collected_clues = ["EV-CL-001", "EV-CL-002", "EV-CL-003"] if done.has("EV-MQ-004") else []
	save.state.cutscenes_viewed = ["CS-001", "CS-002", "CS-003"]
	save.state.pending_spawn = spawn
	var scene: Node = load("res://scenes/%s.tscn" % place).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 4:
		await physics_frame
	return scene


func _close(scene: Node) -> void:
	root.remove_child(scene)
	scene.free()
	current_scene = null


func _visible_amelias(scene: Node) -> int:
	return scene.find_children("*", "CharacterSprite", true, false).filter(func(s): return s != scene.sprite and s.animations_path == PlayerCharacter.COMPANION_ANIMATIONS and s.is_visible_in_tree()).size()


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://test_amelia_companion.json"
	print("Where she is")
	for row in PLACES:
		var scene = await _open(row[0], row[1], row[2], row[3])
		var found := _visible_amelias(scene)
		check(found == (1 if row[4] else 0), "%s%s: %s" % [row[0], "" if row[3] else " before they have settled in", "with him" if row[4] else "he is alone"])
		if row[4]:
			var her: Node2D = scene.get_node("AmeliaCompanion").figure
			check(scene._inside(her.position) if scene.has_method("_inside") else Rect2(Vector2.ZERO, scene.IMAGE_SIZE).has_point(her.position), "in the picture")
			check(her.find_children("*", "CollisionShape2D", true, false).is_empty(), "and in nobody's way")
		_close(scene)

	print("Walking")
	var home = await _open("ExteriorHome", "from_home", EARLY, true)
	home.set_physics_process(false)
	var node = home.get_node("AmeliaCompanion")
	node._spoke = true # she has come to him
	for i in 20:
		await physics_frame
	var start: Vector2 = home.player.position
	var farthest := 0.0
	var on_ground := true
	for i in 90:
		home.move_player(Vector2(0, 1), 1.0 / 60.0)
		await physics_frame
		farthest = maxf(farthest, node.figure.position.distance_to(home.player.position))
		on_ground = on_ground and home.click_walker.fits(node.figure.position)
	check(home.player.position.y - start.y > 60.0, "he walks (%d)" % (home.player.position.y - start.y))
	check(farthest < node._lag * 1.6, "she keeps up with him (%d of %d)" % [farthest, node._lag])
	check(on_ground, "on ground he can stand on")
	for i in 130:
		await physics_frame
	check(absf(node.figure.position.x - home.player.position.x) > node._lag * 0.7 and absf(node.figure.position.y - home.player.position.y) < 3.0, "when he stops she steps to his side")
	home.player.position = start
	await physics_frame
	await physics_frame
	check(node.figure.position.distance_to(start) <= node._lag * 1.1, "when he is put somewhere else she is beside him again")
	_close(home)

	print("Speaking")
	var town = await _open("TownSquare", "from_map", EARLY, true)
	check(_visible_amelias(town) == 0, "he is alone in town")
	town.scene_dialogue.say("Evelyn", [{"text": "Hello.", "emotion": "smile"}])
	for i in 3:
		await physics_frame
	check(_visible_amelias(town) == 0, "and stays so while somebody else speaks")
	town.scene_dialogue._skip_talk()
	for i in 3:
		await physics_frame
	town.scene_dialogue.say("Amelia", [{"text": "Here I am.", "emotion": "smile"}])
	for i in 3:
		await physics_frame
	check(_visible_amelias(town) == 1, "she is there as soon as she speaks")
	town.scene_dialogue._skip_talk()
	for i in 20:
		await physics_frame
	check(_visible_amelias(town) == 1, "and stays when the words are over")
	_close(town)

	print("Never two")
	var house = await _open("ExteriorHome", "from_home", EARLY, true)
	house.get_node("AmeliaCompanion")._spoke = true
	var walker := SceneWalkers.walker(house, PlayerCharacter.COMPANION_ANIMATIONS, 1.0)
	walker.position = house.player.position + Vector2(50, 0)
	house.add_figure(walker)
	for i in 20:
		await physics_frame
	check(_visible_amelias(house) == 1 and not house.get_node("AmeliaCompanion").figure.visible, "a set scene's own Amelia takes her place")
	var left: Vector2 = walker.position
	walker.free()
	for i in 14:
		await physics_frame
	check(_visible_amelias(house) == 1 and house.get_node("AmeliaCompanion").figure.position.distance_to(left) < 25.0, "and she goes on from where that scene left her")
	_close(house)
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
