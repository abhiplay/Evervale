extends SceneTree
## The reveal rule (docs/FULL_GAME_BUILD_PLAN.md 3.6): no text the player can read names the daughter, calls her by the guardian
## title, calls her Arthur's daughter, or names the hidden place or the thing that takes memories. Every string of every data
## file is scanned (wider than the display fields alone, so a new field cannot slip past), except keys that start with "_" and
## data/characters.json, which is never displayed. The phase scripts of P4 to P8 are read through their all_text() once they
## exist. The banned words appear in this file only. Run: Godot --headless --path . -s res://tests/reveal_rule_test.gd

const BANNED := {
	"her name": "(?i)\\bmara\\b",
	"the guardian title": "(?i)\\bwitch\\w*\\b",
	"the thing that takes memories": "(?i)\\bunremembered\\b",
	"the hidden place": "\\bHollow\\b",
	"whose daughter she is": "(?i)\\barthur(?:'|\u2019)s daughter\\b",
}
## [file, id or key of the string, the whole string]: ordinary English that matches a pattern.
const ALLOWED := [["res://data/woodland/W05.json", "label", "Hollow in the roots"]]
const NEVER_SHOWN := ["res://data/characters.json"]
const FOLDERS := ["res://data/", "res://data/woodland/", "res://data/maps/", "res://data/rooms/"]
const PHASE_SCRIPTS := ["hale_cabin", "hale_cabin_interior", "river_crossing", "living_garden", "memory_tray", "connection_board", "finale", "lantern_evening", "ending_sequence", "cave_mouth", "ui/star_drawing", "silas", "silas_study", "ambient_events"]

var failures: Array[String] = []
var patterns := {}
var scanned := 0


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


## What the text gives away ("" when it is safe).
func _reveals(text: String) -> String:
	for what in patterns:
		if patterns[what].search(text) != null:
			return what
	return ""


## Every string inside a parsed value that breaks the rule, as "key: text (what)".
func _scan(file: String, key: String, value, found: Array) -> void:
	match typeof(value):
		TYPE_STRING:
			scanned += 1
			var what := _reveals(value)
			if what != "" and not ([file, key, value] in ALLOWED):
				found.append("%s: \"%s\" (%s)" % [key, value, what])
		TYPE_ARRAY:
			for entry in value:
				_scan(file, key, entry, found)
		TYPE_DICTIONARY:
			for k in value:
				if not str(k).begins_with("_"):
					_scan(file, str(k), value[k], found)


func _script_files(folder: String) -> Array:
	var out: Array = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder + file)
	for sub in DirAccess.get_directories_at(folder):
		out.append_array(_script_files(folder + sub + "/"))
	return out


func _initialize() -> void:
	await process_frame
	for what in BANNED:
		patterns[what] = RegEx.create_from_string(BANNED[what])

	print("The patterns")
	for text in ["Mara was here", "a witch's garden", "the Witches", "The Unremembered", "into the Hollow", "Arthur's daughter", "Arthur\u2019s daughter"]:
		check(_reveals(text) != "", "caught: %s" % text)
	for text in ["switch the lamp on", "camaraderie", "a hollow in the roots", "the hooded woman", "the daughter", "unremembering"]:
		check(_reveals(text) == "", "allowed: %s" % text)

	print("The data files")
	for folder in FOLDERS:
		for name in DirAccess.get_files_at(folder):
			var file: String = folder + name
			if not name.ends_with(".json") or file in NEVER_SHOWN:
				continue
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(file))
			var found: Array = []
			_scan(file, "", parsed, found)
			if parsed == null or not found.is_empty():
				check(false, "%s keeps the rule %s" % [file, found if parsed != null else "(not valid JSON)"])
	check(scanned > 1000, "the scan read the data (%d strings)" % scanned)
	for entry in ALLOWED:
		check(FileAccess.get_file_as_string(entry[0]).contains(entry[2]), "the allowed string is still there: %s" % entry[2])

	print("The phase scripts")
	for script_name in PHASE_SCRIPTS:
		var path := "res://scripts/%s.gd" % script_name
		if not ResourceLoader.exists(path):
			continue
		var script = load(path)
		var has_text: bool = script.get_script_method_list().any(func(m): return m.name == "all_text")
		check(has_text, "%s has all_text()" % script_name)
		if has_text:
			var found: Array = []
			_scan(path, script_name, script.all_text(), found)
			check(found.is_empty(), "%s keeps the rule %s" % [script_name, found])

	print("characters.json is not shown")
	var readers: Array = []
	for path in _script_files("res://scripts/"):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var code: String = line.strip_edges()
			if code.begins_with("#"):
				continue
			# Asking whether an id exists shows nothing.
			if code.contains("characters.json") or code.replace("GameData.characters.has(", "").contains("GameData.characters"):
				readers.append(path)
	check(readers == ["res://scripts/game_data.gd"], "only game_data.gd reads it %s" % str(readers))

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
