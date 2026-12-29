extends SceneTree
## The playtest save tool (tools/act1_end_save.gd) on files of its own: it backs up first, never writes over a backup, changes nothing when
## it refuses, and brings back exactly what was there.
## Run: Godot --headless --path . -s res://tests/act1_end_save_test.gd

const SAVE := "user://tool_test_save.json"
const BACKUP := "user://tool_test_backup.json"
const PLAYED := "user://tool_test_played.json"
const OWN := "{\"mine\": \"years of progress\"}"

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func _clear() -> void:
	for path in [SAVE, BACKUP, PLAYED]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _initialize() -> void:
	await process_frame
	var tool = load("res://tools/act1_end_save.gd")
	var save = root.get_node("/root/SaveSystem")
	var state: Dictionary = tool.at_end(save.new_game_state())
	check(tool.SAVE == save.SAVE_PATH and tool.BACKUP != tool.SAVE and tool.PLAYED != tool.SAVE, "it is made for the game's own save file")

	_clear()
	_write(SAVE, OWN)
	check(tool.restore(SAVE, BACKUP, PLAYED) != "" and _read(SAVE) == OWN, "nothing to restore yet, and nothing changes")
	check(tool.prepare(SAVE, BACKUP, state) == "" and _read(BACKUP) == OWN, "the player's save is backed up")
	save.save_path = SAVE
	check(save.load_game() and save.state.completed_missions.back() == "EV-MQ-005", "the game loads the new save")
	load("res://scripts/mission_tracker.gd").update()
	check(load("res://scripts/mission_tracker.gd").current_step().title == "Open the Hale cabin", "and Act II begins at the cabin door")
	_write(SAVE, "played on")
	check(tool.prepare(SAVE, BACKUP, state) != "" and _read(BACKUP) == OWN and _read(SAVE) == "played on", "a second run refuses, and touches neither file")
	check(tool.restore(SAVE, BACKUP, PLAYED) == "" and _read(SAVE) == OWN, "the player's save comes back as it was")
	check(_read(PLAYED) == "played on" and not FileAccess.file_exists(BACKUP), "the playtest is kept aside, and the backup is used up")

	_clear()
	_write(SAVE, OWN)
	check(tool.prepare(SAVE, "user://no_such_folder/backup.json", state) != "" and _read(SAVE) == OWN, "when the backup fails the save is left alone")
	_clear()
	check(tool.prepare(SAVE, BACKUP, state) == "" and not FileAccess.file_exists(BACKUP), "with no save yet there is nothing to back up")
	_clear()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
