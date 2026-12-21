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
	check(sheets.get("elder_ashby", "") == "res://assets/characters/npcs/elder_ashby", "Elder Ashby uses elder_ashby")
	check(sheets.get("rose_west", "") == "res://assets/characters/npcs/rose", "Rose uses rose")

	var reference := _height("res://assets/characters/npcs/henry")
	var frames := {"elder_ashby": 21, "rose": 19}
	for name: String in frames:
		var base: String = "res://assets/characters/npcs/" + name
		var strip: Texture2D = load(base + "_idle.png")
		check(strip != null and strip.get_width() == NpcSprite.FRAME_W * frames[name] and strip.get_height() == NpcSprite.FRAME_H, "%s idle strip is %d frames of %dx%d" % [name, frames[name], NpcSprite.FRAME_W, NpcSprite.FRAME_H])
		var h := _height(base)
		check(absf(h - reference) <= reference * 0.06, "%s is as tall as the townspeople (%.1f vs %.1f)" % [name, h, reference])
		for i in range(1, frames[name] + 1):
			if not FileAccess.file_exists("%s/idle_%02d.png" % [base, i]):
				check(false, "%s full frame %d exists" % [name, i])
		for emotion in ["neutral", "smile", "happy", "laughing", "thinking", "surprised", "worried", "sad", "warm", "gesture", "wince"]:
			var p: Texture2D = load("res://assets/portraits/%s/%s.png" % [name, emotion])
			check(p != null and p.get_height() > 400, "%s portrait '%s' loads" % [name, emotion])
	var dlg_portraits: Dictionary = SceneDialogue.PORTRAITS
	check(dlg_portraits.has("Elder Ashby") and dlg_portraits.has("Rose"), "dialogue knows both speakers' portraits")

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
