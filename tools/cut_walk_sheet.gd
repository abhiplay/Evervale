## Cuts an 8-frame walk sheet into the game's strip: 8 cells of 300x667, feet on row 640.
## godot --headless --path . -s res://tools/cut_walk_sheet.gd -- <sheet.png> <out.png> [flip]
extends SceneTree

const FRAMES := 8
const CELL := Vector2i(300, 667)
const FEET := 640
const HEIGHT := 500.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var img := Image.load_from_file(args[0])
	img.convert(Image.FORMAT_RGBA8)
	_clear_background(img)
	var boxes := _figures(img)
	if boxes.size() != FRAMES:
		printerr("CUT FAILED: %d figures in %s" % [boxes.size(), args[0]])
		quit(1)
		return
	var first: Rect2i = boxes[0]
	var z := HEIGHT / first.size.y
	var lean := first.get_center().x - _head_x(img, first)
	# A long stride can reach past its cell: the whole sheet then moves by the same amount, so the walk stays steady.
	var left := INF
	var right := -INF
	for box in boxes:
		var x := 150 + (box.position.x - _head_x(img, box) - lean) * z
		left = minf(left, x)
		right = maxf(right, x + box.size.x * z)
	var shift := minf(0.0, CELL.x - 2 - right)
	shift += maxf(0.0, 2 - left - shift)
	var strip := Image.create(CELL.x * FRAMES, CELL.y, false, Image.FORMAT_RGBA8)
	for i in FRAMES:
		var box: Rect2i = boxes[i]
		var part := img.get_region(box)
		part.resize(roundi(box.size.x * z), roundi(box.size.y * z), Image.INTERPOLATE_LANCZOS)
		var middle := _head_x(img, box) + lean
		var at := Vector2i(roundi(150 + shift + (box.position.x - middle) * z), roundi(FEET + (box.position.y - first.end.y) * z))
		if at.x < 0 or at.x + part.get_width() > CELL.x or at.y + part.get_height() > CELL.y:
			printerr("CUT WARNING: frame %d does not fit: %s %s" % [i + 1, at, part.get_size()])
		if args.size() > 2:
			part.flip_x()
			at.x = CELL.x - at.x - part.get_width()
		strip.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), at + Vector2i(CELL.x * i, 0))
		print("frame %d box %s at %s size %s" % [i + 1, box, at, part.get_size()])
	strip.fix_alpha_edges()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(args[1]).get_base_dir())
	strip.save_png(args[1])
	quit()


func _pale(c: Color) -> bool:
	return c.a < 0.75 or (minf(c.r, minf(c.g, c.b)) > 0.62 and c.s < 0.14)


## Everything pale that touches the border goes, and pale pockets below the face (between legs, under an arm).
func _clear_background(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var gone := PackedByteArray()
	gone.resize(w * h)
	for start in w * h:
		if seen[start] == 1 or not _pale(img.get_pixel(start % w, start / w)):
			continue
		var pocket := PackedInt32Array([start])
		seen[start] = 1
		var border := false
		var k := 0
		while k < pocket.size():
			var p := pocket[k]
			k += 1
			var x := p % w
			var y := p / w
			if x == 0 or y == 0 or x == w - 1 or y == h - 1:
				border = true
			for n in [Vector2i(x - 1, y), Vector2i(x + 1, y), Vector2i(x, y - 1), Vector2i(x, y + 1)]:
				if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or seen[n.y * w + n.x] == 1:
					continue
				if _pale(img.get_pixel(n.x, n.y)):
					seen[n.y * w + n.x] = 1
					pocket.append(n.y * w + n.x)
		if border or (pocket.size() > 40 and start / w > h * 0.4):
			for p in pocket:
				gone[p] = 1
	# The edge pixels are outline mixed with the pale backing: turn the pale share into transparency.
	var edge := {}
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var p := y * w + x
			if gone[p] == 0 and (gone[p - 1] + gone[p + 1] + gone[p - w] + gone[p + w]) > 0:
				var c := img.get_pixel(x, y)
				var light := (c.get_luminance() - 0.12) / 0.8
				edge[Vector2i(x, y)] = Color(0.12, 0.09, 0.06, clampf(1.0 - light, 0.0, 1.0) * c.a)
	for at in edge:
		img.set_pixelv(at, edge[at])
	for p in w * h:
		if gone[p] == 1:
			img.set_pixel(p % w, p / w, Color(0.12, 0.09, 0.06, 0.0))


func _figures(img: Image) -> Array[Rect2i]:
	var runs: Array[Rect2i] = []
	var from := -1
	for x in img.get_width() + 1:
		var solid := 0
		if x < img.get_width():
			for y in img.get_height():
				if img.get_pixel(x, y).a > 0.4:
					solid += 1
		if solid > 1 and from < 0:
			from = x
		elif solid <= 1 and from >= 0:
			if x - from > 40:
				var column := img.get_region(Rect2i(from, 0, x - from, img.get_height()))
				var used := column.get_used_rect()
				var top := used.position.y
				var bottom := used.end.y
				while top < bottom and _row(column, top) < 3:
					top += 1
				while bottom > top and _row(column, bottom - 1) < 3:
					bottom -= 1
				runs.append(Rect2i(from, top, x - from, bottom - top))
			from = -1
	return runs


func _row(img: Image, y: int) -> int:
	var n := 0
	for x in img.get_width():
		if img.get_pixel(x, y).a > 0.4:
			n += 1
	return n


func _head_x(img: Image, box: Rect2i) -> float:
	var sum := 0.0
	var n := 0
	for y in range(box.position.y, box.position.y + int(box.size.y * 0.16)):
		for x in range(box.position.x, box.end.x):
			if img.get_pixel(x, y).a > 0.4:
				sum += x
				n += 1
	return sum / n
