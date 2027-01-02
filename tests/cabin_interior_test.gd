extends SceneTree
## Inside the Hale cabin (scenes/HaleCabinInterior.tscn, scripts/hale_cabin_interior.gd): the floor and its solids, walking to
## every place with Oliver's real feet, his size beside the door, what each place does and gives, once each, in any order, the
## hook for the evidence board, and the way out. Run: Godot --headless --path . -s res://tests/cabin_interior_test.gd

const BEFORE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005"]
const DOOR_HEIGHT := 130.0

var failures: Array[String] = []
var save
var tracker
var events
var P
var puzzles: Array[String] = []
var views: Array[String] = []
var notes: Array[String] = []


## Stands in for the evidence board (EV-MQ-011).
class BoardStub extends Node:
	var used: Array[String] = []

	func act(action: String) -> String:
		if not action.begins_with("board:"):
			return ""
		used.append(action)
		return "laid"


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _state(completed: Array, flags: Array = [], items: Array = []) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.completed_missions = completed.duplicate()
	for flag in ["cabin_door_opened"] + flags:
		save.state.world_state[flag] = true
	for id in ["trail_cache_key"] + items:
		save.state.inventory[id] = 1
	tracker.update()
	notes.clear()
	puzzles.clear()
	views.clear()


func _open():
	save.state.pending_spawn = "from_W06"
	var scene = load("res://scenes/HaleCabinInterior.tscn").instantiate()
	scene.dry_run = true
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await physics_frame
	return scene


func _close(scene) -> void:
	scene.queue_free()
	await process_frame


func _item(scene, id: String) -> Dictionary:
	for item in scene.interactables:
		if item.id == id:
			return item
	return {}


func _dismiss(scene) -> void:
	for i in 40:
		if not scene.scene_dialogue.is_open:
			break
		scene.scene_dialogue.advance()


## Closes whatever screen the HUD opened (the puzzle, the notebook).
func _close_screens() -> void:
	var hud = root.get_node("/root/Hud")
	if hud.puzzle_screen.visible:
		hud.puzzle_screen.hide_puzzle()
	for i in 12:
		if not hud.viewer.visible:
			break
		hud.viewer.close()
		await process_frame
	events.screen_open = false
	await process_frame


func _flag(key: String) -> bool:
	return save.state.world_state.get(key, false) == true


## True when Oliver's feet collision fits at the point.
func _stands(scene, point: Vector2) -> bool:
	var feet: CollisionShape2D = null
	for child in scene.player.get_children():
		if child is CollisionShape2D:
			feet = child
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = feet.shape
	query.transform = Transform2D(feet.rotation, point + feet.position)
	query.exclude = [scene.player.get_rid()]
	return scene.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _walk(scene, target: Vector2) -> bool:
	if not scene.click_walker.go_to(target):
		return scene.player.position.distance_to(target) <= 12.0
	for i in 600:
		if not scene.click_walker.is_walking():
			break
		await physics_frame
	return scene.player.position.distance_to(target) <= 12.0


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	events = root.get_node("/root/HudEvents")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	events.puzzle_requested.connect(func(id: String): puzzles.append(id))
	events.item_view_requested.connect(func(id: String): views.append(id))
	events.notification_requested.connect(func(text: String): notes.append(text))

	print("The room")
	# No mission is on here, so nothing speaks while he walks about.
	_state(BEFORE.slice(0, 6))
	var s = await _open()
	check(s.player.position == Vector2(755, 668) and _stands(s, s.player.position), "he arrives just inside the door, on open floor")
	check(not s.EXITS[0].rect.has_point(s.player.position), "and not in the way out")
	for point in [[400, 780], [1100, 780], [600, 220], [1250, 120], [1105, 520], [330, 860], [1150, 860], [1000, 300],
			[757, 440], [757, 500], [700, 590], [820, 590], [1360, 200], [1360, 350], [1455, 300], [285, 400], [395, 340], [610, 325], [853, 330],
			[1290, 620], [1430, 620], [1300, 500], [205, 715], [1465, 715], [505, 330]]:
		check(not _stands(s, Vector2(point[0], point[1])), "solid at %s" % str(point))
	for point in [[755, 760], [415, 560], [1205, 320], [1050, 400], [1160, 680], [760, 420], [560, 480]]:
		check(_stands(s, Vector2(point[0], point[1])), "open floor at %s" % str(point))
	var height: float = 493.0 * s.PLAYER_SCALE * load("res://scripts/player_character.gd").SIZE
	check(height / DOOR_HEIGHT >= 0.75 and height / DOOR_HEIGHT <= 0.9, "Oliver is %d%% of the door's height" % roundi(100.0 * height / DOOR_HEIGHT))
	events.set_walk_speed("sonic")
	for id in s.SPOTS:
		check(_stands(s, s.SPOTS[id].pos), "%s has open floor before it" % id)
		check(await _walk(s, s.SPOTS[id].pos), "he walks to %s (%s)" % [id, s.player.position])
		s._update_nearby()
		check(s.nearby.get("id", "") == id, "and it is the one he would use there")
		check(s.click_target(s.SPOTS[id].ring) == {"pos": s.SPOTS[id].pos, "interact": true}, "a click on the thing itself goes there")
		check(s._label_of(id).length() <= 20, "its label fits the prompt")
	for spot in {"the bed room": Vector2(1205, 320), "the kitchen nook": Vector2(1160, 672), "the rug": Vector2(415, 560)}.values():
		check(await _walk(s, spot), "he walks to %s" % spot)
	events.set_walk_speed("normal")
	var places: Array = s.SPOTS.values().map(func(spot): return spot.pos)
	check(places.all(func(pos): return places.count(pos) == 1), "no two places share a spot")
	check(s.LABELS.values().all(func(label): return label.length() <= 20), "every label fits the prompt")
	for id in s.SPOTS:
		check(s.state_of(id) == "look", "before the mission %s is only looked at" % id)
	await _close(s)

	print("The Cabin on the Map, the mantel first")
	_state(BEFORE)
	s = await _open()
	check(tracker.active_mission() == "EV-MQ-006" and s._rings.size() == 4, "the mission is on and four places have rings")
	check(s.act("cabin:mantel") == "photos" and _flag("cabin_photos_taken"), "the photographs are looked at")
	check(s.PHOTOS.all(func(id): return save.state.evidence.has(id)), "all four are in the journal")
	check(s.scripted and s.scene_dialogue.is_open, "the talk holds the scene")
	s.player.position = s.WINDOW_TRIGGER
	s._tick()
	check(not _flag("cabin_reflection_seen"), "the window waits for the talk to end")
	_dismiss(s)
	check(not s.scripted, "the scene is free again")
	s.player.position = Vector2(395, 390)
	s._tick()
	check(not _flag("cabin_reflection_seen"), "away from the window nothing shows")
	s.player.position = s.WINDOW_TRIGGER
	s._tick()
	check(_flag("cabin_reflection_seen") and s.scripted, "near the window the glass shows her")
	check(save.state.cutscenes_viewed.has("CS-011"), "and the scene is recorded")
	var clearest := 0.0
	var until := Time.get_ticks_msec() + 15000
	while not s.scene_dialogue.is_open and Time.get_ticks_msec() < until:
		clearest = maxf(clearest, s.in_glass)
		await process_frame
	check(clearest > 0.95 and s.in_glass < 0.01 and s.camera.follow == s.player, "the two are seen in the glass, then gone, and the view is back")
	check(s.scene_dialogue.is_open, "Amelia has seen them too")
	_dismiss(s)
	s._tick()
	check(not s.scene_dialogue.is_open, "only once")
	for entry in [["cabin:chest", "cabin_cabinet_seen"], ["cabin:clock", "cabin_clock_seen"], ["cabin:study", "cabin_study_seen"]]:
		check(not _flag(entry[1]), "%s is not set yet" % entry[1])
		s.act(entry[0])
		check(_flag(entry[1]), "%s sets it" % entry[0])
		_dismiss(s)
	check(save.state.completed_missions.has("EV-MQ-006"), "every place seen, in any order, completes the mission")
	check(_flag("cabin_hub_open") and _flag("cabin_hub_rewarded"), "the cabin is a place to come back to")
	check(puzzles.is_empty() and views.is_empty(), "no puzzle and no reading yet")

	print("Five Moments")
	check(tracker.active_mission() == "EV-MQ-007", "it is on")
	s.act("cabin:chest")
	check(not _flag("cabinet_opened"), "the cabinet is still locked")
	_dismiss(s)
	s.act("cabin:mantel")
	check(puzzles == ["EV-PZ-002"], "the mantel opens the photograph puzzle")
	P.attempt("EV-PZ-002", ["ph01", "ph02", "ph03", "ph04", "ph05"])
	s._tick()
	check(not _flag("cabin_key_found"), "the key waits while the puzzle screen is open")
	await _close_screens()
	s._tick()
	check(_flag("cabin_key_found") and int(save.state.inventory.get("cabinet_key", 0)) == 1, "solved: the key is found")
	_dismiss(s)
	s._tick()
	check(int(save.state.inventory.cabinet_key) == 1 and not s.scene_dialogue.is_open, "once")
	check(s.act("cabin:chest") == "open", "the key opens the cabinet")
	check(int(save.state.inventory.get("silas_notebook", 0)) == 1 and save.state.collected_clues.has("EV-CL-005"), "the notebook and its clue")
	_dismiss(s)
	check(s.act("cabin:chest") == "look" and int(save.state.inventory.silas_notebook) == 1, "opening it again gives nothing more")
	_dismiss(s)

	print("What Silas Hid")
	check(tracker.active_mission() == "EV-MQ-008", "it is on")
	save.state.world_state["silas_confronted"] = true # the talk at the College: tests/silas_test.gd
	s._tick()
	check(_item(s, "cabin_table").label == "The notebook", "the table offers the notebook")
	s._do_action(_item(s, "cabin_table").action)
	check(views == ["silas_notebook"] and save.state.opened_items.get("silas_notebook", false) == true, "it opens, and counts as read")
	await _close_screens()
	s._tick()
	check(s.scene_dialogue.is_open, "Amelia speaks once it is closed")
	_dismiss(s)
	s.act("cabin:study")
	await _close_screens()
	s._tick()
	check(not s.scene_dialogue.is_open, "but not the second time")
	s.act("cabin:clock")
	check(puzzles == ["EV-PZ-002", "EV-PZ-003"], "the clock opens its puzzle")
	P.attempt("EV-PZ-003", ["h9", "m15"])
	await _close_screens()
	s._tick()
	check(not _flag("cabin_clock_opened") and _item(s, "cabin_clock").label == "Open the clock", "set right, it can be opened")
	notes.clear()
	s.act("cabin:clock")
	check(int(save.state.inventory.get("letter_unsent", 0)) == 1 and save.state.collected_clues.has("EV-CL-006"), "the letter and its clue")
	check(save.state.completed_missions.has("EV-MQ-008"), "the mission is complete")
	for flag in ["woodland_deep_open", "bridge_route_known", "storm_date_known", "silas_hid_rewarded"]:
		check(_flag(flag), "%s is set" % flag)
	check(notes.count(s.NOTICE_TRAILS) == 1, "one map note")
	_dismiss(s)
	s._tick()
	check(notes.count(s.NOTICE_TRAILS) == 1 and s._rings.is_empty(), "nothing is left to do, and nothing repeats")
	for id in s.SPOTS:
		s._do_action(_item(s, id).action)
		await _close_screens()
		_dismiss(s)
	check(["cabinet_key", "silas_notebook", "letter_unsent"].all(func(id): return int(save.state.inventory[id]) == 1), "using everything again gives nothing")

	print("The way out")
	s.player.position = Vector2(755, 700)
	Input.action_press("move_down")
	for i in 60:
		await physics_frame
		if not s.last_go_to.is_empty():
			break
	Input.action_release("move_down")
	check(s.last_go_to == {"scene": "res://scenes/woodland/W06.tscn", "spawn": "from_cabin"}, "walking into the door leads out to W06 (%s)" % s.last_go_to)
	await _close(s)

	print("A save made in the middle of a grant")
	_state(BEFORE + ["EV-MQ-006", "EV-MQ-007"], ["cabin_photos_taken", "cabin_key_found", "cabinet_opened"])
	s = await _open()
	check(["cabinet_key", "silas_notebook"].all(func(id): return int(save.state.inventory.get(id, 0)) == 1), "the missing items are given again")
	check(save.state.collected_clues.has("EV-CL-005") and s.PHOTOS.all(func(id): return save.state.evidence.has(id)), "and the clue and photographs")
	await _close(s)

	print("What Silas Hid, the clock first and the notebook from the inventory")
	_state(BEFORE + ["EV-MQ-006", "EV-MQ-007"], ["cabin_key_found", "cabinet_opened", "silas_confronted"], ["cabinet_key", "silas_notebook"])
	save.state.collected_clues.append("EV-CL-005")
	s = await _open()
	P.attempt("EV-PZ-003", ["h9", "m15"])
	s._tick()
	s.act("cabin:clock")
	_dismiss(s)
	check(save.state.inventory.has("letter_unsent") and tracker.active_mission() == "EV-MQ-008", "the letter is out, the notebook still unread")
	events.item_view_requested.emit("silas_notebook")
	check(save.state.opened_items.get("silas_notebook", false) == true, "reading it from the inventory counts")
	check(save.state.completed_missions.has("EV-MQ-008") and _flag("woodland_deep_open"), "and completes the mission")
	await _close_screens()
	s._tick()
	check(not s.scene_dialogue.is_open, "nobody points at a clock already open")
	await _close(s)

	print("The lantern and the evidence board (EV-MQ-011)")
	_state(BEFORE + ["EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010"], [], ["silas_notebook"])
	save.state.opened_items["silas_notebook"] = true
	s = await _open()
	check(tracker.active_mission() == "EV-MQ-011", "Remember Evervale is on")
	check(s.act("cabin:mantel") == "look" and not save.state.inventory.has("lantern"), "the lantern waits for the evidence")
	_dismiss(s)
	# The real board (connection_board.gd, connection_board_test) makes room for the stand-in.
	for child in s.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/connection_board.gd":
			child.free()
	var stub := BoardStub.new()
	s.add_child(stub)
	_item(s, "cabin_table")["action"] = "board:lay"
	_item(s, "cabin_table")["label"] = "Lay out the evidence"
	s._tick()
	check(_item(s, "cabin_table").action == "board:lay" and _item(s, "cabin_table").label == "Lay out the evidence", "a table taken by the board is left alone")
	s._do_action("board:lay")
	check(stub.used == ["board:lay"], "its action goes to the board")
	_item(s, "cabin_table")["action"] = "cabin:study"
	s._tick()
	check(_item(s, "cabin_table").label == "The notebook", "and the table is its own again afterwards")
	save.state.world_state["evflag_090_truth_understood"] = true
	check(s.act("cabin:mantel") == "lantern" and int(save.state.inventory.get("lantern", 0)) == 1, "then the lantern can be taken")
	_dismiss(s)
	check(s.act("cabin:mantel") == "look" and int(save.state.inventory.lantern) == 1, "once")
	_dismiss(s)
	await _close(s)

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
