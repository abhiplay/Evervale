## Cuts the broken bridge, the loose planks, the river stones and the five plants out of the pictures in docs/art_requests.
## godot --headless --path . -s res://tools/cut_props.gd
extends SceneTree

const FROM := "res://docs/art_requests/"
const TO := "res://assets/environments/woodland/props/"
const PLANTS := ["plant_hearthroot", "plant_twinheart", "plant_emberveil", "plant_clearwort", "plant_lanternlily"]


func _initialize() -> void:
	_bridge()
	_row("loose_planks", ["loose_plank_1", "loose_plank_2", "loose_plank_3"], 120, true)
	_row("river_stones", ["river_stone_moon", "river_stone_leaf", "river_stone_wave"], 96, false)
	_row("memory_plants", PLANTS, 0, false)
	quit()


func _open(name: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(FROM + name + ".png"))
	img.convert(Image.FORMAT_RGBA8)
	return img


## The part of the picture that changed: from the left post to the right post, in W12's own pixels, with soft edges.
## Its corner lies at (708, 368) in W12 (scripts/river_crossing.gd).
func _bridge() -> void:
	var img := _open("broken_bridge")
	img.resize(384, 384, Image.INTERPOLATE_LANCZOS)
	var part := img.get_region(Rect2i(68, 108, 249, 176))
	for y in part.get_height():
		for x in part.get_width():
			var near := mini(mini(x, part.get_width() - 1 - x), mini(y, part.get_height() - 1 - y))
			var c := part.get_pixel(x, y)
			c.a = smoothstep(0.0, 5.0, near + 0.5)
			part.set_pixel(x, y, c)
	part.save_png(TO + "broken_bridge.png")


## Several things in one picture, each saved by itself: `width` wide, or 72 pixels high when width is 0.
func _row(picture: String, names: Array, width: int, stacked: bool) -> void:
	var img := _open(picture)
	var painted := img.get_pixel(2, 2).a > 0.9
	if painted:
		_clear_checker(img)
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a < 0.55:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	var found := _things(img)
	found.sort_custom(func(a, b): return a.box.position.y < b.box.position.y if stacked else a.box.position.x < b.box.position.x)
	if found.size() != names.size():
		printerr("CUT FAILED: ", picture)
		return
	for i in names.size():
		var box: Rect2i = found[i].box
		var piece := Image.create(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
		for p in found[i].pixels:
			var at := Vector2i(p % w, p / w)
			piece.set_pixelv(at - box.position, img.get_pixelv(at))
		piece.fix_alpha_edges()
		var size := Vector2i(width, roundi(float(width) * piece.get_height() / piece.get_width()))
		if width == 0:
			size = Vector2i(roundi(72.0 * piece.get_width() / piece.get_height()), 72)
		piece.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		piece.fix_alpha_edges()
		piece.save_png(TO + names[i] + ".png")


## The painted checkerboard: pale and grey, and joined to the border.
func _clear_checker(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var queue := PackedInt32Array()
	for x in w:
		queue.append_array([x, (h - 1) * w + x])
	for y in h:
		queue.append_array([y * w, y * w + w - 1])
	var k := 0
	while k < queue.size():
		var p := queue[k]
		k += 1
		if seen[p] == 1:
			continue
		seen[p] = 1
		var x := p % w
		var y := p / w
		var c := img.get_pixel(x, y)
		if minf(c.r, minf(c.g, c.b)) < 0.74 or c.s > 0.12:
			continue
		img.set_pixel(x, y, Color(0, 0, 0, 0))
		if x > 0: queue.append(p - 1)
		if x < w - 1: queue.append(p + 1)
		if y > 0: queue.append(p - w)
		if y < h - 1: queue.append(p + w)
	# One pixel more, where the edge is mixed with the pale backing.
	var edge: Array[Vector2i] = []
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			if img.get_pixel(x, y).a > 0.0 and (img.get_pixel(x - 1, y).a == 0.0 or img.get_pixel(x + 1, y).a == 0.0 or img.get_pixel(x, y - 1).a == 0.0 or img.get_pixel(x, y + 1).a == 0.0):
				edge.append(Vector2i(x, y))
	for at in edge:
		img.set_pixelv(at, Color(0, 0, 0, 0))


## The things that hang together, each with its box and its own pixels, without specks.
func _things(img: Image) -> Array:
	var bits := BitMap.new()
	bits.create_from_image_alpha(img, 0.5)
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var out := []
	for start in range(0, w * h, 3):
		if seen[start] == 1 or not bits.get_bit(start % w, start / w):
			continue
		var queue := PackedInt32Array([start])
		seen[start] = 1
		var low := Vector2i(w, h)
		var high := Vector2i.ZERO
		var k := 0
		while k < queue.size():
			var p := queue[k]
			k += 1
			var at := Vector2i(p % w, p / w)
			low = low.min(at)
			high = high.max(at)
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = at + step
				if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or seen[n.y * w + n.x] == 1 or not bits.get_bitv(n):
					continue
				seen[n.y * w + n.x] = 1
				queue.append(n.y * w + n.x)
		if queue.size() > 8000:
			out.append({"box": Rect2i(low, high - low + Vector2i.ONE), "pixels": queue})
		else:
			for p in queue:
				img.set_pixel(p % w, p / w, Color(0, 0, 0, 0))
	return out
