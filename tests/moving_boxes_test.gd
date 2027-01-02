extends SceneTree
## Moving in: Amelia asks once the house is looked round and the pets are met; the boxes and suitcases in the courtyard can be pushed with the
## mouse and the keys only after that; all six reach the front door; then, and only then, the "Our New Home" talk and the furnished house.
## With "-- <folder>" (and a window) it also saves pictures.

var _failed := 0
var _save
var _yard
var _boxes
var _out := ""


func check(good: bool, what: String) -> void:
	print("  ok   " if good else "  FAIL ", what)
	if not good:
		_failed += 1


func _initialize() -> void:
	await process_frame
	_save = root.get_node("SaveSystem")
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	Engine.time_scale = 3.0
	await _before_she_asks()
	await _she_asks()
	await _pushing()
	await _stuck()
	await _all_in()
	await _settled()
	print("%d CHECK(S) FAILED" % _failed if _failed else "all good")
	quit(1 if _failed else 0)


func _open(path: String, world: Dictionary) -> Node:
	if current_scene != null:
		current_scene.queue_free()
	_save.state = _save.new_game_state()
	_save.state.world_state.merge(world, true)
	var scene = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await physics_frame
	return scene


func _courtyard(world: Dictionary) -> void:
	world.merge({"opening_stage": "done", "house_task": "done", "talked_to": ["coco", "charlie"]})
	_yard = await _open("res://scenes/ExteriorHome.tscn", world)
	_boxes = _yard.get_node("MovingBoxes")
	if _out != "":
		root.size = Vector2i(1280, 720)


func _thing(id: String) -> Dictionary:
	for thing in _boxes.things:
		if thing.id == id:
			return thing
	return {}


func _mouse(pressed: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	event.global_position = at
	root.push_input(event, true)


## Takes a thing by its middle, leads it to a spot with the button down, and lets go once it is there, brought in, or out of time.
func _drag(id: String, to: Vector2, seconds := 14.0) -> void:
	var thing := _thing(id)
	var grip := Vector2(0, -14)
	_boxes.pointer = thing.node.position + grip
	var at: Vector2 = root.get_canvas_transform() * _boxes.pointer
	_mouse(true, at)
	_boxes.pointer = to + grip
	var left := seconds
	while left > 0.0 and _boxes.things.has(thing) and thing.node.position.distance_to(to) > 8.0:
		await physics_frame
		left -= 1.0 / 60.0
	_mouse(false, at + Vector2(60, 0))
	await physics_frame


func _shoot(name: String) -> void:
	if _out == "":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, name], 0.93)


func _before_she_asks() -> void:
	print("Before she asks")
	await _courtyard({"house_task": "active"})
	check(_boxes.things.is_empty(), "nothing stands in the courtyard before she has asked")
	await _courtyard({})
	check(_boxes.things.is_empty(), "nor when the house has been looked round")
	await _courtyard({"moving_asked": true})
	check(_boxes.things.size() == 6, "once she has, four boxes and two suitcases do")
	check(_boxes.things.filter(func(t): return t.picture.begins_with("box")).size() == 4, "four of them are boxes")
	for thing in _boxes.things:
		check(_boxes._thing_fits(thing, Vector2.ZERO), "the %s stands on free ground" % thing.id)


func _she_asks() -> void:
	print("Amelia asks")
	var world := {"opening_stage": "done", "house_task": "done", "talked_to": ["coco", "charlie"]}
	var house = await _open("res://scenes/HomeFloor1.tscn", world)
	var said: Array = []
	for i in 2400:
		await physics_frame
		if house.scene_dialogue.is_open:
			said.append([house.scene_dialogue._speaker, house.scene_dialogue._text_label.text])
			if said.size() == 1:
				await _shoot("asks")
			house.scene_dialogue.advance()
		if _save.state.world_state.get("moving_asked", false) and not house.scripted:
			break
	check(said.size() > 0 and said[0][0] == "Amelia" and said[0][1].contains("boxes"), "Amelia asks Oliver to bring the boxes in")
	check(_save.state.world_state.get("moving_asked", false) == true, "and that is remembered")
	for i in 90:
		await physics_frame
	check(not house.settled and not _save.state.cutscenes_viewed.has("CS-003"), "the house stays bare while the boxes are outside")
	check(house.get_node("AmeliaExplores").figure.visible, "she goes on looking round the house")
	var step: Dictionary = load("res://scripts/mission_tracker.gd").current_step()
	check(step.title == "Bring the boxes in", "the objective is the boxes")


func _pushing() -> void:
	print("Pushing")
	await _courtyard({"moving_asked": true})
	_yard.player.position = Vector2(748, 560)
	await _shoot("yard")
	var books: Vector2 = _thing("books").node.position
	await _drag("books", books + Vector2(-120, 0))
	check(_thing("books").node.position.distance_to(books + Vector2(-120, 0)) < 9.0, "a held box goes where the mouse points")
	check(_yard.player.position.x > _thing("books").node.position.x, "pushed from behind, from the right to go left")
	check(not _yard.scripted, "and he is free again when the button is let go")
	_boxes.pointer = Vector2(300, 600)
	_mouse(true, Vector2(300, 300))
	check(_yard.click_walker.is_walking() and _boxes.held.is_empty(), "a click on the lawn still walks there")
	_mouse(false, Vector2(300, 300))
	_yard.click_walker.cancel()
	# One click.
	var case: Vector2 = _thing("oliver_case").node.position
	_yard.player.position = case + Vector2(-80, 0)
	await physics_frame
	_boxes.pointer = case + Vector2(0, -14)
	_mouse(true, Vector2(400, 300))
	_mouse(false, Vector2(400, 300))
	for i in 260:
		await physics_frame
	check(absf(_thing("oliver_case").node.position.x - case.x - 58.0) < 6.0 and _boxes.held.is_empty(), "a single click gives it one push, away from him")
	# The keys.
	var small: Vector2 = _thing("keepsakes").node.position
	_yard.player.position = _boxes._side(_thing("keepsakes"), Vector2.DOWN) + Vector2(0, 12)
	Input.action_press("move_up")
	for i in 60:
		await physics_frame
	Input.action_release("move_up")
	check(_thing("keepsakes").node.position.y < small.y - 30.0, "with the keys he pushes what he walks against")
	# Out of a corner: against the crates by the shed.
	var corner := _thing("kitchen")
	corner.node.position = Vector2(482, 193)
	_yard.click_walker.invalidate()
	_yard.player.position = Vector2(480, 300)
	for i in 4:
		await physics_frame
	check(not _yard.click_walker.fits(_boxes._side(corner, Vector2.UP)), "(there is no room behind it in the corner)")
	await _drag("kitchen", Vector2(482, 283), 8.0)
	check(corner.node.position.distance_to(Vector2(482, 283)) < 9.0, "he pulls a box out of a corner")


## Puts a thing somewhere, with him beside it.
func _place(id: String, at: Vector2, him: Vector2) -> Dictionary:
	var thing := _thing(id)
	thing.node.position = at
	_yard.player.position = him
	_yard.click_walker.invalidate()
	for i in 6:
		await physics_frame
	return thing


func _shove(action: String, seconds: float) -> void:
	Input.action_press(action)
	for i in int(seconds * 60):
		await physics_frame
	Input.action_release(action)
	await physics_frame


func _stuck() -> void:
	print("Stuck")
	await _courtyard({"moving_asked": true})
	var sounds = root.get_node("MenuSounds")
	var notices: Array = []
	root.get_node("HudEvents").notification_requested.connect(func(text): notices.append(text))
	for thing in _boxes.things:
		var began := Time.get_ticks_usec()
		check(_boxes._has_way_to_door(thing, true) and _boxes._has_way_to_door(thing, false), "the %s can be got to the door from where it starts (%d ms)" % [thing.id, (Time.get_ticks_usec() - began) / 1000])
	# With the keys: on the patio, hard against the chair.
	var home := Vector2(520, 612)
	var thing: Dictionary = await _place("kitchen", Vector2(310, 577), Vector2(310, 615))
	await _shove("move_up", 0.7)
	check(thing.node.position.distance_to(home) > 100.0, "a short shove against the chair does not send it back")
	await _shove("move_up", 2.0)
	check(thing.node.position.distance_to(home) < 1.0, "shoved there with the keys, it goes back to where it started")
	check(notices.size() == 1 and sounds.last == "wrong", "with the sound of a mistake, and a word about it (%s, %s)" % [str(notices), sounds.last])
	check(_boxes._thing_fits(thing, Vector2.ZERO) and _boxes.things.size() == 6, "on free ground, and nothing else has changed")
	# Against something, but with a way out: it stays.
	thing = await _place("kitchen", Vector2(520, 520), Vector2(600, 620))
	await _drag("kitchen", Vector2(520, 560), 4.0)
	check(thing.node.position.distance_to(home) > 20.0 and notices.size() == 1, "a thing that can still be moved stays where it is put")
	# With the mouse: shut in on all sides by the other things.
	thing = await _place("keepsakes", Vector2(1000, 640), Vector2(900, 560))
	for row in [["books", Vector2(1000, 612)], ["oliver_case", Vector2(1000, 664)], ["glasses", Vector2(946, 652)], ["kitchen", Vector2(1062, 652)]]:
		_thing(row[0]).node.position = row[1]
	_yard.click_walker.invalidate()
	for i in 4:
		await physics_frame
	check(not _boxes._has_way_to_door(thing, true), "(shut in by the others there is no way out)")
	_boxes._take(thing, Vector2(400, 300))
	_boxes.pointer = Vector2(900, 540)
	for i in 150:
		await physics_frame
	_mouse(false, Vector2(460, 300))
	check(thing.node.position.distance_to(Vector2(858, 716)) < 1.0 and notices.size() == 2, "shut in, it goes back when he tries to lead it out with the mouse")
	check(not _yard.scripted and _boxes.held.is_empty(), "and he is free")
	# Its own place taken: as near as there is room.
	_thing("amelia_case").node.position = Vector2(858, 716)
	await physics_frame
	await physics_frame
	_boxes._send_back(thing)
	await physics_frame
	await physics_frame
	check(_boxes._thing_fits(thing, Vector2.ZERO) and thing.node.position.distance_to(Vector2(858, 716)) < 120.0, "when its place is taken it stands beside it")


func _all_in() -> void:
	print("All in")
	await _courtyard({"moving_asked": true})
	_yard.player.position = Vector2(748, 470)
	var order := ["glasses", "kitchen", "amelia_case", "keepsakes", "books", "oliver_case"]
	for i in order.size():
		var began := Time.get_ticks_msec()
		if i == 0 and _out != "":
			_watch()
		await _drag(order[i], Vector2(748, 372), 30.0)
		check(_thing(order[i]).is_empty() and _save.state.world_state.get("boxes_in", []).size() == i + 1, "the %s is in (%.1f s of play)" % [order[i], (Time.get_ticks_msec() - began) * 0.003])
		if i == 2:
			# Going away and coming back: what is in stays in.
			var world: Dictionary = _save.state.world_state.duplicate(true)
			await _courtyard(world)
			check(_boxes.things.size() == 3, "what is in stays in when he comes back")
			_yard.player.position = Vector2(748, 470)
	check(_save.state.world_state.get("boxes_moved", false) == true, "all six are in")
	for i in 120:
		await physics_frame
	check(_yard.scene_dialogue.is_open and _yard.scene_dialogue._speaker == "Oliver", "Oliver says it was the last one")
	await _shoot("last")
	_yard.scene_dialogue.advance()
	check(load("res://scripts/mission_tracker.gd").current_step().title == "Our new home", "the objective is the house again")


func _watch() -> void:
	for i in 8:
		await create_timer(1.1).timeout
		await _shoot("push_%d" % i)


func _settled() -> void:
	print("Then the house")
	check(load("res://scripts/moving_boxes.gd").are_outside() == false, "nothing is outside any more")
	var world: Dictionary = _save.state.world_state.duplicate(true)
	var house = await _open("res://scenes/HomeFloor1.tscn", world)
	for i in 4000:
		await physics_frame
		if house.scene_dialogue.is_open:
			house.scene_dialogue.advance()
		if house.settled and not house.scripted:
			break
	check(house.settled and _save.state.cutscenes_viewed.has("CS-003"), "the talk plays and the house is furnished")
	_yard = await _open("res://scenes/ExteriorHome.tscn", {"opening_stage": "done", "house_task": "done", "boxes_moved": true})
	check(_yard.get_node("MovingBoxes").things.is_empty(), "nothing stands in the courtyard any more")
	_save.state = _save.new_game_state()
	_save.state.cutscenes_viewed.append("CS-003")
	check(not load("res://scripts/moving_boxes.gd").are_outside(), "a save from before this mission, with the house furnished, does not get it")
