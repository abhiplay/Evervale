extends SceneTree
## Checks that things standing at an angle (carts, benches, shop stands) cover Oliver only when he is behind them: beside or in front of
## them he is drawn whole. The spots are ones where only his feet used to show. Run: Godot --headless --path . -s res://tests/in_front_test.gd

## Scene, the thing, where he stands, whether it should cover him there.
const SPOTS := [
	["Emporium", "VegetableStand", Vector2(512, 650), false], ["Emporium", "VegetableStand", Vector2(400, 540), true],
	["Emporium", "HoneyTable", Vector2(952, 560), false], ["Emporium", "HoneyTable", Vector2(835, 518), true],
	["Emporium", "BarrelsAndSacks", Vector2(1452, 600), false], ["Emporium", "BarrelsAndSacks", Vector2(1330, 510), true],
	["Emporium", "Counter", Vector2(1105, 340), false], ["Emporium", "Counter", Vector2(1268, 300), true],
	["Farm", "HayCart", Vector2(964, 488), false], ["Farm", "HayCart", Vector2(930, 400), true],
	["Farm", "Churns", Vector2(1044, 623), false], ["Farm", "Churns", Vector2(1045, 540), true],
	["Riverbank", "Bench", Vector2(907, 348), false], ["Riverbank", "Bench", Vector2(860, 285), true],
	["Riverbank", "Log", Vector2(1448, 485), false], ["Riverbank", "Log", Vector2(1440, 412), true],
	["Neighbourhood", "OldFenceNorth", Vector2(1008, 682), false], ["Neighbourhood", "OldFenceNorth", Vector2(1080, 636), true],
	["Viewpoint", "Bench", Vector2(886, 321), false], ["Viewpoint", "Mast", Vector2(465, 376), false],
	["LighthouseFront", "Tower", Vector2(1167, 520), false], ["LighthouseFront", "Tower", Vector2(1080, 330), true],
	["Beach", "boat", Vector2(844, 250), false], ["Beach", "boat", Vector2(888, 294), false], ["Beach", "log_right", Vector2(769, 613), false],
	["LakeSE", "log_right", Vector2(1263, 394), false], ["LakeSE", "log_right", Vector2(1295, 355), true],
	["College", "gate_left", Vector2(715, 837), false], ["College", "gate_left", Vector2(690, 790), true],
	["College", "gate_right", Vector2(894, 837), false], ["College", "gate_right", Vector2(905, 790), true],
	["ExteriorHome", "table_set", Vector2(212, 529), false], ["ExteriorHome", "table_set", Vector2(250, 440), true],
	["ExteriorHome", "bench", Vector2(1409, 749), false], ["ExteriorHome", "bench", Vector2(1350, 690), true],
]

var failures := 0


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://in_front_test.json"
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done", "our_new_home_done": true}, true)
	var scene: Node = null
	var shown := ""
	for spot in SPOTS:
		if spot[0] != shown:
			if scene != null:
				root.remove_child(scene)
				scene.free()
			shown = spot[0]
			scene = load("res://scenes/%s.tscn" % shown).instantiate()
			root.add_child(scene)
			for i in 3:
				await physics_frame
		# The pieces of the thing (one, or one for each stretch of its back edge) that touch the column he stands in.
		var covered := false
		var found := 0
		for piece in scene._depth_root.get_children():
			var left := INF
			var right := -INF
			if piece.get_meta("thing", "") == spot[1]:
				for p in piece.uv:
					left = minf(left, p.x)
					right = maxf(right, p.x)
			elif str(piece.name).begins_with("Layer_%s_" % spot[1]):
				left = piece.position.x
				right = left + piece.get_rect().size.x
			else:
				continue
			found += 1
			if spot[2].x + 14.0 > left and spot[2].x - 14.0 < right and piece.position.y > spot[2].y:
				covered = true
		var ok: bool = found > 0 and covered == spot[3]
		failures += 0 if ok else 1
		print("  %s %s, %s: %s at %s" % ["ok  " if ok else "FAIL", spot[0], spot[1], "covers him" if spot[3] else "does not cover him", spot[2]])
	print("")
	print("ALL CHECKS PASSED" if failures == 0 else "%d CHECK(S) FAILED" % failures)
	quit(0 if failures == 0 else 1)
