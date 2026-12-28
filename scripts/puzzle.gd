extends RefCounted
## The shared puzzle state machine (no class_name; load("res://scripts/puzzle.gd") and call the static functions).
## Definitions come from data/puzzles.json; progress is saved in SaveSystem.state.world_state["puzzles"][id] as
## {solved: bool, attempts: int, hints: int, state: [..]}. `state` is the arrangement the player left on the lock ("" is an
## empty slot). Wrong input is harmless: it costs nothing and takes nothing. A solved puzzle stays solved.
## An attempt with an empty slot is not counted (the lock is not tried yet).

const DATA_PATH := "res://data/puzzles.json"
## Hints appear after this many wrong attempts, then again after each further step: 2, 4, 6.
const HINT_STEP := 2

static var _defs: Dictionary = {}


## The definition of a puzzle, {} when unknown.
static func definition(id: String) -> Dictionary:
	if _defs.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			for entry in parsed.get("puzzles", []):
				_defs[str(entry.get("id", ""))] = entry
	return _defs.get(id, {})


static func _record(id: String) -> Dictionary:
	var world: Dictionary = SaveSystem.state.world_state
	if typeof(world.get("puzzles")) != TYPE_DICTIONARY:
		world["puzzles"] = {}
	var all: Dictionary = world["puzzles"]
	if typeof(all.get(id)) != TYPE_DICTIONARY:
		all[id] = {"solved": false, "attempts": 0, "hints": 0, "state": []}
	var record: Dictionary = all[id]
	for key in ["solved", "attempts", "hints", "state"]:
		if not record.has(key):
			record[key] = {"solved": false, "attempts": 0, "hints": 0, "state": []}[key]
	return record


static func solved(id: String) -> bool:
	return _record(id).get("solved", false) == true


static func attempts(id: String) -> int:
	return int(_record(id).get("attempts", 0))


## The arrangement the player left on the lock (a copy). A solved puzzle shows its answer.
static func arrangement(id: String) -> Array:
	if solved(id):
		return definition(id).get("answer", []).duplicate()
	return _record(id).get("state", []).duplicate()


## Remembers the arrangement (kept across closing and reloading) without trying it.
static func set_arrangement(id: String, slots: Array) -> void:
	var record := _record(id)
	if record.solved:
		return
	record["state"] = slots.duplicate()
	SaveSystem.save_game()


## Tries an answer (the symbol ids in order). Returns {"ok": bool, "correct_positions": int}. A correct answer solves the
## puzzle for good and sets its solved flag. A wrong, full answer counts one attempt and is kept as the arrangement.
static func attempt(id: String, answer: Array) -> Dictionary:
	var def := definition(id)
	var key: Array = def.get("answer", [])
	var record := _record(id)
	if key.is_empty():
		return {"ok": false, "correct_positions": 0}
	if record.solved:
		return {"ok": true, "correct_positions": key.size()}
	var correct := 0
	var full := answer.size() == key.size()
	for i in mini(answer.size(), key.size()):
		if str(answer[i]) == str(key[i]):
			correct += 1
		if str(answer[i]) == "":
			full = false
	if full and correct == key.size():
		record["solved"] = true
		record["state"] = key.duplicate()
		var flag := str(def.get("solved_flag", ""))
		if flag != "":
			SaveSystem.state.world_state[flag] = true
		SaveSystem.save_game()
		return {"ok": true, "correct_positions": correct}
	if full:
		record["attempts"] = int(record.attempts) + 1
		record["state"] = answer.duplicate()
		record["hints"] = maxi(int(record.hints), hint_level(id) + 1)
		SaveSystem.save_game()
	return {"ok": false, "correct_positions": correct}


## The hint to show now: -1 before two wrong attempts, then 0, 1, 2 at 2, 4 and 6 wrong attempts (never past the last hint).
static func hint_level(id: String) -> int:
	if solved(id):
		return -1
	@warning_ignore("integer_division")
	var level := attempts(id) / HINT_STEP - 1
	return clampi(level, -1, definition(id).get("hints", []).size() - 1)


## The text of the current hint, "" when none is due.
static func hint_text(id: String) -> String:
	var level := hint_level(id)
	var hints: Array = definition(id).get("hints", [])
	return str(hints[level]) if level >= 0 and level < hints.size() else ""


## Clears the arrangement. Solved, attempts and hints are kept.
static func soft_reset(id: String) -> void:
	var record := _record(id)
	if record.solved:
		return
	record["state"] = []
	SaveSystem.save_game()


## The closing line of the text alternative when the definition has no "alt_tail".
const DEFAULT_ALT_TAIL := "The marks stand one after another along one route."


## The accessibility text alternative: a line that says what the lock is, then where each mark the player has already seen was
## found, in the order of the `symbols` list, without numbers, and a neutral sentence (the definition's "alt_tail", or the
## default). It never reveals the sequence: the player still works out the order. A symbol counts as seen when the flag that the
## definition's "seen_flags" ({symbol: flag}) names for it is set; without "seen_flags", the flag is trail_symbol_<id>_seen.
static func reveal_alternative(id: String) -> Array:
	var def := definition(id)
	var lines: Array = []
	if str(def.get("accessibility_text", "")) != "":
		lines.append(str(def.accessibility_text))
	var names: Dictionary = def.get("names", {})
	var places: Dictionary = def.get("places", {})
	var seen_flags = def.get("seen_flags", null)
	var world: Dictionary = SaveSystem.state.world_state
	for symbol in def.get("symbols", []):
		var flag := "trail_symbol_%s_seen" % symbol
		if typeof(seen_flags) == TYPE_DICTIONARY:
			flag = str(seen_flags.get(symbol, ""))
		if flag != "" and world.get(flag, false) == true:
			lines.append("%s: %s" % [names.get(symbol, symbol), places.get(symbol, "")])
	lines.append(str(def.get("alt_tail", DEFAULT_ALT_TAIL)))
	return lines
