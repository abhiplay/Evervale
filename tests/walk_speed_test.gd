extends SceneTree
## Checks the walking speed setting (Settings, Gameplay; HudEvents.walk_multiplier: Normal 1.0, Fast 1.6, Sonic 2.8): a walker in an
## exterior scene, in a room and in a woodland scene covers 1.0 / 1.6 / 2.8 times the ground in the same time, Normal is exactly the old
## speed (180 px a second), the walking animation and Coco keep pace, a click walk reaches its target at Sonic in proportionally fewer
## frames, the world map walker is faster by the same factors, and at Sonic nothing is crossed: no solid in a courtyard, no blocker in
## a woodland, and every gate and exit is wider than a Sonic step. Run: Godot --headless --path . -s res://tests/walk_speed_test.gd

const BASE_SPEED := 180.0
const FRAMES := 30
const IDS := ["normal", "fast", "sonic"]
const FACTORS := [1.0, 1.6, 2.8]
const FIXTURE := "res://tests/fixtures/woodland_fixture.json"

var failures: Array[String] = []
var save
var events


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	events = root.get_node("/root/HudEvents")

	print("The setting")
	check(events.walk_speed == "normal" and events.walk_multiplier() == 1.0, "the default is Normal, 1.0")
	for i in 3:
		events.set_walk_speed(IDS[i])
		check(is_equal_approx(events.walk_multiplier(), FACTORS[i]), "%s is %.1f" % [IDS[i], FACTORS[i]])
	check(events.set_walk_speed("warp") == "normal" and events.walk_multiplier() == 1.0, "an unknown id means Normal")
	events.set_walk_speed("normal")

	print("Exterior scene")
	save.state = save.new_game_state()
	var outside = load("res://scenes/ExteriorHome.tscn").instantiate()
	root.add_child(outside)
	await _frames(3)
	outside.transitioning = true  # so that running at a gate in the test does not change scene
	check(outside.PLAYER_SPEED == BASE_SPEED, "Normal: the exterior constant is still 180")
	var start_a: Vector2 = outside.player.position
	var dir_a := _free_direction(outside, start_a, 340.0)
	check(dir_a != Vector2.ZERO, "there is open ground to walk on")
	await _measure(outside, false, start_a, dir_a, "exterior")
	await _never_inside_a_solid(outside, false, start_a)
	events.set_walk_speed("sonic")
	outside.move_player(Vector2.RIGHT, 0.0)
	check(is_equal_approx(outside.sprite.speed_scale, 2.8), "the walking animation runs 2.8 times as fast at Sonic")
	events.set_walk_speed("normal")
	outside.move_player(Vector2.RIGHT, 0.0)
	check(is_equal_approx(outside.sprite.speed_scale, 1.0), "and at its own speed at Normal")
	_close(outside)

	print("Room")
	_settled_state()
	var house = load("res://scenes/BedroomUpstairs.tscn").instantiate()
	root.add_child(house)
	await _frames(3)
	house.transitioning = true
	var start_h := Vector2(300, 780)
	house.player.position = start_h
	var dir_h := _free_direction(house, start_h, 340.0)
	check(dir_h != Vector2.ZERO, "there is open floor to walk on in the house")
	await _measure(house, false, start_h, dir_h, "house")
	await _never_inside_a_solid(house, false, start_h)
	_close(house)
	var temple = load("res://scenes/TempleInterior.tscn").instantiate()
	temple.change_scenes = false
	root.add_child(temple)
	await _frames(3)
	temple.transitioning = true
	check(temple.SPEED == BASE_SPEED, "Normal: the room.gd constant is still 180")
	var start_t: Vector2 = temple.player.position
	var dir_t := _free_direction(temple, start_t, 340.0)
	check(dir_t != Vector2.ZERO, "there is open floor to walk on in the temple room")
	await _measure(temple, true, start_t, dir_t, "room")
	await _never_inside_a_solid(temple, true, start_t)
	_close(temple)

	print("Woodland")
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.pending_spawn = "from_T02"
	var wood = load("res://scripts/woodland_scene.gd").new()
	wood.set_meta("woodland_id", "T01")
	wood.data_path = FIXTURE
	wood.dry_run = true
	root.add_child(wood)
	await _frames(3)
	wood.transitioning = true
	var start_w: Vector2 = Vector2(800, 650)
	wood.player.position = start_w
	await _measure(wood, false, start_w, Vector2.LEFT, "woodland", 150.0)
	# The fixture's trunk (300 to 360) blocks the path west while woodland_west_open is not set: at Sonic he stops at it.
	events.set_walk_speed("sonic")
	wood.player.position = Vector2(500, 650)
	var crossed := false
	for i in 120:
		wood.move_player(Vector2.LEFT, 0.0)
		await physics_frame
		if wood.player.position.x < 360.0 or not wood.is_walkable(wood.player.position):
			crossed = true
	check(not crossed and wood.player.position.x >= 360.0, "Sonic stops at the blocker in a woodland, and does not cross it (x %.1f)" % wood.player.position.x)
	events.set_walk_speed("normal")
	wood.get_parent().remove_child(wood)
	wood.free()

	print("Gates and exits are wider than a Sonic step")
	var step := BASE_SPEED * 2.8 / 60.0
	var narrow := []
	for id in range(1, 22):
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/woodland/W%02d.json" % id))
		var rects: Array = []
		for e in data.get("exits", []):
			rects.append(e.rect)
		if data.has("village_exit"):
			rects.append(data.village_exit.rect)
		for r in rects:
			if minf(float(r[2]), float(r[3])) <= step:
				narrow.append("W%02d %s" % [id, str(r)])
	check(narrow.is_empty(), "every woodland exit rectangle is wider than %.1f px %s" % [step, str(narrow)])
	for path in ["res://scenes/ExteriorHome.tscn", "res://scenes/TownSquare.tscn", "res://scenes/Forest.tscn", "res://scenes/CommunityGarden.tscn", "res://scenes/TempleCourtyard.tscn", "res://scenes/LighthouseFront.tscn", "res://scenes/Beach.tscn", "res://scenes/Lake.tscn", "res://scenes/LakeNW.tscn", "res://scenes/LakeSW.tscn", "res://scenes/LakeSE.tscn", "res://scenes/Viewpoint.tscn", "res://scenes/Farm.tscn", "res://scenes/Riverbank.tscn", "res://scenes/College.tscn", "res://scenes/Neighbourhood.tscn"]:
		_settled_state()
		save.state.pending_spawn = "from_map"
		var scene = load(path).instantiate()
		root.add_child(scene)
		await _frames(2)
		var rects: Array = [scene.GATE_RECT]
		for e in scene.EXITS:
			rects.append(e.rect)
		var ok := true
		for r in rects:
			if r.size != Vector2.ZERO and minf(r.size.x, r.size.y) <= step:
				ok = false
		check(ok, "%s: the gate and exits are wider than a Sonic step" % path.get_file())
		_close(scene)

	print("Click walk")
	_settled_state()
	var frames_by := {}
	for i in 3:
		events.set_walk_speed(IDS[i])
		var cottage = load("res://scenes/BedroomUpstairs.tscn").instantiate()
		root.add_child(cottage)
		await _frames(3)
		cottage.player.position = Vector2(300, 780)
		var spot := Vector2(1100, 760)
		var target: Dictionary = cottage.click_target(spot)
		cottage.click_walker.go_to(target.pos, target.interact)
		var n := 0
		while cottage.click_walker.is_walking() and n < 2000:
			await physics_frame
			n += 1
		frames_by[IDS[i]] = n
		check(not cottage.click_walker.is_walking() and cottage.player.position.distance_to(spot) < 12.0, "%s: the click walk reaches its target (%d frames)" % [IDS[i], n])
		_close(cottage)
	check(frames_by.normal > 60, "Normal takes a real walk")
	check(float(frames_by.normal) / float(frames_by.sonic) > 2.3, "Sonic gets there in far fewer frames (%d against %d)" % [frames_by.sonic, frames_by.normal])
	check(float(frames_by.normal) / float(frames_by.fast) > 1.4, "Fast is between (%d frames)" % frames_by.fast)
	events.set_walk_speed("normal")

	print("Click walk outside, at Sonic")
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.completed_missions = ["M01"]
	save.state.pending_spawn = "from_map"
	events.set_walk_speed("sonic")
	var town = load("res://scenes/TownSquare.tscn").instantiate()
	root.add_child(town)
	await _frames(3)
	var t: Dictionary = town.click_target(Vector2(765, 540))
	town.click_walker.go_to(t.pos, t.interact)
	var talked := false
	for i in 900:
		await physics_frame
		if town.scene_dialogue.is_open:
			talked = true
			break
	check(talked, "at Sonic she still walks to Henry and talks to him (auto-use on arrival works)")
	events.set_walk_speed("normal")
	_close(town)

	print("World map walker")
	var distances := []
	for i in 3:
		save.state = save.new_game_state()
		save.state.world_state["opening_stage"] = "done"
		save.state.completed_missions = ["M01"]
		events.set_walk_speed(IDS[i])
		var map = load("res://scenes/WorldMap.tscn").instantiate()
		root.add_child(map)
		await _frames(3)
		check(map.SPEED == BASE_SPEED, "the map constant is still 180")
		var from: Vector2 = map.player.position
		map.walk_to_place(map.zone_by_id("library"))
		var last: Vector2 = from
		var travelled := 0.0
		var max_step := 0.0
		for f in 40:
			await physics_frame
			var d: float = map.player.position.distance_to(last)
			max_step = maxf(max_step, d)
			travelled += d
			last = map.player.position
		distances.append(travelled)
		check(max_step <= BASE_SPEED * FACTORS[i] / 60.0 + 0.5, "%s: no step longer than the speed allows (%.1f px)" % [IDS[i], max_step])
		check(is_equal_approx(map.sprite.speed_scale, FACTORS[i]), "%s: the map walker's animation is scaled" % IDS[i])
		map.get_parent().remove_child(map)
		map.free()
		await process_frame
	check(distances[0] > 100.0 and absf(distances[1] / distances[0] - 1.6) < 0.08 and absf(distances[2] / distances[0] - 2.8) < 0.15, "the map walker covers 1.6 and 2.8 times the ground (%s)" % str(distances))
	events.set_walk_speed("normal")

	print("Coco")
	var coco_src := FileAccess.get_file_as_string("res://scripts/coco_follower.gd")
	check(coco_src.contains("MAX_SPEED * pace * delta") and coco_src.contains("FPS * pace"), "Coco's top speed and step rate scale with the setting")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## Walks the scene's player the same number of frames at each setting and compares the ground covered with 180 x factor.
func _measure(scene, is_room: bool, start: Vector2, dir: Vector2, label: String, frames_limit := 0.0) -> void:
	var covered := []
	for i in 3:
		events.set_walk_speed(IDS[i])
		scene.player.position = start
		var frames := FRAMES
		if frames_limit > 0.0:
			frames = int(frames_limit / (BASE_SPEED * FACTORS[i] / 60.0)) - 1
		for f in frames:
			_move(scene, is_room, dir)
			await physics_frame
		var dist: float = scene.player.position.distance_to(start)
		covered.append(dist)
		var expected: float = BASE_SPEED * FACTORS[i] * frames / 60.0
		check(absf(dist - expected) < 1.5, "%s, %s: moves %.1f px in %d frames (expected %.1f)" % [label, IDS[i], dist, frames, expected])
	events.set_walk_speed("normal")
	scene.player.position = start


## At Sonic, running into whatever is there for many frames in each of the eight directions never leaves the feet inside a solid.
func _never_inside_a_solid(scene, is_room: bool, start: Vector2) -> void:
	# Normal is the baseline: a body sliding along a wall touches it (a touch counts for `fits`), and he does that at the old speed too.
	var bad := {}
	var deepest := {}
	var shortest := {}
	for id in ["normal", "sonic"]:
		events.set_walk_speed(id)
		bad[id] = 0
		shortest[id] = INF
		deepest[id] = 0.0
		var frames := 100 if id == "sonic" else 220
		var moved_somewhere := false
		for k in 8:
			var dir := Vector2.from_angle(k * PI / 4.0)
			scene.player.position = start
			for f in frames:
				_move(scene, is_room, dir)
				await physics_frame
				if _touching(scene):
					bad[id] += 1
					deepest[id] = maxf(deepest[id], _depth(scene))
			if scene.player.position.distance_to(start) > 10.0:
				moved_somewhere = true
			shortest[id] = minf(shortest[id], scene.player.position.distance_to(start))
		check(moved_somewhere, "%s: he moves in the eight directions" % id)
	check(bad.sonic <= bad.normal + 5 or deepest.sonic <= deepest.normal + 0.5, "at Sonic his feet go no deeper into a solid than at Normal (%d touching frames against %d; depth %.2f against %.2f px)" % [bad.sonic, bad.normal, deepest.sonic, deepest.normal])
	check(shortest.sonic < 0.8 * 100.0 * BASE_SPEED * 2.8 / 60.0, "he really is stopped by something at Sonic: the shortest of the eight runs ends %.0f px out of %.0f" % [shortest.sonic, 100.0 * BASE_SPEED * 2.8 / 60.0])
	check(deepest.sonic < 1.0, "and never more than a touch (%.2f px)" % deepest.sonic)
	events.set_walk_speed("normal")
	scene.player.position = start


## True when the walker's feet overlap a solid where it stands now.
func _touching(scene) -> bool:
	return not _fits_at(scene, scene.player.position)


func _feet(scene) -> CollisionShape2D:
	for child in scene.player.get_children():
		if child is CollisionShape2D:
			return child
	return null


func _fits_at(scene, spot: Vector2) -> bool:
	var feet := _feet(scene)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = feet.shape
	query.collide_with_bodies = true
	query.exclude = [scene.player.get_rid()]
	query.transform = Transform2D(feet.rotation, spot + feet.position)
	return scene.player.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## How far the walker's feet are inside what they touch, found by sliding them back out: the shortest push that frees them.
func _depth(scene) -> float:
	var feet := _feet(scene)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = feet.shape
	query.collide_with_bodies = true
	query.exclude = [scene.player.get_rid()]
	var space = scene.player.get_world_2d().direct_space_state
	for depth in [0.25, 0.5, 1.0, 2.0, 4.0, 8.0]:
		for k in 8:
			query.transform = Transform2D(feet.rotation, scene.player.position + feet.position + Vector2.from_angle(k * PI / 4.0) * depth)
			if space.intersect_shape(query, 1).is_empty():
				return depth
	return 99.0


func _move(scene, is_room: bool, dir: Vector2) -> void:
	if is_room:
		scene.move_player(dir)
	else:
		scene.move_player(dir, 0.0)


## A direction in which a straight run of `length` pixels from `from` is clear ground, or ZERO.
func _free_direction(scene, from: Vector2, length: float) -> Vector2:
	for k in 8:
		var dir := Vector2.from_angle(k * PI / 4.0)
		var clear := true
		for s in range(0, int(length), 8):
			if not _fits_at(scene, from + dir * s):
				clear = false
				break
		if clear:
			return dir
	return Vector2.ZERO


func _settled_state() -> void:
	save.state = save.new_game_state()
	var world: Dictionary = save.state.world_state
	world["opening_stage"] = "done"
	world["house_task"] = "done"
	world["talked_to"] = ["coco", "charlie", "henry_collins"]
	save.state.cutscenes_viewed = ["CS-003"]
	save.state.completed_missions = ["M01", "M02", "M03"]


func _close(scene: Node) -> void:
	if scene.get_parent():
		scene.get_parent().remove_child(scene)
	current_scene = null
	scene.free()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
