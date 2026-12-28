extends SceneTree
## Checks the phase node hooks of the Woodland engine (scripts/woodland_scene.gd, build plan 3.1): the data's "scripts" key adds
## its nodes, a missing script is skipped quietly, an action with another prefix reaches the nodes' act() and stops at the first
## that handles it, talk: and unlock: still work, a node's item comes back after refresh_routes(), and W03 to W05 (only) get
## trail_signs.gd. Run: Godot --headless --path . -s res://tests/woodland_hooks_test.gd

const FIXTURE := "res://tests/fixtures/woodland_hooks_fixture.json"
const HOOK := "res://tests/fixtures/woodland_hook_node.gd"
const MISSING := "no_such_phase_node"
const TRAIL := "res://scripts/trail_signs.gd"


## Keeps every error the engine prints.
class ErrorLog extends Logger:
	var errors: Array[String] = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		errors.append(code + " " + rationale)


var failures: Array[String] = []
var save
var Woodland


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _open(id: String, data_path: String = ""):
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	var scene = load("res://scripts/woodland_scene.gd").new()
	scene.set_meta("woodland_id", id)
	scene.data_path = data_path
	scene.dry_run = true
	root.add_child(scene)
	for i in 3:
		await process_frame
	return scene


func _close(scene) -> void:
	scene.get_parent().remove_child(scene)
	scene.free()
	await process_frame


func _nodes(scene, script_path: String) -> Array:
	return scene.get_children().filter(func(child): return child.get_script() != null and child.get_script().resource_path == script_path)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	Woodland = load("res://scripts/woodland.gd")
	var log := ErrorLog.new()
	OS.add_logger(log)

	print("The scripts key")
	var scene = await _open("T02", FIXTURE)
	var hooks := _nodes(scene, HOOK)
	check(hooks.size() == 2, "each script in the data becomes a child node")
	check(hooks.size() == 2 and hooks[0].scene == scene, "the node is made with the scene")
	check(not log.errors.any(func(e): return e.contains(MISSING)), "a missing script is skipped without an error")
	if hooks.size() != 2:
		await _finish()
		return

	print("Actions")
	scene._do_action("fixture:hook")
	check(hooks[0].offered == ["fixture:hook"], "an action with another prefix reaches act()")
	check(hooks[1].offered.is_empty(), "and stops at the first node that handles it")
	scene._do_action("other:thing")
	check(hooks[0].offered.has("other:thing") and hooks[1].offered == ["other:thing"], "an action a node does not own goes on to the next node")
	scene._do_action("talk:T02_sign")
	check(save.state.world_state.get("woodland_T02_sign_seen", false) == true and scene.scene_dialogue.is_open, "talk: still speaks and sets its flag")
	scene.scene_dialogue.advance()
	scene.scene_dialogue.advance()
	save.add_item("clearing_tool")
	scene._do_action("unlock:woodland_west_open")
	check(Woodland.is_open("woodland_west_open"), "unlock: still opens its route")
	check(hooks[0].offered.size() == 2 and hooks[1].offered.size() == 1, "talk: and unlock: are not offered to the nodes")

	print("Interactables survive refresh_routes")
	hooks[0]._tick()
	check(not scene._item_by_id("T02_hook").is_empty(), "the node's item is in the scene")
	scene.refresh_routes()
	check(scene._item_by_id("T02_hook").is_empty(), "refresh_routes drops it (the fixture's item is made to be dropped)")
	hooks[0]._tick()
	check(not scene._item_by_id("T02_hook").is_empty(), "the next _tick puts it back")
	hooks[0]._tick()
	hooks[1]._tick()
	check(scene.interactables.filter(func(item): return item.get("id", "") == "T02_hook").size() == 1, "and never twice")
	await _close(scene)

	print("The trail signs")
	for id in ["W03", "W04", "W05"]:
		scene = await _open(id)
		check(_nodes(scene, TRAIL).size() == 1, "%s gets trail_signs once, from its data" % id)
		await _close(scene)
	for id in ["W01", "W06"]:
		scene = await _open(id)
		check(_nodes(scene, TRAIL).is_empty(), "%s does not" % id)
		await _close(scene)
	OS.remove_logger(log)
	await _finish()


func _finish() -> void:
	save.state = save.new_game_state()
	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
