extends SceneTree
## Checks the cottage front garden of "A Garden of Our Own" (scripts/garden_quest.gd): hidden until the opening is over,
## the plot is watered once and stays watered, the sockets need the quest's flag, the watering can and their own flower,
## flowers are used up, the sockets work in any order, the finale happens exactly once (+15 affinity, Community Garden
## discovered, mission complete), everything is rebuilt on re-entry, and each spot can be walked to from the spawn.
## Run: Godot --headless --path . -s res://tests/garden_cottage_test.gd

const SCENE := "res://scenes/ExteriorHome.tscn"
const STEP := 4.0
const MAX_FRAMES := 600

var failures: Array[String] = []
var save
var tracker


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")

	print("Hidden before the opening is over")
	_state({"opening_stage": "pending"}, ["M01", "M02", "M03"])
	var scene = await _open()
	check(_garden(scene) != null, "the garden node is added to the cottage front garden")
	check(not _has_garden_item(scene), "no garden interactable while the opening is pending")
	_close(scene)

	print("The plot")
	_state({"opening_stage": "done"}, ["M01", "M02"])
	scene = await _open()
	check(not _has(scene, "garden_plot"), "no plot before M03 is complete")
	_close(scene)
	_state({"opening_stage": "done"}, ["M01", "M02", "M03"])
	check(tracker.active_mission() == "EV-MQ-002", "A Garden of Our Own is the active mission after M03")
	scene = await _open()
	check(_has(scene, "garden_plot"), "the plot is offered once the quest is on")
	for item in scene.interactables:
		if item.id == "garden_plot":
			check(item.label == "Water the garden plot", "the plot's prompt reads 'Water the garden plot'")
	scene.player.position = Vector2(530, 652)
	scene._update_nearby()
	check(scene.nearby.get("id", "") == "garden_plot", "standing in front of the plot offers it")
	check(not _solid_at(scene, Vector2(530, 652)), "Oliver can stand in front of the plot")
	var garden = _garden(scene)
	await _drive(scene, garden.interact_plot)
	check(save.state.world_state.get("garden_plot_watered", false) == true, "watering sets garden_plot_watered")
	check(not _has(scene, "garden_plot"), "the plot is no longer offered once watered")
	check(garden._plot_node != null and garden._plot_node.wet, "the soil is drawn dark with a sprout")
	check(tracker.current_step().get("title", "") == "Get some rest", "the objective moves on to resting")
	_close(scene)
	scene = await _open()
	check(_garden(scene)._plot_node != null and _garden(scene)._plot_node.wet, "the watered plot is still there after re-entry")
	_close(scene)

	print("Sockets need the flag, the watering can and their own flower")
	_state({"opening_stage": "done", "garden_plot_watered": true, "garden_quest_given": true}, ["M01", "M02", "M03"])
	scene = await _open()
	garden = _garden(scene)
	check(not _has_garden_socket(scene) and garden._socket_ground.is_empty(), "no socket spot or prompt before the flowers are gathered")
	save.add_item("wildflower_bluebell")
	await _drive(scene, func(): garden.interact_socket("1"))
	check(save.state.world_state.get("garden_sockets", []).is_empty() and int(save.state.inventory.get("wildflower_bluebell", 0)) == 1, "nothing is planted while the flowers are not all gathered")
	save.state.world_state["garden_flowers_done"] = true
	await _frames(3)
	check(_has(scene, "garden_socket_1") and _has(scene, "garden_socket_2") and _has(scene, "garden_socket_3"), "the three sockets appear once the flowers are gathered")
	check(garden._socket_ground.size() == 3, "the three socket mounds are drawn once the flowers are gathered")
	await _drive(scene, func(): garden.interact_socket("1"))
	check(save.state.world_state.get("garden_sockets", []).is_empty(), "nothing is planted without the watering can")
	check(garden.marks.is_empty(), "no spot is marked while he cannot plant")
	save.add_item("watering_can")
	await _drive(scene, func(): garden.interact_socket("2"))
	check(save.state.world_state.get("garden_sockets", []).is_empty(), "socket 2 needs a daisy, which Oliver does not have")
	check(not garden.marks.has("garden_socket_2") and not garden.marks.is_empty(), "only the spots for the flowers he carries are marked (%s)" % [garden.marks.keys()])

	print("Order independence, items consumed")
	save.add_item("wildflower_daisy")
	save.add_item("wildflower_lavender")
	await _drive(scene, func(): garden.interact_socket("3"))
	check(save.state.world_state.garden_sockets == ["3"], "socket 3 can be planted first")
	check(not save.state.inventory.has("wildflower_lavender"), "the lavender is used up")
	check(save.state.inventory.has("watering_can"), "the watering can is kept")
	check(not _has(scene, "garden_socket_3"), "a planted socket is no longer offered")
	check(not garden.marks.has("garden_socket_3"), "and no longer marked")
	check(save.state.world_state.get("garden_decorated", false) != true, "the garden is not decorated after one socket")
	check(tracker.active_mission() == "EV-MQ-002", "the mission is still on")
	await _drive(scene, func(): garden.interact_socket("1"))
	check(save.state.world_state.garden_sockets == ["3", "1"], "socket 1 follows")
	check(not save.state.inventory.has("wildflower_bluebell"), "the bluebell is used up")
	check(garden._flower_nodes.size() == 2, "two flower clusters are drawn")
	_close(scene)

	print("Re-entry restores the planted sockets")
	scene = await _open()
	garden = _garden(scene)
	check(garden._flower_nodes.size() == 2 and garden._flower_nodes.has("1") and garden._flower_nodes.has("3"), "the planted flowers are drawn again")
	check(_has(scene, "garden_socket_2") and not _has(scene, "garden_socket_1"), "only the empty socket is still offered")
	check(garden._border_nodes.is_empty(), "the border is not dressed before the finale")

	print("The finale happens once")
	var before: int = int(save.state.character_trust.get("amelia_bennett", 0))
	_notices.clear()
	garden.notice_gap = 0.05  # normally 2.6 s, so the +15 notice can be read before the completion notice
	var hud_events = root.get_node("/root/HudEvents")
	hud_events.notification_requested.connect(_on_notice.bind(scene))
	garden.interact_socket("2")
	var frames := 0
	var saw_state_early := false
	var seen_pages: Array = []
	while frames < MAX_FRAMES and (garden._busy or scene.scene_dialogue.is_open or frames < 3):
		await process_frame
		frames += 1
		if scene.scene_dialogue.is_open:
			var page_text: String = scene.scene_dialogue._text_label.text
			if (seen_pages.is_empty() or seen_pages[-1] != page_text):
				seen_pages.append(page_text)
			# While the dialogue is open the state is written but nothing has been announced or completed.
			if save.state.world_state.get("garden_decorated", false) == true and save.state.world_state.get("evt010_ready", false) == true:
				saw_state_early = true
			check_once("no notice while the dialogue is open", _notices.is_empty())
			check_once("the mission is not completed while the dialogue is open", not save.state.completed_missions.has("EV-MQ-002"))
			if frames % 4 == 0:
				scene.scene_dialogue.advance()
	await _frames(2)
	for i in 90:
		if _notices.has("Completed: A Garden of Our Own"):
			break
		await process_frame
	hud_events.notification_requested.disconnect(_on_notice.bind(scene))
	check(saw_state_early, "garden_decorated and evt010_ready are written before the dialogue")
	check(_notices.has("Amelia +15 affinity") and _notices.has("Completed: A Garden of Our Own"), "both notices appear")
	check(not _notices_while_open, "the notices appear only after the dialogue has closed")
	var bloom_idx := -1
	var closing_idx := -1
	var bloom_count := 0
	for i in seen_pages.size():
		if str(seen_pages[i]).contains("out of season") or str(seen_pages[i]).contains("nowhere near its season"):
			bloom_count += 1
			bloom_idx = i
		if str(seen_pages[i]).begins_with("Look at it, Oliver"):
			closing_idx = i
	check(bloom_count == 1, "Amelia notices a flower blooming out of season exactly once in the finale (%d)" % bloom_count)
	check(bloom_idx >= 0 and closing_idx > bloom_idx, "the out-of-season line comes before her closing lines")
	var world: Dictionary = save.state.world_state
	check(world.garden_sockets.size() == 3 and world.garden_decorated == true, "the third socket decorates the garden")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == before + 15, "Amelia's affinity rose by exactly 15")
	check(save.state.discovered_locations.has("greenhouse"), "the Community Garden is discovered")
	check(world.get("evt010_ready", false) == true, "evt010_ready is set")
	check(save.state.completed_missions.has("EV-MQ-002"), "the mission completes")
	check(garden._border_nodes.size() == garden.BORDER.size(), "the border is dressed with extra flowers and pots")
	check(garden._flower_nodes.size() == 3, "all three planted flowers stay")
	garden.interact_socket("2")
	await _frames(3)
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == before + 15, "a second try gives no more affinity")
	check(save.state.discovered_locations.count("greenhouse") == 1, "the Community Garden is listed once")
	check(not scene.scene_dialogue.is_open, "a second try says nothing more (the out-of-season line is not repeated)")
	_close(scene)
	scene = await _open()
	garden = _garden(scene)
	check(garden._flower_nodes.size() == 3 and garden._border_nodes.size() == garden.BORDER.size(), "the decorated garden is restored on re-entry")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == before + 15, "re-entry does not repeat the reward")

	print("A quit during the finale dialogue still completes the mission on the next entry")
	_close(scene)
	save.state.completed_missions.erase("EV-MQ-002")
	scene = await _open()
	check(save.state.completed_missions.has("EV-MQ-002"), "entering the scene completes the mission when decorated was saved")
	check(int(save.state.character_trust.get("amelia_bennett", 0)) == before + 15, "and the affinity is not given again")

	print("The spots can be walked to from the spawn")
	await _check_reach(scene)
	_close(scene)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _state(world: Dictionary, completed: Array) -> void:
	save.state = save.new_game_state()
	save.state.world_state = world.duplicate(true)
	save.state.completed_missions = completed.duplicate()
	if completed.has("M03"):
		save.state.cutscenes_viewed.append("CS-003")


func _open():
	var scene = load(SCENE).instantiate()
	root.add_child(scene)
	for i in 4:
		await process_frame
	return scene


func _close(scene) -> void:
	root.remove_child(scene)
	scene.free()


func _garden(scene):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/garden_quest.gd":
			return child
	return null


func _has(scene, id: String) -> bool:
	for item in scene.interactables:
		if item.id == id:
			return true
	return false


var _notices: Array = []
var _notices_while_open := false
var _once := {}


func _on_notice(text: String, scene) -> void:
	_notices.append(text)
	if scene.scene_dialogue.is_open:
		_notices_while_open = true


func check_once(message: String, condition: bool) -> void:
	if not condition:
		check(false, message)
	elif not _once.has(message):
		_once[message] = true
		check(true, message)


func _has_garden_socket(scene) -> bool:
	for item in scene.interactables:
		if str(item.id).begins_with("garden_socket_"):
			return true
	return false


func _has_garden_item(scene) -> bool:
	for item in scene.interactables:
		if str(item.id).begins_with("garden_"):
			return true
	return false


## Starts an action and keeps advancing its dialogue until it is finished.
func _drive(scene, action: Callable) -> void:
	action.call()
	var frames := 0
	while frames < MAX_FRAMES:
		await process_frame
		frames += 1
		if scene.scene_dialogue.is_open and frames % 4 == 0:
			scene.scene_dialogue.advance()
		if not _garden(scene)._busy and not scene.scene_dialogue.is_open:
			break
	await process_frame
	await process_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _solid_at(scene, point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collision_mask = scene.player.collision_mask
	return not scene.get_world_2d().direct_space_state.intersect_point(query, 1).is_empty()


func _check_reach(scene) -> void:
	var cols := int(ceil(scene.IMAGE_SIZE.x / STEP))
	var rows := int(ceil(scene.IMAGE_SIZE.y / STEP))
	var free := PackedByteArray()
	free.resize(cols * rows)
	var feet_collision: CollisionShape2D = null
	for child in scene.player.get_children():
		if child is CollisionShape2D:
			feet_collision = child
			break
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = feet_collision.shape
	query.collision_mask = scene.player.collision_mask
	query.exclude = [scene.player.get_rid()]
	var space: PhysicsDirectSpaceState2D = scene.get_world_2d().direct_space_state
	for row in rows:
		for col in cols:
			var feet := Vector2(col * STEP, row * STEP)
			if scene.GATE_RECT.has_point(feet):
				continue
			query.transform = Transform2D(feet_collision.rotation, feet + feet_collision.position)
			if space.intersect_shape(query, 1).is_empty():
				free[row * cols + col] = 1
	var reached := PackedByteArray()
	reached.resize(cols * rows)
	var queue: Array = []
	var start := Vector2i(int(round(scene.SPAWN_FROM_HOME.x / STEP)), int(round(scene.SPAWN_FROM_HOME.y / STEP)))
	queue.append(start.y * cols + start.x)
	reached[queue[0]] = 1
	var head := 0
	while head < queue.size():
		var index: int = queue[head]
		head += 1
		var col := index % cols
		var row: int = index / cols
		for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next_col: int = col + offset.x
			var next_row: int = row + offset.y
			if next_col < 0 or next_row < 0 or next_col >= cols or next_row >= rows:
				continue
			var next: int = next_row * cols + next_col
			if free[next] == 1 and reached[next] == 0:
				reached[next] = 1
				queue.append(next)
	check(reached[start.y * cols + start.x] == 1 and free[start.y * cols + start.x] == 1, "the spawn itself is walkable")
	var spots := {"the plot (where Oliver waters it)": Vector2(530, 652)}
	for socket in load("res://scripts/garden_quest.gd").SOCKETS:
		# A planted flower is solid: he gets to the lawn in front of it.
		spots["socket " + socket.id] = socket.pos + (Vector2(0, 40) if save.state.world_state.get("garden_sockets", []).has(socket.id) else Vector2.ZERO)
	for name in spots:
		var spot: Vector2 = spots[name]
		var index := int(round(spot.y / STEP)) * cols + int(round(spot.x / STEP))
		check(free[index] == 1 and reached[index] == 1, "%s can be walked to from the spawn" % name)
	# The path corridor stays clear: no socket or the plot lies on it.
	var corridor := Rect2(640, 430, 180, 410)
	check(not corridor.intersects(load("res://scripts/garden_quest.gd").PLOT_RECT), "the plot is clear of the path corridor")
	for socket in load("res://scripts/garden_quest.gd").SOCKETS:
		check(not corridor.has_point(socket.pos), "socket %s is clear of the path corridor" % socket.id)
