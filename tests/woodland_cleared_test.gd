extends SceneTree
## Checks the forest obstacles that are painted in the scene's own picture (the fallen trunk of W04, the ring of W05, the thorns of W16): while one
## stands its cleared picture is hidden; when it opens with Oliver beside it, the cleared picture shows, the ground and the cut-outs change, he is
## not left standing in a bush, and he can walk through; and it is still so when he comes back later.
## Run: Godot --headless --path . -s res://tests/woodland_cleared_test.gd

## Scene, its blocker, the flags that open it, the way out behind it, where he stands when it opens, the spawn on the way back.
const CASES := [
	["W04", "W04_W02_trunk", ["woodland_west_open"], "W04_to_W02", Vector2(570, 400), "from_W02"],
	["W05", "W05_W15_ring", ["woodland_passage_open", "woodland_deep_open"], "W05_to_W15", Vector2(1210, 590), "from_W15"],
	["W16", "W16_W17_thorns", ["woodland_thorns_cleared"], "W16_to_W17", Vector2(1150, 585), "from_W17"],
]

var failures := 0
var save
var Woodland


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures += 1


func _open(id: String, spawn := "") -> Node:
	save.state.pending_spawn = spawn
	var scene = load("res://scenes/woodland/%s.tscn" % id).instantiate()
	scene.dry_run = true
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame
	scene.set_physics_process(false)
	return scene


func _way(scene, exit_id: String) -> bool:
	for exit in scene.EXITS:
		if exit.id == exit_id:
			for x in range(int(exit.rect.position.x) + 2, int(exit.rect.end.x), 5):
				for y in range(int(exit.rect.position.y) + 2, int(exit.rect.end.y), 5):
					var goals: Array[Vector2] = [Vector2(x, y)]
					if scene.click_walker.fits(goals[0]) and not scene.click_walker.route(scene.player.position, goals).is_empty():
						return true
	return false


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://woodland_cleared_test.json"
	Woodland = load("res://scripts/woodland.gd")
	for case in CASES:
		print(case[0])
		save.state = save.new_game_state()
		save.state.world_state["opening_stage"] = "done"
		var scene = await _open(case[0])
		var art: Dictionary = scene.blocker_art[case[1]]
		check(art.cleared != null and not art.cleared.visible and not _way(scene, case[3]), "while it stands the cleared picture is hidden and the way is shut")
		scene.player.position = case[4]
		check(scene.is_walkable(case[4]), "he can stand beside it")
		for flag in case[2]:
			Woodland.open_route(flag)
		scene.refresh_routes()
		check(art.cleared.visible and art.cleared.z_index < scene.player.z_index, "once it is open the cleared picture lies on the ground")
		check(scene.is_walkable(scene.player.position) and scene.player.position.distance_to(case[4]) < 130, "he is on the path (moved %d px)" % scene.player.position.distance_to(case[4]))
		check(_way(scene, case[3]), "and the way through is open")
		for exit in scene.EXITS:
			if not exit.has("requires") or Woodland.is_open(exit.requires):
				check(_way(scene, exit.id), "%s can be reached" % exit.id)
		root.remove_child(scene)
		scene.free()
		scene = await _open(case[0], case[5])
		check(scene.is_walkable(scene.player.position) and scene.blocker_art[case[1]].cleared.visible, "coming back through it he stands on open ground")
		scene.check_exits()
		check(scene.last_go_to.is_empty() and _way(scene, scene.EXITS[0].id), "stays, and can go on")
		for item in scene.interactables:
			check(scene._nearest_ground(item.pos).distance_to(item.pos) < 60, "%s is still in reach" % item.id)
		root.remove_child(scene)
		scene.free()
		current_scene = null
	print("")
	print("ALL CHECKS PASSED" if failures == 0 else "%d CHECK(S) FAILED" % failures)
	quit(0 if failures == 0 else 1)
