extends SceneTree
## Checks the storyboard film by itself: half a minute in twelve shots, every painting with its map, one shot after the other, the words with the
## right shot, and a camera that never looks past the edge of a painting.
## Run: Godot --headless --path . -s res://tests/opening_story_test.gd

var failures := 0


func check(passed: bool, what: String) -> void:
	print(("  ok    " if passed else "  FAIL  ") + what)
	if not passed:
		failures += 1


func _initialize() -> void:
	await process_frame
	var film = load("res://scripts/cutscenes/opening_story.gd").new()
	root.add_child(film)
	var whole := 0.0
	for shot in film.SHOTS:
		whole += shot.length
		if not film.shots.any(func(here): return here.name == shot.name):
			print("  still to be painted: " + shot.name)
	check(film.SHOTS.size() == 12 and is_equal_approx(whole, 30.0), "the storyboard has twelve shots in thirty seconds")
	for path in film._files():
		check(ResourceLoader.exists(path), path.get_file() + " is there")
	var covered := true
	var in_turn := true
	var with_words := true
	var seen := {}
	while film.time < film.length - 0.06:
		film.time += 0.05
		film._show()
		var now: Array = film.shots.filter(func(shot): return film.time >= shot.start and film.time < shot.start + shot.length)
		if now.is_empty():
			continue
		in_turn = in_turn and now.size() == 1 and now[0].node.visible
		seen[now[0].name] = true
		var line: String = "%s:  “%s”" % [now[0].who, now[0].line] if now[0].has("line") else ""
		with_words = with_words and film._words.text == line
		for shot in film.shots:
			if shot.node.visible:
				var part: Sprite2D = shot.picture
				var half: Vector2 = film.SIZE * part.scale / 2.0
				covered = covered and absf(part.position.x) <= half.x - film.SIZE.x / 2.0 + 0.5 and absf(part.position.y) <= half.y - film.SIZE.y / 2.0 + 0.5
	check(in_turn and seen.size() == film.shots.size(), "the shots come one after the other")
	check(with_words, "each line is up with its own shot")
	check(covered, "the camera never looks past the edge of a painting")
	var words: Label = film._words
	var fits := true
	for shot in film.SHOTS:
		if shot.has("line"):
			var text := "%s:  “%s”" % [shot.who, shot.line]
			fits = fits and words.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.get_theme_font_size("font_size")).x < words.size.x
	check(fits, "every line fits on one row")
	film.free()
	print("opening_story_test: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
	quit(0 if failures == 0 else 1)
