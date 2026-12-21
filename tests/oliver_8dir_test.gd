extends SceneTree
## Checks: Oliver's eight directions each have their own eight-frame walk strip and standing pose, all the same size, with
## transparent corners, feet on one line, and nothing pointing at another direction's strip. Run:
## Godot --headless --path . -s res://tests/oliver_8dir_test.gd

const DIRS := ["south", "south_east", "east", "north_east", "north", "north_west", "west", "south_west"]
const FEET_ROW := 640
const FRAME_W := 300
const FRAME_H := 667

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/oliver_animations.json"))
	var by_name := {}
	for anim in data.animations:
		by_name[anim.name] = anim
	check(by_name.size() == 8 and data.animations.size() == 8, "eight animations, one per direction")

	var seen_walk := {}
	var seen_idle := {}
	for d in DIRS:
		print("walk_%s" % d)
		var a: Dictionary = by_name.get("walk_" + d, {})
		check(not a.is_empty(), "walk_%s is in the data" % d)
		if a.is_empty():
			continue
		var own: String = "res://assets/characters/oliver/walk_%s/walk_%s.png" % [d, d]
		check(a.file == own, "walk_%s plays its own strip (%s)" % [d, a.file])
		check(not seen_walk.has(a.file), "no other direction uses that strip")
		seen_walk[a.file] = true
		check(a.frames == 8 and a.frame_width == FRAME_W and a.frame_height == FRAME_H and a.anchor_y == FEET_ROW,
			"8 frames of %d x %d, feet on row %d" % [FRAME_W, FRAME_H, FEET_ROW])
		var strip: Image = (load(a.file) as Texture2D).get_image()
		check(strip.get_width() == 8 * FRAME_W and strip.get_height() == FRAME_H, "the strip is 8 frames wide (%s)" % strip.get_size())
		var distinct := {}
		for i in 8:
			var frame := strip.get_region(Rect2i(i * FRAME_W, 0, FRAME_W, FRAME_H))
			var ok_corners := true
			for p in [Vector2i(0, 0), Vector2i(FRAME_W - 1, 0), Vector2i(0, FRAME_H - 1), Vector2i(FRAME_W - 1, FRAME_H - 1)]:
				if frame.get_pixelv(p).a > 0.0:
					ok_corners = false
			var used := _opaque_rect(frame)
			var foot := used.end.y - 1
			check(ok_corners, "frame %d has transparent corners" % i)
			check(absi(foot - FEET_ROW) <= 1, "frame %d stands on the foot line (lowest opaque row %d)" % [i, foot])
			check(used.position.x > 0 and used.end.x < FRAME_W and used.position.y > 0, "frame %d is not cut off by the frame edge" % i)
			distinct[frame.get_data().hex_encode().sha256_text()] = true
		check(distinct.size() == 8, "the eight frames are all different")
		# the loose frame files beside the strip match the strip
		var f0 := Image.load_from_file(ProjectSettings.globalize_path("res://assets/characters/oliver/walk_%s/frame_00.png" % d))
		check(f0.get_size() == Vector2i(FRAME_W, FRAME_H), "frame_00.png is %d x %d" % [FRAME_W, FRAME_H])

		var idle_path: String = a.get("idle_file", "")
		check(idle_path == "res://assets/characters/oliver/idle/idle_%s.png" % d, "walk_%s has its own standing pose" % d)
		check(not seen_idle.has(idle_path), "no other direction uses that standing pose")
		seen_idle[idle_path] = true
		if ResourceLoader.exists(idle_path):
			var idle: Image = (load(idle_path) as Texture2D).get_image()
			check(idle.get_size() == Vector2i(FRAME_W, FRAME_H), "the standing pose is %d x %d" % [FRAME_W, FRAME_H])
			var iu := _opaque_rect(idle)
			check(absi(iu.end.y - 1 - FEET_ROW) <= 1, "the standing pose is on the foot line (row %d)" % (iu.end.y - 1))
			check(idle.get_pixel(0, 0).a == 0.0 and idle.get_pixel(FRAME_W - 1, FRAME_H - 1).a == 0.0, "the standing pose has transparent corners")
			var walk_h := _opaque_rect(strip.get_region(Rect2i(0, 0, FRAME_W, FRAME_H))).size.y
			var ratio := float(iu.size.y) / float(walk_h)
			check(ratio > 0.93 and ratio < 1.07, "the standing pose is the height of walk frame 0 (%.3f)" % ratio)
		else:
			check(false, "%s exists" % idle_path)

	print("The sprite")
	var sprite := CharacterSprite.new()
	sprite.animations_path = "res://data/oliver_animations.json"
	root.add_child(sprite)
	for i in 3:
		await process_frame
	check(sprite.animation == "walk_south_idle" and not sprite.is_playing(), "he starts standing, facing the viewer")
	for step in 8:
		var dir := Vector2.from_angle(step * PI / 4.0)
		sprite.update_movement(dir)
		var walk := "walk_%s" % ["east", "south_east", "south", "south_west", "west", "north_west", "north", "north_east"][step]
		check(sprite.animation == walk and sprite.is_playing(), "moving %d degrees plays %s" % [step * 45, walk])
		sprite.update_movement(Vector2.ZERO)
		check(sprite.animation == walk + "_idle" and not sprite.is_playing() and sprite.frame == 0, "stopping shows the %s standing pose" % walk)
	sprite.update_movement(Vector2(1, 0))
	sprite.update_movement(Vector2.ZERO)
	sprite.update_movement(Vector2(1, 0))
	check(sprite.animation == "walk_east" and sprite.is_playing(), "walking again in the same direction plays the walk, not the pose")
	sprite.face(Vector2(0, -1))
	check(sprite.animation == "walk_north_idle" and not sprite.is_playing(), "face() stands in the pose of that direction")

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _opaque_rect(img: Image) -> Rect2i:
	var x0 := img.get_width()
	var x1 := -1
	var y0 := img.get_height()
	var y1 := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
				y0 = mini(y0, y)
				y1 = maxi(y1, y)
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
