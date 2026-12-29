extends SceneTree
## Checks the own-art townspeople (Elder Ashby, Rose): data points at their sheets, the idle strips and every portrait
## expression load, and each figure stands as tall as the licensed townspeople beside them.
## Run: Godot --headless --path . -s res://tests/npc_art_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _height(base: String) -> float:
	var sprite := NpcSprite.new()
	sprite.sheet_base = base
	root.add_child(sprite)
	var tex: Texture2D = sprite.sprite_frames.get_frame_texture("idle", 0)
	var h := tex.get_image().get_used_rect().size.y * sprite.scale.y
	sprite.queue_free()
	return h


func _initialize() -> void:
	await process_frame
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))
	var sheets := {}
	for person in data.people:
		if person.id in ["elder_ashby", "rose_west"]:
			sheets[person.id] = person.sprite
	check(sheets.get("elder_ashby", "") == "res://assets/characters/npcs/ashby", "Elder Ashby uses ashby")
	check(sheets.get("rose_west", "") == "res://assets/characters/npcs/rose_west", "Rose uses rose_west")

	var reference := _height("res://assets/characters/npcs/henry_collins")
	var art := {"elder_ashby": "ashby", "rose": "rose_west"}
	for name: String in art:
		var base: String = "res://assets/characters/npcs/" + art[name]
		var h := _height(base)
		check(absf(h - reference) <= reference * 0.06, "%s is as tall as the townspeople (%.1f vs %.1f)" % [name, h, reference])
		for emotion in ["neutral", "smile", "happy", "laughing", "thinking", "surprised", "worried", "sad", "warm", "gesture", "wince"]:
			var p: Texture2D = load("res://assets/portraits/%s/%s.png" % [name, emotion])
			check(p != null and p.get_height() > 400, "%s portrait '%s' loads" % [name, emotion])
	# Everyone drawn from a sheet has the new art: a standing pose in each direction, and a walk of eight steps if they walk about.
	for person in data.people:
		if person.get("look", "") != "sprite":
			continue
		var stand: Texture2D = load(person.sprite + "_stand.png") if ResourceLoader.exists(person.sprite + "_stand.png") else null
		check(stand != null and stand.get_size() == Vector2(291, 291 * 4), "%s stands in four directions" % person.id)
		var walks: bool = ResourceLoader.exists(person.sprite + "_walk.png")
		check(walks or person.get("wander", 0) == 0, "%s has a walk if they walk about" % person.id)
		if walks:
			var walk: Image = (load(person.sprite + "_walk.png") as Texture2D).get_image()
			check(walk.get_size() == Vector2i(291 * 8, 291 * 4), "%s walks eight steps in four directions" % person.id)
			var whole := 0
			for i in 32:
				var used := walk.get_region(Rect2i(i % 8 * 291, i / 8 * 291, 291, 291)).get_used_rect()
				if used.size.y > 200 and used.position.x > 0 and used.end.x < 291 and used.position.y > 0 and used.end.y < 291:
					whole += 1
			check(whole == 32, "%s: every step is a whole figure (%d of 32)" % [person.id, whole])
	var dlg_portraits: Dictionary = SceneDialogue.PORTRAITS
	check(dlg_portraits.has("Elder Ashby") and dlg_portraits.has("Rose"), "dialogue knows both speakers' portraits")

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
