extends SceneTree
## The sounds of the story's tense moments (Music.tense(), tools/compose_story_sounds.mjs): they are there, a line of a talk brings its own, the
## scene's music steps back, a new one takes the place of the last, Skip is silent, and every line that asks for one asks for one there is.
## Run: Godot --headless --path . -s res://tests/story_sounds_test.gd

const SCRIPTS := ["silas", "hale_cabin_interior", "connection_board", "river_crossing", "living_garden", "mud_event", "ambient_events", "finale", "ending_sequence"]
var failures := 0


func check(good: bool, what: String) -> void:
	print(("  ok   " if good else "  FAIL ") + what)
	if not good:
		failures += 1


func _initialize() -> void:
	await process_frame
	var music = root.get_node("/root/Music")
	for id in music.TENSE_HOLDS:
		var stream: AudioStreamWAV = load(music.TENSE % id)
		check(stream != null and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED and stream.get_length() > 3.0 and stream.get_length() < 15.0, "%s is there and ends" % id)
	check(DirAccess.get_files_at("res://assets/audio/story/").size() == music.TENSE_HOLDS.size() * 2, "and no other lies unused")

	var asked := {}
	var find := RegEx.create_from_string("(?:\"tense\": ?|Music\\.tense(?:\\.bind)?\\()\"(\\w+)\"")
	var texts: Array = SCRIPTS.map(func(id): return FileAccess.get_file_as_string("res://scripts/%s.gd" % id))
	for i in texts.size():
		check(find.search(texts[i]) != null, "%s has a tense moment" % SCRIPTS[i])
	texts.append(FileAccess.get_file_as_string("res://data/people.json"))
	for text in texts:
		for found in find.search_all(text):
			asked[found.get_string(1)] = asked.get(found.get_string(1), 0) + 1
	print("       asked for: ", asked)
	check(asked.size() == music.TENSE_HOLDS.size() and asked.keys().all(func(id): return music.TENSE_HOLDS.has(id)), "each is used, and nothing else is asked for")

	var layer := CanvasLayer.new()
	root.add_child(layer)
	var box = load("res://scripts/scene_dialogue.gd").new()
	layer.add_child(box)
	await process_frame
	await process_frame
	box.say("Oliver", ["Good evening.", {"text": "Strange. I never told him.", "tense": "unease"}, "Well.", {"text": "There it is.", "tense": "shock"}])
	check(music._tense == null, "a usual line has none")
	box.advance()
	check(music._tense != null and music._tense.get_meta("id") == "unease" and music._tense.playing and music._tense.bus == &"Sound", "the line brings its sound, on the Sound volume")
	check(music._held > 2.0, "the scene's music steps back")
	var first = music._tense
	box.advance()
	check(music._tense == first and first.playing, "it goes on under the next line")
	box.advance()
	check(music._tense != first and music._tense.get_meta("id") == "shock", "a new one takes its place")
	await create_timer(0.8).timeout
	check(not is_instance_valid(first), "and the last fades out")
	box.advance()
	music._let_go()
	box.say("Oliver", ["One.", {"text": "Two.", "tense": "dread"}, "Three."])
	box._skip_talk()
	var heard := false
	while box.is_open:
		await process_frame
		heard = heard or music._tense != null
	check(not heard, "Skip runs past it in silence")
	print("story_sounds_test: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
	quit(mini(failures, 1))
