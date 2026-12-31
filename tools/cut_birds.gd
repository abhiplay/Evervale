extends SceneTree
## Cuts the bird sheet (docs/art_requests/birds/birds_sheet.png: a flying gull, a flying swallow, a gull on the ground; four pictures each) into
## strips of four equal frames in assets/characters/birds. In flight the beak stays at one place, on the ground the tail and the feet do.
##     Godot --headless --path . -s res://tools/cut_birds.gd

const SHEET := "res://docs/art_requests/birds/birds_sheet.png"
const OUT := "res://assets/characters/birds/"
const ROWS := 3
const FRAMES := 4
## What is written: row of the sheet, file, and scale. The town map has its own small ones, so that they stay crisp.
const STRIPS := [
	[0, "gull_fly", 0.30], [0, "gull_fly_map", 0.19],
	[1, "swallow_fly_map", 0.16],
	[2, "gull_ground", 0.25],
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(SHEET))
	sheet.convert(Image.FORMAT_RGBA8)
	_clear_green(sheet)
	var rows: Array = []
	for r in ROWS:
		rows.append(_birds(sheet.get_region(Rect2i(0, r * sheet.get_height() / ROWS, sheet.get_width(), sheet.get_height() / ROWS))))
	for strip in STRIPS:
		_write(rows[strip[0]], strip[0] == 2, OUT + strip[1] + ".png", strip[2])
	quit()


## Every trace of the green goes: nothing on the birds is green.
func _clear_green(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			var other := maxf(c.r, c.b)
			if c.g > other:
				var alpha := clampf(1.0 - (c.g - other - 0.04) / 0.5, 0.0, 1.0)
				image.set_pixel(x, y, Color(c.r, other, c.b, alpha) if alpha > 0.35 else Color(0, 0, 0, 0))


## The birds of a row, parted by the empty columns between them.
func _birds(row: Image) -> Array:
	var found: Array = []
	var start := -1
	for x in row.get_width() + 1:
		var filled := x < row.get_width() and not row.get_region(Rect2i(x, 0, 1, row.get_height())).is_invisible()
		if filled and start < 0:
			start = x
		elif not filled and start >= 0:
			if x - start > 40:
				var part := row.get_region(Rect2i(start, 0, x - start, row.get_height()))
				found.append(part.get_region(part.get_used_rect()))
			start = -1
	if found.size() != FRAMES:
		printerr("found %d birds in a row, not %d" % [found.size(), FRAMES])
	return found


func _write(birds: Array, on_ground: bool, path: String, k: float) -> void:
	# Where each bird is held: the beak's column and top in flight, the tail's end and the feet on the ground.
	var left := 0
	var right := 0
	var height := 0
	var holds: Array[int] = []
	for bird: Image in birds:
		var hold := 0
		if not on_ground:
			for x in bird.get_width():
				if bird.get_pixel(x, 2).a > 0.5:
					hold = x
		holds.append(hold)
		left = maxi(left, hold)
		right = maxi(right, bird.get_width() - hold)
		height = maxi(height, bird.get_height())
	if not on_ground:
		left = maxi(left, right)
		right = left
	var cell := Vector2i(left + right + 12, height + 12)
	var size := Vector2i(roundi(cell.x * k), roundi(cell.y * k))
	var out := Image.create(size.x * birds.size(), size.y, false, Image.FORMAT_RGBA8)
	for i in birds.size():
		var frame := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
		var bird: Image = birds[i]
		frame.blit_rect(bird, Rect2i(Vector2i.ZERO, bird.get_size()), Vector2i(6 + left - holds[i], cell.y - 6 - bird.get_height() if on_ground else 6))
		frame.fix_alpha_edges()
		frame.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(frame, Rect2i(Vector2i.ZERO, size), Vector2i(i * size.x, 0))
	out.save_png(path)
	print(path, " frames of ", size)
