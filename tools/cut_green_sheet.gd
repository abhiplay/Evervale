extends SceneTree
## Cuts a character sheet painted on a plain green background into frames with a clear background.
## A strip:    godot --headless --path . -s res://tools/cut_green_sheet.gd -- strip <sheet.png> <out.png> <out.json> <columns> <rows> <height of a frame>
##             (all frames in one row, each cell whole, and in the json the tip of the rod: the highest point on the right half)
## Portraits:  godot --headless --path . -s res://tools/cut_green_sheet.gd -- portraits <sheet.png> <folder> <name,name,...>
##             (one row, one picture per name, each cropped to its figure)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(args[1]))
	sheet.convert(Image.FORMAT_RGBA8)
	_clear_green(sheet)
	if args[0] == "strip":
		_strip(sheet, args)
	else:
		_portraits(sheet, args)
	quit()


## Takes the green out: how pure the green is says how clear the pixel is, and no pixel keeps more green than its other colours allow.
func _clear_green(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			var other := maxf(c.r, c.b)
			if c.g > other and c.g > 0.12:
				var pure := (c.g - other) / c.g
				var alpha := 1.0 - smoothstep(0.18, 0.72, pure)
				c = Color(c.r, other, c.b, alpha) if alpha > 0.03 else Color(0, 0, 0, 0)
				image.set_pixel(x, y, c)


func _strip(sheet: Image, args: PackedStringArray) -> void:
	var columns := int(args[4])
	var rows := int(args[5])
	var cell := Vector2i(sheet.get_width() / columns, sheet.get_height() / rows)
	var size := Vector2i(roundi(float(args[6]) * cell.x / cell.y), int(args[6]))
	var out := Image.create(size.x * columns * rows, size.y, false, Image.FORMAT_RGBA8)
	var tips := []
	var soles := []
	for i in columns * rows:
		var frame := sheet.get_region(Rect2i(Vector2i(i % columns, i / columns) * cell, cell))
		var box := frame.get_used_rect()
		frame.fix_alpha_edges()
		frame.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(frame, Rect2i(Vector2i.ZERO, size), Vector2i(i * size.x, 0))
		tips.append(_tip(frame))
		soles.append(roundi(float(box.end.y) * size.y / cell.y))
	if args.size() > 7:
		# The grade of the walking figures (tools/cut_walk_rows.gd, GRADE), for a person: brightness,contrast,saturation.
		var grade := args[7].split(",")
		out.fix_alpha_edges()
		out.adjust_bcs(float(grade[0]), float(grade[1]), float(grade[2]))
	out.save_png(ProjectSettings.globalize_path(args[2]))
	var file := FileAccess.open(args[3], FileAccess.WRITE)
	file.store_string(JSON.stringify({"frame_width": size.x, "frame_height": size.y, "frames": columns * rows, "soles": soles, "tips": tips}, "\t", false))
	print("frames ", size, " soles ", soles, " tips ", tips)


func _tip(frame: Image) -> Array:
	for y in frame.get_height():
		for x in range(frame.get_width() - 1, frame.get_width() / 2, -1):
			if frame.get_pixel(x, y).a > 0.35:
				return [x, y]
	return [0, 0]


func _portraits(sheet: Image, args: PackedStringArray) -> void:
	var names := args[3].split(",")
	# The figures nearly touch, so the cuts go where the least is drawn, near each even share of the width.
	var cuts := [0]
	for i in range(1, names.size()):
		var middle := sheet.get_width() * i / names.size()
		var best := middle
		var least := INF
		for x in range(middle - 60, middle + 60):
			var drawn := absf(x - middle) * 0.01
			for y in range(0, sheet.get_height(), 2):
				drawn += sheet.get_pixel(x, y).a
			if drawn < least:
				least = drawn
				best = x
		print("cut at ", best, " (", snappedf(least, 0.1), " drawn there)")
		cuts.append(best)
	cuts.append(sheet.get_width())
	for i in names.size():
		var part := sheet.get_region(Rect2i(cuts[i], 0, cuts[i + 1] - cuts[i], sheet.get_height()))
		part = part.get_region(part.get_used_rect())
		part.fix_alpha_edges()
		part.save_png(ProjectSettings.globalize_path("%s/%s.png" % [args[2], names[i]]))
		print(names[i], " ", part.get_size())
