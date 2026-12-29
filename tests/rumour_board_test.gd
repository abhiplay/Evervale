extends SceneTree
## Checks the noticeboard's rumours and the cabin lead of A Name from the Past (EV-MQ-004): the everyday notices until
## the mission is on, then reads as a rumour board with four tagged rumours (fact, only a rumour, a tale), reading sets board_read and
## northern_trail_rumour once, and the cabin lead comes either from the elder (elder_cabin_told) or from Rose's Hale talk with the
## board read (the Oliver line, whichever comes second), first path wins, never twice. The rumour text never names Mara or the Witch.
## Run: Godot --headless --path . -s res://tests/rumour_board_test.gd

var failures: Array[String] = []
var save
var tracker
var notes: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	root.get_node("/root/HudEvents").notification_requested.connect(func(text: String): notes.append(text))

	print("The data")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rumours.json"))
	var rumours: Array = data.rumours
	check(rumours.size() == 4, "four rumours")
	var tags := {}
	var trail := 0
	var text_all := ""
	for rumour in rumours:
		tags[rumour.tag] = true
		check(data.tag_labels.has(rumour.tag), "tag %s has a label" % rumour.tag)
		if rumour.get("northern_trail", false):
			trail += 1
			check(String(rumour.text).contains("north") and String(rumour.text).contains("Arthur"), "the northern rumour names the trail and Arthur's cabin")
		text_all += String(rumour.text) + " "
	text_all += " ".join(data.oliver_lead)
	check(tags.has("fact") and tags.has("uncertain") and tags.has("superstition"), "all three tags are used")
	check(trail == 1, "exactly one northern trail rumour")
	check(not text_all.to_lower().contains("mara") and not text_all.to_lower().contains("witch") and not text_all.to_lower().contains("hollow"),
		"no Mara, Witch or Hollow in the text")

	print("Before the mission: the everyday notices")
	_state()
	save.state.completed_missions = ["M01", "M02", "M03", "EV-MQ-002"]
	tracker.update()
	var scene = await _open()
	check(tracker.active_mission() != "EV-MQ-004", "the mission is not on")
	var board = _board(scene)
	check(board.label == "Noticeboard" and data.everyday.size() == 4, "the everyday board, four notices")
	scene.nearby = board
	scene._do_action("noticeboard")
	await process_frame
	var view = scene.scene_dialogue.board
	check(scene.scene_dialogue.is_open and view != null and view.board.texture.resource_path.ends_with("everyday.webp"), "the board is seen up close")
	_fits(view, 4)
	scene.scene_dialogue.advance()
	await process_frame
	check(not scene.scene_dialogue.is_open and scene.scene_dialogue.board == null, "one press puts it away")
	check(not save.state.world_state.get("board_read", false), "and reading it changes nothing")
	_close(scene)

	print("The mission is on: a rumour board")
	_state()
	scene = await _open()
	check(tracker.active_mission() == "EV-MQ-004", "EV-MQ-004 is on")
	await process_frame
	board = _board(scene)
	check(board.get("action", "") == "noticeboard", "the board is an action interactable")
	var node = scene.get_node_or_null("RumourBoard")
	check(node != null, "the RumourBoard node is in the square")
	var lines: Array = node.rumour_lines()
	check(lines.size() == 4, "four lines")
	check(String(lines[0]).begins_with("(a fact)") and String(lines[1]).begins_with("(only a rumour)") and String(lines[3]).begins_with("(a tale)"),
		"each shows its tag")
	var world: Dictionary = save.state.world_state
	node.read()
	check(scene.scene_dialogue.board != null and scene.scene_dialogue.board.board.texture.resource_path.ends_with("plain.webp"), "the rumours are pinned on the board")
	await process_frame
	_fits(scene.scene_dialogue.board, 4)
	await _pump(scene, func(): return not node._busy and world.get("board_read", false) == true)
	check(world.get("board_read", false) == true and world.get("northern_trail_rumour", false) == true, "board_read and northern_trail_rumour are set")
	check(world.get("cabin_lead_known", false) != true, "no cabin lead from the board alone")
	check(tracker.current_step().get("title", "") != "Look at the village noticeboard", "the objective moves past the board")
	node.read()
	await _pump(scene, func(): return not node._busy)
	check(not notes.has(node.LEAD_NOTICE), "no lead notice yet")

	print("Path b: Rose's Hale talk, with the board already read, gives the lead with Oliver's line (once)")
	world["rose_hale_told"] = true
	await _pump(scene, func(): return world.get("cabin_lead_known", false) == true and not node._busy)
	check(world.get("cabin_lead_known", false) == true, "cabin_lead_known is set")
	check(notes.count(node.LEAD_NOTICE) == 1, "the map note appears once")
	for i in 20:
		await _pump(scene, func(): return false, 3)
	check(notes.count(node.LEAD_NOTICE) == 1, "and not again")
	check(not world.get("elder_cabin_told", false), "the elder's flag is untouched")
	_close(scene)

	print("Path b the other way round: Rose first, then the board")
	_state()
	world = save.state.world_state
	world["rose_hale_told"] = true
	scene = await _open()
	node = scene.get_node("RumourBoard")
	await process_frame
	await _pump(scene, func(): return false, 5)
	check(world.get("cabin_lead_known", false) != true, "Rose alone gives nothing")
	node.read()
	await _pump(scene, func(): return world.get("cabin_lead_known", false) == true and not node._busy, 120)
	check(world.get("cabin_lead_known", false) == true, "the board read second sets the lead")
	check(notes.count(node.LEAD_NOTICE) == 1, "one map note")
	_close(scene)

	print("Path a: the elder's flag gives the lead without the board")
	_state()
	world = save.state.world_state
	world["elder_cabin_told"] = true
	scene = await _open()
	node = scene.get_node("RumourBoard")
	await _pump(scene, func(): return world.get("cabin_lead_known", false) == true and not node._busy)
	check(world.get("cabin_lead_known", false) == true, "elder_cabin_told sets cabin_lead_known")
	check(notes.count(node.LEAD_NOTICE) == 1, "one map note")
	world["rose_hale_told"] = true
	node.read()
	await _pump(scene, func(): return not node._busy)
	check(notes.count(node.LEAD_NOTICE) == 1, "the second path adds no second note")
	_close(scene)

	print("After a reload the lead is kept and nothing repeats")
	scene = await _open()
	node = scene.get_node("RumourBoard")
	await _pump(scene, func(): return false, 10)
	check(notes.count(node.LEAD_NOTICE) == 1, "no new note on reload")
	_close(scene)

	print("")
	if failures.is_empty():
		print("RUMOUR BOARD OK")
		quit(0)
	else:
		print("RUMOUR BOARD FAILED: %d" % failures.size())
		quit(1)


## Every notice's words stay on its parchment.
func _fits(view, wanted: int) -> void:
	var notices: Array = view.board.get_children()
	var spots: Array = view.BESIDE if view.board.texture.resource_path.ends_with("everyday.webp") else view.PLAIN
	check(notices.size() == wanted, "%d notices" % wanted)
	for i in notices.size():
		var room: Vector2 = spots[i].size * view.board.size
		check(notices[i].size.x <= room.x + 0.5 and notices[i].size.y <= room.y + 0.5, "notice %d fits its parchment (%s in %s)" % [i + 1, notices[i].size, room])


func _state() -> void:
	save.state = save.new_game_state()
	var w: Dictionary = save.state.world_state
	w["opening_stage"] = "done"
	w["house_task"] = "done"
	w["talked_to"] = ["coco", "charlie", "henry_collins"]
	w["visited_scenes"] = ["cafe"]
	w["cafe_welcome_done"] = true
	save.state.cutscenes_viewed = ["CS-003"]
	save.state.completed_missions = ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003"]
	notes.clear()
	tracker.update()


func _board(scene) -> Dictionary:
	for item in scene.interactables:
		if item.id == "noticeboard":
			return item
	return {}


func _open():
	save.state.pending_spawn = "from_map"
	var scene = load("res://scenes/TownSquare.tscn").instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	return scene


func _close(scene) -> void:
	if scene.scene_dialogue.is_open:
		scene.scene_dialogue.advance()
	scene.get_parent().remove_child(scene)
	scene.free()


func _pump(scene, until: Callable, frames: int = 60) -> bool:
	for i in frames:
		if scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		await process_frame
		if until.call():
			return true
	return until.call()
