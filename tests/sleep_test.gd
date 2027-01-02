extends SceneTree
## Sleep and the morning request (EV-MQ-002): no bed until the house is settled (CS-003); the bed is reachable from the stairs
## in the furnished room; sleeping adds a day, saves and re-reads the missions; Amelia's garden request is made once, only
## while A Garden of Our Own is on and the plot is watered; a second sleep gives the plain line; the objective moves from
## "Get some rest" to "Ask around in town". Run: Godot --headless --path . -s res://tests/sleep_test.gd

const ROOM := "res://scenes/BedroomUpstairs.tscn"
const MASK := "res://data/walkmasks/bedroom_upstairs_furnished.png"

var failures: Array[String] = []
var save
var spoken: Array = []
var mt


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	mt = load("res://scripts/mission_tracker.gd")
	check(save.save_path == save.TEST_SAVE_PATH, "the test saves to the test save file")

	print("Before the house is settled")
	_state(false)
	var room = await _open()
	check(_bed(room).is_empty(), "there is no bed")
	_close(room)

	print("After the house is settled")
	_state(true)
	room = await _open()
	var bed: Dictionary = _bed(room)
	check(not bed.is_empty() and bed.label == "Sleep" and bed.action == "sleep", "the bed offers Sleep")
	check(_reachable(room), "the bed is reachable on foot from the stairs")
	room.player.position = bed.pos
	await _until(func(): return room.nearby.get("id", "") == "bed", 30)
	check(room.nearby.get("id", "") == "bed", "standing at the bed makes it the nearby interaction")

	print("First night: the garden request")
	_listen(room)
	check(mt.active_mission() == "EV-MQ-002", "A Garden of Our Own is on")
	var day_before: int = save.state.day
	save.state.world_state["garden_plot_watered"] = true
	mt.update()
	check(mt.current_step().get("title", "") == "Get some rest", "the objective is 'Get some rest'")
	room.sleep()
	await _frames(2)
	var rects := _overlays(room)
	check(rects.size() == 2, "the night and morning overlays are in place while sleeping")
	check(rects.size() == 2 and rects.all(func(r): return r.material is CanvasItemMaterial and r.material.blend_mode == CanvasItemMaterial.BLEND_MODE_MUL and r.mouse_filter == Control.MOUSE_FILTER_IGNORE), "they multiply and ignore the mouse")
	check(rects.size() == 2 and rects[0].texture.resource_path.ends_with("overlay_night.png") and rects[1].texture.resource_path.ends_with("overlay_morning.png"), "they use the night and morning pictures")
	check(room.scripted, "input is blocked while sleeping")
	check(await _until(func(): return not spoken.is_empty(), 1500), "Amelia speaks in the morning")
	check(save.state.day == day_before + 1, "the day went up by one")
	check(_saved_day() == day_before + 1, "the game was saved with the new day")
	check(save.state.world_state.get("garden_quest_given", false) == true, "garden_quest_given is set")
	check(room.fade.modulate.a < 0.01, "the screen has faded back in")
	var said := str(spoken[0].lines)
	check(spoken[0].speaker == "Amelia" and said.contains("wildflower") and said.contains("watering can"), "she asks for wildflowers and the watering can")
	check(said.contains("someone in town") and not said.contains("Henry"), "she thinks someone in town may know, and names nobody")
	await _finish(room)
	check(not room.scripted, "input is free again")
	await _until(func(): return _overlays(room).is_empty(), 400)
	check(_overlays(room).is_empty(), "the overlays are freed after the morning glow")
	check(mt.current_step().get("title", "") == "Ask around in town", "the objective moved to 'Ask around in town'")

	print("Second night: a plain morning, no repeat")
	spoken.clear()
	var day_two: int = save.state.day
	room.sleep()
	await _frames(2)
	check(await _until(func(): return not spoken.is_empty(), 1500), "Amelia speaks again")
	await _finish(room)
	check(save.state.day == day_two + 1, "sleeping again only adds a day")
	check(spoken.size() == 1 and not str(spoken[0].lines).contains("wildflower"), "the request is not repeated")
	check(mt.current_step().get("title", "") == "Ask around in town", "the quest state is unchanged")
	_close(room)

	print("Sleeping before the plot is watered")
	_state(true)
	room = await _open()
	_listen(room)
	room.sleep()
	await _frames(2)
	check(await _until(func(): return not spoken.is_empty(), 1500), "Amelia speaks")
	await _finish(room)
	check(save.state.day == 2, "the day went up")
	check(not save.state.world_state.get("garden_quest_given", false), "no request yet, the plot is not watered")
	check(not str(spoken[0].lines).contains("wildflower"), "she says a plain good morning")
	check(mt.current_step().get("title", "") == "Water the garden plot", "the objective is still to water the plot")
	_close(room)

	print("Mashing E through the morning line: one night only")
	_state(true)
	room = await _open()
	_listen(room)
	room.player.position = room.BED_POSITION
	await _frames(2)
	var start_day: int = save.state.day
	await _press(room)
	check(await _until(func(): return room.scripted, 10), "the first press starts the night")
	check(await _until(func(): return room.scene_dialogue.is_open, 1500), "the morning line opens")
	# Mash: every press advances the line; the one that closes it and any quick repeats must not sleep again.
	for i in 8:
		await _press(room)
		await process_frame
	check(not room.scene_dialogue.is_open and not room.scripted, "the line is closed and input is free")
	await _frames(30)
	check(not room.scripted, "no second night started")
	check(save.state.day == start_day + 1, "the day went up by one only")
	check(spoken.size() == 1, "Amelia spoke once")
	await create_timer(room.BED_COOLDOWN_SECONDS + 0.2).timeout
	await _press(room)
	check(await _until(func(): return room.scripted, 10), "a deliberate later press sleeps again")
	await _finish(room)
	check(save.state.day == start_day + 2, "that was a second night")
	_close(room)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _state(settled: bool) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["house_task"] = "done"
	save.state.world_state["garden_asked"] = true
	save.state.completed_missions = ["M01", "M02", "M03"]
	if settled:
		save.state.cutscenes_viewed.append("CS-003")
	if FileAccess.file_exists(save.save_path):
		DirAccess.remove_absolute(save.save_path)


## One real E press through the room's input handling.
func _press(room) -> void:
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	room._unhandled_input(event)
	await process_frame


func _overlays(room) -> Array:
	var found: Array = []
	for rect in room.fade.get_parent().get_children():
		if rect is TextureRect and not rect.is_queued_for_deletion():
			found.append(rect)
	return found


func _bed(room) -> Dictionary:
	for item in room.interactables:
		if item.get("id", "") == "bed":
			return item
	return {}


## Records what is said instead of waiting for a click: each say() is logged and dismissed by advancing its lines.
func _listen(room) -> void:
	spoken.clear()
	room.scene_dialogue.talk_changed.connect(func(open: bool):
		if open:
			spoken.append({"speaker": room.scene_dialogue._speaker, "lines": room.scene_dialogue._queue.duplicate(true)})
	)


## Advances any open lines until the sleep sequence has ended.
func _finish(room) -> void:
	for i in 900:
		if not room.scripted:
			return
		if room.scene_dialogue.is_open:
			room.scene_dialogue.advance()
		await process_frame


func _saved_day() -> int:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(save.save_path))
	if parsed is Dictionary:
		var state = parsed.get("state", parsed)
		return int(state.get("day", -1))
	return -1


## A flood fill over the furnished walk mask, from the stairs' spawn to the bed's spot, on a coarse grid.
func _reachable(room) -> bool:
	var image: Image = (load(MASK) as Texture2D).get_image()
	var step := 6
	var start := Vector2i(room.SPAWN_DEFAULT) / step
	var goal := Vector2i(room.BED_POSITION) / step
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		if cell == goal:
			return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = cell + d
			var p := next * step
			if seen.has(next) or p.x < 0 or p.y < 0 or p.x >= image.get_width() or p.y >= image.get_height():
				continue
			if image.get_pixelv(p).a > 0.5:
				continue
			seen[next] = true
			queue.append(next)
	return false


func _open() -> Node:
	var scene: Node = load(ROOM).instantiate()
	root.add_child(scene)
	await _frames(3)
	return scene


func _close(scene: Node) -> void:
	scene.get_parent().remove_child(scene)
	scene.free()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _until(condition: Callable, frames: int) -> bool:
	for i in frames:
		if condition.call():
			return true
		await process_frame
	return condition.call()
