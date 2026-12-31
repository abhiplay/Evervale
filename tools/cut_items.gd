extends SceneTree
## Cuts painted objects out of a sheet on flat green into pictures of their own.
## godot --headless --path . -s res://tools/cut_items.gd -- icons <sheet.png> <folder> <columns> <name,name,...>   (384 x 384 each, centred)
## godot --headless --path . -s res://tools/cut_items.gd -- props <sheet.png> <folder> <columns> <name:height,...>   (cropped, that many pixels tall)
## godot --headless --path . -s res://tools/cut_items.gd -- portrait <picture.png> <out.png> <height>   (takes away a pale painted checkerboard)
## godot --headless --path . -s res://tools/cut_items.gd -- boxes <sheet.png> <folder> <name:height:x:y:width:height,...>   (each from its own box of the sheet,
## on flat magenta, for things without any purple of their own: the magenta that shows through glass, water and soft edges is taken out too)
## Add nogreen at the end for a sheet with nothing green on it (metal, wood): every trace of the background goes.
## Add magenta at the end for a sheet on flat magenta (things with green leaves).
## Paths are inside the project. The names go left to right, row by row.

const ICON := 384
const MARGIN := 14
const EDGE := 4


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var sheet := Image.load_from_file(ProjectSettings.globalize_path("res://" + a[1]))
	sheet.convert(Image.FORMAT_RGBA8)
	if a[0] == "portrait":
		_clear_pale(sheet)
		sheet = sheet.get_region(sheet.get_used_rect())
		sheet.resize(roundi(sheet.get_width() * float(a[3]) / sheet.get_height()), int(a[3]), Image.INTERPOLATE_LANCZOS)
		sheet.save_png("res://" + a[2])
		quit()
		return
	if a[0] == "boxes":
		_cut_boxes(sheet, a[2], a[3].split(","))
		quit()
		return
	if a.size() > 5 and a[5] == "magenta":
		_clear_magenta(sheet)
	else:
		clear_green(sheet)
	if a.size() > 5 and a[5] == "nogreen":
		_take_out_green(sheet)
	var columns := int(a[3])
	var names := a[4].split(",")
	var cell := Vector2(sheet.get_width() / float(columns), sheet.get_height() / ceilf(names.size() / float(columns)))
	for i in names.size():
		var part := sheet.get_region(Rect2i(Vector2(i % columns, i / columns) * cell, cell))
		_drop_specks(part)
		var box := part.get_used_rect()
		if box.position.x <= 0 or box.position.y <= 0 or box.end.x >= part.get_width() or box.end.y >= part.get_height():
			printerr("%s TOUCHES THE EDGE OF ITS CELL %s" % [names[i], box])
		part = part.get_region(box)
		part.fix_alpha_edges()
		var words := names[i].split(":")
		var k: float = int(words[1]) / float(box.size.y) if a[0] == "props" else (ICON - 2.0 * MARGIN) / maxi(box.size.x, box.size.y)
		part.resize(maxi(1, roundi(box.size.x * k)), maxi(1, roundi(box.size.y * k)), Image.INTERPOLATE_LANCZOS)
		if a[0] == "icons":
			var icon := Image.create(ICON, ICON, false, Image.FORMAT_RGBA8)
			icon.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), (Vector2i(ICON, ICON) - part.get_size()) / 2)
			part = icon
		part.save_png("res://%s/%s.png" % [a[2], words[0]])
		print(words[0], " ", box.size, " -> ", part.get_size())
	quit()


func _cut_boxes(sheet: Image, folder: String, things: PackedStringArray) -> void:
	for thing in things:
		var w := thing.split(":")
		var part := sheet.get_region(Rect2i(int(w[2]), int(w[3]), int(w[4]), int(w[5])))
		for y in part.get_height():
			for x in part.get_width():
				# A pixel is so much of the thing over so much magenta (1, 0, 1); what is more red and blue than green is the magenta.
				var c := part.get_pixel(x, y)
				var ground := clampf(minf(c.r, c.b) - c.g, 0.0, 1.0)
				var alpha := 1.0 - ground
				part.set_pixel(x, y, Color((c.r - ground) / alpha, c.g / alpha, (c.b - ground) / alpha, alpha) if alpha > 0.12 else Color(0, 0, 0, 0))
		_drop_specks(part)
		part = part.get_region(part.get_used_rect())
		part.fix_alpha_edges()
		part.resize(maxi(1, roundi(part.get_width() * int(w[1]) / float(part.get_height()))), int(w[1]), Image.INTERPOLATE_LANCZOS)
		part.save_png("res://%s/%s.png" % [folder, w[0]])
		print(w[0], " ", part.get_size())


static func clear_green(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			var other := maxf(c.r, c.b)
			if c.g > other and c.g > 0.12:
				# Only the strong green of the background goes: olive and leaf greens stay.
				var alpha := 1.0 - smoothstep(0.45, 0.8, (c.g - other) / c.g)
				if alpha < 1.0:
					image.set_pixel(x, y, Color(c.r, minf(c.g, other), c.b, alpha) if alpha > 0.1 else Color(0, 0, 0, 0))
	# Thin things (a chain, a fishing line) and edges caught some of the green: near the cleared background it is taken out.
	var before := image.duplicate() as Image
	for y in range(EDGE, image.get_height() - EDGE):
		for x in range(EDGE, image.get_width() - EDGE):
			var c := before.get_pixel(x, y)
			if c.a > 0.0 and c.g > maxf(c.r, c.b) and _near_clear(before, x, y):
				image.set_pixel(x, y, Color(c.r, lerpf(c.b, c.r, 0.7), c.b, c.a))


func _take_out_green(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.0 and c.g > maxf(c.r, c.b):
				image.set_pixel(x, y, Color(c.r, maxf(c.r, c.b), c.b, c.a))


static func _near_clear(image: Image, x: int, y: int) -> bool:
	for d in [Vector2i(EDGE, 0), Vector2i(-EDGE, 0), Vector2i(0, EDGE), Vector2i(0, -EDGE), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(2, -2), Vector2i(-2, 2)]:
		if image.get_pixel(x + d.x, y + d.y).a == 0.0:
			return true
	return false


## Takes away the pale grey-and-white ground that touches the edges of the picture. The dark outline stops it.
func _clear_pale(image: Image) -> void:
	var w := image.get_width()
	var h := image.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var queue := PackedInt32Array()
	for x in w:
		queue.append(x)
	for y in h:
		queue.append(y * w)
		queue.append(y * w + w - 1)
	var k := 0
	while k < queue.size():
		var p := queue[k]
		k += 1
		if seen[p]:
			continue
		seen[p] = 1
		var c := image.get_pixel(p % w, p / w)
		var low := minf(c.r, minf(c.g, c.b))
		if low < 0.45 or maxf(c.r, maxf(c.g, c.b)) - low > 0.12:
			continue
		# The soft edge of the outline is pale over black: what is left of it is black.
		var alpha := 1.0 - smoothstep(0.45, 0.9, low)
		image.set_pixel(p % w, p / w, Color(0.1, 0.08, 0.06, alpha) if alpha > 0.02 else Color(0, 0, 0, 0))
		for n in [p - 1 if p % w > 0 else -1, p + 1 if p % w < w - 1 else -1, p - w, p + w]:
			if n >= 0 and n < w * h and not seen[n]:
				queue.append(n)


## Loose bits smaller than this many pixels are dirt on the green.
static func _drop_specks(image: Image) -> void:
	var w := image.get_width()
	var h := image.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	for start in w * h:
		if seen[start] or image.get_pixel(start % w, start / w).a == 0.0:
			continue
		var piece := PackedInt32Array([start])
		seen[start] = 1
		var k := 0
		while k < piece.size():
			var p := piece[k]
			k += 1
			for n in [p - 1 if p % w > 0 else -1, p + 1 if p % w < w - 1 else -1, p - w, p + w]:
				if n >= 0 and n < w * h and not seen[n] and image.get_pixel(n % w, n / w).a > 0.0:
					seen[n] = 1
					piece.append(n)
		if piece.size() < 60:
			for p in piece:
				image.set_pixel(p % w, p / w, Color(0, 0, 0, 0))


## The separate things in the picture bigger than a part of it, each as the picture with only that thing in it, cut to its box.
static func figures(image: Image, least: float) -> Array:
	var w := image.get_width()
	var h := image.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var found := []
	for start in w * h:
		if seen[start] != 0 or image.get_pixel(start % w, start / w).a == 0.0:
			continue
		var piece := PackedInt32Array([start])
		seen[start] = 1
		var k := 0
		var box := Rect2i(start % w, start / w, 1, 1)
		while k < piece.size():
			var p := piece[k]
			k += 1
			box = box.merge(Rect2i(p % w, p / w, 1, 1))
			for n in [p - 1 if p % w > 0 else -1, p + 1 if p % w < w - 1 else -1, p - w, p + w]:
				if n >= 0 and n < w * h and seen[n] == 0 and image.get_pixel(n % w, n / w).a > 0.0:
					seen[n] = 1
					piece.append(n)
		if piece.size() < least * w * h:
			continue
		var out := Image.create(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
		for p in piece:
			out.set_pixel(p % w - box.position.x, p / w - box.position.y, image.get_pixel(p % w, p / w))
		found.append({"box": box, "image": out})
	return found


## Magenta is as red as it is blue and has no green: pink and violet petals are far from that.
static func _clear_magenta(sheet: Image) -> void:
	for y in sheet.get_height():
		for x in sheet.get_width():
			var c := sheet.get_pixel(x, y)
			var much := minf(c.r, c.b) - c.g
			var clear := smoothstep(0.42, 0.85, much)
			if clear >= 0.98:
				sheet.set_pixel(x, y, Color(0, 0, 0, 0))
			elif clear > 0.0: # an edge: the background is taken out of its colour
				var a := 1.0 - clear
				sheet.set_pixel(x, y, Color(clampf((c.r - clear) / a, 0, 1), clampf(c.g / a, 0, 1), clampf((c.b - clear) / a, 0, 1), a))
