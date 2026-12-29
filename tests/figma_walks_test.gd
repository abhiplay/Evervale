extends SceneTree
## Checks the Figma-imported townsfolk art: the Townsman and Townswoman walk sheets (8 columns x 4 rows of 97x91,
## transparent corners, feet near the bottom edge, one-frame idle equal to walk frame 0), the portraits (384x497,
## transparent corners, neutral fallback) and the new photograph.
## Run: Godot --headless --path . -s res://tests/figma_walks_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _corners_clear(img: Image) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	return img.get_pixel(0, 0).a == 0.0 and img.get_pixel(w - 1, 0).a == 0.0 and img.get_pixel(0, h - 1).a == 0.0 and img.get_pixel(w - 1, h - 1).a == 0.0


func _initialize() -> void:
	await process_frame
	var bases := {
		"Townsman": "res://assets/characters/npcs/town_male_business_a",
		"Townswoman": "res://assets/characters/npcs/town_female_shorts",
	}
	for who: String in bases:
		var base: String = bases[who]
		var walk: Texture2D = load(base + "_walk.png")
		check(walk != null and walk.get_size() == Vector2(8 * NpcSprite.FRAME_W, 4 * NpcSprite.FRAME_H), "%s walk sheet is 8 x 4 frames of %dx%d" % [who, NpcSprite.FRAME_W, NpcSprite.FRAME_H])
		var idle: Texture2D = load(base + "_idle.png")
		check(idle != null and idle.get_size() == Vector2(NpcSprite.FRAME_W, NpcSprite.FRAME_H), "%s idle is one %dx%d frame" % [who, NpcSprite.FRAME_W, NpcSprite.FRAME_H])
		var wimg := walk.get_image()
		var iimg := idle.get_image()
		wimg.convert(Image.FORMAT_RGBA8)
		iimg.convert(Image.FORMAT_RGBA8)
		check(_corners_clear(wimg) and _corners_clear(iimg), "%s sheets have transparent corners" % who)
		check(wimg.get_region(Rect2i(0, 0, NpcSprite.FRAME_W, NpcSprite.FRAME_H)).get_data() == iimg.get_data(), "%s idle equals the first down-walk frame (no pop)" % who)
		var bad := 0
		for row in 4:
			for col in 8:
				var cell := wimg.get_region(Rect2i(col * NpcSprite.FRAME_W, row * NpcSprite.FRAME_H, NpcSprite.FRAME_W, NpcSprite.FRAME_H))
				var u := cell.get_used_rect()
				if u.size.y < 60 or u.end.y < 87 or u.end.y > NpcSprite.FRAME_H or u.position.x < 1 or u.end.x > NpcSprite.FRAME_W - 1:
					bad += 1
		check(bad == 0, "%s: all 32 frames hold a figure, feet at the bottom, nothing clipped sideways" % who)
		var sprite := NpcSprite.new()
		sprite.sheet_base = base
		root.add_child(sprite)
		var frames := sprite.sprite_frames
		var counts_ok := true
		for dir in NpcSprite.WALK_ROWS:
			counts_ok = counts_ok and frames.get_frame_count("walk_" + dir) == 8
		check(counts_ok and frames.get_frame_count("idle") == 1, "%s plays 8 frames per walk direction and a 1-frame idle" % who)
		sprite.walk(Vector2.RIGHT)
		check(sprite.animation == "walk_right", "%s walking right plays walk_right" % who)
		sprite.queue_free()
	# The loader still gives older 7-column sheets seven frames.
	# Those sheets are licensed and are not in the repository, so this is checked only where they are present.
	if ResourceLoader.exists("res://assets/characters/npcs/henry_walk.png"):
		var old := NpcSprite.new()
		old.sheet_base = "res://assets/characters/npcs/henry"
		root.add_child(old)
		check(old.sprite_frames.get_frame_count("walk_down") == NpcSprite.WALK_COLUMNS, "an older 679 px sheet (Henry) still has %d walk frames" % NpcSprite.WALK_COLUMNS)
		old.queue_free()

	for who: String in ["townsman", "townswoman"]:
		var p: Texture2D = load("res://assets/portraits/%s/neutral.png" % who)
		check(p != null and p.get_height() == 720, "%s neutral portrait is 720 tall" % who)
		var pi := p.get_image()
		pi.convert(Image.FORMAT_RGBA8)
		check(_corners_clear(pi), "%s portrait has a transparent background" % who)
	var g: Texture2D = load("res://assets/portraits/townsman/gesture.png")
	check(g != null and g.get_size() == (load("res://assets/portraits/townsman/neutral.png") as Texture2D).get_size(), "townsman gesture portrait is as big as the neutral one")
	check(SceneDialogue.PORTRAITS.get("Townsman", "") == "res://assets/portraits/townsman/", "PORTRAITS maps Townsman")
	check(SceneDialogue.PORTRAITS.get("Townswoman", "") == "res://assets/portraits/townswoman/", "PORTRAITS maps Townswoman")
	for who in ["Townsman", "Townswoman"]:
		check(ResourceLoader.exists(SceneDialogue.PORTRAITS[who] + "neutral.png"), "%s portrait folder resolves a neutral image (every other emotion falls back to it)" % who)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json"))
	var speakers := {}
	for person in data.people:
		if person.id in ["townsman_business", "townswoman_shorts"]:
			speakers[person.id] = person.get("speaker", "")
	check(speakers.get("townsman_business", "") == "Townsman" and speakers.get("townswoman_shorts", "") == "Townswoman", "people.json speakers are Townsman and Townswoman")

	var photo: Texture2D = load("res://assets/items/photo_placeholder_new.png")
	check(photo != null and photo.get_width() > 800 and photo.get_height() > 700, "the new photograph loads (%s)" % (str(photo.get_size()) if photo else "missing"))
	var ph := photo.get_image()
	ph.convert(Image.FORMAT_RGBA8)
	check(_corners_clear(ph), "the photograph has transparent corners")
	check(load("res://assets/items/photo_placeholder.png") != null, "the old photo_placeholder.png is still there")

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
