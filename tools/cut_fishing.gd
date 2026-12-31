extends SceneTree
## Cuts the two painted fishing sheets on flat green (docs/art_requests/fishing/): Walter on his bench, and Oliver with a rod.
## Each becomes one strip of frames with a clear background, and a data file with the frame size, the point each frame stands on ("feet")
## and the tip of the rod ("tips"), in frame pixels. The bench under Walter is painted out: he sits on the one in the scene.
## Run: godot --headless --path . -s res://tools/cut_fishing.gd

const Items := preload("res://tools/cut_items.gd")
const FROM := "res://docs/art_requests/fishing/"
## The grade of the walking figures (tools/cut_walk_rows.gd).
const GRADE := Vector3(1.08, 1.13, 1.33)

## Where the bench begins in each picture of Walter's sheet (its upper left corner); a frame is cut round that point.
const BENCHES := [Vector2i(207, 330), Vector2i(911, 330), Vector2i(207, 842), Vector2i(911, 842)]
const BENCH_IN_FRAME := Vector2i(20, 380)
const WALTER_FRAME := Vector2i(480, 520)
## The bench, from that corner: everything under his seat, as far as his near boot.
const BENCH := [Vector2(-12, -14), Vector2(96, -14), Vector2(100, 4), Vector2(112, 16), Vector2(134, 25), Vector2(163, 28), Vector2(193, 24), Vector2(222, 14), Vector2(246, 7),
	Vector2(259, 5), Vector2(261, 20), Vector2(262.5, 60), Vector2(261, 90), Vector2(259, 140), Vector2(-12, 140)]
## The end of his spine on the plank, and the sole of his boot, from the same corner.
const WALTER_SEAT := Vector2(150, 128)

## Oliver's six pictures: the corner of each frame in the sheet, and the point between his feet.
const OLIVER_FRAME := Vector2i(512, 484)
const OLIVER := [[Vector2i(0, 0), Vector2(284, 455)], [Vector2i(512, 0), Vector2(680, 455)], [Vector2i(1024, 0), Vector2(1203, 455)],
	[Vector2i(0, 482), Vector2(298, 948)], [Vector2i(512, 482), Vector2(718, 948)], [Vector2i(1024, 482), Vector2(1234, 944)]]


func _initialize() -> void:
	var walter := _sheet("walter_bench.png")
	var frames := []
	var feet := []
	for corner in BENCHES:
		var frame := Image.create(WALTER_FRAME.x, WALTER_FRAME.y, false, Image.FORMAT_RGBA8)
		var from: Vector2i = corner - BENCH_IN_FRAME
		frame.blit_rect(walter, Rect2i(from, WALTER_FRAME), Vector2i.ZERO)
		var bench := PackedVector2Array()
		for p in BENCH:
			bench.append(p + Vector2(BENCH_IN_FRAME))
		for y in WALTER_FRAME.y:
			for x in WALTER_FRAME.x:
				# The picture above, or below, belongs to another frame.
				if Geometry2D.is_point_in_polygon(Vector2(x, y), bench) or (corner.y > 400 and y < 12) or y > BENCH_IN_FRAME.y + 140:
					frame.set_pixel(x, y, Color(0, 0, 0, 0))
		_keep_largest(frame)
		frames.append(frame)
		feet.append(WALTER_SEAT + Vector2(BENCH_IN_FRAME))
	_write(frames, feet, "res://assets/characters/walter/fishing.png", "res://data/walter_fishing.json", [])
	var oliver := _sheet("oliver_fishing.png")
	frames = []
	feet = []
	for entry in OLIVER:
		var frame := oliver.get_region(Rect2i(entry[0], OLIVER_FRAME))
		_keep_largest(frame)
		frames.append(frame)
		feet.append(entry[1] - Vector2(entry[0]))
	_write(frames, feet, "res://assets/characters/oliver/fishing/fishing.png", "res://data/oliver_fishing.json", [0, 3])
	quit()


func _sheet(file: String) -> Image:
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(FROM + file))
	sheet.convert(Image.FORMAT_RGBA8)
	Items.clear_green(sheet)
	return sheet


## Leaves only the figure: whatever is not joined to it (a scrap of the bench, the edge of the next picture) goes.
func _keep_largest(frame: Image) -> void:
	var w := frame.get_width()
	var h := frame.get_height()
	var part := PackedInt32Array()
	part.resize(w * h)
	var best := 0
	var best_size := 0
	var next := 0
	for start in w * h:
		if part[start] != 0 or frame.get_pixel(start % w, start / w).a < 0.1:
			continue
		next += 1
		part[start] = next
		var todo := [start]
		var size := 0
		while not todo.is_empty():
			var at: int = todo.pop_back()
			size += 1
			for d in [-1, 1, -w, w, -w - 1, -w + 1, w - 1, w + 1]:
				var to: int = at + d
				if to >= 0 and to < w * h and absi(to % w - at % w) <= 1 and part[to] == 0 and frame.get_pixel(to % w, to / w).a >= 0.1:
					part[to] = next
					todo.append(to)
		if size > best_size:
			best_size = size
			best = next
	for i in w * h:
		if part[i] != best:
			frame.set_pixel(i % w, i / w, Color(0, 0, 0, 0))


## The frames at half their size in one row. The rod points left in the frames named in `left`, right in the others.
func _write(frames: Array, feet: Array, picture: String, data: String, left: Array) -> void:
	var size: Vector2i = frames[0].get_size() / 2
	var out := Image.create(size.x * frames.size(), size.y, false, Image.FORMAT_RGBA8)
	var tips := []
	var points := []
	for i in frames.size():
		var frame: Image = frames[i]
		frame.fix_alpha_edges()
		frame.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(frame, Rect2i(Vector2i.ZERO, size), Vector2i(i * size.x, 0))
		tips.append(_tip(frame, left.has(i)))
		points.append([feet[i].x / 2.0, feet[i].y / 2.0])
	out.adjust_bcs(GRADE.x, GRADE.y, GRADE.z)
	out.save_png(ProjectSettings.globalize_path(picture))
	var file := FileAccess.open(data, FileAccess.WRITE)
	file.store_string(JSON.stringify({"frame_width": size.x, "frame_height": size.y, "frames": frames.size(), "feet": points, "tips": tips}, "\t", false) + "\n")
	print(picture, " ", size, " feet ", points, " tips ", tips)


func _tip(frame: Image, to_left: bool) -> Array:
	var used := frame.get_used_rect()
	var columns := range(used.position.x, used.end.x) if to_left else range(used.end.x - 1, used.position.x, -1)
	for x in columns:
		for y in range(used.position.y, used.end.y / 2):
			if frame.get_pixel(x, y).a > 0.35:
				return [x, y]
	return [0, 0]
