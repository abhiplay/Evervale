extends SceneTree
## Checks the symbol puzzle screen (scripts/ui/symbol_puzzle.gd): it opens through HudEvents.puzzle_requested (on the HUD), holds
## screen_open, 1/2/3 pick symbols into the next slot, Backspace clears the last, mouse clicks fill and clear, Enter tries and
## shows "n of 3 in place", Esc closes, a solved lock closes, a solved puzzle re-opens in its solved state, draw_symbol is static.
## Run: Godot --headless --path . -s res://tests/symbol_puzzle_test.gd

var failures: Array[String] = []
var save
var events
var screen


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _key(code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	screen._input(e)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	events = root.get_node("/root/HudEvents")
	save.state = save.new_game_state()
	var notes: Array[String] = []
	events.notification_requested.connect(func(t: String): notes.append(t))

	print("On the HUD")
	var hud = root.get_node("/root/Hud")
	check(hud.puzzle_screen != null, "the HUD has the puzzle screen")
	screen = hud.puzzle_screen
	events.puzzle_requested.emit("EV-PZ-001")
	await process_frame
	check(screen.visible and events.screen_open, "puzzle_requested opens it and sets screen_open")
	_key(KEY_ESCAPE)
	check(not screen.visible and not events.screen_open, "Esc closes it and clears screen_open")
	events.puzzle_requested.emit("nope")
	check(not screen.visible, "an unknown puzzle does not open")

	print("Keyboard")
	events.puzzle_requested.emit("EV-PZ-001")
	await process_frame
	check(screen._slots == ["", "", ""], "three empty slots")
	_key(KEY_1)
	check(screen._slots == ["lens", "", ""], "1 puts the first symbol (lens) in slot 1")
	_key(KEY_1)
	check(screen._slots == ["lens", "", ""], "the same symbol is not placed twice")
	_key(KEY_2)
	_key(KEY_3)
	check(screen._slots == ["lens", "leaf", "fence"], "2 and 3 fill the next slots")
	_key(KEY_BACKSPACE)
	check(screen._slots == ["lens", "leaf", ""], "Backspace clears the last")
	_key(KEY_ENTER)
	check(screen._feedback.text.contains("all 3") and save.state.world_state.get("puzzles", {}).get("EV-PZ-001", {}).get("attempts", 0) == 0, "Enter with an empty slot says so and costs nothing")
	_key(KEY_3)
	_key(KEY_ENTER)
	check(screen._feedback.text == "0 of 3 in place", "a wrong try says '0 of 3 in place'")
	check(screen.visible, "a wrong try keeps the screen open")
	var puzzle = load("res://scripts/puzzle.gd")
	check(puzzle.attempts("EV-PZ-001") == 1, "one attempt counted")

	print("Mouse")
	screen._slot_buttons[0].pressed.emit()
	check(screen._slots == ["", "leaf", "fence"], "clicking a filled slot clears it")
	screen._symbol_buttons[0].pressed.emit()
	check(screen._slots == ["lens", "leaf", "fence"], "clicking a symbol fills the next free slot")
	screen._reset_button.pressed.emit()
	check(screen._slots == ["", "", ""] and puzzle.attempts("EV-PZ-001") == 1, "Reset clears the slots, keeps the attempts")
	screen._alt_button.pressed.emit()
	save.state.world_state["trail_symbol_leaf_seen"] = true
	save.state.world_state["trail_symbol_lens_seen"] = true
	_key(KEY_T)
	check(not screen._alt_panel.visible, "T toggles the description closed")
	_key(KEY_T)
	var alt: String = screen._alt_text.text
	check(screen._alt_panel.visible and alt.contains("Leaf") and alt.contains("Lens") and not alt.contains("Fence") and not alt.contains("1."), "the text description lists only seen marks, with no order")
	check(alt.find("Lens") < alt.find("Leaf"), "and not in the answer order")
	check(not puzzle.solved("EV-PZ-001"), "the description does not solve it")
	_key(KEY_T)
	save.state.world_state.erase("trail_symbol_leaf_seen")
	save.state.world_state.erase("trail_symbol_lens_seen")

	print("Labels and cues")
	check(screen._symbol_captions[0].text == "1 Lens" and screen._symbol_captions[1].text == "2 Leaf" and screen._symbol_captions[2].text == "3 Fence", "each symbol button shows its number and name")
	check(screen._slot_buttons[2].get_child(1).text == "3", "slots show their numbers")
	check(not screen._symbol_captions[0].text.contains("placed"), "nothing is marked placed yet")
	_key(KEY_1)
	check(screen._symbol_captions[0].text.contains("placed") and not screen._symbol_captions[1].text.contains("placed"), "a placed symbol says so in text")
	_key(KEY_BACKSPACE)
	check(not screen._symbol_captions[0].text.contains("placed"), "clearing it removes the label")

	print("Enter and R")
	_key(KEY_1)
	_key(KEY_2)
	_key(KEY_3)
	var tries: int = puzzle.attempts("EV-PZ-001")
	screen._reset_button.grab_focus()
	_key(KEY_ENTER)
	check(puzzle.attempts("EV-PZ-001") == tries and screen._slots == ["lens", "leaf", "fence"], "Enter on a focused Reset does not submit an attempt")
	screen._symbol_buttons[0].grab_focus()
	_key(KEY_R)
	check(screen._slots == ["", "", ""] and puzzle.attempts("EV-PZ-001") == tries, "R resets the slots")
	_key(KEY_1)
	_key(KEY_2)
	_key(KEY_3)
	screen._symbol_buttons[1].grab_focus()
	_key(KEY_ENTER)
	check(puzzle.attempts("EV-PZ-001") == tries + 1, "Enter on a focused symbol tries")
	_key(KEY_R)
	# Second wrong attempt: the hint appears.
	screen._symbol_buttons[0].pressed.emit()
	screen._symbol_buttons[1].pressed.emit()
	screen._symbol_buttons[2].pressed.emit()
	screen._try_button.pressed.emit()
	check(screen._hint.text == "Look at where each mark is on the trail.", "after two wrong tries the first hint shows")

	print("Solving closes the screen")
	var solved_ids: Array = []
	screen.solved.connect(func(i): solved_ids.append(i))
	screen._reset_button.pressed.emit()
	_key(KEY_2)
	_key(KEY_3)
	screen._symbol_buttons[0].pressed.emit()
	check(screen._slots == ["leaf", "fence", "lens"], "leaf, fence, lens placed")
	_key(KEY_ENTER)
	check(not screen.visible and not events.screen_open, "the right order closes it and clears screen_open")
	check(puzzle.solved("EV-PZ-001") and solved_ids == ["EV-PZ-001"], "solved, and the solved signal fired")
	check(save.state.world_state.get("puzzle_pz001_solved", false) == true, "puzzle_pz001_solved is set")
	check(notes.has("The marks fall into place."), "a quiet notice")

	print("Re-opening a solved puzzle")
	events.puzzle_requested.emit("EV-PZ-001")
	await process_frame
	check(screen.visible and screen._slots == ["leaf", "fence", "lens"] and screen._try_button.disabled, "it shows the solved state, Try off")
	_key(KEY_BACKSPACE)
	_key(KEY_1)
	check(screen._slots == ["leaf", "fence", "lens"], "a solved lock cannot be changed")
	_key(KEY_ESCAPE)
	check(not screen.visible, "Esc closes")

	print("Another screen open: not opened")
	events.screen_open = true
	events.puzzle_requested.emit("EV-PZ-001")
	check(not screen.visible, "it does not open over another screen")
	events.screen_open = false

	print("draw_symbol")
	var script = load("res://scripts/ui/symbol_puzzle.gd")
	var ok := true
	for s in ["leaf", "fence", "lens", "other"]:
		var c := Control.new()
		root.add_child(c)
		c.draw.connect(func(): script.draw_symbol(c, s, Rect2(0, 0, 80, 80), Color.WHITE))
		c.queue_redraw()
		await process_frame
		c.queue_free()
	check(ok, "the static draw_symbol runs for leaf, fence, lens")

	save.state = save.new_game_state()
	print("")
	if failures.is_empty():
		print("PASS")
	else:
		print("FAIL: ", failures.size(), " problems")
	quit(0 if failures.is_empty() else 1)
