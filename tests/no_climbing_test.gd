extends SceneTree
## Checks: Oliver keeps to the ground. He cannot walk up the shop doors of the Town Square, out of the temple's fence, or into the
## library balcony's side walls, and the shop doors still take him inside. The bedroom shows no furniture while it is empty.
## Run: Godot --headless --path . -s res://tests/no_climbing_test.gd

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")

	print("The Town Square's doors")
	var town = await _open("TownSquare")
	town.set_physics_process(false)
	for door in [["bookstore", 300, 365, 465], ["cafe", 620, 680, 465], ["florist", 862, 930, 465], ["emporium", 1270, 1355, 485]]:
		var highest := INF
		for x in range(door[1], door[2] + 1, 8):
			town.player.position = Vector2(x, 540)
			for i in 60:
				town.move_player(Vector2.UP, 0.0)
				await physics_frame
			highest = minf(highest, town.player.position.y)
		check(highest >= door[3], "%s: his feet stay below the door (%.0f, door ends at %d)" % [door[0], highest, door[3]])
	_close(town)

	print("The open shops still let him in, across the whole doorway")
	for door in [["Bookstore", [312, 333, 354]], ["Cafe", [632, 652, 668]], ["Florist", [874, 895, 918]], ["Emporium", [1290, 1312, 1336]]]:
		for x in door[1]:
			town = await _open("TownSquare")
			town.player.position = Vector2(x, 520)
			Input.action_press("move_up")
			for i in 60:
				if town.transitioning:
					break
				await physics_frame
			Input.action_release("move_up")
			check(town.transitioning, "%s from x %d" % [door[0], x])
			for i in 300:
				if current_scene != town and current_scene != null:
					break
				await process_frame
			check(current_scene != null and current_scene.scene_file_path.ends_with(door[0] + ".tscn"), "and it is the %s" % door[0])
			_close(current_scene)

	print("The temple's fence")
	var temple = await _open("TempleCourtyard")
	for spot in [Vector2(40, 740), Vector2(1630, 740), Vector2(300, 860), Vector2(1300, 860)]:
		check(not _reaches(temple, spot), "no way round to %s" % spot)
	check(_reaches(temple, Vector2(842, 795)), "the gate is still open")
	_close(temple)

	print("The library balcony's side walls")
	var balcony = await _open("LibraryBalcony")
	for x in [18, 185, 1415, 1582]:
		check(not balcony.click_walker.fits(Vector2(x, 590)), "no standing in the wall at x %d" % x)
	_close(balcony)

	print("The bedroom")
	for settled in [false, true]:
		save.state = save.new_game_state()
		save.state.world_state["opening_stage"] = "done"
		if settled:
			save.state.cutscenes_viewed.append(load("res://scripts/home_pets.gd").CUTSCENE)
		var bedroom = await _open("BedroomUpstairs", false)
		var pieces: int = bedroom._depth_root.get_children().filter(func(c): return c is Sprite2D and c.texture != null and c.texture.resource_path.ends_with("bedroom_upstairs.webp")).size()
		check((pieces == 8) if settled else (pieces == 0), "%s: %d pieces of furniture" % ["settled" if settled else "still empty", pieces])
		check(bedroom.click_walker.fits(Vector2(720, 600)) != settled, "the bed's place is %s" % ("solid" if settled else "bare floor"))
		_close(bedroom)

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## True when his feet can get from where he is to within a few steps of the spot, without passing through the gate.
func _reaches(scene, spot: Vector2) -> bool:
	var walker = scene.click_walker
	walker._ensure_grid()
	var start: Vector2i = walker._nearest_free(walker._cell_of(scene.player.position))
	var seen := {start: true}
	var open := [start]
	while not open.is_empty():
		var at: Vector2i = open.pop_back()
		if walker._centre(at).distance_to(spot) < 16.0:
			return true
		if scene.GATE_RECT.has_point(walker._centre(at)):
			continue
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if next.x >= 0 and next.y >= 0 and next.x < walker._cols and next.y < walker._rows and not seen.has(next) and not walker._grid.is_point_solid(next):
				seen[next] = true
				open.append(next)
	return false


func _open(scene_name: String, fresh := true) -> Node:
	if fresh:
		save.state = save.new_game_state()
		save.state.world_state["opening_stage"] = "done"
		save.state.completed_missions = ["M01", "M02", "M03"]
	var scene: Node = load("res://scenes/%s.tscn" % scene_name).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 4:
		await physics_frame
	return scene


func _close(scene) -> void:
	if is_instance_valid(scene):
		scene.get_parent().remove_child(scene)
		scene.free()
	current_scene = null
