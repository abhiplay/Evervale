extends SceneTree
## Cuts Amelia's pictures at home out of the painted sheets in docs/art_requests/cast/home/.
## godot --headless --path . -s res://tools/cut_home_poses.gd -- poses <sheet.png> <name,name,name> [<height of the standing figure in the sheet>]
##   three columns of two pictures on flat magenta -> assets/characters/amelia/home/<name>.png: the two side by side, feet on row 641, at the
##   scale of her walk sheets (590 from feet to hair). Prints the height of the first figure, to give to a sheet whose first one is not standing.
## godot --headless --path . -s res://tools/cut_home_poses.gd -- bed
##   the bed with the two of them asleep -> assets/environments/bedroom_asleep.png, to lie over the bedroom's picture at BED.

const Items = preload("res://tools/cut_items.gd")
const FOLDER := "res://docs/art_requests/cast/home/"
const HEIGHT := 590.0
const FEET := 641
const TALL := 667
## Where the bed's picture (ref_bed.png) was taken from the bedroom's, and the part of it that is used: the bed itself.
const CROP := Rect2i(500, 215, 448, 672)
const BED := Rect2i(553, 296, 340, 452)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "bed":
		_bed()
	else:
		_poses(a)
	quit()


func _poses(a: PackedStringArray) -> void:
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(FOLDER + a[1]))
	sheet.convert(Image.FORMAT_RGBA8)
	Items._clear_magenta(sheet)
	sheet.adjust_bcs(1.08, 1.13, 1.33) # as the rest of the cast (cut_walk_rows.gd, GRADE)
	var names := a[2].split(",")
	var cell := Vector2i(sheet.get_width() / names.size(), sheet.get_height() / 2)
	var standing := float(a[3]) if a.size() > 3 else 0.0
	for i in names.size():
		var pair := []
		for row in 2:
			var part := sheet.get_region(Rect2i(Vector2i(i, row) * cell, cell))
			Items._drop_specks(part)
			pair.append(part)
		var boxes := pair.map(func(p): return p.get_used_rect())
		if standing == 0.0:
			standing = boxes[0].size.y
		print(names[i], " ", boxes, " standing ", standing)
		var k := HEIGHT / standing
		# Both pictures keep their place across the cell, and stand on the same line.
		var left := mini(boxes[0].position.x, boxes[1].position.x)
		var right := maxi(boxes[0].end.x, boxes[1].end.x)
		var body := (left + right) / 2 if a.size() > 4 else _body(pair[0], boxes[0])
		var half := maxi(body - left, right - body)
		var wide := ceili(half * 2 * k) + 8
		var strip := Image.create(wide * 2, TALL, false, Image.FORMAT_RGBA8)
		for row in 2:
			var part: Image = pair[row].get_region(boxes[row])
			part.fix_alpha_edges()
			part.resize(roundi(boxes[row].size.x * k), roundi(boxes[row].size.y * k), Image.INTERPOLATE_LANCZOS)
			strip.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(row * wide + wide / 2 + roundi((boxes[row].position.x - body) * k), FEET - part.get_height()))
		strip.fix_alpha_edges()
		# Without the finest detail, as the walk sheets (cut_walk_rows.gd, _save).
		var size := strip.get_size()
		strip.resize(roundi(size.x / 1.8), roundi(size.y / 1.8), Image.INTERPOLATE_LANCZOS)
		strip.resize(size.x, size.y, Image.INTERPOLATE_CUBIC)
		DirAccess.make_dir_recursive_absolute("res://assets/characters/amelia/home")
		strip.save_png("res://assets/characters/amelia/home/%s.png" % names[i])


## The middle of the figure itself, without what she holds out: that of her head.
func _body(image: Image, box: Rect2i) -> int:
	return image.get_region(Rect2i(box.position, Vector2i(box.size.x, box.size.y / 8))).get_used_rect().get_center().x + box.position.x


func _bed() -> void:
	var picture := Image.load_from_file(ProjectSettings.globalize_path(FOLDER + "bed_asleep.png"))
	picture.convert(Image.FORMAT_RGBA8)
	picture.resize(CROP.size.x, CROP.size.y, Image.INTERPOLATE_LANCZOS)
	var bed := picture.get_region(Rect2i(BED.position - CROP.position, BED.size))
	# Soft edges, so no line shows between the two paintings.
	for y in bed.get_height():
		for x in bed.get_width():
			var edge := mini(mini(x, bed.get_width() - 1 - x), mini(y, bed.get_height() - 1 - y))
			var c := bed.get_pixel(x, y)
			c.a = clampf(edge / 8.0, 0.0, 1.0)
			bed.set_pixel(x, y, c)
	bed.save_png("res://assets/environments/bedroom_asleep.png")
