extends SceneTree
## Plays Across the River (EV-MQ-009) on foot, from the end of What Silas Hid, across the real Woodland scenes. Oliver walks every
## trail with click-to-walk and leaves by the real exits. Three saves: the rope and the stone, then the rod, then the south bank first.
## Run: Godot --headless --path . -s res://tests/river_flow_test.gd

const BEFORE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008"]
const KEPT_BACK := "(?i)\\b(mara|witch\\w*|unremembered|hollow)\\b|arthur.s daughter"

var failures: Array[String] = []
var save
var tracker
var P
var Woodland
var scene
var said: Array[String] = []
var notes: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _start(what: String, id: String, spawn: String) -> void:
	print(what)
	if scene != null:
		scene.queue_free()
		await process_frame
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.completed_missions = BEFORE.duplicate()
	notes.clear()
	tracker.update()
	await _enter("res://scenes/woodland/%s.tscn" % id, spawn)


func _enter(path: String, spawn: String) -> void:
	save.state.pending_spawn = spawn
	scene = load(path).instantiate()
	scene.dry_run = true
	root.add_child(scene)
	await process_frame
	await physics_frame


func _river():
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/river_crossing.gd":
			return child
	return null


## Time passes in the scene until he stops, leaves, or somebody speaks.
func _walk(target: Vector2) -> void:
	scene.click_walker.go_to(target)
	for i in 2400:
		scene._physics_process(1.0 / 60.0)
		if _river() != null:
			_river()._physics_process(1.0 / 60.0)
		if scene.transitioning or scene.scene_dialogue.is_open or not scene.click_walker.is_walking():
			return


## Walks out by the exit to a neighbour and arrives there, after a save and a load.
func _go(to: String) -> void:
	for exit in scene.EXITS:
		if exit.to == to:
			_walk(exit.rect.get_center())
	var left: bool = scene.last_go_to.get("scene", "") == "res://scenes/woodland/%s.tscn" % to
	check(left, "walked from %s to %s" % [scene.woodland_id, to])
	if not left:
		return
	var next: Dictionary = scene.last_go_to
	scene.queue_free()
	await process_frame
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()
	await _enter(next.scene, next.spawn)


## Walks to a thing, uses it as E does and lets the talk finish.
func _use(id: String) -> void:
	if scene.nearby.get("id", "") != id:
		_walk(scene._item_by_id(id).get("pos", Vector2.ZERO))
	if scene.scene_dialogue.is_open:
		_finish()
		_walk(scene._item_by_id(id).get("pos", Vector2.ZERO))
	scene._update_nearby()
	check(scene.nearby.get("id", "") == id, "walked to %s" % id)
	scene._do_action(scene.nearby.get("action", ""))
	_finish()
	await process_frame # what changed (the gap, the next spots) takes effect


func _finish() -> void:
	for i in 40:
		if not scene.scene_dialogue.is_open:
			return
		said.append(scene.scene_dialogue._text_label.text)
		scene.scene_dialogue.advance()


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


func _solve_and_open() -> void:
	await _use("W12_stones")
	var screen = root.get_node("/root/Hud").puzzle_screen
	check(screen.visible and screen.puzzle_id == "EV-PZ-004", "the stones open the puzzle")
	for id in ["moon", "leaf", "wave"]:
		screen._choose(id)
	screen._on_try()
	check(P.solved("EV-PZ-004") and not screen.visible, "moon, leaf, wave")
	_river()._tick()
	check(_step() == "Open the river cache", "the cache is next")
	await _use("W12_cache")
	check(save.state.completed_missions == BEFORE + ["EV-MQ-009"], "EV-MQ-009 is complete")
	check(tracker.active_mission() == "EV-MQ-010" and int(save.state.current_chapter) == 5, "The Living Garden is on, in chapter 5")
	check(Woodland.is_open("woodland_hidden_trail_open"), "the hidden trail is open")
	check(notes.count("Completed: Across the River") == 1, "one notice for it")


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	Woodland = load("res://scripts/woodland.gd")
	save.save_path = "user://river_flow_test.json"
	root.get_node("/root/HudEvents").notification_requested.connect(func(text: String): notes.append(text))

	await _start("The rope and the stone", "W02", "from_W01")
	check(tracker.active_mission() == "EV-MQ-009" and int(save.state.current_chapter) == 4, "the mission is on, in chapter 4")
	await _go("W12")
	await _use("W12_bridge")
	check(_step() == "Mend the old bridge", "the bridge is broken")
	await _go("W07")
	await _use("W07_rope")
	await _go("W08")
	await _use("W08_stone")
	await _go("W12")
	check(scene.player.position.x > 1500.0, "he is on the east side now")
	await _use("W12_bridge")
	check(_step() == "Cross the old bridge", "the bridge is mended")
	_walk(Vector2(700, 430))
	check(scene.scene_dialogue.is_open and _step() == "Read the river stones", "the voice calls as he crosses")
	_finish()
	await _solve_and_open()
	await _go("W15")

	await _start("The rod", "W07", "from_W05")
	await _go("W08")
	await _go("W09")
	await _go("W13")
	await _use("W13_crate")
	await _use("W13_boat")
	await _go("W12")
	await _use("W12_bridge")
	check(_step() == "Cross the old bridge" and not save.state.inventory.has("rope"), "the rod alone mends the bridge")
	_walk(Vector2(820, 600))
	_finish()
	check(_step() == "Read the river stones", "the voice calls on the way down too")
	await _solve_and_open()

	await _start("The south bank first", "W05", "from_W04")
	await _go("W15")
	await _go("W12")
	await _use("W12_stones")
	check(_step() == "Mend the old bridge", "the stones wait for the bridge")
	await _use("W12_bridge")
	save.state.inventory["fishing_rod"] = 1
	await _use("W12_bridge")
	check(_step() == "Cross the old bridge", "mended from the south side")
	await _solve_and_open()

	var kept := RegEx.create_from_string(KEPT_BACK)
	check(said.size() > 25 and (said + notes).all(func(text): return kept.search(text) == null), "no line or notice gives the story away (%d lines)" % said.size())
	scene.queue_free()
	await process_frame
	save.state = save.new_game_state()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
