extends SceneTree
## Checks the opening film: it comes out of the black after Begin, the first scene stands still behind it, every shot has its turn, nothing the player
## presses gets through to the game, Esc and the Skip button end it, and then the scene plays from its start.
## Run: Godot --headless --path . -s res://tests/opening_film_test.gd

var failures := 0


func check(passed: bool, what: String) -> void:
	print(("  ok    " if passed else "  FAIL  ") + what)
	if not passed:
		failures += 1


func _wait_for(what: Callable, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if what.call():
			return true
		await process_frame
	return false


func _press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		root.push_input(event)
	await process_frame


func _begin() -> CanvasLayer:
	paused = false
	change_scene_to_file("res://scenes/StartScreen.tscn")
	await _wait_for(func(): return current_scene != null and current_scene.has_method("_start_new_game"), 5.0)
	current_scene._start_new_game()
	await _wait_for(func(): return root.has_node("OpeningFilm") and root.get_node("OpeningFilm")._running, 12.0)
	return root.get_node_or_null("OpeningFilm")


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://opening_film_test.json"
	save.state = save.new_game_state()

	# The film by itself, moment by moment.
	var film = load("res://scripts/cutscenes/opening_film.gd").new()
	root.add_child(film)
	check(film.length >= 20.0 and film.length <= 30.0, "it is 20 to 30 seconds long (%.1f)" % film.length)
	for path in film._files():
		check(ResourceLoader.exists(path), path.get_file() + " is there")
	var one_at_a_time := true
	var covered := true
	var seen := {}
	while film.time < film.length - 0.1:
		film.time += 0.1
		film._show(0.1)
		var on: Array = film.shots.keys().filter(func(key): return film.shots[key].node.visible)
		one_at_a_time = one_at_a_time and on.size() == 1
		for key in on:
			seen[key] = true
		for key in {"hill": "far", "road": "road", "faces": "behind", "house": "house"}:
			var part: Sprite2D = film._parts[{"hill": "far", "road": "road", "faces": "behind", "house": "house"}[key]]
			if on.has(key):
				var half: Vector2 = part.texture.get_size() * part.scale / 2.0
				covered = covered and absf(part.position.x) <= half.x - film.SIZE.x / 2.0 + 1.5 and absf(part.position.y) <= half.y - film.SIZE.y / 2.0 + 1.5
	check(one_at_a_time and seen.size() == 4, "the four shots come one after the other")
	check(covered, "the camera never looks past the edge of a painting")
	film.free()

	# From Begin, ended with Esc.
	film = await _begin()
	check(film != null, "it starts after Begin")
	check(paused and current_scene.scene_file_path == "res://scenes/ExteriorHome.tscn", "the first scene stands still behind it")
	var from: Vector2 = current_scene.player.position
	await _wait_for(func(): return film.time > 2.0, 8.0)
	await _press(KEY_ENTER)
	await _press(KEY_I)
	check(film._leaving == 0.0 and paused, "other keys do nothing")
	check(current_scene.player.position.distance_to(from) < 12.0, "nobody walks behind it")
	await _press(KEY_ESCAPE)
	check(not paused, "Esc ends it and the scene begins")
	check(not root.get_node("HudEvents").screen_open, "and does not open the pause menu")
	check(await _wait_for(func(): return not is_instance_valid(film), 4.0), "it goes away")
	check(current_scene.scripted and save.state.world_state.get("opening_stage", "") == "pending", "the front yard plays from its start")

	# Again, ended with the button.
	film = await _begin()
	film.skip.pressed.emit()
	await process_frame
	check(not paused and film.skip.disabled, "the Skip button ends it too")
	check(await _wait_for(func(): return not is_instance_valid(film), 4.0), "and it goes away")

	# Left alone it ends by itself.
	film = await _begin()
	film.time = film.length - 1.7
	check(await _wait_for(func(): return not is_instance_valid(film), 6.0) and not paused, "left alone, it ends by itself and the game goes on")
	print("opening_film_test: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
	quit(0 if failures == 0 else 1)
