extends SceneTree
## The three carved marks of Signs on the Trail can be read where the player looks for them: from the ground nearest to each carving, and by a
## click on the carving itself, with the fallen trunk whole and with it cut.
## Run: Godot --headless --path . -s res://tests/trail_marks_reach_test.gd

const MARKS := [["W03", "W03_trail_leaf"], ["W03", "W03_trail_leaf_tree"], ["W04", "W04_trail_fence"], ["W05", "W05_trail_lens"]]

var failures := 0
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	failures += 0 if condition else 1


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://trail_marks_reach_test.json"
	for cut in [false, true]:
		print("The trunk is cut" if cut else "The trunk is whole")
		for mark in MARKS:
			save.state = load("res://tools/act1_end_save.gd").before_trail(save.new_game_state())
			if cut:
				save.state.world_state["woodland_west_open"] = true
			load("res://scripts/mission_tracker.gd").update()
			var scene = load("res://scenes/woodland/%s.tscn" % mark[0]).instantiate()
			root.add_child(scene)
			current_scene = scene
			for i in 4:
				await physics_frame
			var signs = scene.get_children().filter(func(n): return n.has_method("use_cache"))[0]
			var carving: Vector2 = signs._carving(mark[1])[0]
			# The ground nearest to the carving that he can walk to from where he comes in, and a few steps round it.
			var ground := []
			for x in range(0, 1672, 8):
				for y in range(0, 941, 8):
					if mark[0] == "W04" and not cut and y < 360:
						continue # behind the trunk, where he cannot get
					if scene.click_walker.fits(Vector2(x, y)):
						ground.append(Vector2(x, y))
			ground.sort_custom(func(a, b): return a.distance_to(carving) < b.distance_to(carving))
			var offered := 0
			for i in 12:
				scene.player.position = ground[i]
				scene._update_nearby()
				offered += 1 if scene.nearby.get("id", "") == mark[1] else 0
			check(offered == 12, "%s: E reads it from the ground nearest to the carving (%d of 12 places, %s)" % [mark[1], offered, ground[0]])
			# A click on the carving, from the entrance.
			scene.player.position = scene.SPAWN_DEFAULT
			scene._update_nearby()
			var target: Dictionary = scene.click_target(carving)
			check(target.interact, "%s: a click on the carving means the mark" % mark[1])
			scene.click_walker.go_to(target.pos, target.interact)
			var flag: String = signs.SEEN_FLAGS[signs.SIGNS[mark[1]]]
			for i in 1500:
				scene._physics_process(1.0 / 60.0)
				if i % 20 == 0:
					await process_frame
				if save.state.world_state.get(flag, false) == true:
					break
			check(save.state.world_state.get(flag, false) == true, "%s: he walks there and reads it" % mark[1])
			root.remove_child(scene)
			scene.free()
			current_scene = null
	print("ALL CHECKS PASSED" if failures == 0 else "%d CHECK(S) FAILED" % failures)
	quit(0 if failures == 0 else 1)
