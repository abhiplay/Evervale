extends SceneTree
## Checks the music (scripts/music.gd, data/music.json): every scene has a piece that is there and loops, the pieces cross over between
## scenes, go on when the next scene has the same one, change for lantern evening, and step back while people talk.
## Run: Godot --headless --path . -s res://tests/music_test.gd

var failures := 0
var music


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures += 1


func _initialize() -> void:
	await process_frame
	music = root.get_node("/root/Music")
	music.set_process(false) # the test moves its clock
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://music_test.json"

	print("The pieces")
	var pieces := {}
	for id in music._scenes.values() + music._nights.values():
		pieces[id] = true
	for id in pieces:
		var stream: AudioStreamWAV = load(music.PIECE % id)
		check(stream != null and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_begin == 0 and absf(stream.loop_end / float(stream.mix_rate) - stream.get_length()) < 0.01 and stream.get_length() >= 30.0, "%s loops from end to start (%.0f s)" % [id, stream.get_length()])
	check(DirAccess.get_files_at("res://assets/audio/music/").size() == pieces.size(), "no piece is left unused")

	print("Every scene has one")
	var without: Array[String] = []
	for folder in ["res://scenes/", "res://scenes/woodland/"]:
		for file in DirAccess.get_files_at(folder):
			var id := file.get_basename()
			if file.get_extension() == "tscn" and not id.begins_with("_") and not id in ["StartScreen", "CaveInterior_modular"] and not music._scenes.has(id):
				without.append(id)
	check(without.is_empty(), "none is forgotten %s" % [without])
	for id in music._scenes:
		if not ResourceLoader.exists("res://scenes/%s.tscn" % id) and not ResourceLoader.exists("res://scenes/woodland/%s.tscn" % id):
			check(false, "%s is a scene" % id)

	print("The volume settings")
	check(AudioServer.get_bus_index("Music") == 1 and AudioServer.get_bus_index("Sound") == 2, "music and sounds have a volume of their own")

	print("From scene to scene")
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	await _open("res://scenes/woodland/W01.tscn")
	await _run(4.0)
	check(_heard() == ["woods"], "the woods play in the woods %s" % [_heard()])
	var player: AudioStreamPlayer = music._players["woods"]
	check(player.playing and player.bus == &"Music" and absf(player.volume_linear - music.LEVEL) < 0.01, "at their level, on the music volume")
	await _open("res://scenes/woodland/W02.tscn")
	await _run(1.0)
	check(_heard() == ["woods"] and music._players["woods"] == player, "the next part of the woods goes on with the same piece")
	await _open("res://scenes/Cafe.tscn")
	await _run(1.0)
	check(_heard() == ["indoors", "woods"], "into the cafe: one fades in while the other fades out %s" % [_heard()])
	await _run(3.0)
	await process_frame
	check(_heard() == ["indoors"] and not is_instance_valid(player), "then only the cafe's is left")
	root.get_node("/root/HudEvents").dialogue_changed.emit(true)
	await _run(1.0)
	check(absf(music._players["indoors"].volume_linear - music.TALK_LEVEL) < 0.01, "it steps back while people talk")
	root.get_node("/root/HudEvents").dialogue_changed.emit(false)
	await _run(1.0)
	check(absf(music._players["indoors"].volume_linear - music.LEVEL) < 0.01, "and comes back after")
	paused = true
	await _run(0.2)
	check(music.can_process(), "it goes on while the game is paused")
	paused = false

	print("Lantern evening")
	var square = await _open("res://scenes/TownSquare.tscn")
	check(music.piece_for(square) == "town", "the square by day")
	var night := CanvasModulate.new()
	night.name = "NightTint"
	square.add_child(night)
	await _run(4.0)
	check(_heard() == ["lantern"], "the square by night %s" % [_heard()])

	current_scene.queue_free()
	for id in music._players:
		music._players[id].stop()
	await process_frame
	print("CHECK(S) FAILED: %d" % failures if failures > 0 else "All music checks passed.")
	quit(1 if failures > 0 else 0)


func _open(path: String) -> Node:
	if current_scene != null:
		current_scene.queue_free()
		await process_frame
	var scene = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	return scene


## Lets the music's clock run, giving the piece time to come from the disk first.
func _run(seconds: float) -> void:
	music._process(0.0)
	var until := Time.get_ticks_msec() + 10000
	while music._loading != "" and Time.get_ticks_msec() < until:
		await process_frame
		music._process(0.0)
	for i in roundi(seconds * 20.0):
		music._process(0.05)


func _heard() -> Array:
	var out: Array = music._players.keys().filter(func(id): return music._players[id].volume_linear > 0.0)
	out.sort()
	return out
