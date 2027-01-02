extends SceneTree
## Going on with a saved game: Continue and Load open the place he was in, by the way he had come in, behind the loading screen.
## Run: Godot --headless --path . -s res://tests/loading_screen_test.gd [-- <folder for pictures>]

var failures := 0
var save
var out := ""


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	failures += 0 if condition else 1


func _shoot(name: String) -> void:
	if out != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, name])


func _title() -> Node:
	if current_scene != null:
		current_scene.queue_free()
		current_scene = null
		await process_frame
	var screen = load("res://scenes/StartScreen.tscn").instantiate()
	root.add_child(screen)
	current_scene = screen
	for i in 3:
		await process_frame
	return screen


## Waits until the loading screen has gone, and gives back the scene that is there then.
func _through(name := "") -> Node:
	var shot := false
	for i in 3000:
		await process_frame
		var screen = root.get_node_or_null("LoadingScreen")
		if screen == null:
			break
		if name != "" and not shot and screen._card.modulate.a >= 1.0 and screen._share > 0.5:
			shot = true
			await _shoot(name)
	check(root.get_node_or_null("LoadingScreen") == null and not paused, "the loading screen goes, and the game runs")
	return current_scene


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://loading_screen_test.json"
	root.size = Vector2i(960, 540)
	if not OS.get_cmdline_user_args().is_empty():
		out = OS.get_cmdline_user_args()[0]

	print("The title without a save")
	for slot in 5:
		if FileAccess.file_exists(save.slot_path(slot)):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save.slot_path(slot)))
	save.state = save.new_game_state()
	var screen = await _title()
	check(root.gui_get_focus_owner() == screen._buttons["new_game"], "New Game is lit")
	check(screen.list_share(0) < 1.0, "the list comes in with the picture")
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.pressed = true
	root.push_input(key)
	check(screen.list_share(6) == 1.0, "a key brings it in at once")
	var cast = root.get_node_or_null("CastPictures")
	check(cast != null, "the walking pictures are read while the title is up")
	for i in 2000:
		if cast.share() >= 1.0:
			break
		await process_frame
	check(cast.share() >= 1.0 and cast._held.size() == 32 and ResourceLoader.has_cached("res://assets/characters/amelia/idle/idle_east.png"), "all of them, and they stay (%d)" % cast._held.size())

	print("Every place says where he is")
	for row in [["res://scenes/Lake.tscn", "from_map"], ["res://scenes/HomeFloor1.tscn", ""], ["res://scenes/LibraryStudy.tscn", ""], ["res://scenes/CaveInterior.tscn", ""],
			["res://scenes/HaleCabinInterior.tscn", ""], ["res://scenes/WorldMap.tscn", ""]]:
		save.state = load("res://tools/act1_end_save.gd").before_trail(save.new_game_state())
		save.state.pending_spawn = row[1]
		var place = load(row[0]).instantiate()
		root.add_child(place)
		await process_frame
		var held: Dictionary = save.read_slot(0).get("resume", {})
		check(held.get("scene", "") == row[0] and held.get("spawn", "-") == row[1], "%s is in the save" % row[0].get_file())
		place.free()

	print("Continue, in the forest")
	save.state = load("res://tools/act1_end_save.gd").before_trail(save.new_game_state())
	save.state.pending_spawn = "from_W02"
	var forest = load("res://scenes/woodland/W04.tscn").instantiate()
	root.add_child(forest)
	await process_frame
	var stood: Vector2 = forest.player.position
	forest.free()
	check(save.load_game(), "(the save is read again)")
	screen = await _title()
	check(root.gui_get_focus_owner() == screen._buttons["continue"], "Continue is lit when there is a game to go on with")
	screen._on_pressed("continue")
	screen._confirm_yes.pressed.emit()
	screen._continue_game()
	await process_frame
	check(root.get_children().filter(func(n): return n.name.begins_with("LoadingScreen")).size() == 1, "one loading screen, however often it is asked")
	check(paused, "the old scene stands still")
	var loading = root.get_node("LoadingScreen")
	var words: Array = loading.card_words("woodland_W04", save.state)
	check(words[0] == "Fallen Tree Crossing" and words[1].contains("Day") and words[2].begins_with("Next: "), "the card names the place, the day and what is next (%s)" % str(words))
	check(loading.painting("woodland_W04", save.state).contains("backdrops"), "over a painting of it")
	var words_box: Control = loading._card.get_node("Words")
	await process_frame
	check(Rect2(0, 0, 960, 540).encloses(words_box.get_global_rect()), "the words are on the screen")
	var place = await _through("forest")
	check(place.scene_file_path == "res://scenes/woodland/W04.tscn" and place.player.position.distance_to(stood) < 2.0, "he is at the Fallen Tree Crossing again, where he had come in")
	check(not place.scripted and not place.transitioning, "and can walk")

	print("Load, from the pause menu")
	check(save.save_slot(2), "(saved in slot 2)")
	save.state.pending_spawn = ""
	var menu = load("res://scripts/ui/pause_menu.gd").new()
	root.add_child(menu)
	menu.asked_slot = 2
	menu.confirming = "load"
	menu._confirmed()
	await process_frame
	place = await _through()
	check(place.scene_file_path == "res://scenes/woodland/W04.tscn", "the slot's place opens")
	menu.queue_free()

	print("Saves from before, and the opening")
	save.state.erase("resume")
	save.state.current_location = "lake"
	check(save.resume_scene() == "res://scenes/Lake.tscn" and save.state.pending_spawn == "from_map", "an older save opens the place it names")
	save.state.current_location = "cafe"
	check(save.resume_scene() == save.HOME_SCENE, "or home, when that place has no scene of its own")
	save.state = save._migrate(JSON.parse_string(JSON.stringify(save.state)))
	check(save.state.resume == {}, "and it is read without trouble")
	save.start_new_game()
	save.state.resume = {"scene": "res://scenes/Lake.tscn", "spawn": "", "id": "lake"}
	check(save.resume_scene() == save.HOME_SCENE, "a story whose opening has not played starts with it")
	for id in ["exterior_home", "home_floor1", "town_square", "world_map", "lake", "temple_interior", "library_study", ""]:
		check(ResourceLoader.exists(loadable(id)), "there is a picture for '%s'" % id)
	print("ALL CHECKS PASSED" if failures == 0 else "%d CHECK(S) FAILED" % failures)
	quit(0 if failures == 0 else 1)


func loadable(id: String) -> String:
	return load("res://scripts/ui/loading_screen.gd").painting(id, save.state)
