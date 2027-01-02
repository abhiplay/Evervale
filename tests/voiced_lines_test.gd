extends SceneTree
## Every line with a voice, wherever it is written: its recording and its mouth track are there, belong together and fit
## the words, and a whole talk plays each recording with its own line.

const PLACES := ["res://scripts", "res://data"]
const RECORDINGS := "res://assets/audio/voices/"
const LIPS := "res://data/voices/"

var _failed := 0


func _check(what: String, good: bool) -> void:
	print("  ok   " if good else "  FAIL ", what)
	if not good:
		_failed += 1


func _files(folder: String) -> Array:
	var found: Array = []
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "json"]:
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder.path_join(inner)))
	return found


func _initialize() -> void:
	await process_frame
	var line := RegEx.create_from_string("\\{\"text\": ?\"((?:[^\"\\\\]|\\\\.)*)\"[^{}]*?\"voice\": ?\"(\\w+)\"")
	var words := {}
	for place in PLACES:
		for file in _files(place):
			for hit in line.search_all(FileAccess.get_file_as_string(file)):
				words[hit.get_string(2)] = hit.get_string(1).c_unescape()
	_check("voiced lines are found (%d)" % words.size(), words.size() >= 17)
	for voice in words:
		var path: String = RECORDINGS + voice + ".mp3"
		if not ResourceLoader.exists(path) or not FileAccess.file_exists(LIPS + voice + ".json"):
			_check("%s has a recording and a mouth track" % voice, false)
			continue
		var seconds: float = load(path).get_length()
		var track: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LIPS + voice + ".json"))
		var pace: float = words[voice].length() / seconds
		_check("%s: %.1f s, %.0f letters a second, mouth track fits" % [voice, seconds, pace],
				absf(seconds - float(track.seconds)) < 0.1 and pace > 6.0 and pace < 22.0)
	for file in DirAccess.get_files_at(RECORDINGS):
		if file.get_extension() == "mp3":
			_check("%s is used by a line" % file, words.has(file.get_basename()))

	# The talk at home after the shed, line by line.
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var box = load("res://scripts/scene_dialogue.gd").new()
	layer.add_child(box)
	await process_frame
	await process_frame
	var heard: Array = []
	for part in load("res://scripts/shed_stranger.gd").TALK:
		box.say(part[0], part.slice(1))
		while box.is_open:
			await process_frame
			if box._voice.playing:
				var playing: String = box._voice.stream.resource_path.get_file().get_basename()
				if heard.is_empty() or heard[-1] != playing:
					heard.append(playing)
					_check("%s is heard with its own words" % playing, words[playing].begins_with(box._text_label.text))
			box.advance()
	_check("the talk plays its four voices in order", heard == ["amelia_there_you_are", "oliver_at_the_shed", "oliver_she_ran", "amelia_tomorrow"])
	print("FAILED %d" % _failed if _failed else "all good")
	quit(1 if _failed else 0)
