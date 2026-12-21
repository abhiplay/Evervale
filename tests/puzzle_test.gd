extends SceneTree
## Checks the shared puzzle state machine (scripts/puzzle.gd) with EV-PZ-001: the data, attempts and correct positions, hints at
## 2/4/6 wrong attempts, soft reset, the text alternative (does not solve), solved stays solved and sets its flag, wrong input is
## harmless, the state survives a save and reload.
## Run: Godot --headless --path . -s res://tests/puzzle_test.gd

var failures: Array[String] = []
var save
var P


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	P = load("res://scripts/puzzle.gd")
	var id := "EV-PZ-001"

	print("The data")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/puzzles.json"))
	var def: Dictionary = data.puzzles[0]
	check(def.id == id and def.answer == ["leaf", "fence", "lens"], "EV-PZ-001 answers leaf, fence, lens")
	check(def.symbols.size() == 3 and def.hints.size() == 3 and str(def.accessibility_text) != "", "three symbols, three hints, a text alternative")
	check(not JSON.stringify(data).to_lower().contains("mara"), "no Mara in the data")

	print("Fresh state")
	save.state = save.new_game_state()
	check(not P.solved(id) and P.attempts(id) == 0 and P.hint_level(id) == -1, "unsolved, no attempts, no hint")
	check(P.definition("nope").is_empty() and not P.attempt("nope", ["a"]).ok, "an unknown puzzle is harmless")

	print("Wrong attempts")
	var r: Dictionary = P.attempt(id, ["lens", "fence", "leaf"])
	check(not r.ok and r.correct_positions == 1, "lens, fence, leaf: not ok, 1 in place")
	check(P.attempts(id) == 1 and P.hint_level(id) == -1, "one attempt, no hint yet")
	r = P.attempt(id, ["leaf", "lens", "fence"])
	check(not r.ok and r.correct_positions == 1, "leaf, lens, fence: 1 in place")
	check(P.attempts(id) == 2 and P.hint_level(id) == 0, "two attempts: hint 0 shows")
	check(P.hint_text(id) == def.hints[0], "hint 0 is the 'look at where each mark is' line")
	r = P.attempt(id, ["fence", "leaf", "lens"])
	check(r.correct_positions == 1 and P.hint_level(id) == 0, "three attempts: still hint 0")
	P.attempt(id, ["lens", "leaf", "fence"])
	check(P.attempts(id) == 4 and P.hint_level(id) == 1 and P.hint_text(id) == def.hints[1], "four attempts: hint 1 (the first mark)")
	P.attempt(id, ["lens", "leaf", "fence"])
	check(P.hint_level(id) == 1, "five attempts: still hint 1")
	P.attempt(id, ["lens", "leaf", "fence"])
	check(P.hint_level(id) == 2 and P.hint_text(id) == def.hints[2], "six attempts: hint 2 (the second mark)")
	for i in 5:
		P.attempt(id, ["lens", "leaf", "fence"])
	check(P.hint_level(id) == 2, "more attempts never pass the last hint")
	check(int(save.state.world_state.puzzles[id].hints) == 3, "hints shown are recorded")
	check(not save.state.world_state.get("puzzle_pz001_solved", false), "wrong attempts set no flag")

	print("Incomplete answers are not tried")
	var before: int = P.attempts(id)
	r = P.attempt(id, ["leaf", "", ""])
	check(not r.ok and r.correct_positions == 1 and P.attempts(id) == before, "an answer with empty slots costs nothing")
	r = P.attempt(id, ["leaf"])
	check(not r.ok and P.attempts(id) == before, "a short answer costs nothing")

	print("Soft reset")
	P.set_arrangement(id, ["leaf", "", ""])
	check(P.arrangement(id) == ["leaf", "", ""], "the arrangement is remembered")
	P.soft_reset(id)
	check(P.arrangement(id).is_empty() and P.attempts(id) == before and P.hint_level(id) == 2, "reset clears the arrangement, keeps attempts and hints")

	print("Text alternative")
	var lines: Array = P.reveal_alternative(id)
	check(lines.size() == 2 and lines[1].contains("one after another"), "with no mark seen: the description and the neutral sentence only")
	var world: Dictionary = save.state.world_state
	world["trail_symbol_fence_seen"] = true
	world["trail_symbol_lens_seen"] = true
	world["trail_symbol_leaf_seen"] = true
	lines = P.reveal_alternative(id)
	var text := "\n".join(PackedStringArray(lines))
	check(lines.size() == 5 and lines[1].begins_with("Lens") and lines[2].begins_with("Leaf") and lines[3].begins_with("Fence"), "seen marks are listed in the symbols order, not the answer order")
	var no_ordinals := true
	for line in lines:
		if str(line).substr(0, 2).strip_edges().is_valid_int():
			no_ordinals = false
	check(no_ordinals and not text.contains("1.") and not text.contains("2.") and not text.contains("3."), "no ordinals")
	check(text.find("Leaf") > text.find("Lens"), "the order shown is not leaf, fence, lens")
	world.erase("trail_symbol_lens_seen")
	check(not "\n".join(PackedStringArray(P.reveal_alternative(id))).contains("Mossy Clearing"), "an unseen mark's place is not listed")
	world.erase("trail_symbol_fence_seen")
	world.erase("trail_symbol_leaf_seen")
	check(not P.solved(id), "reading it does not solve the lock")

	print("Duplicate answer is rejected")
	var gd = root.get_node("/root/GameData")
	var errs: Array[String] = []
	gd._check_puzzles(data, errs)
	check(errs.is_empty(), "the real puzzles.json validates")
	var bad: Dictionary = data.duplicate(true)
	bad.puzzles[0].answer = ["leaf", "leaf", "lens"]
	errs = []
	gd._check_puzzles(bad, errs)
	check(errs.size() == 1 and errs[0].contains("repeated"), "a duplicate symbol in the answer is rejected")

	print("Reload keeps the progress")
	P.set_arrangement(id, ["lens", "leaf", "fence"])
	save.save_game()
	var attempts_before: int = P.attempts(id)
	save.state = save.new_game_state()
	check(save.load_game(), "the save loads")
	check(P.attempts(id) == attempts_before and P.hint_level(id) == 2 and P.arrangement(id) == ["lens", "leaf", "fence"], "attempts, hints and the arrangement survive a reload")

	print("Solving")
	r = P.attempt(id, ["leaf", "fence", "lens"])
	check(r.ok and r.correct_positions == 3, "the right order solves it")
	check(P.solved(id) and save.state.world_state.get("puzzle_pz001_solved", false) == true, "solved, and puzzle_pz001_solved is set")
	check(P.arrangement(id) == ["leaf", "fence", "lens"], "a solved lock shows its answer")
	P.attempt(id, ["lens", "fence", "leaf"])
	P.soft_reset(id)
	check(P.solved(id) and P.attempt(id, ["lens", "fence", "leaf"]).ok, "solved stays solved: wrong input and reset change nothing")
	check(P.hint_level(id) == -1, "no hint once solved")
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()
	check(P.solved(id) and save.state.world_state.get("puzzle_pz001_solved", false) == true, "solved survives a reload")

	save.state = save.new_game_state()
	print("")
	if failures.is_empty():
		print("PASS")
	else:
		print("FAIL: ", failures.size(), " problems")
	quit(0 if failures.is_empty() else 1)
