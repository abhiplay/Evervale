extends SceneTree
## Cuts the tall figure (docs/art_requests/spirit, painted on a transparent background) into the two poses of scripts/forest_spirit.gd and its
## close-up, turned to look right like everybody's. Run: godot --headless --path . -s res://tools/cut_spirit.gd

const FROM := "res://docs/art_requests/spirit/"
const POSE_HEIGHT := 700
const CLOSE_UP_HEIGHT := 900


func _initialize() -> void:
	var poses := _open("poses.png")
	var half := poses.get_width() / 2
	# The reaching hand comes a little over the middle: cut in the widest empty gap between the two.
	var used := 0
	var best := Vector2i(half, 0)
	var start := -1
	for x in poses.get_width():
		var empty := true
		for y in range(0, poses.get_height(), 2):
			if poses.get_pixel(x, y).a > 0.1:
				empty = false
				used += 1
				break
		if empty and start < 0:
			start = x
		elif not empty and start >= 0:
			if start > 0 and x - start > best.y:
				best = Vector2i((x + start) / 2, x - start)
			start = -1
	print("gap at %s" % best)
	_save(poses.get_region(Rect2i(0, 0, best.x, poses.get_height())), POSE_HEIGHT, "res://assets/characters/forest_spirit/standing.png")
	_save(poses.get_region(Rect2i(best.x, 0, poses.get_width() - best.x, poses.get_height())), POSE_HEIGHT, "res://assets/characters/forest_spirit/reaching.png")
	var close := _open("close_up.png")
	close.flip_x()
	_save(close, CLOSE_UP_HEIGHT, "res://assets/portraits/forest_spirit/neutral.png")
	quit()


func _open(file: String) -> Image:
	var picture := Image.load_from_file(ProjectSettings.globalize_path(FROM + file))
	picture.convert(Image.FORMAT_RGBA8)
	print("%s %s, corner alpha %.2f" % [file, picture.get_size(), picture.get_pixel(3, 3).a])
	return picture


func _save(picture: Image, height: int, to: String) -> void:
	# What is all but empty goes, so the cut is to the figure.
	for y in picture.get_height():
		for x in picture.get_width():
			if picture.get_pixel(x, y).a < 0.04:
				picture.set_pixel(x, y, Color(0, 0, 0, 0))
	var cut := picture.get_region(picture.get_used_rect())
	cut.fix_alpha_edges()
	cut.resize(roundi(cut.get_width() * float(height) / cut.get_height()), height, Image.INTERPOLATE_LANCZOS)
	cut.save_png(to)
	print("%s %s" % [to, cut.get_size()])
