extends SceneTree
## Checks the pictures on the puzzle tiles (scripts/ui/symbol_puzzle.gd, scripts/ui/puzzle_glyphs.gd): every symbol of every puzzle in
## data/puzzles.json has a drawing or a photograph, only an unknown id is the plain square, and the photographs keep their shape.
## In a window it also solves both cabin puzzles with real mouse clicks (a headless run does not route clicks to controls).
## Run: Godot --headless --path . -s res://tests/puzzle_tiles_test.gd      (and once without --headless)

var failures: Array[String] = []
var save
var events
var screen


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


## What draw_symbol says about an id, asked from inside a real draw call.
func _drawn(id: String) -> bool:
	var answers := []
	var canvas := Control.new()
	root.add_child(canvas)
	canvas.draw.connect(func(): answers.append(screen.draw_symbol(canvas, id, Rect2(0, 0, 60, 60), Color.WHITE)))
	canvas.queue_redraw()
	for i in 2:
		await process_frame
	canvas.queue_free()
	return answers == [true]


func _click(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = at
		event.global_position = at
		root.push_input(event, true)
		await process_frame
	await process_frame


func _click_symbol(id: String) -> void:
	await _click(screen._symbol_buttons[screen._def.symbols.find(id)])


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	events = root.get_node("/root/HudEvents")
	screen = root.get_node("/root/Hud").puzzle_screen
	save.save_path = "user://puzzle_tiles_test.json"
	save.state = save.new_game_state()
	var P = load("res://scripts/puzzle.gd")

	print("Every tile has a picture")
	var puzzles: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/puzzles.json")).puzzles
	var seen := {}
	for puzzle in puzzles:
		var blank := []
		for id in puzzle.symbols:
			seen[id] = true
			if not ResourceLoader.exists(str(puzzle.get("pictures", {}).get(id, ""))) and screen._photo(id) == null and not await _drawn(id):
				blank.append(id)
		check(blank.is_empty(), "%s: no blank tile %s" % [puzzle.id, blank if blank else ""])
	check(seen.size() >= 33, "all the symbols were looked at (%d)" % seen.size())
	check(not await _drawn("no_such_mark"), "an unknown id is the plain square")

	print("The photographs")
	var evidence: Dictionary = root.get_node("/root/GameData").evidence
	for id in ["ph01", "ph02", "ph03", "ph04", "ph05"]:
		var image: Image = (load(evidence["EV-PH-" + id.right(2)].front) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		var used := Vector2(image.get_used_rect().size)
		var tile: Texture2D = screen._photo(id)
		check(absf(tile.get_size().aspect() - used.aspect()) < 0.02 and tile == screen._photo(id), "%s keeps its shape and is made once" % id)
	check(screen._photo("leaf") == null and screen._photo("ph99") == null, "nothing else is taken for a photograph")

	if DisplayServer.get_name() == "headless":
		print("The mouse: skipped, it needs a window")
	else:
		print("The mouse, in the cabin")
		save.state.world_state["opening_stage"] = "done"
		save.state.completed_missions = ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005"]
		save.state.world_state["cabin_door_opened"] = true
		save.state.pending_spawn = "from_W06"
		var room = load("res://scenes/HaleCabinInterior.tscn").instantiate()
		room.dry_run = true
		root.add_child(room)
		current_scene = room
		for i in 10:
			await process_frame
		var stood: Vector2 = room.player.position
		for puzzle_id in ["EV-PZ-002", "EV-PZ-003"]:
			events.puzzle_requested.emit(puzzle_id)
			for i in 4:
				await process_frame
			var answer: Array = screen._def.answer
			await _click_symbol(answer[1])
			check(screen._slots[0] == answer[1], "%s: a click places a tile" % puzzle_id)
			await _click(screen._slot_buttons[0])
			check(screen._slots[0] == "", "%s: a click on the slot takes it back" % puzzle_id)
			for id in answer:
				await _click_symbol(id)
			check(screen._slots == answer, "%s: the tiles went in in the order clicked" % puzzle_id)
			await _click(screen._try_button)
			check(P.solved(puzzle_id) and not screen.visible, "%s: Try solves it" % puzzle_id)
			await create_timer(0.4).timeout
		check(room.player.position == stood, "Oliver did not walk towards the clicks")
		room.queue_free()
		await process_frame

	save.state = save.new_game_state()
	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
