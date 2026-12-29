extends SceneTree
## The cutting tray in the Community Garden (scripts/memory_tray.gd, EV-MQ-010): only while the mission is on and the list is held, one missing
## plant for each use, by the scene's own E, and together with plants from the woods.
## Run: Godot --headless --path . -s res://tests/memory_tray_test.gd

const BEFORE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009"]
const PLANTS := ["plant_hearthroot", "plant_twinheart", "plant_emberveil", "plant_clearwort", "plant_lanternlily"]
const ORDER := ["clearwort", "twinheart", "hearthroot", "emberveil", "lanternlily"]

var failures: Array[String] = []
var save
var tracker
var P
var Woodland


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _state(completed: Array, items := []) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["creek_bridge_fixed"] = true
	save.state.world_state["shed_opened"] = true
	save.state.world_state["mud_event_done"] = true
	save.state.completed_missions = completed.duplicate()
	for item in items:
		save.state.inventory[item] = 1
	tracker.update()


func _setup(file: String) -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	Woodland = load("res://scripts/woodland.gd")
	save.save_path = "user://%s.json" % file


func _open(path: String, spawn := ""):
	save.state.pending_spawn = spawn
	var scene = load(path).instantiate()
	if "dry_run" in scene:
		scene.dry_run = true
	root.add_child(scene)
	await process_frame
	await physics_frame
	return scene


func _wood(id: String, spawn := ""):
	return await _open("res://scenes/woodland/%s.tscn" % id, spawn)


func _close(scene) -> void:
	scene.queue_free()
	await process_frame


func _node(scene, script := "living_garden"):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/%s.gd" % script:
			return child
	return null


func _item(scene, id: String) -> Dictionary:
	for item in scene.interactables:
		if item.get("id", "") == id:
			return item
	return {}


func _flag(id: String) -> bool:
	return save.state.world_state.get(id, false) == true


func _has(id: String) -> int:
	return int(save.state.inventory.get(id, 0))


func _dismiss(scene) -> void:
	for i in 60:
		if not scene.scene_dialogue.is_open:
			return
		scene.scene_dialogue.advance()


## Stands at a spot and uses what is nearest there, by the scene's own _do_action, as E does. False when that is not `id`.
func _use(scene, id: String, script := "living_garden") -> bool:
	_node(scene, script)._tick()
	scene.player.position = _item(scene, id).get("pos", Vector2.ZERO)
	scene._update_nearby()
	var at: bool = scene.nearby.get("id", "") == id
	if at:
		scene._do_action(scene.nearby.action)
	return at


func _done() -> void:
	save.state = save.new_game_state()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


const GARDEN := "res://scenes/CommunityGarden.tscn"


func _press_e(scene) -> void:
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	scene._unhandled_input(press)


func _initialize() -> void:
	await _setup("memory_tray_test")

	print("When it is there")
	_state(BEFORE.slice(0, 10), ["specimen_list"])
	var garden = await _open(GARDEN)
	check(_node(garden, "memory_tray") != null and _item(garden, "cutting_tray").is_empty(), "no tray before the mission")
	check(_node(garden, "memory_tray").act("tray:cutting") == "nothing" and PLANTS.all(func(p): return _has(p) == 0), "and it gives nothing")
	await _close(garden)
	_state(BEFORE)
	garden = await _open(GARDEN)
	check(_item(garden, "cutting_tray").is_empty() and _node(garden, "memory_tray").act("tray:cutting") == "nothing", "no tray without Arthur's list")
	await _close(garden)

	print("One after another")
	_state(BEFORE, ["specimen_list"])
	garden = await _open(GARDEN)
	var tray := _item(garden, "cutting_tray")
	check(not tray.is_empty() and garden.click_walker.go_to(tray.pos), "the tray is there and can be walked to")
	for i in 1500:
		garden._physics_process(1.0 / 60.0)
		if not garden.click_walker.is_walking():
			break
	garden._update_nearby()
	check(garden.nearby.get("id", "") == "cutting_tray", "he arrives at the tray")
	check(garden.click_target(load("res://scripts/memory_tray.gd").ART).pos == tray.pos, "a click on it walks to it")
	for i in 5:
		check(garden.nearby.get("id", "") == "cutting_tray", "E is the tray's")
		_press_e(garden)
		check(PLANTS.map(_has) == PLANTS.map(func(p): return 1 if PLANTS.find(p) <= i else 0), "%d of 5: %s" % [i + 1, PLANTS[i]])
		check(garden.scene_dialogue.is_open, "Amelia says so")
		_dismiss(garden)
		await process_frame
		garden._update_nearby()
	check(_flag("memory_plants_done") and str(tracker.current_step().get("title", "")) == "Arrange the herbarium", "five plants, and the herbarium is next")
	check(_item(garden, "cutting_tray").is_empty(), "the tray is no longer needed")
	await _close(garden)

	print("Both ways together")
	_state(BEFORE, ["specimen_list"])
	var w14 = await _wood("W14")
	check(_use(w14, "W14_hearthroot"), "one from the woods")
	_dismiss(w14)
	await _close(w14)
	garden = await _open(GARDEN)
	check(_use(garden, "cutting_tray", "memory_tray") and _has("plant_twinheart") == 1 and _has("plant_hearthroot") == 1, "the tray gives one that is missing")
	_dismiss(garden)
	await _close(garden)
	var w09 = await _wood("W09")
	check(_item(w09, "W09_twinheart").is_empty(), "and that one is not in the woods any more")
	await _close(w09)
	for id in ["W18_clearwort", "W15_lanternlily"]:
		var scene = await _wood(id.left(3))
		check(_use(scene, id), "%s from the woods" % id)
		_dismiss(scene)
		await _close(scene)
	check(not _flag("memory_plants_done"), "four so far")
	garden = await _open(GARDEN)
	check(_use(garden, "cutting_tray", "memory_tray") and _flag("memory_plants_done") and PLANTS.all(func(p): return _has(p) == 1), "the tray gives the fifth, one of each")
	_dismiss(garden)
	await _close(garden)
	_done()
