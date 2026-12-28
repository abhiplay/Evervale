extends SceneTree
## Checks that the shared puzzle (scripts/puzzle.gd) and its screen (scripts/ui/symbol_puzzle.gd) take any definition (build plan
## 3.2), with fixture puzzles: 5-slot and 2-slot locks solve, seen_flags drives the text alternative, solved_text, solved_notice
## and alt_tail are used when present and default when absent, a filled slot shows its name, 8 symbols with long names fit in the
## panel. Run: Godot --headless --path . -s res://tests/puzzle_generic_test.gd

const FIVE := {
	"id": "T-5", "title": "Five", "prompt": "Five in a row.",
	"answer": ["e", "d", "c", "b", "a"], "symbols": ["a", "b", "c", "d", "e"], "solved_flag": "t5_solved",
	"names": {"a": "The torn fabric from the trail", "b": "Bell", "c": "Cup", "d": "Door", "e": "Ember"},
	"places": {"a": "on the branch", "b": "in the hall"},
	"seen_flags": {"a": "t5_saw_a", "b": "t5_saw_b"},
	"hints": [], "accessibility_text": "Five things.",
	"alt_tail": "They belong in one order.", "solved_text": "All five sit right.", "solved_notice": "Something clicks.",
}
const TWO := {
	"id": "T-2", "title": "Two", "prompt": "Set the hands.",
	"answer": ["h9", "m15"], "symbols": ["h3", "h6", "h9", "h12", "m00", "m15", "m30", "m45"], "solved_flag": "t2_solved",
	"names": {
		"h3": "Hour hand on 3", "h6": "Hour hand on 6", "h9": "Hour hand on 9", "h12": "Hour hand on 12",
		"m00": "Minute hand on :00", "m15": "Minute hand on :15", "m30": "Minute hand on :30", "m45": "Minute hand on :45"
	},
	"hints": ["Look at the sketch of the clock in the notebook once more before you set the hands."], "accessibility_text": "A clock.",
}

var failures: Array[String] = []
var save
var events
var screen
var P
var notes: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _show(id: String) -> void:
	events.puzzle_requested.emit(id)
	for i in 3:
		await process_frame


func _place(symbols: Array) -> void:
	for symbol in symbols:
		screen._symbol_buttons[screen._def.symbols.find(symbol)].pressed.emit()


## True when the control lies inside the lock's panel.
func _inside(control: Control) -> bool:
	return _panel_rect().encloses(control.get_global_rect())


## Opens the text description on the shown lock: it must fit in the panel, and closing it brings the symbols back.
func _check_description(what: String) -> void:
	screen._toggle_alt()
	for i in 3:
		await process_frame
	print("    text description %s" % screen._alt_panel.get_global_rect())
	check(screen._alt_panel.visible and _inside(screen._alt_panel), "%s: the text description fits inside the panel" % what)
	screen._toggle_alt()
	for i in 3:
		await process_frame
	check(screen._symbol_buttons[0].is_visible_in_tree() and not screen._alt_panel.visible, "%s: closing it brings the symbols back" % what)


func _panel_rect() -> Rect2:
	return screen._flash.get_global_rect()


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	events = root.get_node("/root/HudEvents")
	screen = root.get_node("/root/Hud").puzzle_screen
	P = load("res://scripts/puzzle.gd")
	events.notification_requested.connect(func(text: String): notes.append(text))
	save.state = save.new_game_state()
	P.definition("EV-PZ-001") # reads the real data first, then the fixtures join it
	P._defs["T-5"] = FIVE
	P._defs["T-2"] = TWO

	print("The text alternative")
	var world: Dictionary = save.state.world_state
	check(P.reveal_alternative("T-5") == ["Five things.", "They belong in one order."], "nothing seen: the description and the definition's alt_tail")
	world["t5_saw_a"] = true
	world["trail_symbol_b_seen"] = true
	world["trail_symbol_c_seen"] = true
	check(P.reveal_alternative("T-5") == ["Five things.", "The torn fabric from the trail: on the branch", "They belong in one order."], "seen_flags decides what was seen, not trail_symbol_<id>_seen")
	check(P.reveal_alternative("T-2")[-1] == "The marks stand one after another along one route.", "without alt_tail: the default line")

	print("Five slots")
	await _show("T-5")
	check(screen.visible and screen._slot_buttons.size() == 5 and screen._symbol_buttons.size() == 5, "five slots and five symbols")
	check(screen._slot_captions.all(func(c): return c.text == ""), "empty slots have no caption")
	_place(["a", "b", "c", "d", "e"])
	await process_frame
	check(screen._slot_captions[0].text == "The torn fabric from the trail" and screen._slot_captions[4].text == "Ember", "a filled slot shows its name")
	check((screen._slot_buttons + screen._symbol_buttons + screen._symbol_captions).all(_inside), "everything fits inside the panel, long name included")
	screen._try_button.pressed.emit()
	check(screen.visible and screen._feedback.text == "1 of 5 in place", "a wrong order says '1 of 5 in place'")
	screen._reset_button.pressed.emit()
	check(screen._slot_captions.all(func(c): return c.text == ""), "Reset clears the captions")
	_place(["e", "d", "c", "b", "a"])
	screen._try_button.pressed.emit()
	check(P.solved("T-5") and world.get("t5_solved", false) == true and not screen.visible, "the right order solves it, sets its flag and closes")
	check(notes.has("Something clicks.") and not notes.has("The marks fall into place."), "solved_notice is the notice")
	await _show("T-5")
	check(screen._feedback.text == "All five sit right.", "solved_text shows on the solved lock")
	screen.hide_puzzle()

	print("The text description fits")
	for symbol in ["leaf", "fence", "lens"]:
		world["trail_symbol_%s_seen" % symbol] = true
	await _show("EV-PZ-001")
	await _check_description("EV-PZ-001 with every mark seen")
	screen.hide_puzzle()

	print("Two slots, eight symbols")
	notes.clear()
	await _show("T-2")
	check(screen._slot_buttons.size() == 2 and screen._symbol_buttons.size() == 8, "two slots and eight symbols")
	_place(["h3", "m45"])
	for i in 2:
		screen._try_button.pressed.emit()
	for i in 3:
		await process_frame
	check(screen._hint.text == TWO.hints[0], "the hint shows")
	print("    panel %s, last symbol caption %s, Try %s" % [_panel_rect(), screen._symbol_captions[7].get_global_rect(), screen._try_button.get_global_rect()])
	check(root.get_visible_rect().encloses(_panel_rect()), "the panel is on the screen")
	check(screen._symbol_buttons.all(_inside), "every symbol button is inside the panel")
	check(screen._symbol_captions.all(_inside), "and every caption, placed ones included")
	check([screen._hint, screen._try_button, screen._reset_button, screen._alt_button].all(_inside), "and the hint and the buttons under them")
	var overlap := false
	for i in 8:
		for j in range(i + 1, 8):
			if screen._symbol_buttons[i].get_parent().get_global_rect().intersects(screen._symbol_buttons[j].get_parent().get_global_rect()):
				overlap = true
	check(not overlap, "no symbol overlaps another")
	for symbol in TWO.symbols:
		world["trail_symbol_%s_seen" % symbol] = true
	await _check_description("eight symbols, all seen")
	screen._reset_button.pressed.emit()
	_place(["h9", "m15"])
	screen._try_button.pressed.emit()
	check(P.solved("T-2") and world.get("t2_solved", false) == true, "it solves")
	check(notes.has("The marks fall into place."), "without solved_notice: the default notice")
	await _show("T-2")
	check(screen._feedback.text == "The marks are in place.", "without solved_text: the default text")
	screen.hide_puzzle()

	P._defs.clear()
	save.state = save.new_game_state()
	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
