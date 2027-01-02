extends SceneTree
## Plays The Living Garden (EV-MQ-010) on foot, from the end of Across the River, over the real Woodland scenes: click-to-walk along every trail,
## out by the real exits, with a save and a load between scenes. The great tree is reached by the hidden trail, without the machete.
## Run: Godot --headless --path . -s res://tests/garden_flow_test.gd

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


const KEPT_BACK := "(?i)\\b(mara|witch\\w*|unremembered|hollow)\\b|arthur.s daughter"

var scene
var said: Array[String] = []


## One click, and time passes until he stops, leaves, or somebody speaks.
func _walk(target: Vector2) -> void:
	scene.click_walker.go_to(target)
	for i in 2400:
		scene._physics_process(1.0 / 60.0)
		if scene.transitioning or scene.scene_dialogue.is_open or not scene.click_walker.is_walking():
			return


func _go(to: String) -> void:
	for exit in scene.EXITS:
		if exit.to == to:
			_walk(exit.rect.get_center())
	var left: bool = scene.last_go_to.get("scene", "") == "res://scenes/woodland/%s.tscn" % to
	check(left, "walked from %s to %s" % [scene.woodland_id, to])
	if not left:
		return
	var next: Dictionary = scene.last_go_to
	await _close(scene)
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()
	scene = await _open(next.scene, next.spawn)


func _pick(id: String) -> void:
	_walk(_item(scene, id).get("pos", Vector2.ZERO))
	scene._update_nearby()
	check(scene.nearby.get("id", "") == id, "walked to %s" % id)
	scene._do_action(scene.nearby.get("action", ""))
	for i in 60:
		if not scene.scene_dialogue.is_open:
			break
		said.append(scene.scene_dialogue._text_label.text)
		scene.scene_dialogue.advance()
	await process_frame


func _count() -> String:
	return tracker._fill("{plants_found}")


func _initialize() -> void:
	await _setup("garden_flow_test")
	_state(BEFORE, ["specimen_list"])
	scene = await _wood("W12", "from_W13")
	check(tracker.active_mission() == "EV-MQ-010" and int(save.state.current_chapter) == 5, "the mission is on, in chapter 5")
	await _go("W08")
	await _go("W09")
	await _pick("W09_twinheart")
	await _go("W08")
	await _go("W12")
	await _go("W15")
	await _pick("W15_lanternlily")
	await _go("W14")
	await _pick("W14_hearthroot")
	check(_count() == "3", "three plants")
	await _go("W15")
	await _go("W16")
	await _go("W18")
	await _pick("W18_clearwort")
	await _go("W19")
	await _pick("W19_herbarium")
	check(not P.solved("EV-PZ-005") and not root.get_node("/root/Hud").puzzle_screen.visible, "four plants do not open the stand")
	await _go("W17")
	check(_has("machete") == 0, "he has no machete")
	await _pick("W17_emberveil")
	check(_count() == "5" and _flag("memory_plants_done"), "all five plants")
	await _go("W19")
	await _pick("W19_herbarium")
	var screen = root.get_node("/root/Hud").puzzle_screen
	check(screen.visible and screen.puzzle_id == "EV-PZ-005", "the stand opens the puzzle")
	for id in ORDER:
		screen._choose(id)
	screen._on_try()
	check(P.solved("EV-PZ-005") and not screen.visible, "pressed in the order they bloom")
	_node(scene)._tick()
	await process_frame
	await _pick("W19_recess")
	check(str(tracker.current_step().get("title", "")) == "Take the letter to the professor" and save.state.completed_missions == BEFORE, "the letter goes to the professor")
	save.state.world_state["silas_confessed"] = true # the talk at the College: tests/silas_test.gd
	tracker.update()
	check(save.state.completed_missions == BEFORE + ["EV-MQ-010"], "EV-MQ-010 is complete")
	check(tracker.active_mission() == "EV-MQ-011" and int(save.state.current_chapter) == 6, "the last mission is on, in chapter 6")
	check(PLANTS.all(func(p): return _has(p) == 1), "he still has all five plants")
	var kept := RegEx.create_from_string(KEPT_BACK)
	check(said.size() > 12 and said.all(func(text): return kept.search(text) == null), "no line gives the story away (%d lines)" % said.size())
	await _go("W20")
	await _close(scene)
	_done()
