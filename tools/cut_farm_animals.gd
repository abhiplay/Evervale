extends SceneTree
## Cuts the cow and the hens painted on flat green (docs/art_requests/farm) into strips with one ground line:
## assets/characters/farm/cow.png (8 pictures) and hen_white.png, hen_brown.png, hen_black.png (6 pictures each).
## godot --headless --path . -s res://tools/cut_farm_animals.gd

const FROM := "res://docs/art_requests/farm/"
const TO := "res://assets/characters/farm/"


func _initialize() -> void:
	var cow := _load("cow")
	var cows := _figures(cow, 2, 4)
	# Her legs stay where they are: every picture is moved until it lies best over the first one.
	var moves: Array[Vector2i] = []
	for figure in cows:
		moves.append(_best_move(cow, cows[0], figure))
	_strip(cow, cows, moves, 0, 8, "cow")
	var hens := _load("hens")
	var all := _figures(hens, 3, 6)
	for row in 3:
		moves.clear()
		for i in 6:
			# Across: as painted in the cell. Down: on the ground line.
			var first: Rect2i = all[row * 6]
			var box: Rect2i = all[row * 6 + i]
			moves.append(Vector2i(roundi(hens.get_width() / 6.0 * i), box.end.y - first.end.y))
		_strip(hens, all.slice(row * 6, row * 6 + 6), moves, 0, 6, ["hen_white", "hen_brown", "hen_black"][row])
	quit()


func _load(name: String) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path(FROM + name + ".png"))
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			var other := maxf(c.r, c.b)
			if c.g > other and c.g > 0.12:
				var alpha := 1.0 - smoothstep(0.1, 0.5, (c.g - other) / c.g)
				image.set_pixel(x, y, Color(c.r, other, c.b, alpha) if alpha > 0.12 else Color(0, 0, 0, 0))
	return image


## The box of every figure, row by row and left to right: each is alone in its cell.
func _figures(sheet: Image, rows: int, columns: int) -> Array:
	var out := []
	var lines := _runs(sheet, Rect2i(Vector2i.ZERO, sheet.get_size()), false)
	if lines.size() != rows:
		printerr("FOUND %d ROWS, WANTED %d" % [lines.size(), rows])
	for line in lines:
		var across := _runs(sheet, Rect2i(0, line.x, sheet.get_width(), line.y - line.x), true)
		if across.size() != columns:
			printerr("FOUND %d FIGURES, WANTED %d" % [across.size(), columns])
		for run in across:
			var down := _runs(sheet, Rect2i(run.x, line.x, run.y - run.x, line.y - line.x), false)
			out.append(Rect2i(run.x, down[0].x, run.y - run.x, down[-1].y - down[0].x))
	return out


## The stretches of an area that hold something, as [from, to), along x or along y.
func _runs(sheet: Image, area: Rect2i, along_x: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var from := -1
	var length := area.size.x if along_x else area.size.y
	for i in length + 1:
		var count := 0
		if i < length:
			for j in (area.size.y if along_x else area.size.x):
				var p := area.position + (Vector2i(i, j) if along_x else Vector2i(j, i))
				if sheet.get_pixelv(p).a > 0.3:
					count += 1
		if count > 1 and from < 0:
			from = i
		elif count <= 1 and from >= 0:
			if i - from > 8:
				var base := area.position.x if along_x else area.position.y
				out.append(Vector2i(base + from, base + i))
			from = -1
	return out


## How far `other` is from `first` on the sheet, found by the legs and the belly (without the tail and the head).
func _best_move(sheet: Image, first: Rect2i, other: Rect2i) -> Vector2i:
	var part := Rect2i(first.position + Vector2i(roundi(first.size.x * 0.2), roundi(first.size.y * 0.35)), Vector2i(roundi(first.size.x * 0.5), roundi(first.size.y * 0.65)))
	var guess := Vector2i(other.end.x - first.end.x, other.end.y - first.end.y)
	var best := guess
	var least := INF
	for step in [4, 1]:
		var middle := best
		var reach := 48 if step == 4 else 4
		for dy in range(-16 if step == 4 else -4, 17 if step == 4 else 5, step):
			for dx in range(-reach, reach + 1, step):
				var move := middle + Vector2i(dx, dy)
				var wrong := 0.0
				for y in range(part.position.y, part.end.y, 5):
					for x in range(part.position.x, part.end.x, 5):
						var a := sheet.get_pixel(x, y)
						var at := Vector2i(x, y) + move
						var b := sheet.get_pixelv(at) if Rect2i(Vector2i.ZERO, sheet.get_size()).has_point(at) else Color(0, 0, 0, 0)
						wrong += absf(a.r * a.a - b.r * b.a) + absf(a.b * a.a - b.b * b.a) + absf(a.a - b.a)
				if wrong < least:
					least = wrong
					best = move
	return best


## One strip: a cell wide enough for every picture, the ground line at its foot, the middle of the first picture's body at its middle.
func _strip(sheet: Image, boxes: Array, moves: Array[Vector2i], from: int, count: int, name: String) -> void:
	var middle: int = boxes[0].get_center().x
	var ground: int = boxes[0].end.y
	var half := 0
	var tall := 0
	for i in range(from, from + count):
		half = maxi(half, maxi(middle + moves[i].x - boxes[i].position.x, boxes[i].end.x - middle - moves[i].x) + 3)
		tall = maxi(tall, ground + moves[i].y - boxes[i].position.y + 3)
	var below := 0
	for i in range(from, from + count):
		below = maxi(below, boxes[i].end.y - ground - moves[i].y + 3)
	var out := Image.create(half * 2 * count, tall + below, false, Image.FORMAT_RGBA8)
	for i in count:
		out.blit_rect(sheet, boxes[from + i], Vector2i(half * 2 * i + half, tall) + boxes[from + i].position - moves[from + i] - Vector2i(middle, ground))
	out.fix_alpha_edges()
	out.save_png(ProjectSettings.globalize_path(TO + name + ".png"))
	print("%s cell %dx%d, ground %d, height of the first %d, moves %s" % [name, half * 2, tall + below, tall, boxes[from].size.y, moves])
