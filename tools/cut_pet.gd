extends SceneTree
## Cuts the sheets of a pet painted on flat green (docs/art_requests/pets/sheets) into one strip per kind of picture.
## godot --headless --path . -s res://tools/cut_pet.gd -- <name> <standing height of the pet in the design sheet, in strip pixels>
## Reads <name>_design.png (5 standing views), _rest.png (2 rows of 4), _side.png, _front.png and _back.png (8 steps, 2 rows of 4).
## Writes assets/characters/<name>/walk_<south|east|north>.png, rest.png and stand.png: every cell CELL wide and high, the ground line at FEET.
## The game turns the east strip round for west.
## With "nose" at the end only <name>_nose.png (sniffing x 3, head up; digging x 3, sitting; 2 rows of 4) is cut, into nose.png.

const CELL := Vector2i(300, 260)
const FEET := 232
const SHEETS := "res://docs/art_requests/pets/sheets/"
## Brightness, contrast, saturation: contrast deepens the coat to black and keeps its lights.
const GRADE := Vector3(1.0, 1.12, 1.25)
## The average colour of the coat before the grade. Every sheet is brought to it, as each is painted a little differently.
const COAT := Color(0.215, 0.2, 0.215)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var tall := float(a[1])
	if a.size() > 2 and a[2] == "nose":
		var nose := _figures(_load(a[0] + "_nose"), 2, 4)
		# The dog with his head up is as tall as the dog standing, not counting the raised tail; sitting up he is a little taller.
		var k: float = tall / (nose[3].get_height() * 0.9)
		_strip(nose, _same(k, 7) + [tall * 1.08 / nose[7].get_height()], a[0], "nose", true)
		quit()
		return
	var design := _load(a[0] + "_design")
	var views := _figures(design, 1, 5)
	# The side view of the design gives the length of the body, which every sheet is scaled to.
	var z: float = tall / views[2].get_height()
	_strip([views[0], views[1], views[2], views[3], views[4]], [z, z, z, z, z], a[0], "stand", false)
	var rest := _figures(_load(a[0] + "_rest"), 2, 4)
	# The dog sitting up is as tall as the dog standing.
	var r: float = tall * 1.0 / rest[7].get_height()
	_strip(rest, _same(r, 8), a[0], "rest", true)
	for view in [["side", "east", 2, 1.0], ["front", "south", 0, 1.0], ["back", "north", 4, 1.0]]:
		var steps := _figures(_load(a[0] + "_" + view[0]), 2, 4)
		# Step by step as well: steps from different paintings must not flicker.
		for step in steps:
			_match_coat(step)
		var heights := steps.map(func(f): return f.get_height())
		heights.sort()
		_strip(steps, _same(views[view[2]].get_height() * z * view[3] / heights[4], 8), a[0], "walk_" + view[1], view[1] == "east")
	quit()


func _same(value: float, count: int) -> Array:
	var out := []
	out.resize(count)
	out.fill(value)
	return out


func _load(name: String) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path(SHEETS + name + ".png"))
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			var other := maxf(c.r, c.b)
			if c.g > other and c.g > 0.12:
				var alpha := 1.0 - smoothstep(0.1, 0.5, (c.g - other) / c.g)
				image.set_pixel(x, y, Color(c.r, other, c.b, alpha) if alpha > 0.12 else Color(0, 0, 0, 0))
	_match_coat(image)
	return image


## How much a pixel belongs to the coat: grey and not light. The collar, the tag, the tongue and the white patch are left alone.
func _coat(c: Color) -> float:
	var top := maxf(c.r, maxf(c.g, c.b))
	return (1.0 - smoothstep(0.1, 0.2, top - minf(c.r, minf(c.g, c.b)))) * (1.0 - smoothstep(0.5, 0.7, top)) * c.a


func _match_coat(image: Image) -> void:
	var sum := Vector3.ZERO
	var weight := 0.0
	for y in range(0, image.get_height(), 2):
		for x in range(0, image.get_width(), 2):
			var c := image.get_pixel(x, y)
			var part := _coat(c)
			sum += Vector3(c.r, c.g, c.b) * part
			weight += part
	var gain := Vector3(COAT.r, COAT.g, COAT.b) * weight / sum
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.0:
				image.set_pixel(x, y, c.lerp(Color(c.r * gain.x, c.g * gain.y, c.b * gain.z, c.a), _coat(c) / c.a))


## The figures, left to right and row by row, each cut to its own edges with where it stood in its cell in the meta "at".
func _figures(sheet: Image, rows: int, columns: int) -> Array:
	var w := sheet.get_width()
	var h := sheet.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var shapes := []
	for start in w * h:
		if seen[start] or sheet.get_pixel(start % w, start / w).a < 0.3:
			continue
		var pixels := PackedInt32Array([start])
		seen[start] = 1
		var box := Rect2i(start % w, start / w, 1, 1)
		var k := 0
		while k < pixels.size():
			var p := pixels[k]
			k += 1
			box = box.expand(Vector2i(p % w, p / w))
			for n in [p - 1 if p % w > 0 else -1, p + 1 if p % w < w - 1 else -1, p - w, p + w]:
				if n >= 0 and n < w * h and not seen[n] and sheet.get_pixel(n % w, n / w).a >= 0.3:
					seen[n] = 1
					pixels.append(n)
		if pixels.size() > 3000:
			shapes.append({"pixels": pixels, "box": Rect2i(box.position, box.size + Vector2i.ONE)})
	if shapes.size() != rows * columns:
		printerr("FOUND %d FIGURES, WANTED %d" % [shapes.size(), rows * columns])
	shapes.sort_custom(func(m, n): return m.box.get_center().y < n.box.get_center().y)
	var out := []
	for r in rows:
		var line := shapes.slice(r * columns, (r + 1) * columns)
		line.sort_custom(func(m, n): return m.box.get_center().x < n.box.get_center().x)
		for i in line.size():
			var box: Rect2i = line[i].box
			var figure := Image.create(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
			for p in line[i].pixels:
				figure.set_pixel(p % w - box.position.x, p / w - box.position.y, sheet.get_pixel(p % w, p / w))
			figure.set_meta("at", box.position.x - w / float(columns) * i)
			var ground := 0.0
			for other in line:
				ground += other.box.end.y / float(line.size())
			# How far the lowest paw is below the ground line of the row: a paw put forward is nearer to us and lower.
			figure.set_meta("low", box.end.y - ground)
			out.append(figure)
	return out


## painted: the figures keep the place across that they have in their cells of the sheet (the body stays still while a tail or a leg moves);
## otherwise each is put in the middle by its body.
func _strip(figures: Array, scales: Array, who: String, name: String, painted: bool) -> void:
	var out := Image.create(CELL.x * figures.size(), CELL.y, false, Image.FORMAT_RGBA8)
	var mid := 0.0
	if painted:
		for f in figures:
			mid += (f.get_meta("at") + f.get_width() / 2.0) / figures.size()
	for i in figures.size():
		var part: Image = figures[i].duplicate()
		part.fix_alpha_edges()
		part.resize(roundi(part.get_width() * scales[i]), roundi(part.get_height() * scales[i]), Image.INTERPOLATE_LANCZOS)
		var x: float = (figures[i].get_meta("at") - mid) * scales[i] if painted else -_middle(part)
		var at := Vector2i(roundi(CELL.x / 2.0 + x), FEET - part.get_height() + (roundi(figures[i].get_meta("low") * scales[i]) if name.begins_with("walk") else 0))
		if at.x < 1 or at.y < 1 or at.x + part.get_width() >= CELL.x:
			printerr("DOES NOT FIT: %s %d at %s size %s" % [name, i + 1, at, part.get_size()])
		out.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), at + Vector2i(i * CELL.x, 0))
	out.fix_alpha_edges()
	out.adjust_bcs(GRADE.x, GRADE.y, GRADE.z)
	var folder := "res://assets/characters/%s/" % who
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	out.save_png(folder + name + ".png")
	print(name, " ", figures.map(func(f): return f.get_size()))


## The middle of the upper half: the head and the body, not the swinging tail or a paw.
func _middle(figure: Image) -> float:
	var sum := 0.0
	var count := 0
	for y in range(figure.get_height() / 5, figure.get_height() / 2):
		for x in figure.get_width():
			if figure.get_pixel(x, y).a > 0.5:
				sum += x
				count += 1
	return sum / maxi(1, count)
