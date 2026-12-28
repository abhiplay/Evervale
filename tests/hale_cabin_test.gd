extends SceneTree
## The cabin door in W06 (scripts/hale_cabin.gd, EV-MQ-006): locked before the mission even with the key, unlocked once by the
## key while the mission is on, then the way into the cabin; the action survives the scene's own refresh, no exit was added, and
## a reload keeps it. Run: Godot --headless --path . -s res://tests/hale_cabin_test.gd

const BEFORE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004"]

var failures: Array[String] = []
var save
var tracker


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _state(completed: Array, key: bool) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.completed_missions = completed.duplicate()
	if key:
		save.state.inventory["trail_cache_key"] = 1
	tracker.update()


func _open(spawn := "from_W05"):
	save.state.pending_spawn = spawn
	var scene = load("res://scenes/woodland/W06.tscn").instantiate()
	scene.dry_run = true
	root.add_child(scene)
	await process_frame
	await physics_frame
	return scene


func _close(scene) -> void:
	scene.queue_free()
	await process_frame


func _use(scene) -> void:
	scene._do_action(scene._item_by_id("W06_door").action)


func _dismiss(scene) -> void:
	while scene.scene_dialogue.is_open:
		scene.scene_dialogue.advance()


func _node(scene):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/hale_cabin.gd":
			return child
	return null


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")

	print("Before The Cabin on the Map")
	_state(BEFORE, true)
	var w = await _open()
	check(_node(w) != null, "W06 has the cabin node")
	check(w._item_by_id("W06_door").label == "Cabin door", "the door says Cabin door")
	_use(w)
	check(w.scene_dialogue.is_open and w.last_go_to.is_empty(), "with the key but before the mission the door only speaks")
	check(not save.state.world_state.get("cabin_door_opened", false), "and stays locked")
	check(save.state.world_state.get("woodland_W06_door_seen", false) == true, "the look keeps its own seen flag")
	_dismiss(w)
	await _close(w)

	print("The mission is on, without the key")
	_state(BEFORE + ["EV-MQ-005"], false)
	check(tracker.active_mission() == "EV-MQ-006", "The Cabin on the Map is on")
	w = await _open()
	_use(w)
	check(not save.state.world_state.get("cabin_door_opened", false) and w.last_go_to.is_empty(), "no key, no way in")
	_dismiss(w)
	await _close(w)

	print("With the key")
	_state(BEFORE + ["EV-MQ-005"], true)
	w = await _open()
	check(w._item_by_id("W06_door").label == "Try the key", "the door offers the key")
	_use(w)
	check(save.state.world_state.get("cabin_door_opened", false) == true, "the key opens the door")
	check(w.scene_dialogue.is_open and w.last_go_to.is_empty(), "the line plays first")
	check(int(save.state.inventory.trail_cache_key) == 1, "the key is kept")
	check(tracker.current_step().title == "Go inside", "the objective is to go inside")
	_dismiss(w)
	w.refresh_routes()
	_node(w)._tick()
	var door: Dictionary = w._item_by_id("W06_door")
	check(door.action == "cabin:door" and door.label == "Go inside", "the door keeps its action after the scene refreshes")
	_use(w)
	check(w.last_go_to == {"scene": "res://scenes/HaleCabinInterior.tscn", "spawn": "from_W06"}, "using it goes in (%s)" % w.last_go_to)
	check(ResourceLoader.exists(w.last_go_to.scene), "that scene exists")
	await _close(w)

	print("Reload")
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()
	w = await _open("from_cabin")
	check(w.player.position == Vector2(715, 675) and w.is_walkable(w.player.position), "coming out he stands on the path before the door")
	check(w._item_by_id("W06_door").label == "Go inside", "the door is still open")
	check(w.player.position.distance_to(w._item_by_id("W06_door").pos) < w.INTERACT_RADIUS, "and within reach")
	check(w.EXITS.size() == 2, "W06 has no exit beyond its two trails")
	await _close(w)

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
