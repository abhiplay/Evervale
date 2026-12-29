extends SceneTree
## Cuts the dialogue portraits of one person out of their sheets on flat green, so that the face stays put when the expression changes.
## godot --headless --path . -s res://tools/cut_portraits.gd -- <folder in assets/portraits> <sheet.png> <columns> <name,name,...> [<sheet.png> <columns> <names> ...]
## A name of "-" leaves that cell out. Paths of sheets are inside the project. Every picture gets the same canvas: the head at the
## same place and of the same size, and the cut at the waist on the bottom edge.

const HEIGHT := 720
const MARGIN := 10
const Cutter := preload("res://tools/cut_items.gd")


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var folder := "res://assets/portraits/%s/" % a[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var figures := []
	var first_colour := Vector3.ZERO
	for s in range(1, a.size(), 3):
		var sheet := Image.load_from_file(ProjectSettings.globalize_path("res://" + a[s]))
		sheet.convert(Image.FORMAT_RGBA8)
		Cutter.clear_green(sheet)
		var columns := int(a[s + 1])
		var names := a[s + 2].split(",")
		var rows := ceili(names.size() / float(columns))
		var found: Array = Cutter.figures(sheet, 0.015)
		if found.size() != names.size():
			printerr("%s: %d FIGURES FOUND, %d NAMES" % [a[s], found.size(), names.size()])
			continue
		var row := func(f) -> int: return int(f.box.get_center().y * rows / sheet.get_height())
		found.sort_custom(func(x, y): return x.box.position.x < y.box.position.x if row.call(x) == row.call(y) else row.call(x) < row.call(y))
		var sheet_figures := []
		for i in names.size():
			_no_green_hair(found[i].image)
			var box: Rect2i = found[i].box
			if box.position.x <= 0 or box.end.x >= sheet.get_width() or box.position.y <= 0:
				printerr("%s OF %s TOUCHES THE EDGE OF THE SHEET" % [names[i], a[s]])
			if names[i] != "-":
				sheet_figures.append({"name": names[i], "image": found[i].image, "head": _head(found[i].image)})
		# The figures of one sheet differ in height a little; a second sheet may be painted at another size altogether.
		var tall := sheet_figures.map(func(f): return f.image.get_height())
		tall.sort()
		var k: float = (HEIGHT - MARGIN) / float(tall[tall.size() / 2])
		# A second sheet is often a little redder or darker: it gets the colours of the first one.
		var colour := Vector3.ZERO
		for f in sheet_figures:
			colour += _colour(f.image) / sheet_figures.size()
		if first_colour == Vector3.ZERO:
			first_colour = colour
		var gain := (first_colour / colour).clamp(Vector3.ONE * 0.85, Vector3.ONE * 1.18)
		print("%s colour %s" % [a[s], gain])
		for f in sheet_figures:
			if gain != Vector3.ONE:
				_tint(f.image, gain)
			f.image.resize(roundi(f.image.get_width() * k), roundi(f.image.get_height() * k), Image.INTERPOLATE_LANCZOS)
			f.head *= k
			figures.append(f)
	var left := 0.0
	var right := 0.0
	for f in figures:
		left = maxf(left, f.head)
		right = maxf(right, f.image.get_width() - f.head)
	var canvas := Vector2i(ceili(left + right), HEIGHT)
	for f in figures:
		var out := Image.create(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
		var h: int = f.image.get_height()
		# The top of the head stays at the same height: a longer figure is cut at the waist, a shorter one is stood on the edge.
		var y := MARGIN if h >= HEIGHT - MARGIN else HEIGHT - h
		out.blit_rect(f.image, Rect2i(Vector2i.ZERO, f.image.get_size()), Vector2i(roundi(left - f.head), y))
		out.fix_alpha_edges()
		out.save_png(folder + f.name + ".png")
		print("%s %s y %d" % [f.name, canvas, y])
	quit()


## The middle of the head, across: of the top fifth of the figure.
func _head(image: Image) -> float:
	var sum := 0.0
	var count := 0
	for y in range(0, image.get_height() / 5, 2):
		for x in range(0, image.get_width(), 2):
			if image.get_pixel(x, y).a > 0.5:
				sum += x
				count += 1
	return sum / maxi(count, 1)


## The mean colour of the lower half: the clothes, which are the same in every picture.
func _colour(image: Image) -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for y in range(image.get_height() / 2, image.get_height(), 3):
		for x in range(0, image.get_width(), 3):
			var c := image.get_pixel(x, y)
			if c.a > 0.9:
				sum += Vector3(c.r, c.g, c.b)
				count += 1
	return sum / maxi(count, 1)


func _tint(image: Image, gain: Vector3) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.0:
				image.set_pixel(x, y, Color(minf(c.r * gain.x, 1), minf(c.g * gain.y, 1), minf(c.b * gain.z, 1), c.a))


## Takes the last of the green background out of the hair and the skin: nothing in the upper part of these people is green, and
## the tips of brown hair at the edge are no more olive than the rest of it.
func _no_green_hair(image: Image) -> void:
	for y in image.get_height() / 2:
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a == 0.0:
				continue
			var most := maxf(c.r, c.b)
			if c.b < c.r * 0.7 and c.g > c.r * 0.72 and _at_edge(image, x, y):
				most = c.r * 0.62
			if c.g > most:
				c.g = most
				image.set_pixel(x, y, c)


func _at_edge(image: Image, x: int, y: int) -> bool:
	for d in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(2, -2), Vector2i(-2, -2)]:
		var p: Vector2i = Vector2i(x, y) + d
		if p.x < 0 or p.y < 0 or p.x >= image.get_width() or p.y >= image.get_height() or image.get_pixelv(p).a < 0.1:
			return true
	return false
