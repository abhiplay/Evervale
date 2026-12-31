extends SceneTree
## Checks the way into a new game: Begin starts its sound and the black curtain, the first scene appears on the chord, the sound goes on into it, and
## the town's music comes in as it dies away.
## Run: Godot --headless --path . -s res://tests/new_game_sound_test.gd

var failures := 0


func check(passed: bool, what: String) -> void:
	print(("  ok    " if passed else "  FAIL  ") + what)
	if not passed:
		failures += 1


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	var music = root.get_node("/root/Music")
	save.save_path = "user://new_game_sound_test.json"
	save.state = save.new_game_state()
	save.save_game()
	load("res://scripts/ui/story_curtain.gd").with_film = false # the film between them has a test of its own: opening_film_test.gd
	var title = load("res://scenes/StartScreen.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	await _wait(0.3)
	title._on_pressed("new_game")
	check(title._confirm.visible and ResourceLoader.exists(title.NEW_GAME_PICTURE[0]), "New Game asks first, with its picture")
	title._confirm_yes.pressed.emit()
	await process_frame
	var curtain = root.get_node_or_null("StoryCurtain")
	var sound: AudioStreamPlayer = music.get_node_or_null("Begin")
	check(curtain != null and sound != null and sound.playing and sound.bus == &"Music", "Begin starts the sound and the curtain")
	check((sound.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_DISABLED, "the sound does not go round")
	title._start_new_game()
	await process_frame
	check(root.find_children("StoryCurtain*", "", false, false).size() == 1 and music.find_children("Begin*", "", false, false).size() == 1, "a second press does nothing")
	for i in 600:
		if curtain._black.color.a >= 1.0:
			break
		await process_frame
	check(current_scene == title and curtain._black.color.a == 1.0 and title._ambient.volume_linear < 0.01, "the title is black and its own sound is gone")
	for i in 600:
		if current_scene != null and current_scene != title:
			break
		await process_frame
	check(current_scene.scene_file_path == title_scene() and curtain._black.color.a == 1.0 and paused, "the first scene is put in behind the black and stands still")
	check(music.has_node("Begin") and music.get_node("Begin").playing, "the sound goes on into it")
	check(not music._players.has("town") or music._players["town"].volume_linear == 0.0, "the town's music waits")
	await _wait(4.0)
	check(not paused, "it moves once it is seen")
	check(not is_instance_valid(curtain), "the curtain has opened and gone")
	check(current_scene.scripted, "the opening scene plays")
	await _wait(4.5)
	check(not music.has_node("Begin") and music.piece == "town" and music._players["town"].volume_linear > 0.1, "and then there is the town's music")
	print("new_game_sound_test: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
	quit(0 if failures == 0 else 1)


func title_scene() -> String:
	return "res://scenes/ExteriorHome.tscn"
