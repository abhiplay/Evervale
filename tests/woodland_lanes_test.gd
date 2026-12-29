extends SceneTree
## Every lane of every Woodland scene can be walked with one click: from each way in to each way out, and to each thing that can be used,
## without stopping at a bend (scripts/woodland_scene.gd, WalkerGrid). At the usual pace, and to the ways out at the fastest one.
## The story's gates are taken away here, so that the lanes behind them are walked too.
## Run: Godot --headless --path . -s res://tests/woodland_lanes_test.gd   (add -- W01 W12 for only those scenes)

const STEP := 1.0 / 60.0

var failures: Array[String] = []
var scene


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


## One click, then his own steps until he stops. Returns how far from the target he ended.
func _walk(from: Vector2, target: Vector2) -> float:
	scene.player.position = from
	scene.click_walker.go_to(target)
	for i in 3000:
		if not scene.click_walker.is_walking():
			break
		scene.move_player(scene.click_walker.steer(STEP), STEP)
	scene.click_walker.cancel()
	return scene.player.position.distance_to(target)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	var events = root.get_node("/root/HudEvents")
	save.save_path = "user://woodland_lanes_test.json"
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	var Woodland = load("res://scripts/woodland.gd")
	var kept: String = events.walk_speed
	var ids: Array = OS.get_cmdline_user_args()
	for id in (ids if not ids.is_empty() else Woodland.IDS):
		scene = load("res://scenes/woodland/%s.tscn" % id).instantiate()
		scene.dry_run = true
		root.add_child(scene)
		scene.set_physics_process(false)
		await process_frame
		scene.blockers = []
		scene.refresh_routes()
		scene.click_walker.invalidate()
		var walks := 0
		var stopped: Array[String] = []
		for pace in ["normal", "sonic"]:
			events.walk_speed = pace
			for spawn in scene.SPAWNS:
				for exit in scene.EXITS:
					walks += 1
					if _walk(scene.SPAWNS[spawn], exit.rect.get_center()) > 12.0:
						stopped.append("%s to %s at %s (pace %s)" % [spawn, exit.to, scene.player.position.round(), pace])
				if pace == "normal":
					for item in scene.interactables:
						walks += 1
						if _walk(scene.SPAWNS[spawn], item.pos) > scene.INTERACT_RADIUS:
							stopped.append("%s to %s at %s" % [spawn, item.id, scene.player.position.round()])
		events.walk_speed = kept
		check(walks > 0 and stopped.is_empty(), "%s: %d walks, none stops on the way %s" % [id, walks, stopped if not stopped.is_empty() else ""])
		scene.queue_free()
		await process_frame
	save.state = save.new_game_state()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
