extends SceneTree
## Checks the painted cave's moving water (data/cave_interior_water.json, shaders/cave_water.gdshader, built in cave_interior.gd):
## the shader loads, the pool and fall polygons exist above the picture and below the sorted group, each lies on
## blue-green water pixels, and (windowed only) two frames a moment apart differ inside the water and are identical outside.
## Run: Godot --headless --path . -s res://tests/cave_water_test.gd         (structure only)
##      Godot --path . --resolution 1600x900 -s res://tests/cave_water_test.gd   (adds the two-frame comparison)

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _waterness(c: Color) -> bool:
	return minf(c.g - c.r, c.b - c.r) > 0.05 and c.b > 0.13


func _initialize() -> void:
	await process_frame
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cave_interior_water.json"))
	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.pending_spawn = "from_entrance"
	var cave = load("res://scenes/CaveInterior.tscn").instantiate()
	root.add_child(cave)
	current_scene = cave
	cave.EXITS = []
	for i in 30:
		await process_frame

	print("Water nodes")
	var shader: Shader = load(data.shader)
	check(shader != null and shader.get_mode() == Shader.MODE_CANVAS_ITEM, "the shader loads as a canvas_item shader")
	var picture_path := "res://assets/environments/cave_interior.webp"
	var picture := Image.load_from_file(ProjectSettings.globalize_path(picture_path))
	picture.convert(Image.FORMAT_RGBA8)
	var polys := {}
	for key in ["pool", "fall"]:
		var node: Polygon2D = cave.get_node_or_null("Water_" + key)
		check(node != null, "Water_%s exists" % key)
		if node == null:
			continue
		polys[key] = node
		check(node.material is ShaderMaterial and node.material.shader == shader, "%s uses the water shader" % key)
		check(node.z_index > -10 and node.z_index < 0, "%s is above the picture (-10) and below the sorted group (0)" % key)
		check(node.texture != null and node.uv == node.polygon, "%s samples the picture at its own pixels" % key)
		var bounds := Rect2(node.polygon[0], Vector2.ZERO)
		for p in node.polygon:
			bounds = bounds.expand(p)
		var inside := 0
		var wet := 0
		for y in range(int(bounds.position.y), int(bounds.end.y) + 1):
			for x in range(int(bounds.position.x), int(bounds.end.x) + 1):
				if Geometry2D.is_point_in_polygon(Vector2(x, y), node.polygon):
					inside += 1
					if _waterness(picture.get_pixel(x, y)):
						wet += 1
		var share := float(wet) / maxf(inside, 1.0)
		check(share >= 0.6, "%s: %d%% of its %d pixels are water-coloured (at least 60%%)" % [key, int(share * 100.0), inside])
		check(bounds.position.x >= 1300 and bounds.end.x <= 1560 and bounds.position.y >= 480 and bounds.end.y <= 780, "%s lies in the pool corner of the picture %s" % [key, bounds])

	if DisplayServer.get_name() == "headless":
		print("(headless: the two-frame comparison needs a window, skipped)")
	else:
		print("Two frames apart")
		cave.player.position = Vector2(700, 600)   # far from the water
		for i in 150:   # the camera follows the player: let it settle
			await process_frame
		var vp := root.get_viewport()
		var xf: Transform2D = root.get_final_transform() * vp.get_canvas_transform()
		var mask := Image.create(vp.size.x, vp.size.y, false, Image.FORMAT_L8)
		for key in polys:
			var screen := PackedVector2Array()
			for p in polys[key].polygon:
				screen.append(xf * p)
			var b := Rect2(screen[0], Vector2.ZERO)
			for p in screen:
				b = b.expand(p)
			for y in range(maxi(int(b.position.y) - 4, 0), mini(int(b.end.y) + 5, vp.size.y)):
				for x in range(maxi(int(b.position.x) - 4, 0), mini(int(b.end.x) + 5, vp.size.x)):
					mask.set_pixel(x, y, Color.WHITE)
		for i in 10:
			await process_frame
		var a := root.get_texture().get_image()
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 900:
			await process_frame
		var b2 := root.get_texture().get_image()
		var inside_changed := 0
		var inside_total := 0
		var outside_changed := 0
		var box := Rect2i(0, 0, 0, 0)
		var first := true
		for y in vp.size.y:
			for x in vp.size.x:
				var near := mask.get_pixel(x, y).r > 0.5
				var diff := a.get_pixel(x, y) != b2.get_pixel(x, y)
				if near:
					inside_total += 1
					if diff:
						inside_changed += 1
				elif diff:
					outside_changed += 1
					box = Rect2i(x, y, 0, 0) if first else box.expand(Vector2i(x, y))
					first = false
		print("  outside change box ", box, " canvas ", xf, " sizes ", a.get_size(), vp.size)
		print("  water area (polygons + 4 px): %d of %d pixels changed; everywhere else: %d pixels changed" % [inside_changed, inside_total, outside_changed])
		check(inside_changed > inside_total / 20, "the water area changes between the two frames")
		check(outside_changed == 0, "nothing outside the water area changes between the two frames")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
		quit(0)
	else:
		print("%d CHECK(S) FAILED" % failures.size())
		quit(1)
