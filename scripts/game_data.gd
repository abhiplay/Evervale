extends Node
## Loads the story data from res://data and checks that every ID reference
## resolves (missions, characters, clues, cutscenes, locations).

const DATA_DIR := "res://data/"
## The kinds of mission condition MissionTracker understands (see scripts/mission_tracker.gd).
const CONDITION_KINDS := ["mission_complete", "flag", "talked_to", "visited", "opened", "cutscene", "clue", "day", "item", "location", "evidence", "examined"]

var characters: Dictionary = {}
var locations: Dictionary = {}
var cutscenes: Dictionary = {}
var clues: Dictionary = {}
## Evidence records (data/evidence.json): clues and photographs with facts, zoom points and text alternatives.
var evidence: Dictionary = {}
var missions: Dictionary = {}


func _ready() -> void:
	characters = _load_by_id("characters.json", "characters")
	locations = _load_by_id("locations.json", "locations")
	cutscenes = _load_by_id("cutscenes.json", "cutscenes")
	clues = _load_by_id("clues.json", "clues")
	evidence = _load_by_id("evidence.json", "evidence")
	missions = _load_by_id("missions.json", "missions", "mission_id")

	var errors := validate()
	for error in errors:
		push_error("[GameData] " + error)
	if errors.is_empty():
		print("[GameData] Loaded %d characters, %d locations, %d cutscenes, %d clues, %d missions." % [
			characters.size(), locations.size(), cutscenes.size(), clues.size(), missions.size()])


func _load_by_id(file_name: String, key: String, id_field: String = "id") -> Dictionary:
	var result: Dictionary = {}
	var text := FileAccess.get_file_as_string(DATA_DIR + file_name)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has(key):
		push_error("[GameData] %s is missing the '%s' list." % [file_name, key])
		return result
	for entry in parsed[key]:
		var id: String = entry.get(id_field, "")
		if id == "":
			push_error("[GameData] An entry in %s has no %s." % [file_name, id_field])
		elif result.has(id):
			push_error("[GameData] Duplicate ID '%s' in %s." % [id, file_name])
		else:
			result[id] = entry
	return result


## Returns a list of human-readable problems. An empty list means the data is consistent.
func validate() -> Array[String]:
	var errors: Array[String] = []
	for id in missions:
		var m: Dictionary = missions[id]
		if not characters.has(m.get("starting_character", "")):
			errors.append("%s: unknown starting_character '%s'" % [id, m.get("starting_character", "")])
		var place = m.get("starting_location")
		if place != null and not locations.has(place):
			errors.append("%s: unknown starting_location '%s'" % [id, place])
		for cutscene_id in m.get("cutscene_ids", []):
			if not cutscenes.has(cutscene_id):
				errors.append("%s: unknown cutscene '%s'" % [id, cutscene_id])
		for condition in m.get("availability_conditions", []):
			if condition.begins_with("mission_complete:"):
				var target: String = condition.trim_prefix("mission_complete:")
				if not missions.has(target):
					errors.append("%s: availability refers to unknown mission '%s'" % [id, target])
		var all_conditions: Array = m.get("availability_conditions", []) + m.get("completion_conditions", [])
		for step in m.get("objective_steps", []):
			all_conditions.append(step.get("until", ""))
		for condition in all_conditions:
			if not CONDITION_KINDS.has(str(condition).get_slice(":", 0)):
				errors.append("%s: unknown kind of condition '%s'" % [id, condition])
		for condition in all_conditions:
			var evidence_kind := str(condition).get_slice(":", 0)
			if evidence_kind in ["evidence", "examined"] and not evidence.has(str(condition).substr(evidence_kind.length() + 1)):
				errors.append("%s: condition '%s' refers to unknown evidence" % [id, condition])
			elif evidence_kind == "examined" and str(evidence[str(condition).substr(evidence_kind.length() + 1)].get("kind", "")) != "photo":
				errors.append("%s: condition '%s' can never be met: only photographs can be examined" % [id, condition])
		for condition in m.get("completion_conditions", []):
			if condition.begins_with("cutscene:") and not cutscenes.has(condition.trim_prefix("cutscene:")):
				errors.append("%s: completion refers to unknown cutscene '%s'" % [id, condition])
			if condition.begins_with("clue:") and not clues.has(condition.trim_prefix("clue:")):
				errors.append("%s: completion refers to unknown clue '%s'" % [id, condition])
	for id in clues:
		var c: Dictionary = clues[id]
		for character_id in c.get("related_characters", []):
			if not characters.has(character_id):
				errors.append("%s: unknown related character '%s'" % [id, character_id])
		for clue_id in c.get("related_clues", []):
			if not clues.has(clue_id):
				errors.append("%s: unknown related clue '%s'" % [id, clue_id])
	for id in cutscenes:
		for character_id in cutscenes[id].get("characters", []):
			if not characters.has(character_id):
				errors.append("%s: unknown character '%s'" % [id, character_id])
	_validate_evidence(errors)
	_validate_list_file("favours.json", "favours", errors)
	_validate_list_file("rumours.json", "rumours", errors)
	_validate_puzzles(errors)
	return errors


## data/puzzles.json, checked only when the file exists: a non-empty "puzzles" list of objects with unique ids, a title, a
## non-empty answer whose symbol ids are all in "symbols" (no repeats), hints as a list, and an accessibility_text.
func _validate_puzzles(errors: Array[String]) -> void:
	var path := DATA_DIR + "puzzles.json"
	if not FileAccess.file_exists(path):
		return
	_check_puzzles(JSON.parse_string(FileAccess.get_file_as_string(path)), errors)


## The checks of _validate_puzzles on already parsed data (so a test can feed it a bad definition).
func _check_puzzles(parsed, errors: Array[String]) -> void:
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("puzzles")) != TYPE_ARRAY or parsed["puzzles"].is_empty():
		errors.append("puzzles.json: must be an object with a non-empty 'puzzles' list")
		return
	var ids: Array = []
	for entry in parsed["puzzles"]:
		if typeof(entry) != TYPE_DICTIONARY or str(entry.get("id", "")) == "":
			errors.append("puzzles.json: an entry is not an object with an id")
			continue
		var id := str(entry.id)
		if ids.has(id):
			errors.append("puzzles.json: duplicate id '%s'" % id)
		ids.append(id)
		if str(entry.get("title", "")) == "":
			errors.append("%s: puzzle has no title" % id)
		var answer = entry.get("answer")
		var symbols = entry.get("symbols")
		if typeof(answer) != TYPE_ARRAY or answer.is_empty():
			errors.append("%s: puzzle needs a non-empty answer list" % id)
		elif typeof(symbols) != TYPE_ARRAY:
			errors.append("%s: puzzle needs a symbols list" % id)
		else:
			for symbol in answer:
				if not symbols.has(symbol):
					errors.append("%s: answer symbol '%s' is not in symbols" % [id, symbol])
				if answer.count(symbol) > 1:
					errors.append("%s: answer symbol '%s' is repeated" % [id, symbol])
					break
			for symbol in symbols:
				if symbols.count(symbol) > 1:
					errors.append("%s: symbol '%s' is listed twice" % [id, symbol])
					break
		if typeof(entry.get("hints", [])) != TYPE_ARRAY:
			errors.append("%s: hints must be a list" % id)
		if str(entry.get("accessibility_text", "")) == "":
			errors.append("%s: puzzle has no accessibility_text" % id)


## A Name from the Past's data files (data/favours.json, data/rumours.json), checked only when the file exists: it must parse
## to an object holding a non-empty list under KEY, every entry an object with a unique non-empty id. A rumour that has a
## "tag" must use fact, uncertain or superstition.
func _validate_list_file(file_name: String, key: String, errors: Array[String]) -> void:
	var path := DATA_DIR + file_name
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get(key)) != TYPE_ARRAY or parsed[key].is_empty():
		errors.append("%s: must be an object with a non-empty '%s' list" % [file_name, key])
		return
	var ids: Array = []
	for entry in parsed[key]:
		if typeof(entry) != TYPE_DICTIONARY or str(entry.get("id", "")) == "":
			errors.append("%s: an entry in '%s' is not an object with an id" % [file_name, key])
			continue
		if ids.has(entry.id):
			errors.append("%s: duplicate id '%s'" % [file_name, entry.id])
		ids.append(entry.id)
		if key == "rumours" and entry.has("tag") and not (str(entry.tag) in ["fact", "uncertain", "superstition"]):
			errors.append("%s: rumour '%s' has tag '%s', not fact, uncertain or superstition" % [file_name, entry.id, entry.tag])


## Evidence checks: ids are unique across evidence, clues and items (a clue may appear in both evidence and clues, being
## the same card), every record has a text alternative, and every zoom point is well formed.
func _validate_evidence(errors: Array[String]) -> void:
	var items = JSON.parse_string(FileAccess.get_file_as_string(DATA_DIR + "items.json"))
	for id in evidence:
		var record: Dictionary = evidence[id]
		var kind := str(record.get("kind", ""))
		if not (kind in ["clue", "photo"]):
			errors.append("%s: evidence kind must be clue or photo, not '%s'" % [id, kind])
		if typeof(items) == TYPE_DICTIONARY and items.has(id):
			errors.append("%s: id is used by both evidence and an item" % id)
		if clues.has(id) and kind != "clue":
			errors.append("%s: id is used by both a %s and a clue" % [id, kind])
		if str(record.get("text_alternative", "")).strip_edges() == "":
			errors.append("%s: evidence has no text alternative" % id)
		var point_ids: Array = []
		for point in record.get("zoom_points", []):
			var rect = point.get("rect", [])
			if str(point.get("id", "")) == "" or point_ids.has(point.get("id")):
				errors.append("%s: zoom point with a missing or duplicate id" % id)
			point_ids.append(point.get("id", ""))
			if typeof(rect) != TYPE_ARRAY or rect.size() != 4:
				errors.append("%s: zoom point '%s' needs a rect of four fractions" % [id, point.get("id", "")])
			else:
				var ok := true
				for v in rect:
					ok = ok and (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) and float(v) >= 0.0 and float(v) <= 1.0
				if ok and (float(rect[2]) <= 0.0 or float(rect[3]) <= 0.0):
					ok = false
				if not ok:
					errors.append("%s: zoom point '%s' has a rect that is not four numbers within 0..1 with a size" % [id, point.get("id", "")])
			if str(point.get("text", "")).strip_edges() == "":
				errors.append("%s: zoom point '%s' has no text" % [id, point.get("id", "")])
	if typeof(items) == TYPE_DICTIONARY:
		for id in clues:
			if items.has(id):
				errors.append("%s: id is used by both a clue and an item" % id)
